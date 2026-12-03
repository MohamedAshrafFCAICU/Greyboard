from .._types import StructuralMatch
from ...features.code_features._types import CodeFeatures


def compare_structural_pair(query: CodeFeatures, candidate: CodeFeatures) -> StructuralMatch:
    q_hashes = query.ast_hash.subtree_hashes
    c_hashes = candidate.ast_hash.subtree_hashes

    if not q_hashes and not c_hashes:
        jaccard = 1.0
    else:
        intersection = len(q_hashes & c_hashes)
        union = len(q_hashes | c_hashes)
        jaccard = intersection / union if union else 0.0

    return StructuralMatch(
        query_id=query.file_path,
        candidate_id=candidate.file_path,
        jaccard_similarity=jaccard,
    )


def all_pairs_structural(docs: list[CodeFeatures]) -> list[StructuralMatch]:
    results = []
    n = len(docs)
    for i in range(n):
        for j in range(i + 1, n):
            result = compare_structural_pair(docs[i], docs[j])
            results.append(result)
    return results
