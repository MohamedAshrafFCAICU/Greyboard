import config
from ._types import DetectorScore, PairVerdict, Verdict
from .normalizers import normalize_syntax, normalize_fingerprint, normalize_semantic, normalize_structural
from ..detection._types import StringMatchResult, FingerprintMatch, SemanticMatch, StructuralMatch



def _classify(score: float)->Verdict:
    if score >= config.SUSPICIOUS_THRESHOLD:
        return Verdict.SUSPICIOUS
    return Verdict.CLEAR

def _weighted_fusion(detector_scores: list[DetectorScore], weights: dict[str, float]) -> float:
    if not detector_scores:
        return 0.0

    present = {ds.detector: ds.score for ds in detector_scores}
    present_weight = sum(weights.get(det, 0) for det in present)

    if present_weight == 0:
        return 0.0

    return sum(weights.get(det, 0) * score for det, score in present.items()) / present_weight


def fuse_pair(
    syntax: StringMatchResult | None = None,
    fingerprint: FingerprintMatch | None = None,
    semantic: SemanticMatch | None = None,
    structural: StructuralMatch | None = None,
    weights: dict[str, float] = None,
) -> PairVerdict:
    """Fuse detection results for a single document pair (text or code)."""
    if weights is None:
        weights = config.TEXT_WEIGHTS

    scores: list[DetectorScore] = []
    query_id = candidate_id = ""

    if syntax is not None:
        scores.append(normalize_syntax(syntax))
        query_id, candidate_id = syntax.query_id, syntax.candidate_id
    if fingerprint is not None:
        scores.append(normalize_fingerprint(fingerprint))
        query_id = query_id or fingerprint.query_id
        candidate_id = candidate_id or fingerprint.candidate_id
    if semantic is not None:
        scores.append(normalize_semantic(semantic))
        query_id = query_id or semantic.query_id
        candidate_id = candidate_id or semantic.candidate_id
    if structural is not None:
        scores.append(normalize_structural(structural))
        query_id = query_id or structural.query_id
        candidate_id = candidate_id or structural.candidate_id

    final_score = _weighted_fusion(scores, weights)
    return PairVerdict(
        query_id=query_id,
        candidate_id=candidate_id,
        composite_score=round(final_score, 6),
        verdict=_classify(final_score),
        detector_scores=scores,
    )


PairKey = tuple[str, str]
def _canonical_key(a: str, b: str)->PairKey:
    """Ensure consistent ordering so (A,B) and (B,A) map to the same pair."""
    return (min(a, b), max(a, b))


def fuse_all_pairs(
    syntax_results: list[StringMatchResult],
    fingerprint_results: list[FingerprintMatch],
    semantic_results: list[SemanticMatch],
    structural_results: list[StructuralMatch] | None = None,
    weights: dict[str, float] = None,
    min_verdict: Verdict = Verdict.CLEAR,
) -> list[PairVerdict]:
    """Fuse detection results across all document pairs (text or code).

    For text pipelines, omit ``structural_results`` (or pass ``None``).
    For code pipelines, pass the structural results and the code weight dict.
    """
    if weights is None:
        weights = config.TEXT_WEIGHTS

    syntax_map: dict[PairKey, StringMatchResult] = {}
    fingerprint_map: dict[PairKey, FingerprintMatch] = {}
    semantic_map: dict[PairKey, SemanticMatch] = {}
    structural_map: dict[PairKey, StructuralMatch] = {}
    all_keys: set[PairKey] = set()

    if syntax_results:
        for r in syntax_results:
            key = _canonical_key(r.query_id, r.candidate_id)
            syntax_map[key] = r
            all_keys.add(key)

    if fingerprint_results:
        for r in fingerprint_results:
            key = _canonical_key(r.query_id, r.candidate_id)
            fingerprint_map[key] = r
            all_keys.add(key)

    if semantic_results:
        for r in semantic_results:
            key = _canonical_key(r.query_id, r.candidate_id)
            semantic_map[key] = r
            all_keys.add(key)

    if structural_results:
        for r in structural_results:
            key = _canonical_key(r.query_id, r.candidate_id)
            structural_map[key] = r
            all_keys.add(key)

    verdicts: list[PairVerdict] = []
    verdict_order = [Verdict.CLEAR, Verdict.SUSPICIOUS]
    min_idx = verdict_order.index(min_verdict)

    for key in all_keys:
        pv = fuse_pair(
            syntax=syntax_map.get(key),
            fingerprint=fingerprint_map.get(key),
            semantic=semantic_map.get(key),
            structural=structural_map.get(key),
            weights=weights,
        )

        if verdict_order.index(pv.verdict) >= min_idx:
            verdicts.append(pv)

    verdicts.sort(key=lambda v: v.composite_score, reverse=True)
    return verdicts