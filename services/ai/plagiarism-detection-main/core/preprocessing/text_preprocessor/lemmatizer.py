from ._models import load_model


def lemmatize(tokens: list[str], lang_code: str)->list[str]:
    if not tokens:
        return []

    nlp = load_model(lang_code)
    doc = nlp(" ".join(tokens))
    return [token.lemma_.lower() for token in doc]


def lemmatize_sentences(sentences: list[list[str]], lang_code: str)->list[list[str]]:
    """
    Lemmatizes sentence by sentence, preserving sentence boundaries.
    Used by pipeline.py to keep the sentences structure intact for
    N-gram feature extraction.
    """
    return [lemmatize(sentence, lang_code) for sentence in sentences if sentence]