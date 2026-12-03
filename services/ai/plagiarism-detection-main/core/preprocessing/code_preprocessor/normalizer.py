_IDENTIFIER_TYPES = {
    # Universal
    "identifier",
    "type_identifier",
    "field_identifier",
    "attribute",
    # Python
    "dotted_name",
    "aliased_import",
    # Java / C# / TypeScript
    "scoped_identifier",
    "generic_type",
    "void_type",
    # C / C++
    "namespace_identifier",
    "destructor_name",
    "operator_name",
    # JavaScript / TypeScript
    "shorthand_property_identifier",
    "statement_identifier",
    "private_property_identifier",
    "property_identifier",
}

_COMMENT_TYPES = {
    "comment", "line_comment", 
    "block_comment", "doc_comment"
}

_LITERAL_TYPES = {
    "string", "concatenated_string", "f_string",
    "string_literal", "character_literal",
    "char_literal", "number_literal",
    "template_string",
    "integer", "float",
}

def normalize_ast(ast_tree: dict) -> tuple[list[str], dict]:
    id_map:  dict[str, str] = {}
    lit_map: dict[str, str] = {}
    id_counter  = [0]
    lit_counter = [0]
    tokens: list[str] = []

    def _walk(node: dict) -> dict | None:
        if node["type"] in _COMMENT_TYPES:
            return None

        new_node = {"type": node["type"], "children": []}

        if "text" in node and not node.get("children"):
            text = node["text"]

            if node["type"] in _IDENTIFIER_TYPES:
                if text not in id_map:
                    id_map[text] = f"VAR_{id_counter[0]}"
                    id_counter[0] += 1
                normalized = id_map[text]

            elif node["type"] in _LITERAL_TYPES:
                if text not in lit_map:
                    lit_map[text] = f"LIT_{lit_counter[0]}"
                    lit_counter[0] += 1
                normalized = lit_map[text]

            else:
                normalized = text

            tokens.append(normalized)
            new_node["text"] = normalized

        else:
            tokens.append(node["type"])
            for child in node.get("children", []):
                result = _walk(child)
                if result is not None:
                    new_node["children"].append(result)

        return new_node

    normalized_tree = _walk(ast_tree) or ast_tree
    return tokens, normalized_tree