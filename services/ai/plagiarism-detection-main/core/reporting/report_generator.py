from __future__ import annotations

import json
import os
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from enum import Enum

from core.score._types import DetectorScore, PairVerdict, Verdict
import config


class RiskLevel(str, Enum):
    NONE = "none"
    LOW = "low"
    MODERATE = "moderate"
    HIGH = "high"
    CRITICAL = "critical"


def _classify_risk(composite_score: float) -> str:
    if composite_score >= 0.80:
        return RiskLevel.CRITICAL
    if composite_score >= config.SUSPICIOUS_THRESHOLD:
        return RiskLevel.HIGH
    if composite_score >= 0.30:
        return RiskLevel.MODERATE
    if composite_score >= 0.15:
        return RiskLevel.LOW
    return RiskLevel.NONE


def _calculate_consensus_confidence(detector_scores: list[DetectorScore] | list[dict[str, Any]], composite_score: float) -> float:
    """
    Calculates the consensus confidence based on agreement among detectors.
    Confidence is penalized when there is high variance (disagreement) among detector scores.
    """
    if not detector_scores:
        return 0.0
    if len(detector_scores) <= 1:
        return composite_score

    scores: list[float] = []
    for ds in detector_scores:
        if isinstance(ds, dict):
            scores.append(float(ds.get("score", 0.0)))
        elif hasattr(ds, "score"):
            scores.append(float(ds.score))
        else:
            scores.append(0.0)

    n = len(scores)
    mean = sum(scores) / n
    variance = sum((x - mean) ** 2 for x in scores) / n
    std_dev = variance ** 0.5

    agreement_factor = 1.0 - std_dev
    return min(1.0, max(0.0, composite_score * agreement_factor))



def _extract_user_id_from_filename(filename: str) -> str | None:
    """
    Extracts the UUID prefix from filenames like:
        'ea2c83a5-cf48-40c7-bb56-f802c7d3487f_report_original.txt'
    Returns None if the filename does not start with a UUID-like segment.
    """
    basename = os.path.basename(filename)
    parts = basename.split("_", 1)
    candidate = parts[0] if parts else ""
    if len(candidate) == 36 and candidate.count("-") == 4:
        return candidate
    return None


def _resolve_submission_id(raw_id: str, id_lookup: dict[str, str] | None) -> str:
    """Resolves a file path to its submission ID via id_lookup, or returns raw_id."""
    if id_lookup:
        return id_lookup.get(str(Path(raw_id).resolve()), raw_id)
    return raw_id


def _serialize_detector_score(ds: DetectorScore) -> dict[str, Any]:
    return {
        "detector": ds.detector,
        "score": round(float(ds.score), 6),
        "rawMetrics": {k: round(float(v), 6) for k, v in ds.raw_metrics.items()},
    }


def _serialize_match(
    verdict: PairVerdict,
    focal_submission_id: str,
    id_lookup: dict[str, str] | None = None,
) -> dict[str, Any]:
    q_raw = verdict.query_id
    c_raw = verdict.candidate_id

    q_sub_id = _resolve_submission_id(q_raw, id_lookup)
    c_sub_id = _resolve_submission_id(c_raw, id_lookup)

    q_filename = os.path.basename(q_raw)
    c_filename = os.path.basename(c_raw)

    if q_sub_id == focal_submission_id:
        matched_sub_id = c_sub_id
        matched_filename = c_filename
    else:
        matched_sub_id = q_sub_id
        matched_filename = q_filename

    return {
        "matchedSubmissions": [
            {
                "submissionId": matched_sub_id,
                "userId": _extract_user_id_from_filename(matched_filename),
                "fileName": matched_filename,
            }
        ],
        "compositeScore": round(float(verdict.composite_score), 6),
        "verdict": verdict.verdict.name,
        "riskLevel": _classify_risk(verdict.composite_score),
        "detectorScores": [_serialize_detector_score(ds) for ds in verdict.detector_scores],
    }


def _build_configuration_snapshot(is_code: bool) -> dict[str, Any]:
    snapshot: dict[str, Any] = {
        "suspiciousThreshold": config.SUSPICIOUS_THRESHOLD,
    }

    if is_code:
        snapshot["weights"] = config.CODE_WEIGHTS
        snapshot["model"] = config.DEFAULT_CODE_MODEL
        snapshot["ngramSize"] = config.DEFAULT_CODE_NGRAM
    else:
        snapshot["weights"] = config.TEXT_WEIGHTS
        snapshot["model"] = config.DEFAULT_MODEL
        snapshot["ngramSize"] = config.DEFAULT_NGRAM
        snapshot["syntaxMetricWeights"] = config.SYNTAX_METRIC_WEIGHTS
        snapshot["fingerprintMetricWeights"] = config.FINGERPRINT_METRIC_WEIGHTS

    return snapshot


