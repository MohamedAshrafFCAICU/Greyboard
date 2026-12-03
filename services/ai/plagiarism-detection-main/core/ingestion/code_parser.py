from pathlib import Path

from config import SUPPORTED_CODE_EXTENSIONS

def parse(file_path:str) -> dict:
    """
    Returns:
        {
          "source":   raw source code string,
          "language": "python",
          "filename": "solution.py"
        }
    """

    path = Path(file_path)
    suffix = path.suffix.lower()
    
    if suffix not in SUPPORTED_CODE_EXTENSIONS:
        raise ValueError(f"Unsupported code format: {suffix}")
    
    return {
        "source": path.read_text(encoding="utf-8"),
        "language": _detect_language(suffix),
        "filename": path.name
    }

def _detect_language(suffix: str) -> str:
    mapping = {
        ".py": "python",
        ".java": "java",
        ".cpp": "c++",
        ".c": "c",
        ".js": "javascript",
        ".ts": "typescript",
        ".cs": "c#"
    }
    lang = mapping.get(suffix)
    if lang is None:
        raise ValueError(f"No language mapping for extension: {suffix}")
    return lang
    
    