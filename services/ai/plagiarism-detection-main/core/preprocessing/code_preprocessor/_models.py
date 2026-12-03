from typing import NamedTuple

class PreprocessedCode(NamedTuple):
    tokens: list[str]
    token_count: int
    source: str
    ast_tree: dict
    language: str
    file_path: str