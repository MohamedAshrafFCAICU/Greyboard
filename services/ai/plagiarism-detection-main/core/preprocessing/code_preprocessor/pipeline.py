from ._models import PreprocessedCode
from .ast_parser import parse_code_to_ast
from .normalizer import normalize_ast
from ...ingestion.code_parser import parse as parse_code

def preprocess_code(file_path: str) -> PreprocessedCode:
    parsed = parse_code(file_path)
    ast_tree = parse_code_to_ast(parsed["source"], parsed["language"])
    tokens, normalized_tree = normalize_ast(ast_tree)


    return PreprocessedCode(
        tokens=tokens,
        source=parsed["source"],
        ast_tree=normalized_tree,
        file_path=file_path,
        language=parsed["language"],
        token_count=len(tokens),
    )