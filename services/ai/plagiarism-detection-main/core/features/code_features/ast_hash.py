import hashlib
import re

from ._types import ASTHashResult
from ...preprocessing.code_preprocessor._models import PreprocessedCode
from config import DEFAULT_AST_MIN_DEPTH

_VAR_RE = re.compile(r"^VAR_\d+$")
_LIT_RE = re.compile(r"^LIT_\d+$")

_IDENTIFIER_NODE_TYPES = {
    "identifier", "type_identifier", "field_identifier", "attribute",
    "dotted_name", "aliased_import", "scoped_identifier", "generic_type",
    "namespace_identifier", "destructor_name", "operator_name",
    "shorthand_property_identifier", "statement_identifier",
    "private_property_identifier", "property_identifier",
}

_LITERAL_NODE_TYPES = {
    "integer", "float", "true", "false", "none",
}

_STRING_CONTENT_TYPES = {
    "string_content", "string_start", "string_end",
}


def _hash_subtree(serialized: str) -> str:
    return hashlib.sha256(serialized.encode("utf-8")).hexdigest()[:16]


def _normalize_leaf_text(node_type: str, text: str) -> str:
    """Return a canonical placeholder for leaf text so that renamed
    identifiers, changed literal values, and differing string content
    all map to the same hash when the *structure* is identical."""

    if node_type in _IDENTIFIER_NODE_TYPES or _VAR_RE.match(text):
        return "ID"

    if node_type in _LITERAL_NODE_TYPES or _LIT_RE.match(text):
        return "LIT"

    if node_type in _STRING_CONTENT_TYPES:
        return "STR"
    return text


def _walk(node: dict, hashes: set[str], min_depth: int) -> tuple[str, int]:
    children = node.get("children", [])

    if not children:
        raw_text = node.get("text", node["type"])
        leaf_text = _normalize_leaf_text(node["type"], raw_text)
        canonical = f"{node['type']}({leaf_text})"
        h = _hash_subtree(canonical)
        if min_depth <= 1:
            hashes.add(h)
        return h, 1

    child_results = [_walk(child, hashes, min_depth) for child in children]
    child_hashes = [cr[0] for cr in child_results]
    depth = max(cr[1] for cr in child_results) + 1

    canonical = f"{node['type']}({','.join(child_hashes)})"
    h = _hash_subtree(canonical)

    if depth >= min_depth:
        hashes.add(h)

    return h, depth


def hash_ast(doc: PreprocessedCode, min_depth: int = DEFAULT_AST_MIN_DEPTH) -> ASTHashResult:
    subtree_hashes: set[str] = set()
    _, tree_depth = _walk(doc.ast_tree, subtree_hashes, min_depth)
    return ASTHashResult(subtree_hashes=subtree_hashes, tree_depth=tree_depth)