from typing import NamedTuple
import numpy as np

# Re-use the canonical ngram / embedding types from text_features so that
# detection modules can operate generically on either feature set.
from ..text_features._types import NgramResult, EmbeddingResult

# Backward-compatible aliases — existing code that references these names
# (e.g. in pipeline.py, __init__.py, or external callers) will keep working.
TokenNgramResult = NgramResult
CodeEmbeddingResult = EmbeddingResult


class ASTHashResult(NamedTuple):
    subtree_hashes: set[str]
    tree_depth: int


class CodeFeatures(NamedTuple):
    token_ngrams: TokenNgramResult
    ast_hash: ASTHashResult
    code_embedding: CodeEmbeddingResult
    file_path: str
    language: str
