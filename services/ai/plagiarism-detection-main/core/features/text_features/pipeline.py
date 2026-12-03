from typing import NamedTuple

from ._types import TextFeatures, NgramResult, EmbeddingResult, TfidfResult
from .tfidf import build_vectorizer, fit_vectorizer, vectorize_document
from .ngrams import extract_word_ngrams
from .embeddings import embed_document
from ...preprocessing.text_preprocessor.pipeline import PreprocessedDocument
from config import DEFAULT_NGRAM, DEFAULT_MODEL, DEFAULT_TFIDF_MIN_DF, DEFAULT_TFIDF_MAX_DF, DEFAULT_TFIDF_MAX_FEATURES, DEFAULT_TFIDF_SUBLINEAR_TF
from sklearn.feature_extraction.text import TfidfVectorizer

class FeatureExtractionConfig(NamedTuple):
    tfidf_min_df: int = DEFAULT_TFIDF_MIN_DF
    tfidf_max_df: float = DEFAULT_TFIDF_MAX_DF
    tfidf_max_features: int = DEFAULT_TFIDF_MAX_FEATURES
    tfidf_sublinear_tf: bool = DEFAULT_TFIDF_SUBLINEAR_TF
    ngram_n: int = DEFAULT_NGRAM
    embedding_model: str = DEFAULT_MODEL
    
class FittedPipeline(NamedTuple):
    vectorizer: TfidfVectorizer
    config: FeatureExtractionConfig
    
def fit_pipeline(docs: list[PreprocessedDocument],config: FeatureExtractionConfig = FeatureExtractionConfig())->FittedPipeline:
    """
        Phase 1: corpus-level fitting.
        Only TF-IDF needs this step; it must see all documents to build
        the vocabulary and compute IDF weights.
        N-gram and embedding extraction are stateless so they don't participate here.
        This should be called once on the full document corpus before calling extract_features on any individual document.
    """
    vectorizer = build_vectorizer(  
        min_df=config.tfidf_min_df,
        max_df=config.tfidf_max_df,
        max_features=config.tfidf_max_features,
        sublinear_tf=config.tfidf_sublinear_tf
    )
    
    fit_vectorizer(docs, vectorizer)
    return FittedPipeline(vectorizer, config)

def extract_features(doc: PreprocessedDocument, pipeline: FittedPipeline,)->TextFeatures:
    """
        Phase 2: per-document feature extraction.
        Runs all three extractors against a single document using the already-fitted pipeline.
        The three extractors are independent so the order doesn't matter, but TF-IDF is cheapest so it goes first — if it raises (e.g. empty vocab after filtering) we fail fast before the more expensive SBERT call.
    """
    tfidf: TfidfResult = vectorize_document(doc, pipeline.vectorizer)
    ngrams: NgramResult = extract_word_ngrams(doc, n=pipeline.config.ngram_n)
    embedding: EmbeddingResult = embed_document(doc, model_name=pipeline.config.embedding_model)

    return TextFeatures(
        tfidf=tfidf,
        ngrams=ngrams,
        embedding=embedding,
        file_path=doc.file_path,
        lang_code=doc.lang_code,
    )

def extract_features_bulk(docs: list[PreprocessedDocument], pipeline: FittedPipeline)->list[TextFeatures]:
    """
    Wrapper to extract features from all documents at once.
    Kept separate from fit_pipeline intentionally — fit
    on a reference corpus and then extract features from a different set
    of documents (e.g. new submissions checked against existing ones).
    """
    return [extract_features(doc, pipeline) for doc in docs]
