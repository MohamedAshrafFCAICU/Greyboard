from ..detection._types import StringMatchResult, FingerprintMatch, SemanticMatch, StructuralMatch
from ._types import DetectorScore, PairVerdict
from config import SYNTAX_METRIC_WEIGHTS, FINGERPRINT_METRIC_WEIGHTS

def normalize_syntax(result: StringMatchResult)->DetectorScore:
    f1 = result.ngram_overlap.f1
    coverage = result.lcs.coverage
    
    raw = {'ngram_f1':f1, "lcs_coverage": coverage}
    score = SYNTAX_METRIC_WEIGHTS["ngram_f1"] * f1 + SYNTAX_METRIC_WEIGHTS["lcs_coverage"] * coverage
    
    return DetectorScore(
        detector="syntax",
        raw_metrics=raw,
        score=score
    )

def normalize_fingerprint(result: FingerprintMatch)->DetectorScore:
    est = result.estimated_jaccard
    exact = result.exact_jaccard
    
    raw = {"estimated_jaccard": est, "exact_jaccard": exact}
    score = FINGERPRINT_METRIC_WEIGHTS["estimated_jaccard"] * est + FINGERPRINT_METRIC_WEIGHTS["exact_jaccard"] * exact
    
    return DetectorScore(detector="fingerprint", raw_metrics=raw, score=score)

def normalize_semantic(result: SemanticMatch)->DetectorScore:
    cos = result.cosine_similarity
    raw = {"cosine_similarity": cos}
    return DetectorScore(detector="semantic", raw_metrics=raw, score=cos)


def normalize_structural(result: StructuralMatch) -> DetectorScore:
    jaccard = result.jaccard_similarity
    raw = {"jaccard_similarity": jaccard}
    return DetectorScore(detector="structural", raw_metrics=raw, score=jaccard)

