from typing import NamedTuple
import numpy as np
from scipy.sparse import spmatrix

class TfidfResult(NamedTuple):
    vector: spmatrix
    feature_names: list[str]
    
class NgramResult(NamedTuple):
    shingles: set[tuple[str, ...]]
    n: int

class EmbeddingResult(NamedTuple):
    model_name: str
    vector: np.ndarray
    chunk_vectors: np.ndarray | None = None

class TextFeatures(NamedTuple):
    tfidf: TfidfResult
    ngrams: NgramResult
    embedding: EmbeddingResult
    file_path: str
    lang_code: str
