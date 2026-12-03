from sklearn.feature_extraction.text import TfidfVectorizer
from scipy.sparse import spmatrix
import numpy as np

from ._types import TfidfResult
from ...preprocessing.text_preprocessor.pipeline import PreprocessedDocument
from config import DEFAULT_TFIDF_MIN_DF, DEFAULT_TFIDF_MAX_DF, DEFAULT_TFIDF_MAX_FEATURES, DEFAULT_TFIDF_SUBLINEAR_TF

def _identity(tokens: list[str]) -> list[str]:
    """
    sklearn's TfidfVectorizer normally runs its own tokenization and
    lowercasing pipeline.  Our tokens are already cleaned, lowercased,
    stopword-filtered, and lemmatized by the preprocessing layer — we
    don't want sklearn to touch them again.
    """
    return tokens

def build_vectorizer(min_df:int = DEFAULT_TFIDF_MIN_DF, max_df:float = DEFAULT_TFIDF_MAX_DF, max_features:int = DEFAULT_TFIDF_MAX_FEATURES, sublinear_tf:bool = DEFAULT_TFIDF_SUBLINEAR_TF)->TfidfVectorizer:
    """
        min_df : int
            Ignore terms that appear in fewer than `min_df` documents.
            Eliminates rare typos and hapax legomena that carry no
            discriminative power and inflate the vocabulary needlessly.

        max_df : float
            Ignore terms that appear in more than `max_df * n_docs` documents.
            Strips near-universal words that survived stopword filtering
            (e.g. domain-specific boilerplate that appears everywhere).

        max_features : int | None
            Hard cap on vocabulary size.  Keeps memory and compute bounded
            when the corpus is large.  None = unlimited.

        sublinear_tf : bool
            Replace raw term frequency  tf  with  1 + log(tf).
            Prevents a word that appears 100× from outweighing one that
            appears 10× by a factor of 10 — logarithmic scaling gives
            diminishing returns to repetition, which is almost always
            the right behavior for prose documents.

        Returns:
        TfidfVectorizer
            Un-fitted instance, ready to be passed to `fit_vectorizer`.
    """
    return TfidfVectorizer(
        analyzer=_identity,
        min_df=min_df,
        max_df=max_df,
        max_features=max_features,
        sublinear_tf=sublinear_tf,
        norm="l2",
        dtype=np.float32
    )

def fit_vectorizer(docs:list[PreprocessedDocument], vectorizer: TfidfVectorizer)->TfidfVectorizer:
    """
        docs : the full list of preprocessed documents (training corpus)
        vectorizer : an un-fitted instance from `build_vectorizer`

        Returns:
        The same vectorizer instance, now fitted (mutated in-place and
        returned for convenience so callers can chain or store it).
    """
    token_lists: list[list[str]] = [doc.tokens for doc in docs]
    n_docs = len(token_lists)
    
    if isinstance(vectorizer.min_df, int) and vectorizer.min_df > n_docs:
        vectorizer.min_df = 1
        
    if isinstance(vectorizer.max_df, float):
        effective_max = int(vectorizer.max_df * n_docs)
        if effective_max < vectorizer.min_df:
            vectorizer.min_df = 1
            vectorizer.max_df = 1.0
            
    vectorizer.fit(token_lists)
    return vectorizer

def vectorize_document(doc: PreprocessedDocument, vectorizer: TfidfVectorizer)->TfidfResult:
    vector: spmatrix = vectorizer.transform([doc.tokens])
    feature_names: list[str] = vectorizer.get_feature_names_out().tolist()
    return TfidfResult(vector=vector, feature_names=feature_names)