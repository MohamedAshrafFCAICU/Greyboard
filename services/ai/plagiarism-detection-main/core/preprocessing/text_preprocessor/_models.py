import spacy
from functools import lru_cache
from config import SPACY_MODELS,DEFAULT_LANG


@lru_cache(maxsize=8)
def load_model(lang_code: str):
    """
    Loads and caches a spaCy model for the given language.
    Parser and NER are disabled — we only need tokenization
    and morphology (for lemmatization).
    The sentencizer is added as a lightweight replacement for
    the parser so that doc.sents still works.
    Cache holds up to 8 models simultaneously.
    """
    model_name = SPACY_MODELS.get(lang_code, SPACY_MODELS[DEFAULT_LANG])
    nlp = spacy.load(model_name, disable=["parser", "ner"])
    if "sentencizer" not in nlp.pipe_names:
        nlp.add_pipe("sentencizer")
    nlp.max_length = 5000000
    return nlp