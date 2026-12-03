from datasketch import MinHash
from typing import NamedTuple

class MinHashSignature(NamedTuple):
    minhash: MinHash          # datasketch object (serializable)
    doc_id: str               # mirrors file_path from TextFeatures

class FingerprintMatch(NamedTuple):
    query_id: str
    candidate_id: str
    estimated_jaccard: float  # from MinHash signatures
    exact_jaccard: float      # computed on actual shingle sets

class SemanticMatch(NamedTuple):
    query_id: str
    candidate_id: str
    cosine_similarity: float

class NGramOverlapResult(NamedTuple):
    query_id: str
    candidate_id: str
    precision: float    # matched shingles / query shingles  — how much of query is in candidate
    recall: float       # matched shingles / candidate shingles — how much of candidate is in query
    f1: float           # harmonic mean of precision + recall

class LCSResult(NamedTuple):
    query_id: str
    candidate_id: str
    length: int         # raw LCS length in tokens
    coverage: float     # LCS length / min(len(query), len(candidate)) ∈ [0, 1]

class StringMatchResult(NamedTuple):
    query_id: str
    candidate_id: str
    ngram_overlap: NGramOverlapResult
    lcs: LCSResult


class StructuralMatch(NamedTuple):
    query_id: str
    candidate_id: str
    jaccard_similarity: float