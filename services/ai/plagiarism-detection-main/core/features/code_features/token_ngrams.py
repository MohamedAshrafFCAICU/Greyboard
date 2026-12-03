from ._types import TokenNgramResult  # alias for NgramResult
from ...preprocessing.code_preprocessor._models import PreprocessedCode
from config import DEFAULT_CODE_NGRAM


def _token_ngrams(tokens: list[str], n: int = DEFAULT_CODE_NGRAM) -> set[tuple[str, ...]]:
    if n < 1:
        raise ValueError(f"n must be >= 1, got {n}")
    if len(tokens) < n:
        return {tuple(tokens)} if tokens else set()
    return {tuple(tokens[i : i + n]) for i in range(len(tokens) - n + 1)}


def extract_token_ngrams(doc: PreprocessedCode, n: int = DEFAULT_CODE_NGRAM) -> TokenNgramResult:
    shingles = _token_ngrams(doc.tokens, n)
    return TokenNgramResult(shingles=shingles, n=n)