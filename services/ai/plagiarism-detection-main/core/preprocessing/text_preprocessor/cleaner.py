import re
import unicodedata
from typing import NamedTuple

class CleanedText(NamedTuple):
    text:str
    removed_urls:int
    removed_emails:int
    removed_numbers:int

_URL = re.compile(r"(?:https?://|ftp://|www\.)\S+", re.IGNORECASE)
_EMAIL = re.compile(r"[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}")
_NUMBER = re.compile(r"\b\d[\d,.]*\b")
_PUNCTUATION = re.compile(r"[^\w\s]")
_WHITESPACE = re.compile(r"\s+")



def clean(text:str, lang_code:str = "en")->CleanedText:
    text = _normalize_unicode(text)
    text = text.lower()
    text, n_emails = _remove_emails(text)
    text, n_urls = _remove_urls(text)
    text, n_numbers = _remove_numbers(text)
    text = _remove_punctuation(text)
    text = _collapse_whitespace(text)
    return CleanedText(
        text = text,
        removed_urls=n_urls,
        removed_emails=n_emails,
        removed_numbers=n_numbers
    )

def _normalize_unicode(text:str)->str:
    return unicodedata.normalize("NFC", text)

def _remove_emails(text:str)->tuple[str, int]:
    return _EMAIL.sub(" ", text), len(_EMAIL.findall(text))
    
def _remove_urls(text:str)->tuple[str,int]:
    return _URL.sub(" ", text), len(_URL.findall(text))

def _remove_numbers(text:str)->tuple[str,int]:
    return _NUMBER.sub(" ", text), len(_NUMBER.findall(text))

def _remove_punctuation(text:str)->str:
    return _PUNCTUATION.sub(" ", text)

def _collapse_whitespace(text:str)->str:
    return _WHITESPACE.sub(" ", text) 
    

