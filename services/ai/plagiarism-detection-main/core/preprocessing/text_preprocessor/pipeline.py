from pathlib import Path
from typing import NamedTuple

from ...ingestion.text_parser import parse
from .cleaner import clean,CleanedText
from .tokenizer import tokenize,TokenizedText
from .stopword_filter import filter_sentences
from config import DEFAULT_LANG
from .lemmatizer import lemmatize, lemmatize_sentences

class PreprocessedDocument(NamedTuple):
    # Final tokens — ready for feature extraction
    tokens: list[str] 
    # Sentence-grouped tokens — needed for N-gram features
    sentences: list[list[str]]
    # Cleaned text (pre-lemmatization) — needed for SBERT embeddings
    clean_text: str
    # Metadata — useful for logging, debugging, and score fusion weights
    file_path: str
    lang_code: str
    token_count: int
    removed_urls: int
    removed_emails: int
    removed_numbers: int
    
def preprocess(file_path:str, lang_code:str=DEFAULT_LANG)->PreprocessedDocument:
    """
        1- Parse: extract plain text from PDF / DOCX / TXT / Markdown
        2- Clean: normalize unicode, lowercase, strip URLs/emails/numbers/punctuation
        3- Tokenize: sentence-aware word splitting via spaCy
        4- Filter: remove stopwords
        5- Lemmatize: reduce tokens to base forms
    
     Returns:
        PreprocessedDocument ready to be handed to the feature extraction stage.
    """
    
    raw_text:str = parse(file_path)
    if not raw_text:
        raise ValueError(f"Document is empty or unreadable: {file_path}")
    
    clean_text:CleanedText = clean(raw_text, lang_code)
    
    tokenized_text:TokenizedText = tokenize(clean_text.text, lang_code)
    
    if tokenized_text.token_count == 0:
        raise ValueError(f"No tokens extracted from document: {file_path}")
    
    filtered_sents = filter_sentences(tokenized_text.sentences, lang_code)
    filtered_tokens = [w for sent in filtered_sents for w in sent]
    
    lemmatized_tokens = lemmatize(filtered_tokens, lang_code)
    lemmatized_sents = lemmatize_sentences(filtered_sents, lang_code)
    
    return PreprocessedDocument(
        tokens=lemmatized_tokens,
        sentences=lemmatized_sents,
        clean_text=clean_text.text,
        file_path=file_path,
        lang_code=lang_code,
        token_count=len(lemmatized_tokens),
        removed_urls=clean_text.removed_urls,
        removed_emails=clean_text.removed_emails,
        removed_numbers=clean_text.removed_numbers
    )
    