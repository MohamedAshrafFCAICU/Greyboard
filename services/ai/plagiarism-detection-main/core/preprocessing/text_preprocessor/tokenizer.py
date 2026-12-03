import re
from typing import NamedTuple
from ._models import load_model
from config import MIN_TOKEN_LEN, DEFAULT_LANG

class TokenizedText(NamedTuple):
    words: list[str]           # flat list of word tokens  → feeds lemmatize()
    sentences: list[list[str]] # words grouped by sentence → feeds N-gram features
    token_count: int

_MIN_TOKEN_LEN = MIN_TOKEN_LEN
_UNDERSCORE_SPLIT = re.compile(r"_+")

def tokenize(text:str, lang_code:str = DEFAULT_LANG)->TokenizedText:
    nlp = load_model(lang_code)
    doc = nlp(text)
    
    sentences:list[list[str]] = []
    
    for sent in doc.sents:
        sent_tokens = []
        for token in sent:
            words = _split_and_filter(token.text)
            sent_tokens.extend(words)
        if sent_tokens:
            sentences.append(sent_tokens)
    words = [w for sent in sentences for w in sent]
    
    return TokenizedText(
        words=words,
        sentences=sentences,
        token_count=len(words)
    )

def _split_and_filter(token_text:str)->list[str]:
    parts = _UNDERSCORE_SPLIT.split(token_text)
    return[p.strip() for p in parts if len(p.strip()) >= _MIN_TOKEN_LEN]