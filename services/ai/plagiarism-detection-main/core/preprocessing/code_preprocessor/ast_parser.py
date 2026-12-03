from tree_sitter import Language, Parser
import tree_sitter_python, tree_sitter_java
import tree_sitter_javascript, tree_sitter_c
import tree_sitter_cpp, tree_sitter_c_sharp, tree_sitter_typescript

_LANGUAGES = {
    "python": tree_sitter_python.language(),
    "java": tree_sitter_java.language(),
    "javascript": tree_sitter_javascript.language(),
    "c": tree_sitter_c.language(),
    "c++": tree_sitter_cpp.language(),
    "c#": tree_sitter_c_sharp.language(),
    "typescript": tree_sitter_typescript.language_typescript(),
}

def get_parser(lang: str) -> Parser:
    language = _LANGUAGES.get(lang.lower())
    if not language:
        raise ValueError(f"Unsupported language: {lang}")
    parser = Parser(Language(language))
    return parser

def parse_code_to_ast(source_code: str, lang: str) -> dict:
    parser = get_parser(lang)
    tree = parser.parse(bytes(source_code, "utf8"))
    return _node_to_dict(tree.root_node)

def _node_to_dict(node) -> dict:
    result = {
        "type": node.type,
        "children": [_node_to_dict(c) for c in node.children],
    }
    if not node.children:
        result["text"] = node.text.decode("utf-8") if node.text else ""
    return result