"""
Generic semantic detection — works with any feature object that has an
embedding (.vector attribute) and a .file_path identifier.
"""
from __future__ import annotations

from typing import Union

from .semantic_index import SemanticIndex
from .._types import SemanticMatch
from ...features.text_features._types import TextFeatures, EmbeddingResult
from ...features.code_features._types import CodeFeatures

# Union of both feature types the detectors support.
Features = Union[TextFeatures, CodeFeatures]


def _get_embedding(feat: Features) -> EmbeddingResult:
    """Extract the embedding regardless of feature type."""
    if isinstance(feat, TextFeatures):
        return feat.embedding
    return feat.code_embedding  # CodeFeatures


def build_semantic_index(docs: list[Features]) -> SemanticIndex:
    index = SemanticIndex()
    index.build(
        embeddings=[_get_embedding(d) for d in docs],
        doc_ids=[d.file_path for d in docs],
    )
    return index


def query_semantic(query: Features, index: SemanticIndex) -> list[SemanticMatch]:
    emb = _get_embedding(query)
    results = index.query(emb.vector)
    return [
        SemanticMatch(
            query_id=query.file_path,
            candidate_id=doc_id,
            cosine_similarity=score,
        )
        for doc_id, score in results
        if doc_id != query.file_path
    ]


def all_pairs_semantic(docs: list[Features]) -> list[SemanticMatch]:
    index = build_semantic_index(docs)
    sim_matrix = index.all_pairs()

    matches = []
    n = len(docs)
    for i in range(n):
        for j in range(i + 1, n):
            score = float(sim_matrix[i, j])
            matches.append(SemanticMatch(
                query_id=docs[i].file_path,
                candidate_id=docs[j].file_path,
                cosine_similarity=score,
            ))
    return matches