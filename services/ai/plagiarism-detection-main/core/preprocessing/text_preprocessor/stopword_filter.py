import nltk
from nltk.corpus import stopwords
from config import NLTK_STOPWORDS, DEFAULT_LANG

try:
    nltk.data.find("corpora/stopwords")
except LookupError:
    nltk.download("stopwords", quiet=True)

def get_stop_words(lang_code: str)->frozenset[str]:
    """
    frozenset is used intentionally:
    - O(1) lookup vs O(n) for a list
    - Immutable — safe to share across threads without copying
    """
    nltk_name = NLTK_STOPWORDS.get(lang_code, NLTK_STOPWORDS[DEFAULT_LANG])
    return frozenset(stopwords.words(nltk_name))




def filter_sentences(sentences: list[list[str]], lang_code: str) -> list[list[str]]:
    """
    Removes stopwords sentence by sentence, preserving sentence boundaries.
    Sentences that become empty after filtering are dropped entirely
    to avoid feeding empty lists to the lemmatizer.

    Preserving boundaries here is critical — the N-gram feature extractor
    later uses sentence structure to avoid ghost bigrams across boundaries.
    """
    stop_words = get_stop_words(lang_code)
    return [filtered for sentence in sentences if (filtered := [t for t in sentence if t not in stop_words])]