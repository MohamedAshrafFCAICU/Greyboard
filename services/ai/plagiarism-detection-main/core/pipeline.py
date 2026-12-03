from pathlib import Path
from typing import Union
from dataclasses import dataclass, field
from typing import Literal

import config
from core.preprocessing import preprocess, preprocess_code
from core.features import (
    FeatureExtractionConfig,
    fit_pipeline,
    extract_features_bulk,
    fit_code_pipeline,
    extract_code_features_bulk,
    TextFeatures,
    CodeFeatures,
)
from core.detection import (
    all_pairs_syntax,
    all_pairs_fingerprint,
    all_pairs_semantic,
    all_pairs_structural,
)
from core.score.fusion import fuse_all_pairs, Verdict, PairVerdict
from core.ingestion.zip_extractor import (
    extract_zip,
    cleanup_extractions,
    ZipInventory,
    ZipExtractionError,
)
from core.score.file_aggregator import FileOrigin


def is_code_file(filename: Union[str, Path]) -> bool:
    """Checks if the file should be processed via the code pipeline."""
    ext = Path(filename).suffix.lower()
    return ext in config.SUPPORTED_CODE_EXTENSIONS


def is_zip_file(filename: Union[str, Path]) -> bool:
    """Checks if the file is a ZIP archive."""
    ext = Path(filename).suffix.lower()
    return ext in config.SUPPORTED_ARCHIVE_EXTENSIONS


def run_detection_pipeline(file_paths: list[Path], is_code: bool, lang_code: str = "en", min_verdict: Verdict = Verdict.CLEAR) -> tuple[list[PairVerdict], list[Union[TextFeatures, CodeFeatures]]]:
    """
    Runs the full end-to-end detection pipeline on a list of file paths.
    
    Args:
        file_paths: List of Path objects to process.
        is_code: True if files are code, False if text.
        lang_code: Language code for text preprocessing.
        min_verdict: Threshold filter for returned verdicts.
        
    Returns:
        A tuple of (verdicts, features).
    """
    if len(file_paths) < 2:
        return [], []

    preprocessed_docs = []
    for fp in file_paths:
        if is_code:
            doc = preprocess_code(str(fp))
        else:
            doc = preprocess(str(fp), lang_code=lang_code)
        preprocessed_docs.append(doc)

    if is_code:
        pipeline = fit_code_pipeline()
        features = extract_code_features_bulk(preprocessed_docs, pipeline)

        syntax_results = all_pairs_syntax(
            [f.token_ngrams for f in features],
            [f.file_path for f in features],
            token_lists=[doc.tokens for doc in preprocessed_docs],
        )
        fingerprint_results = all_pairs_fingerprint(
            [f.token_ngrams for f in features],
            [f.file_path for f in features]
        )
        semantic_results = all_pairs_semantic(features)
        structural_results = all_pairs_structural(features)

        verdicts = fuse_all_pairs(
            syntax_results=syntax_results,
            fingerprint_results=fingerprint_results,
            semantic_results=semantic_results,
            structural_results=structural_results,
            weights=config.CODE_WEIGHTS,
            min_verdict=min_verdict,
        )
    else:
        if len(preprocessed_docs) < 3:
            cfg = FeatureExtractionConfig()
            pipeline = fit_pipeline(preprocessed_docs, config=cfg)
        else:
            pipeline = fit_pipeline(preprocessed_docs)
        features = extract_features_bulk(preprocessed_docs, pipeline)

        syntax_results = all_pairs_syntax(
            [f.ngrams for f in features],
            [f.file_path for f in features],
            token_lists=[doc.tokens for doc in preprocessed_docs],
        )
        fingerprint_results = all_pairs_fingerprint(
            [f.ngrams for f in features],
            [f.file_path for f in features]
        )
        semantic_results = all_pairs_semantic(features)

        verdicts = fuse_all_pairs(
            syntax_results=syntax_results,
            fingerprint_results=fingerprint_results,
            semantic_results=semantic_results,
            min_verdict=min_verdict,
        )

    return verdicts, features

