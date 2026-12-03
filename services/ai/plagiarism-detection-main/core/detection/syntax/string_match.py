"""
Generic syntax matching — works on any object with a `.shingles` attribute
(NgramResult for text, TokenNgramResult for code — they are the same type).
"""
from .._types import StringMatchResult
from ...features.text_features._types import NgramResult
from .ngram_overlap import compute_ngram_overlap
from .lcs import compute_lcs


def _tokens_from_shingles(shingles: set[tuple[str, ...]]) -> list[str]:
    """
    Fallback: reconstruct a flat, deduplicated token list from shingles.
    NOTE: this loses positional ordering — use only when the original
    ordered token list is unavailable. Prefer passing `token_lists` to
    `all_pairs_syntax` so that `compute_lcs` operates on the real sequence.
    """
    seen: set[str] = set()
    tokens: list[str] = []
    for shingle in sorted(shingles):
        for token in shingle:
            if token not in seen:
                seen.add(token)
                tokens.append(token)
    return tokens


def compare_syntax_pair(
    ngram_a: NgramResult,
    ngram_b: NgramResult,
    id_a: str,
    id_b: str,
    tokens_a: list[str] | None = None,
    tokens_b: list[str] | None = None,
) -> StringMatchResult:
    """Compare any two ngram objects (text or code) for syntax overlap and LCS.

    When `tokens_a` / `tokens_b` are supplied (the original ordered token
    lists from preprocessing), LCS is computed on the real document sequence.
    When they are omitted, the function falls back to shingle reconstruction,
    which is less accurate.
    """
    ngram_result = compute_ngram_overlap(ngram_a, ngram_b, id_a, id_b)

    lcs_a = tokens_a if tokens_a is not None else _tokens_from_shingles(ngram_a.shingles)
    lcs_b = tokens_b if tokens_b is not None else _tokens_from_shingles(ngram_b.shingles)

    lcs_result = compute_lcs(lcs_a, lcs_b, id_a, id_b)

    return StringMatchResult(
        query_id=id_a,
        candidate_id=id_b,
        ngram_overlap=ngram_result,
        lcs=lcs_result,
    )


def all_pairs_syntax(
    ngrams: list[NgramResult],
    doc_ids: list[str],
    token_lists: list[list[str]] | None = None,
) -> list[StringMatchResult]:
    """Compute syntax matching (ngram overlap and LCS) for all unique pairs.

    Args:
        ngrams:      Per-document NgramResult objects.
        doc_ids:     Identifiers (file paths) aligned with `ngrams`.
        token_lists: Optional list of original ordered token sequences aligned
                     with `ngrams`. When provided, LCS uses the real document
                     order instead of a shingle reconstruction.
    """
    matches: list[StringMatchResult] = []
    n = len(doc_ids)
    for i in range(n):
        for j in range(i + 1, n):
            matches.append(compare_syntax_pair(
                ngrams[i], ngrams[j],
                doc_ids[i], doc_ids[j],
                tokens_a=token_lists[i] if token_lists is not None else None,
                tokens_b=token_lists[j] if token_lists is not None else None,
            ))
    return matches
