"""
Per-file result aggregator for ZIP submissions.

Takes raw PairVerdicts (which are file-level comparisons) and groups them
back to their source submissions, producing a per-file breakdown that
shows exactly which files within each submission were flagged.

Aggregation strategy: **Max** — the submission's overall score is the
highest score among any of its files.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Literal

import config
from core.score._types import PairVerdict, Verdict, DetectorScore


@dataclass
class FileOrigin:
    """Tracks which submission a file came from."""
    submission_id: str
    file_path: Path
    relative_path: str
    file_type: Literal["code", "text"]


@dataclass
class FileMatchDetail:
    """A single match against another file in a different submission."""
    matched_submission_id: str
    matched_file_path: str
    composite_score: float
    verdict: str
    detector_scores: list[dict]


@dataclass
class FileVerdict:
    """Plagiarism verdict for a single file within a submission."""
    file_path: str
    file_type: str
    max_score: float
    is_flagged: bool
    matches: list[FileMatchDetail] = field(default_factory=list)


@dataclass
class SubmissionAggregation:
    """Aggregated results for one submission."""
    submission_id: str
    overall_score: float
    is_cheated: bool
    flagged_files: list[FileVerdict] = field(default_factory=list)
    clean_files: list[FileVerdict] = field(default_factory=list)

    @property
    def total_files_analyzed(self) -> int:
        return len(self.flagged_files) + len(self.clean_files)

    @property
    def total_files_flagged(self) -> int:
        return len(self.flagged_files)

    @property
    def flagged_file_names(self) -> list[str]:
        return [f.file_path for f in self.flagged_files]


def _serialize_detector_scores(scores: list[DetectorScore]) -> list[dict]:
    """Convert DetectorScore named tuples to dicts for the match detail."""
    return [
        {
            "detector": ds.detector,
            "score": round(float(ds.score), 6),
            "rawMetrics": {k: round(float(v), 6) for k, v in ds.raw_metrics.items()},
        }
        for ds in scores
    ]


def aggregate_by_submission(code_verdicts: list[PairVerdict], text_verdicts: list[PairVerdict], file_origins: dict[str, FileOrigin]) -> dict[str, SubmissionAggregation]:
    """
    Group per-file PairVerdicts back to their source submissions.

    Args:
        code_verdicts: PairVerdicts from the code pipeline.
        text_verdicts: PairVerdicts from the text pipeline.
        file_origins: Map of resolved file path (str) -> FileOrigin,
                      used to trace each file back to its submission.

    Returns:
        Dict of submission_id -> SubmissionAggregation.
    """
    all_verdicts = code_verdicts + text_verdicts

    file_matches: dict[str, list[tuple[PairVerdict, str]]] = {}

    for v in all_verdicts:
        q_resolved = str(Path(v.query_id).resolve())
        c_resolved = str(Path(v.candidate_id).resolve())

        if q_resolved not in file_matches:
            file_matches[q_resolved] = []
        file_matches[q_resolved].append((v, c_resolved))

        if c_resolved not in file_matches:
            file_matches[c_resolved] = []
        file_matches[c_resolved].append((v, q_resolved))

    submission_files: dict[str, list[FileVerdict]] = {}

    all_submission_ids = set()
    for origin in file_origins.values():
        all_submission_ids.add(origin.submission_id)

    for resolved_path, origin in file_origins.items():
        sub_id = origin.submission_id

        matches_for_file = file_matches.get(resolved_path, [])

        match_details: list[FileMatchDetail] = []
        max_score = 0.0

        for verdict, other_path in matches_for_file:
            other_origin = file_origins.get(other_path)
            if other_origin is None:
                continue
            if other_origin.submission_id == sub_id:
                continue

            score = float(verdict.composite_score)
            if score > max_score:
                max_score = score

            match_details.append(FileMatchDetail(
                matched_submission_id=other_origin.submission_id,
                matched_file_path=other_origin.relative_path,
                composite_score=round(score, 6),
                verdict=verdict.verdict.name,
                detector_scores=_serialize_detector_scores(verdict.detector_scores),
            ))

        match_details.sort(key=lambda m: m.composite_score, reverse=True)

        is_flagged = max_score >= config.SUSPICIOUS_THRESHOLD

        file_verdict = FileVerdict(
            file_path=origin.relative_path,
            file_type=origin.file_type,
            max_score=round(max_score, 6),
            is_flagged=is_flagged,
            matches=match_details,
        )

        if sub_id not in submission_files:
            submission_files[sub_id] = []
        submission_files[sub_id].append(file_verdict)

    results: dict[str, SubmissionAggregation] = {}

    for sub_id in all_submission_ids:
        file_verdicts = submission_files.get(sub_id, [])

        flagged = [fv for fv in file_verdicts if fv.is_flagged]
        clean = [fv for fv in file_verdicts if not fv.is_flagged]

        overall_score = max((fv.max_score for fv in file_verdicts), default=0.0)
        is_cheated = len(flagged) > 0

        results[sub_id] = SubmissionAggregation(
            submission_id=sub_id,
            overall_score=round(overall_score, 6),
            is_cheated=is_cheated,
            flagged_files=flagged,
            clean_files=clean,
        )

    return results