@dataclass
class ZipPipelineResult:
    """Results from a ZIP-aware detection run."""
    code_verdicts: list[PairVerdict] = field(default_factory=list)
    text_verdicts: list[PairVerdict] = field(default_factory=list)
    file_origins: dict[str, FileOrigin] = field(default_factory=dict)
    inventories: list[ZipInventory] = field(default_factory=list)


def run_zip_detection_pipeline(zip_paths: dict[str, Path], lang_code: str = "en", min_verdict: Verdict = Verdict.CLEAR, work_dir: Path | None = None) -> ZipPipelineResult:
    """
    Run plagiarism detection on ZIP submissions with per-file granularity.

    Extracts all ZIPs, pools code and text files separately, runs the
    existing detection pipeline on each pool (all-pairs), and returns
    results with file-origin tracking so the aggregator can attribute
    verdicts to specific files within each submission.

    Args:
        zip_paths: Dict of submission_id -> Path to .zip file.
        lang_code: Language code for text preprocessing.
        min_verdict: Threshold filter for returned verdicts.
        work_dir: Directory for temporary extraction. Defaults to a
                  'zip_work' subdirectory next to the first ZIP file.

    Returns:
        ZipPipelineResult with code/text verdicts and origin mapping.
    """
    if not zip_paths:
        return ZipPipelineResult()

    if work_dir is None:
        first_zip = next(iter(zip_paths.values()))
        work_dir = first_zip.parent / "_zip_work"
    work_dir.mkdir(parents=True, exist_ok=True)

    inventories: list[ZipInventory] = []
    file_origins: dict[str, FileOrigin] = {}
    all_code_files: list[Path] = []
    all_text_files: list[Path] = []

    for sub_id, zip_path in zip_paths.items():
        try:
            inventory = extract_zip(zip_path, sub_id, work_dir)
            inventories.append(inventory)

            for cf in inventory.code_files:
                resolved = str(cf.resolve())
                relative = str(cf.relative_to(inventory.extract_dir))
                file_origins[resolved] = FileOrigin(
                    submission_id=sub_id,
                    file_path=cf,
                    relative_path=relative,
                    file_type="code",
                )
                all_code_files.append(cf)

            for tf in inventory.text_files:
                resolved = str(tf.resolve())
                relative = str(tf.relative_to(inventory.extract_dir))
                file_origins[resolved] = FileOrigin(
                    submission_id=sub_id,
                    file_path=tf,
                    relative_path=relative,
                    file_type="text",
                )
                all_text_files.append(tf)

        except ZipExtractionError as e:
            print(f" [!] Failed to extract ZIP for submission {sub_id}: {e}")
            continue

    print(f" [>] ZIP extraction complete. "
          f"Code files: {len(all_code_files)}, Text files: {len(all_text_files)}, "
          f"Inventories: {len(inventories)}")

    code_verdicts: list[PairVerdict] = []
    if len(all_code_files) >= 2:
        print(f" [>] Running code pipeline on {len(all_code_files)} files...")
        code_verdicts, _ = run_detection_pipeline(
            file_paths=all_code_files,
            is_code=True,
            lang_code=lang_code,
            min_verdict=min_verdict,
        )
        print(f" [>] Code pipeline returned {len(code_verdicts)} verdict(s)")
    else:
        print(f" [>] Skipping code pipeline — need >= 2 code files, got {len(all_code_files)}")

    text_verdicts: list[PairVerdict] = []
    if len(all_text_files) >= 2:
        print(f" [>] Running text pipeline on {len(all_text_files)} files...")
        text_verdicts, _ = run_detection_pipeline(
            file_paths=all_text_files,
            is_code=False,
            lang_code=lang_code,
            min_verdict=min_verdict,
        )
        print(f" [>] Text pipeline returned {len(text_verdicts)} verdict(s)")
    else:
        print(f" [>] Skipping text pipeline — need >= 2 text files, got {len(all_text_files)}")

    return ZipPipelineResult(
        code_verdicts=code_verdicts,
        text_verdicts=text_verdicts,
        file_origins=file_origins,
        inventories=inventories,
    )

