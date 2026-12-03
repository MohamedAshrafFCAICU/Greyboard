# Text Feature Extraction Pipeline — Line-by-Line Walkthrough

## Why This File Exists

The plagiarism system uses **three different detection strategies**, and each needs a different representation of the document:

| Detector | Needs | Feature |
|---|---|---|
| Fingerprint (MinHash + LSH) | Sets of word groups to hash | **N-grams** |
| String Match (N-gram overlap + LCS) | Sets of word groups to compare | **N-grams** |
| Semantic (SBERT cosine) | Dense meaning vector | **Embeddings** |
| Score Fusion (weighting) | Sparse word-importance vector | **TF-IDF** |

`pipeline.py` is the **single entry point** that runs all three extractors and bundles their results. Without it, every caller would need to know about TF-IDF fitting, n-gram parameters, and SBERT model names — pipeline.py hides all of that.

## The Two-Phase Design

```
Phase 1: fit_pipeline()              Phase 2: extract_features()
─────────────────────────            ────────────────────────────
Sees ALL documents at once           Runs on ONE document at a time
Builds TF-IDF vocabulary             Uses the fitted vocabulary
Called ONCE                          Called N times (once per doc)
         │                                      │
         ▼                                      ▼
   FittedPipeline ──────────────────────► TextFeatures
   (vectorizer + config)                 (tfidf + ngrams + embedding)
```

**Why two phases?** TF-IDF needs to see the entire corpus first to know which words are common (low weight) vs rare (high weight). N-grams and embeddings don't need this — they work on individual documents. So we split: fit once, extract many.

---

## Prerequisite: What Comes In

`PreprocessedDocument` (from the preprocessing pipeline) — what each document looks like after parsing + cleaning + tokenizing + lemmatizing:

```python
class PreprocessedDocument(NamedTuple):
    tokens: list[str]              # flat list: ["machine", "learn", "model", ...]
    sentences: list[list[str]]     # grouped: [["machine", "learn"], ["model", "train"], ...]
    clean_text: str                # original text, cleaned but not tokenized
    file_path: str                 # "essays/paper_a.pdf"
    lang_code: str                 # "en"
    token_count: int               # len(tokens)
    removed_urls: int              # metadata from cleaning
    removed_emails: int
    removed_numbers: int
```

