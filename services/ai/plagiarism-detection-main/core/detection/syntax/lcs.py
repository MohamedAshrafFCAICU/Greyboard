from .._types import LCSResult


def _lcs_length(a: list[str], b: list[str]) -> int:
    if not a or not b:
        return 0

    if len(a) < len(b):
        a, b = b, a

    m = len(b)
    prev = [0] * (m + 1)
    curr = [0] * (m + 1)

    for token_a in a:
        for j, token_b in enumerate(b, start=1):
            if token_a == token_b:
                curr[j] = prev[j - 1] + 1
            else:
                curr[j] = max(prev[j], curr[j - 1])
        prev, curr = curr, [0] * (m + 1)

    return prev[m]


def compute_lcs(query_tokens: list[str], candidate_tokens: list[str], query_id: str, candidate_id: str)->LCSResult:
    length = _lcs_length(query_tokens, candidate_tokens)
    min_len = min(len(query_tokens), len(candidate_tokens))
    coverage = length / min_len if min_len else 0.0

    return LCSResult(
        query_id=query_id,
        candidate_id=candidate_id,
        length=length,
        coverage=coverage,
    )
