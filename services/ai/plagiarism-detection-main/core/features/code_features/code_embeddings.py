import numpy as np

from ._types import CodeEmbeddingResult
from ..embedding_backend import encode_texts
from ...preprocessing.code_preprocessor._models import PreprocessedCode
from config import DEFAULT_CODE_MODEL


def embed_code(doc: PreprocessedCode, model_name: str = DEFAULT_CODE_MODEL) -> CodeEmbeddingResult:
    text = " ".join(doc.tokens) if doc.tokens else doc.source

    max_tokens = 400
    overlap_tokens = 50

    words = text.split()
    chunk_vectors = None

    if len(words) <= max_tokens:
        vector = encode_texts([text], model_name=model_name)[0]
    else:
        chunks = []
        start = 0
        while start < len(words):
            chunk = " ".join(words[start : start + max_tokens])
            chunks.append(chunk)
            start += max_tokens - overlap_tokens

        all_chunk_vectors = encode_texts(chunks, model_name=model_name)
        vector = all_chunk_vectors.mean(axis=0)
        norm = np.linalg.norm(vector)
        if norm > 0:
            vector = vector / norm
        chunk_vectors = all_chunk_vectors.astype(np.float32)

    return CodeEmbeddingResult(
        vector=vector.astype(np.float32),
        model_name=model_name,
        chunk_vectors=chunk_vectors,
    )
