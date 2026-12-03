from typing import NamedTuple

from ._types import CodeFeatures, TokenNgramResult, ASTHashResult, CodeEmbeddingResult
from .token_ngrams import extract_token_ngrams
from .ast_hash import hash_ast
from .code_embeddings import embed_code
from ...preprocessing.code_preprocessor._models import PreprocessedCode
from config import DEFAULT_CODE_NGRAM, DEFAULT_CODE_MODEL, DEFAULT_AST_MIN_DEPTH


class CodeFeatureConfig(NamedTuple):

    ngram_n: int = DEFAULT_CODE_NGRAM
    ast_min_depth: int = DEFAULT_AST_MIN_DEPTH
    embedding_model: str = DEFAULT_CODE_MODEL


class FittedCodePipeline(NamedTuple):
    config: CodeFeatureConfig


def fit_code_pipeline(config: CodeFeatureConfig = CodeFeatureConfig()) -> FittedCodePipeline:
    """Return a configured code pipeline.

    Unlike the text pipeline, code feature extraction is stateless
    (no corpus-level fitting like TF-IDF), so this simply wraps the config.
    """
    return FittedCodePipeline(config=config)


def extract_code_features(doc: PreprocessedCode, pipeline: FittedCodePipeline) -> CodeFeatures:
    token_ngrams: TokenNgramResult = extract_token_ngrams(
        doc, n=pipeline.config.ngram_n
    )
    ast_result: ASTHashResult = hash_ast(
        doc, min_depth=pipeline.config.ast_min_depth
    )
    code_embedding: CodeEmbeddingResult = embed_code(
        doc, model_name=pipeline.config.embedding_model
    )

    return CodeFeatures(
        token_ngrams=token_ngrams,
        ast_hash=ast_result,
        code_embedding=code_embedding,
        file_path=doc.file_path,
        language=doc.language,
    )


def extract_code_features_bulk(docs: list[PreprocessedCode], pipeline: FittedCodePipeline) -> list[CodeFeatures]:
    return [extract_code_features(doc, pipeline) for doc in docs]