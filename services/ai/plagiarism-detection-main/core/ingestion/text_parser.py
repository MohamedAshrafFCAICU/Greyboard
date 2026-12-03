import re
import fitz
import docx
from pathlib import Path

from config import SUPPORTED_DOCUMENT_EXTENSIONS

def parse(file_path:str) -> str:
    path = Path(file_path)
    suffix = path.suffix.lower()
    
    if not suffix:
        try:
            return path.read_text(encoding="utf-8")
        except Exception as e:
            raise RuntimeError(f"Error reading plain text file {file_path}: {e}") from e
    
    if suffix not in SUPPORTED_DOCUMENT_EXTENSIONS:
        raise ValueError(f"Unsupported text format: {suffix}")
    
    try:
        if suffix == ".pdf":
            return _parse_pdf(path)
        
        elif suffix == ".docx":
            return _parse_docx(path)
        
        elif suffix == ".md":
            return _parse_markdown(path)
        
        else:
            return path.read_text(encoding="utf-8")
    except Exception as e:
        raise RuntimeError(f"Error parsing file {file_path}: {e}") from e
    
def _parse_pdf(file_path:Path) -> str:
    doc = None
    try:
        doc = fitz.open(str(file_path))
        return "\n".join(page.get_text() for page in doc)
    finally:
        if doc is not None:
            doc.close()

def _parse_docx(file_path:Path) -> str:
    doc = docx.Document(str(file_path))
    return "\n".join(p.text for p in doc.paragraphs if p.text.strip())

def _parse_markdown(file_path:Path) -> str:
    text = file_path.read_text(encoding="utf-8")
    
    # Remove fenced code blocks (```...```)
    text = re.sub(r"```[\s\S]*?```", "", text)
    
    # Remove inline code (`...`)
    text = re.sub(r"`([^`]+)`", r"\1", text)
    
    # Remove images ![alt](url)
    text = re.sub(r"!\[([^\]]*)\]\([^)]+\)", r"\1", text)
    
    # Remove links [text](url) -> keep text
    text = re.sub(r"\[([^\]]*)\]\([^)]+\)", r"\1", text)
    
    # Remove heading markers
    text = re.sub(r"^#{1,6}\s+", "", text, flags=re.MULTILINE)
    
    # Remove bold/italic markers
    text = re.sub(r"\*{1,3}([^*]+)\*{1,3}", r"\1", text)
    text = re.sub(r"_{1,3}([^_]+)_{1,3}", r"\1", text)
    
    # Remove strikethrough
    text = re.sub(r"~~([^~]+)~~", r"\1", text)
    
    # Remove blockquotes
    text = re.sub(r"^>\s?", "", text, flags=re.MULTILINE)
    
    # Remove horizontal rules
    text = re.sub(r"^[-*_]{3,}\s*$", "", text, flags=re.MULTILINE)
    
    # Remove unordered list markers
    text = re.sub(r"^\s*[-*+]\s+", "", text, flags=re.MULTILINE)
    
    # Remove ordered list markers
    text = re.sub(r"^\s*\d+\.\s+", "", text, flags=re.MULTILINE)
    
    # Collapse multiple blank lines
    text = re.sub(r"\n{3,}", "\n\n", text)
    
    return text.strip()