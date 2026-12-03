from ._types import NgramResult
from ...preprocessing.text_preprocessor.pipeline import PreprocessedDocument
from config import DEFAULT_NGRAM

def _word_ngrams_from_tokens(tokens: list[str], n: int = DEFAULT_NGRAM)->set[tuple[str, ...]]:
    if n < 1:
        raise ValueError(f"n must be >= 1, got {n}")
    if len(tokens) < n:
        return {tuple(tokens)}
    return {tuple(tokens[i : i + n]) for i in range(len(tokens) - n + 1)}

def _word_ngrams_from_sentences(sentences: list[list[str]], n: int = DEFAULT_NGRAM)->set[tuple[str, ...]]:
    shingles: set[tuple[str, ...]] = set()
    for sent in sentences:
        shingles|=(_word_ngrams_from_tokens(sent, n))
    return shingles

def extract_word_ngrams(doc: PreprocessedDocument, n: int = DEFAULT_NGRAM)->NgramResult:
    shingles = _word_ngrams_from_sentences(doc.sentences, n)
    return NgramResult(shingles=shingles, n=n)