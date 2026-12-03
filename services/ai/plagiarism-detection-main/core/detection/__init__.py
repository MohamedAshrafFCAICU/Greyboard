from ._types import (
    MinHashSignature,
    FingerprintMatch,
    SemanticMatch,
    NGramOverlapResult,
    LCSResult,
    StringMatchResult,
    StructuralMatch,
)
from .structural.ast_match import compare_structural_pair, all_pairs_structural

from .syntax.string_match import all_pairs_syntax
from .fingerprint.fingerprint import all_pairs_fingerprint
from .semantic.semantic import all_pairs_semantic

__all__ = [
    # Types
    "MinHashSignature",
    "FingerprintMatch",
    "SemanticMatch",
    "NGramOverlapResult",
    "LCSResult",
    "StringMatchResult",
    "StructuralMatch",
    # Detection functions
    "all_pairs_syntax",
    "all_pairs_fingerprint",
    "all_pairs_semantic",
    "all_pairs_structural",
]