def generate_report(
    verdicts: list[PairVerdict],
    submission_id: str,
    assignment_id: str,
    is_code: bool = False,
    id_lookup: dict[str, str] | None = None,
    metadata: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """
    Builds a plagiarism report scoped to a single submission.

    Every report is unique per submission and contains only the matches
    that involve that submission AND whose composite score is at or above
    config.SUSPICIOUS_THRESHOLD (the threshold sent on the queue).

    Fields
    ------
    assignmentId        – the assignment this submission belongs to
    submissionId        – the focal submission being reported on
    fileName            – filename of the focal submission
    userId              – userId extracted from the focal submission filename
    category            – "Text" or "Code"
    isCheated           – True if any match involving this submission is SUSPICIOUS
    riskScore           – highest composite score among this submission's matches
    overallRiskLevel    – risk level derived from riskScore
    confidence          – same as riskScore (probability confidence of the verdict)
    matches             – only the pairs that involve this submission AND meet the
                          configured suspiciousThreshold, each showing
                          focalSubmission + matchedSubmissions[] with explicit userIds.
                          Pairs below the threshold are excluded from this list even
                          though they still contribute to riskScore / isCheated.
    configuration       – snapshot of weights/thresholds used during analysis
    generatedAt         – UTC timestamp
    reportVersion       – semver string for schema versioning
    """
    now_iso = datetime.now(timezone.utc).isoformat()
    category = "Code" if is_code else "Text"

    focal_filename: str = ""
    focal_user_id: str | None = None

    for v in verdicts:
        q_sub = _resolve_submission_id(v.query_id, id_lookup)
        c_sub = _resolve_submission_id(v.candidate_id, id_lookup)

        if q_sub == submission_id:
            focal_filename = os.path.basename(v.query_id)
            break
        if c_sub == submission_id:
            focal_filename = os.path.basename(v.candidate_id)
            break

    if focal_filename:
        focal_user_id = _extract_user_id_from_filename(focal_filename)

    matches: list[dict[str, Any]] = []
    max_score = 0.0
    best_verdict = None
    is_cheated = False

    for v in verdicts:
        q_sub = _resolve_submission_id(v.query_id, id_lookup)
        c_sub = _resolve_submission_id(v.candidate_id, id_lookup)

        if submission_id not in (q_sub, c_sub):
            continue

        score = float(v.composite_score)

        if score > max_score:
            max_score = score
            best_verdict = v
        if v.verdict == Verdict.SUSPICIOUS:
            is_cheated = True
        if score >= config.SUSPICIOUS_THRESHOLD:
            matches.append(_serialize_match(v, submission_id, id_lookup))

    confidence = 0.0
    if best_verdict is not None:
        confidence = _calculate_consensus_confidence(
            best_verdict.detector_scores,
            max_score
        )

    report: dict[str, Any] = {
        "reportVersion": "3.0.0",
        "generatedAt": now_iso,
        "assignmentId": assignment_id,
        "submissionId": submission_id,
        "fileName": focal_filename,
        "userId": focal_user_id,
        "category": category,
        "isCheated": is_cheated,
        "riskScore": round(max_score, 6),
        "overallRiskLevel": _classify_risk(max_score),
        "confidence": round(confidence, 6),
        "matches": matches,
        "configuration": _build_configuration_snapshot(is_code),
    }

    if metadata:
        report["metadata"] = metadata

    return report


def generate_reports_for_all_submissions(
    verdicts: list[PairVerdict],
    assignment_id: str,
    is_code: bool = False,
    id_lookup: dict[str, str] | None = None,
    metadata: dict[str, Any] | None = None,
) -> list[dict[str, Any]]:
    """
    Convenience wrapper: collects every unique submission ID from the verdicts
    and returns a list of per-submission reports.
    """
    seen: set[str] = set()
    for v in verdicts:
        seen.add(_resolve_submission_id(v.query_id, id_lookup))
        seen.add(_resolve_submission_id(v.candidate_id, id_lookup))

    return [
        generate_report(
            verdicts=verdicts,
            submission_id=sub_id,
            assignment_id=assignment_id,
            is_code=is_code,
            id_lookup=id_lookup,
            metadata=metadata,
        )
        for sub_id in sorted(seen)
    ]


def generate_pair_report(
    verdict: PairVerdict,
    is_code: bool = False,
    id_lookup: dict[str, str] | None = None,
) -> dict[str, Any]:
    """
    Returns a minimal report for a single pair verdict.
    Useful for on-demand checks or debugging without a full batch context.
    """
    q_sub_id = _resolve_submission_id(verdict.query_id, id_lookup)
    c_sub_id = _resolve_submission_id(verdict.candidate_id, id_lookup)
    q_filename = os.path.basename(verdict.query_id)
    c_filename = os.path.basename(verdict.candidate_id)

    return {
        "reportVersion": "2.0.0",
        "generatedAt": datetime.now(timezone.utc).isoformat(),
        "category": "Code" if is_code else "Text",
        "match": {
            "submissions": [
                {
                    "submissionId": q_sub_id,
                    "userId": _extract_user_id_from_filename(q_filename),
                    "fileName": q_filename,
                },
                {
                    "submissionId": c_sub_id,
                    "userId": _extract_user_id_from_filename(c_filename),
                    "fileName": c_filename,
                },
            ],
            "compositeScore": round(float(verdict.composite_score), 6),
            "verdict": verdict.verdict.name,
            "riskLevel": _classify_risk(verdict.composite_score),
            "detectorScores": [
                _serialize_detector_score(ds) for ds in verdict.detector_scores
            ],
        },
    }

def _serialize_file_result(file_verdict) -> dict[str, Any]:
    """Serialize a FileVerdict from the aggregator into the report format."""
    matches = []
    for m in file_verdict.matches:
        matches.append({
            "matchedSubmissionId": m.matched_submission_id,
            "matchedFilePath": m.matched_file_path,
            "compositeScore": round(float(m.composite_score), 6),
            "verdict": m.verdict,
            "detectorScores": m.detector_scores,
        })

    return {
        "filePath": file_verdict.file_path,
        "fileType": file_verdict.file_type,
        "isFlagged": file_verdict.is_flagged,
        "maxScore": round(float(file_verdict.max_score), 6),
        "riskLevel": _classify_risk(file_verdict.max_score),
        "matches": matches,
    }


def generate_zip_report(
    aggregation,
    assignment_id: str,
    metadata: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """
    Generate a plagiarism report for a ZIP submission with per-file breakdown.

    Uses report version 3.0.0 which extends the standard report with a
    ``fileResults`` array that pinpoints exactly which files are flagged.

    Args:
        aggregation: A SubmissionAggregation from the file_aggregator.
        assignment_id: The assignment this submission belongs to.
        metadata: Optional extra metadata to attach to the report.

    Returns:
        A report dict with per-file breakdown.
    """
    now_iso = datetime.now(timezone.utc).isoformat()

    all_file_results = []
    code_count = 0
    text_count = 0

    for fv in aggregation.flagged_files + aggregation.clean_files:
        all_file_results.append(_serialize_file_result(fv))
        if fv.file_type == "code":
            code_count += 1
        elif fv.file_type == "text":
            text_count += 1

    if code_count > 0 and text_count > 0:
        category = "Mixed"
    elif code_count > 0:
        category = "Code"
    else:
        category = "Text"

    config_snapshot: dict[str, Any] = {
        "suspiciousThreshold": config.SUSPICIOUS_THRESHOLD,
    }
    if code_count > 0:
        config_snapshot["codeWeights"] = config.CODE_WEIGHTS
        config_snapshot["codeModel"] = config.DEFAULT_CODE_MODEL
        config_snapshot["codeNgramSize"] = config.DEFAULT_CODE_NGRAM
    if text_count > 0:
        config_snapshot["textWeights"] = config.TEXT_WEIGHTS
        config_snapshot["textModel"] = config.DEFAULT_MODEL
        config_snapshot["textNgramSize"] = config.DEFAULT_NGRAM

    best_match_detail = None
    max_score = 0.0
    for fv in aggregation.flagged_files + aggregation.clean_files:
        for m in fv.matches:
            if m.composite_score > max_score:
                max_score = m.composite_score
                best_match_detail = m

    confidence = 0.0
    if best_match_detail is not None:
        confidence = _calculate_consensus_confidence(
            best_match_detail.detector_scores,
            aggregation.overall_score
        )
    else:
        confidence = aggregation.overall_score

    report: dict[str, Any] = {
        "reportVersion": "3.0.0",
        "generatedAt": now_iso,
        "assignmentId": assignment_id,
        "submissionId": aggregation.submission_id,
        "submissionType": "archive",
        "category": category,
        "isCheated": aggregation.is_cheated,
        "riskScore": round(float(aggregation.overall_score), 6),
        "overallRiskLevel": _classify_risk(aggregation.overall_score),
        "confidence": round(float(confidence), 6),
        "summary": {
            "totalFilesAnalyzed": aggregation.total_files_analyzed,
            "codeFilesAnalyzed": code_count,
            "textFilesAnalyzed": text_count,
            "totalFilesFlagged": aggregation.total_files_flagged,
            "flaggedFileNames": aggregation.flagged_file_names,
        },
        "fileResults": all_file_results,
        "configuration": config_snapshot,
    }

    if metadata:
        report["metadata"] = metadata

    return report