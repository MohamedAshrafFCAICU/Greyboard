import numpy as np
from ...features.text_features._types import EmbeddingResult  # canonical; CodeEmbeddingResult is an alias

class SemanticIndex:
    def __init__(self):
        self._ids: list[str] = []
        self._matrix: np.ndarray | None = None
        self._embeddings: list[EmbeddingResult] = [] 
    
    def build(self, embeddings: list[EmbeddingResult], doc_ids: list[str]):
        self._ids = list(doc_ids)
        self._embeddings = embeddings  # store full EmbeddingResults
        # Still build mean-vector matrix for fast all_pairs fallback
        matrix = np.vstack([e.vector for e in embeddings])
        norms = np.linalg.norm(matrix, axis=1, keepdims=True)
        norms = np.where(norms == 0, 1.0, norms)
        self._matrix = matrix / norms


    def query(self, query_vector:np.ndarray, top_k:int|None=None)->list[tuple[str, float]]:
        """
            Return (doc_id, cosine_similarity) pairs, sorted descending.
            Since vectors are unit-normalized, cosine = dot product.
        """
        scores=self._matrix @ query_vector
        ranked=np.argsort(scores)[::-1]
        
        if top_k:
            ranked=ranked[:top_k]
        return [(self._ids[i], float(scores[i])) for i in ranked]
    
    def all_pairs(self) -> np.ndarray:
        n = len(self._embeddings)
        sim_matrix = np.zeros((n, n), dtype=np.float32)
        for i in range(n):
            for j in range(i + 1, n):
                score = self._max_chunk_similarity(
                    self._embeddings[i],
                    self._embeddings[j],
                )
                sim_matrix[i, j] = score
                sim_matrix[j, i] = score
            sim_matrix[i, i] = 1.0
        return sim_matrix
    
    def _max_chunk_similarity(self, a: EmbeddingResult, b: EmbeddingResult) -> float:
        """Max cosine similarity over all chunk pairs between two documents."""
        vecs_a = a.chunk_vectors if a.chunk_vectors is not None else a.vector[np.newaxis, :]
        vecs_b = b.chunk_vectors if b.chunk_vectors is not None else b.vector[np.newaxis, :]
        # sim_matrix[i,j] = cosine(chunk_i_of_a, chunk_j_of_b)
        # vectors are already unit-normalized so dot = cosine
        cross = vecs_a @ vecs_b.T  # shape (n_chunks_a, n_chunks_b)
        return float(cross.max())