Different extractors use different fields:
- **TF-IDF** uses `tokens` (flat word list — bag of words model)
- **N-grams** uses `sentences` (sentence-grouped — so n-grams don't cross sentence boundaries)
- **SBERT** uses `clean_text` (full sentences — transformers need grammar, not lemmatized fragments)

---

## Line-by-Line: `pipeline.py`

### Imports (Lines 1–9)

```python
from typing import NamedTuple                                          # L1
```
- **L1:** `NamedTuple` — used to define the config and pipeline data classes. Immutable, lightweight, with named fields.

```python
from ._types import TextFeatures, NgramResult, EmbeddingResult, TfidfResult   # L3
```
- **L3:** Import the output types. `TextFeatures` is the final bundle; the others are the individual results from each extractor.

```python
from .tfidf import build_vectorizer, fit_vectorizer, vectorize_document       # L4
from .ngrams import extract_word_ngrams                                        # L5
from .embeddings import embed_document                                         # L6
```
- **L4:** Three TF-IDF functions: create a vectorizer → fit it on corpus → transform one document.
- **L5:** N-gram extractor: sliding window over sentences → set of word tuples.
- **L6:** SBERT embedder: text → 384-dim dense vector.

```python
from ...preprocessing.text_preprocessor.pipeline import PreprocessedDocument   # L7
```
- **L7:** The input type. `...` goes up three levels: `text_features/` → `features/` → `core/` → then down into `preprocessing/`. This is the output of the preprocessing stage.

```python
from ....config import DEFAULT_NGRAM, DEFAULT_MODEL                            # L8
```
- **L8:** `DEFAULT_NGRAM = 3` (trigrams) and `DEFAULT_MODEL = "all-MiniLM-L6-v2"` (SBERT model). Four dots because config is at the project root, four levels up from this file.

```python
from sklearn.feature_extraction.text import TfidfVectorizer                    # L9
```
- **L9:** Imported only for the type annotation in `FittedPipeline`. The actual vectorizer creation happens in `tfidf.py`.

---

### Config Class (Lines 11–17)

```python
class FeatureExtractionConfig(NamedTuple):        # L11
    tfidf_min_df: int = 2                         # L12
    tfidf_max_df: float = 0.95                    # L13
    tfidf_max_features: int = 50_000              # L14
    tfidf_sublinear_tf: bool = True               # L15
    ngram_n: int = DEFAULT_NGRAM                  # L16
    embedding_model: str = DEFAULT_MODEL          # L17
```

- **L11:** All configuration for feature extraction in one place. `NamedTuple` makes it immutable — once created, the config can't be accidentally modified.
- **L12:** `tfidf_min_df = 2` — ignore words that appear in fewer than 2 documents. A word appearing in only 1 document is likely a typo or name, not useful for comparison.
- **L13:** `tfidf_max_df = 0.95` — ignore words that appear in more than 95% of documents. These are "quasi-stopwords" that survived the stopword filter (e.g., domain-specific boilerplate).
- **L14:** `tfidf_max_features = 50_000` — hard cap on vocabulary size. Prevents memory explosion on very large corpora. `50_000` is way more than enough for student submissions.
- **L15:** `tfidf_sublinear_tf = True` — use `1 + log(tf)` instead of raw term frequency. A word appearing 100 times shouldn't be 10x more important than one appearing 10 times — logarithmic scaling gives diminishing returns.
- **L16:** `ngram_n = 3` — extract trigrams (3-word sequences). Trigrams balance specificity vs recall: bigrams are too common, 4-grams are too specific.
- **L17:** `embedding_model = "all-MiniLM-L6-v2"` — a small, fast SBERT model that outputs 384-dim vectors. Good quality for its size.

**Why all defaults?** So you can call `FeatureExtractionConfig()` with no arguments and get sensible behavior. Override only what you need: `FeatureExtractionConfig(ngram_n=5)`.

---

### FittedPipeline Class (Lines 19–21)

```python
class FittedPipeline(NamedTuple):                 # L19
    vectorizer: TfidfVectorizer                   # L20
    config: FeatureExtractionConfig               # L21
```

- **L19-21:** The output of Phase 1. Bundles the fitted TF-IDF vectorizer (which now knows the vocabulary and IDF weights) with the config (so Phase 2 knows which n-gram size and embedding model to use).

**Why keep the config here?** Because `extract_features()` needs to know `ngram_n` and `embedding_model`, and those were chosen at fit time. Bundling them ensures Phase 2 uses the same settings as Phase 1.

---

### `fit_pipeline()` — Phase 1 (Lines 23–39)

```python
def fit_pipeline(                                                           # L23
    docs: list[PreprocessedDocument],
    config: FeatureExtractionConfig = FeatureExtractionConfig()
) -> FittedPipeline:
```
- **L23:** Takes the full corpus of preprocessed documents and an optional config. Returns a `FittedPipeline` ready for Phase 2.

```python
    """                                                                     # L24
        Phase 1: corpus-level fitting.                                      # L25
        Only TF-IDF needs this step; it must see all documents to build     # L26
        the vocabulary and compute IDF weights.                             # L27
        N-gram and embedding extraction are stateless so they don't         # L28
        participate here.                                                   # L29
        This should be called once on the full document corpus before       # L30
        calling extract_features on any individual document.                # L30
    """
```
- **L24-30:** Docstring explaining the key design insight: only TF-IDF is stateful (needs corpus-level statistics). The other two extractors work on individual documents independently.

**What does "stateful" mean here?**
- **TF-IDF:** Must know *how many documents contain each word* (IDF = Inverse Document Frequency). Can't compute this from one document alone.
- **N-grams:** Just a sliding window — needs only the one document.
- **SBERT:** A pre-trained neural network — needs only the one document.

```python
    vectorizer = build_vectorizer(                  # L31
        min_df=config.tfidf_min_df,                 # L32
        max_df=config.tfidf_max_df,                 # L33
        max_features=config.tfidf_max_features,     # L34
        sublinear_tf=config.tfidf_sublinear_tf      # L35
    )                                               # L36
```
- **L31-36:** Create an un-fitted TF-IDF vectorizer with the config parameters. This is like building an empty dictionary — it knows the rules but hasn't seen any data yet. Delegates to `tfidf.py`'s `build_vectorizer()`.

```python
    fit_vectorizer(docs, vectorizer)                # L38
```
- **L38:** Feed ALL documents to the vectorizer. After this call, the vectorizer knows:
  1. The **vocabulary** — which words exist across all documents (filtered by min_df/max_df)
  2. The **IDF weights** — how rare each word is (rare words get higher weight)
  
  This mutates the vectorizer in-place.

```python
    return FittedPipeline(vectorizer, config)        # L39
```
- **L39:** Bundle the now-fitted vectorizer with the config and return. This object is passed to every `extract_features()` call.

---

### `extract_features()` — Phase 2 (Lines 41–57)

```python
def extract_features(                                                       # L41
    doc: PreprocessedDocument,
    pipeline: FittedPipeline
) -> TextFeatures:
```
- **L41:** Takes ONE preprocessed document and the fitted pipeline. Returns all three features bundled together.

```python
    """                                                                     # L42
        Phase 2: per-document feature extraction.                           # L43
        Runs all three extractors against a single document using the       # L44
        already-fitted pipeline.
        The three extractors are independent so the order doesn't matter,   # L45
        but TF-IDF is cheapest so it goes first — if it raises (e.g.
        empty vocab after filtering) we fail fast before the more
        expensive SBERT call.
    """
```
- **L42-46:** Docstring explains the ordering strategy: TF-IDF is a simple matrix lookup (microseconds), n-grams are a Python loop (milliseconds), SBERT is a neural network forward pass (tens of milliseconds). Running cheap operations first means if something fails, you haven't wasted time on the expensive one.

```python
    tfidf: TfidfResult = vectorize_document(doc, pipeline.vectorizer)       # L47
```
- **L47:** Transform the document's tokens into a TF-IDF sparse vector using the fitted vocabulary. Each dimension = one word in the vocabulary. The value = TF-IDF weight (how important that word is in this document relative to the corpus).

  Uses `doc.tokens` (flat lemmatized word list) — because TF-IDF is a bag-of-words model that doesn't care about word order.

```python
    ngrams: NgramResult = extract_word_ngrams(doc, n=pipeline.config.ngram_n)   # L48
```
- **L48:** Extract n-grams from the document's sentences. With `n=3`, a sentence `["the", "cat", "sat", "on"]` produces: `{("the", "cat", "sat"), ("cat", "sat", "on")}`.

  Uses `doc.sentences` (sentence-grouped tokens) — so n-grams don't cross sentence boundaries. The sentence "I like cats. Dogs are fun." should NOT produce the n-gram `("cats", "dogs", "are")`.

```python
    embedding: EmbeddingResult = embed_document(doc, model_name=pipeline.config.embedding_model)   # L49
```
- **L49:** Encode the document into a 384-dim dense vector using SBERT. This captures the *meaning* of the text.

  Uses `doc.clean_text` (not tokens!) — because SBERT is a transformer trained on natural sentences. Feeding it `["machin", "learn", "model"]` destroys the grammar that attention mechanisms rely on. It needs `"machine learning models are trained on data"`.

```python
    return TextFeatures(                            # L51
        tfidf=tfidf,                                # L52
        ngrams=ngrams,                              # L53
        embedding=embedding,                        # L54
        file_path=doc.file_path,                    # L55
        lang_code=doc.lang_code,                    # L56
    )                                               # L57
```
- **L51-57:** Bundle all three feature results plus metadata into a single `TextFeatures` named tuple. This is the final output that gets passed to the detection engines:
  - `.tfidf` → used by score fusion for weighted comparison
  - `.ngrams` → used by fingerprint detector and string match detector
  - `.embedding` → used by semantic detector
  - `.file_path` → used as document identifier in all match results
  - `.lang_code` → carried forward for any language-aware downstream logic

---

### `extract_features_bulk()` — Convenience Wrapper (Lines 59–66)

```python
def extract_features_bulk(                                                   # L59
    docs: list[PreprocessedDocument],
    pipeline: FittedPipeline
) -> list[TextFeatures]:
```
- **L59:** Takes ALL documents and the fitted pipeline. Returns a list of `TextFeatures`.

```python
    """                                                                     # L60
    Wrapper to extract features from all documents at once.                 # L61
    Kept separate from fit_pipeline intentionally — fit                     # L62
    on a reference corpus and then extract features from a different set    # L63
    of documents (e.g. new submissions checked against existing ones).      # L64
    """
```
- **L60-64:** Key design decision explained: fitting and extraction are separate so you can:
  1. Fit on last year's 500 submissions (reference corpus)
  2. Extract features from this year's 30 new submissions
  
  The new submissions use the vocabulary and IDF weights learned from the reference corpus. This is how you check new work against existing work.

```python
    return [extract_features(doc, pipeline) for doc in docs]               # L66
```
- **L66:** Simple list comprehension — call `extract_features()` on each document. No parallelism currently (could be added later with `concurrent.futures` for the SBERT calls).

---

## End-to-End Usage

```python
from core.preprocessing.text_preprocessor.pipeline import preprocess
from core.features.text_features import fit_pipeline, extract_features_bulk

# 1. Preprocess all documents
docs = [preprocess(f) for f in ["essay_a.pdf", "essay_b.pdf", "essay_c.pdf"]]

# 2. Phase 1: fit TF-IDF on the corpus
pipeline = fit_pipeline(docs)

# 3. Phase 2: extract all features
features = extract_features_bulk(docs, pipeline)

# 4. Each feature bundle goes to the detection engines
for f in features:
    print(f.file_path)
    print(f"  TF-IDF vector: {f.tfidf.vector.shape}")    # (1, vocab_size) sparse
    print(f"  N-gram shingles: {len(f.ngrams.shingles)}") # number of trigrams
    print(f"  Embedding: {f.embedding.vector.shape}")     # (384,) dense
```

---

## Why Each Feature Matters

```
                    "The cat sat on the mat"        "A feline rested on the rug"
                    ─────────────────────────       ────────────────────────────
TF-IDF vector:      [0, 0.4, 0, 0.3, ...]          [0, 0, 0.5, 0, ...]
                    Completely different words → low cosine similarity
                    ✗ Won't catch paraphrasing

N-gram shingles:    {(the,cat,sat), (cat,sat,on)}   {(a,feline,rested), (feline,rested,on)}
                    Zero overlap → Jaccard = 0
                    ✗ Won't catch paraphrasing

SBERT embedding:    [0.12, -0.34, 0.56, ...]        [0.11, -0.33, 0.55, ...]
                    Almost identical vectors → cosine ≈ 0.94
                    ✓ Catches paraphrasing!
```

All three together give the score fusion layer multiple signals. A lazy copy-paste triggers all three; clever paraphrasing triggers only SBERT; template boilerplate triggers only TF-IDF and n-grams. The combination is far more reliable than any single feature.
