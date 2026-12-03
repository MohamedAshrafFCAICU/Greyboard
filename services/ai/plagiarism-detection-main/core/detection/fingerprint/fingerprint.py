from .._types import FingerprintMatch
from ...features.text_features._types import NgramResult  # canonical; TokenNgramResult is an alias
from .minhash import compute_minhash_signature, estimate_jaccard
from config import MIN_HASH_NUM_PERM

def _jaccard(a: NgramResult, b:NgramResult)->float:
    if not a.shingles and not b.shingles:
        return 1.0
    intersection = len(a.shingles & b.shingles)
    union = len(a.shingles | b.shingles)
    return intersection / union if union else 0.0


def all_pairs_fingerprint(
    ngrams: list[NgramResult],
    doc_ids: list[str],
    num_perm: int = MIN_HASH_NUM_PERM,
) -> list[FingerprintMatch]:
    """Compute MinHash-estimated and exact Jaccard for every unique pair."""
    # Build per-document MinHash signatures once.
    signatures = {
        doc_id: compute_minhash_signature(ngram, doc_id, num_perm)
        for ngram, doc_id in zip(ngrams, doc_ids)
    }

    matches: list[FingerprintMatch] = []
    n = len(doc_ids)
    for i in range(n):
        for j in range(i + 1, n):
            id_a, id_b = doc_ids[i], doc_ids[j]
            estimated = estimate_jaccard(signatures[id_a], signatures[id_b])
            exact = _jaccard(ngrams[i], ngrams[j])
            matches.append(FingerprintMatch(
                query_id=id_a,
                candidate_id=id_b,
                estimated_jaccard=estimated,
                exact_jaccard=exact,
            ))
    return matches