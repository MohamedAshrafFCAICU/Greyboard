from .._types import NGramOverlapResult
from ...features.text_features._types import NgramResult  # also covers TokenNgramResult (alias)


def compute_ngram_overlap(query: NgramResult, candidate: NgramResult, query_id: str, candidate_id: str)->NGramOverlapResult:
    q_set = query.shingles
    c_set = candidate.shingles

    if not q_set and not c_set:
        return NGramOverlapResult(
            query_id=query_id,
            candidate_id=candidate_id,
            precision=1.0,
            recall=1.0,
            f1=1.0,
        )

    matched = len(q_set & c_set)
    precision = matched / len(q_set) if q_set else 0.0
    recall = matched / len(c_set) if c_set else 0.0
    f1 = (2 * precision * recall / (precision + recall)) if (precision + recall) else 0.0

    return NGramOverlapResult(
        query_id=query_id,
        candidate_id=candidate_id,
        precision=precision,
        recall=recall,
        f1=f1,
    )
