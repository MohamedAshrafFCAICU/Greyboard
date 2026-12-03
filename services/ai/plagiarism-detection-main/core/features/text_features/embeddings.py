from sentence_transformers import SentenceTransformer
import numpy as np

from ._types import EmbeddingResult
from ...preprocessing.text_preprocessor.pipeline import PreprocessedDocument
from config import DEFAULT_MODEL

_model_cache: dict[str, SentenceTransformer]={}

def _get_model(model_name: str)->SentenceTransformer:
    if model_name not in _model_cache:
        _model_cache[model_name]=SentenceTransformer(model_name)
    return _model_cache[model_name]

def embed_document(doc: PreprocessedDocument, model_name: str = DEFAULT_MODEL) -> EmbeddingResult:
    model = _get_model(model_name)

    text = doc.clean_text
    max_tokens = 400
    overlap_tokens = 50

    words = text.split()
    chunk_vectors = None

    if len(words) <= max_tokens:
        vector = model.encode(
            text,
            normalize_embeddings=True,
            show_progress_bar=False,
        )
    else:
        chunks = []
        start = 0
        while start < len(words):
            chunk = " ".join(words[start:start + max_tokens])
            chunks.append(chunk)
            start += max_tokens - overlap_tokens

        all_chunk_vectors = model.encode(
            chunks,
            normalize_embeddings=True,
            show_progress_bar=False,
            batch_size=32,
        )
        vector = all_chunk_vectors.mean(axis=0)
        norm = np.linalg.norm(vector)
        if norm > 0:
            vector = vector / norm
        chunk_vectors = all_chunk_vectors.astype(np.float32)

    return EmbeddingResult(
        vector=vector.astype(np.float32),
        model_name=model_name,
        chunk_vectors=chunk_vectors,
    )