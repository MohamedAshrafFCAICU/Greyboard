# Semantic Detection — Complete Line-by-Line Walkthrough

## The Big Picture First

The semantic detector answers a different question than the fingerprint detector:

- **Fingerprint** asks: "Do these documents share the same *words*?" (lexical overlap)
- **Semantic** asks: "Do these documents say the same *thing*?" (meaning overlap)

A student can paraphrase an entire paper — change every single word — and the fingerprint detector would see 0% overlap. The semantic detector would still catch it because the *meaning* is preserved.

```
Document A                    Document B
"The cat sat on the mat"      "A feline rested on the rug"
         │                             │
         ▼                             ▼
  SBERT Encoder                 SBERT Encoder          ← upstream (embeddings.py)
         │                             │
         ▼                             ▼
   [0.12, -0.34, 0.56, ...]    [0.11, -0.33, 0.55, ...]   ← 384-dim vectors
         │                             │
         ▼                             ▼
         └────── Dot Product ──────────┘               ← this module
                     │
                     ▼
              cosine = 0.94                            ← very similar meaning!
                     │
                     ▼
              SemanticMatch                            ← output to score fusion
```

**Key insight:** The upstream `embeddings.py` already does the hard work (encoding text into vectors with SBERT and normalizing them to unit length). This module just *compares* those vectors.

---

## How the Files Connect

```
core/features/text_features/
├── _types.py            ← defines EmbeddingResult, TextFeatures
└── embeddings.py        ← SBERT encoding (upstream, already done)

core/detection/
├── _types.py            ← defines SemanticMatch (output type)
└── semantic/
    ├── semantic_index.py  ← stores vectors, does the math (File 1)
    └── semantic.py        ← orchestrator / public API  (File 2)

config.py                ← feature extraction constants (scoring moved to core.score)
```

---

## Prerequisite: Understanding the Upstream Types

Before reading the semantic code, you need to know what's coming *into* it. These are defined elsewhere but used heavily here.

### `EmbeddingResult` (from `features/text_features/_types.py`)

```python
class EmbeddingResult(NamedTuple):
    model_name: str        # e.g. "all-MiniLM-L6-v2"
    vector: np.ndarray     # shape (384,), float32, unit-normalized
```

This is one document's SBERT embedding. The `vector` field is a 1D array of 384 floats (for the MiniLM model). Because `embeddings.py` passes `normalize_embeddings=True`, every vector has length = 1.0 (i.e., it sits on the surface of a 384-dimensional unit sphere).

### `TextFeatures` (from `features/text_features/_types.py`)

```python
class TextFeatures(NamedTuple):
    tfidf: TfidfResult
    ngrams: NgramResult
    embedding: EmbeddingResult   # ← this is what the semantic detector uses
    file_path: str               # ← document identifier
    lang_code: str
```

This bundles ALL features for one document. The semantic detector only cares about `.embedding` and `.file_path`.

### `SemanticMatch` (from `detection/_types.py`)

```python
class SemanticMatch(NamedTuple):
    query_id: str              # which document was being checked
    candidate_id: str          # which document it matched
    cosine_similarity: float   # similarity score ∈ [-1, 1], practically [0, 1]
```

The output type. One of these is produced for every document pair compared.

---

## File 1: `semantic_index.py` — The Math Engine

> This file stores all document vectors in a matrix and performs similarity calculations using linear algebra.

### Why a Matrix?

You *could* loop over documents and compute cosine similarity one by one. But NumPy's matrix multiplication does all comparisons in a single operation, leveraging optimized C/BLAS routines. For 100 documents with 384-dim vectors:

- **Loop approach:** 100 × 384 multiplications + 100 additions = slow Python loop
- **Matrix approach:** one `matrix @ vector` call = all 100 dot products in optimized C code

---

### Imports

```python
import numpy as np                                              # L1
from ...features.text_features._types import EmbeddingResult    # L2
```

- **L1:** NumPy — the numerical computing library. Used for vector/matrix operations.
- **L2:** Import `EmbeddingResult` — the input type. Each one holds a 384-dim vector and the model name. The `...` means "go up three package levels": `semantic/` → `detection/` → `core/` → then down into `features/text_features/_types.py`.

---

### Class Definition & Constructor

```python
class SemanticIndex:                              # L4
    def __init__(self):                           # L5
        self._ids: list[str]                      # L6
        self._matrix: np.array|None               # L7
```

- **L4:** The class that holds all document vectors and provides query methods.
- **L5:** Constructor — takes no arguments. The index starts empty; you fill it with `build()`.
- **L6:** Type annotation for `_ids` — will hold the document IDs (file paths) in the same order as the matrix rows. The leading `_` means "private, don't access directly from outside the class".
- **L7:** Type annotation for `_matrix` — will hold the stacked vectors as a 2D NumPy array.

> **⚠️ Bug in current code:** Lines 6-7 are type annotations only — they don't assign a value. If someone calls `query()` before `build()`, Python raises `AttributeError` because `self._ids` doesn't actually exist yet. The fix is: `self._ids: list[str] = []` and `self._matrix: np.ndarray | None = None`. Also `np.array` is a function, not a type — the correct type is `np.ndarray`.

---

### `build()` — Load all document vectors

```python
    def build(self, embeddings:list[EmbeddingResult], doc_ids: list[str]):   # L9
        self.ids=list(doc_ids)                                               # L10
        self._matrix=np.vstack([e.vector for e in embeddings])               # L11
```

- **L9:** Takes two parallel lists: the embedding results and their corresponding document IDs.
- **L10:** Store a copy of the doc IDs. `list(doc_ids)` creates a new list so we don't hold a reference to the caller's list.

> **⚠️ Bug in current code:** This assigns to `self.ids` (no underscore), but `query()` on line 23 reads `self._ids` (with underscore). This will crash at runtime. The fix is: `self._ids = list(doc_ids)`.

- **L11:** The key line. Let's break it down:

  1. `[e.vector for e in embeddings]` — list comprehension that extracts the 384-dim vector from each `EmbeddingResult`. If you have 5 documents, you get a list of 5 arrays, each of shape `(384,)`.

  2. `np.vstack([...])` — "vertical stack". Stacks the list of 1D arrays into a single 2D matrix. With 5 documents:
     ```
     vector_1  →  [ 0.12, -0.34, 0.56, ... ]   ← row 0
     vector_2  →  [ 0.08,  0.21, 0.43, ... ]   ← row 1
     vector_3  →  [ 0.15, -0.11, 0.62, ... ]   ← row 2
     vector_4  →  [ 0.03,  0.44, 0.38, ... ]   ← row 3
     vector_5  →  [ 0.19, -0.27, 0.51, ... ]   ← row 4
     
     Result: shape (5, 384) — 5 rows, 384 columns
     ```

  Row `i` of the matrix corresponds to `self._ids[i]`. This alignment is critical — it's how we map math results back to document IDs.

---

### `query()` — Find documents similar to a query

```python
    def query(self, query_vector:np.ndarray, top_k:int|None)->list[tuple[str, float]]:   # L13
        """                                                                                # L14
            Return (doc_id, cosine_similarity) pairs, sorted descending.                   # L15
            Since vectors are unit-normalized, cosine = dot product.                        # L16
        """                                                                                # L17
```

- **L13:** Takes a query vector (384-dim, unit-normalized) and an optional `top_k` to limit results. Returns a list of `(doc_id, similarity_score)` tuples.

> **⚠️ Bug in current code:** `top_k` has no default value, but `semantic.py` calls `index.query(vector)` without passing `top_k`. This raises `TypeError`. Fix: `top_k: int | None = None`.

- **L14-17:** Docstring explaining the core math trick: since `embeddings.py` normalizes all vectors to unit length, **cosine similarity = dot product**. Here's why:

  ```
  cosine(A, B) = (A · B) / (‖A‖ × ‖B‖)
  
  If ‖A‖ = 1 and ‖B‖ = 1 (unit-normalized):
  
  cosine(A, B) = (A · B) / (1 × 1) = A · B
  ```

  So we skip the expensive normalization division entirely.

---

```python
        scores=self._matrix @ query_vector                     # L18
```

- **L18:** **The most important line in the entire semantic module.** This is a matrix-vector multiplication:

  ```
  self._matrix  shape: (n, 384)     ← n documents, 384 dimensions each
  query_vector  shape: (384,)       ← 1 query, 384 dimensions
  
  Result:       shape: (n,)         ← n scores, one per document
  ```

  What `@` does internally:
  ```
  scores[0] = matrix[0] · query = dot product of doc_0 with query = cosine similarity
  scores[1] = matrix[1] · query = dot product of doc_1 with query = cosine similarity
  scores[2] = matrix[2] · query = dot product of doc_2 with query = cosine similarity
  ...
  ```

  So in ONE operation, we compute the cosine similarity between the query and ALL documents. No Python loop needed.

  **Performance:** For 100 documents × 384 dimensions, this takes **microseconds** because NumPy delegates to optimized BLAS (Basic Linear Algebra Subprograms) routines written in C/Fortran.

---

```python
        ranked=np.argsort(scores)[::-1]                        # L19
```

- **L19:** Sort by similarity, highest first. Let's break it down:

  1. `np.argsort(scores)` — returns the *indices* that would sort the array in ascending order. Example:
     ```
     scores = [0.3, 0.9, 0.1, 0.7]
     argsort → [2, 0, 3, 1]   ← index 2 is smallest (0.1), index 1 is largest (0.9)
     ```
  
  2. `[::-1]` — reverses the array to get descending order:
     ```
     [2, 0, 3, 1]  →  [1, 3, 0, 2]   ← index 1 (0.9) first, index 2 (0.1) last
     ```

  So `ranked` is an array of document indices, ordered from most similar to least similar.

---

```python
        if top_k:                                              # L21
            ranked=ranked[:top_k]                              # L22
```

- **L21-22:** If `top_k` is provided (e.g., `top_k=10`), only keep the top 10 most similar documents. `ranked[:10]` takes the first 10 elements from the already-sorted indices.

---

```python
        return [(self._ids[i], float(scores[i])) for i in ranked]   # L23
```

- **L23:** Convert the numeric indices back to meaningful results:

  For each index `i` in the ranked list:
  - `self._ids[i]` — look up the document ID (file path) for row `i`
  - `float(scores[i])` — get the cosine similarity score and convert from NumPy float to Python float (for JSON serialization compatibility)
  
  Returns a list like:
  ```python
  [
      ("essays/paper_b.pdf", 0.94),
      ("essays/paper_d.pdf", 0.87),
      ("essays/paper_a.pdf", 0.72),
      ...
  ]
  ```

---

### `all_pairs()` — Compare every document against every other

```python
    def all_pairs(self) -> np.ndarray:                         # L25
        """Return full n×n similarity matrix"""                # L26
        return self._matrix @ self._matrix.T                   # L27
```

- **L25-27:** Compute ALL pairwise similarities at once. This is a matrix-matrix multiplication:

  ```
  self._matrix    shape: (n, 384)     ← n documents
  self._matrix.T  shape: (384, n)     ← transposed (rows become columns)
  
  Result:         shape: (n, n)       ← similarity matrix
  ```

  `.T` is the transpose operation — it flips rows and columns:
  ```
  Original (3×384):          Transposed (384×3):
  [doc_0_vec]                [d0_0  d1_0  d2_0]
  [doc_1_vec]        →       [d0_1  d1_1  d2_1]
  [doc_2_vec]                [d0_2  d1_2  d2_2]
                             [...   ...   ...]
  ```

  When you multiply `(n, 384) @ (384, n)`, each cell `[i, j]` in the result is the dot product of document `i` with document `j` — which is the cosine similarity (since vectors are unit-normalized).

  The result looks like:
  ```
           doc_0   doc_1   doc_2
  doc_0  [ 1.00    0.94    0.31 ]    ← doc_0 vs itself = 1.0 (perfect)
  doc_1  [ 0.94    1.00    0.28 ]    ← doc_0 vs doc_1 = 0.94
  doc_2  [ 0.31    0.28    1.00 ]    ← doc_2 is different from both
  ```

  Properties of this matrix:
  - **Diagonal is always 1.0** — every document is perfectly similar to itself
  - **Symmetric** — `sim(A, B) == sim(B, A)`, so `matrix[i][j] == matrix[j][i]`
  - **Values ∈ [-1, 1]** — in practice [0, 1] for text since SBERT vectors are non-negative

---

## File 2: `semantic.py` — The Public API

> This is the orchestrator that the rest of the system calls. It wraps `SemanticIndex` and converts raw math results into `SemanticMatch` objects.

### Imports

```python
from .semantic_index import SemanticIndex                       # L1
from .._types import SemanticMatch                              # L2
from ...features.text_features._types import TextFeatures       # L3
```

- **L1:** Import the math engine from the same package.
- **L2:** Import the output type from the parent `detection/_types.py`. The `..` goes up one level from `semantic/` to `detection/`.
- **L3:** Import `TextFeatures` — the input type that bundles all features for a document. We only use `.embedding` and `.file_path` from it.

> **Note:** Scoring constants (thresholds, weights) are no longer imported here — they belong to the `core.score` layer.

---

### `build_semantic_index()` — Create the index from features

```python
def build_semantic_index(docs: list[TextFeatures])->SemanticIndex:   # L7
    index=SemanticIndex()                                             # L8
    index.build(                                                      # L9
        embeddings=[d.embedding for d in docs],
        doc_ids=[d.file_path for d in docs]
    )
    return index                                                      # L10
```

- **L7:** Takes a list of `TextFeatures` (one per document). This is the output of the features pipeline.
- **L8:** Create an empty index.
- **L9:** Fill it. Two list comprehensions extract just what the index needs:
  - `[d.embedding for d in docs]` — list of `EmbeddingResult` objects (each has a 384-dim vector)
  - `[d.file_path for d in docs]` — list of document IDs (file paths)
  
  These are parallel lists: `embeddings[i]` corresponds to `doc_ids[i]`.
- **L10:** Return the ready-to-use index.

This function mirrors `fingerprint.build_index()` — same pattern: take features in, build an index, return it.

---

### `query_semantic()` — Check one document against the index

```python
def query_semantic(                                                    # L12
    query: TextFeatures,
    index: SemanticIndex,
) -> list[SemanticMatch]:
```

- **L12:** Takes the query document's features and the pre-built index. Returns all comparison results (unfiltered). Thresholding is handled by the `core.score` layer.

```python
   results=index.query(query.embedding.vector)                        # L13
```

- **L13:** Call the index's `query()` method with the query document's embedding vector. This:
  1. Computes dot product of the query vector against all indexed vectors (one matrix multiply)
  2. Sorts by similarity descending
  3. Returns `[(doc_id, score), ...]`

  The chain `query.embedding.vector` unpacks: `TextFeatures` → `.embedding` (`EmbeddingResult`) → `.vector` (`np.ndarray` of shape (384,)).

```python
   return [                                                            # L14
        SemanticMatch(                                                 # L15
            query_id=query.file_path,                                  # L16
            candidate_id=doc_id,                                       # L17
            cosine_similarity=score,                                   # L18
        )                                                              # L19
        for doc_id, score in results                                   # L20
        if doc_id != query.file_path                                   # L21
    ]                                                                  # L22
```

- **L14-22:** A list comprehension that wraps the raw results:

  - **L20:** Iterate over each `(doc_id, score)` pair from the index query.
  - **L21:** **Self-match exclusion** only. If the query document is also in the index, it would match itself with cosine = 1.0. We skip that. No threshold filtering is applied — that responsibility belongs to the `core.score` layer.
  - **L15-19:** For each pair that passes the filter, create a `SemanticMatch` named tuple with the query ID, candidate ID, and cosine similarity.

---

### `all_pairs_semantic()` — Batch comparison of all documents

```python
def all_pairs_semantic(                                                # L24
    docs: list[TextFeatures],
) -> list[SemanticMatch]:
```

- **L24:** Takes ALL documents and compares every pair against every other. Used for batch plagiarism reports (e.g., "check all 30 submissions against each other"). Returns all pairs unfiltered.

```python
    index = build_semantic_index(docs)                                 # L25
    sim_matrix = index.all_pairs()                                     # L26
```

- **L25:** Build the index from all documents.
- **L26:** Get the full n×n similarity matrix. If you have 30 documents, this is a 30×30 matrix where cell `[i, j]` is the cosine similarity between document `i` and document `j`.

```python
    matches = []                                                       # L28
    n = len(docs)                                                      # L29
    for i in range(n):                                                 # L30
        for j in range(i + 1, n):                                      # L31
```

- **L28:** Prepare output list.
- **L29:** Get the number of documents.
- **L30-31:** Nested loop over the **upper triangle** of the matrix. This is crucial:
  
  ```
  Full matrix:                    Upper triangle only:
       0    1    2    3               0    1    2    3
  0 [ 1.0  0.9  0.3  0.7 ]     0 [  -   0.9  0.3  0.7 ]
  1 [ 0.9  1.0  0.2  0.8 ]     1 [  -    -   0.2  0.8 ]
  2 [ 0.3  0.2  1.0  0.4 ]     2 [  -    -    -   0.4 ]
  3 [ 0.7  0.8  0.4  1.0 ]     3 [  -    -    -    -  ]
  ```

  - **Diagonal (i == i):** Skipped — a document vs itself is always 1.0, not useful.
  - **Lower triangle (j < i):** Skipped — since `sim(A, B) == sim(B, A)`, we'd be creating duplicate matches.
  - **Upper triangle (j > i):** This is what `range(i + 1, n)` gives us. Each pair is visited exactly once.

  With 30 documents: 30×30 = 900 cells, but we only check 30×29/2 = **435 pairs** (no duplicates, no self-matches).

```python
            score = float(sim_matrix[i, j])                            # L32
```

- **L32:** Read the similarity score from the matrix at row `i`, column `j`. Convert to Python float.

```python
            matches.append(SemanticMatch(                               # L33
                query_id=docs[i].file_path,                             # L34
                candidate_id=docs[j].file_path,                        # L35
                cosine_similarity=score,                                # L36
            ))                                                          # L37
```

- **L33-37:** Create a `SemanticMatch` for every pair. Uses `docs[i].file_path` and `docs[j].file_path` to get the document IDs — the indices `i` and `j` correspond to the same order the docs were passed in.

```python
    return matches                                                      # L38
```

- **L38:** Return the raw, unfiltered matches. Sorting, ranking, and thresholding are delegated to the `core.score` layer.

---

## End-to-End Flow

```python
# 1. Feature pipeline (already done upstream)
all_features: list[TextFeatures] = extract_features_bulk(docs, pipeline)
# Each TextFeatures has .embedding.vector → 384-dim unit-normalized array

# ─── Option A: Check one document against a reference corpus ───

index = build_semantic_index(reference_features)

matches = query_semantic(
    query=suspect_feature,
    index=index,
)
# Returns: [SemanticMatch("suspect.pdf", "reference_3.pdf", 0.92), ...]
# All matches returned — score layer handles thresholding

# ─── Option B: All-pairs batch comparison ───

matches = all_pairs_semantic(all_features)
# Returns: [SemanticMatch("essay_a.pdf", "essay_b.pdf", 0.94), ...]
# All pairs returned — score layer handles ranking and thresholding
```

---

## Comparison: Semantic vs Fingerprint

| Aspect | Fingerprint | Semantic |
|---|---|---|
| **What it detects** | Shared words/phrases (lexical) | Shared meaning (conceptual) |
| **Catches paraphrasing?** | ❌ No — different words = 0% overlap | ✅ Yes — same meaning = high score |
| **Catches copy-paste?** | ✅ Very well — exact text = high Jaccard | ✅ Yes — identical meaning too |
| **False positives** | Low — lexical match is precise | Higher — same topic ≠ plagiarism |
| **Speed architecture** | LSH candidate filtering → exact verify | Brute-force matrix multiply (fast enough) |
| **Index structure** | LSH hash buckets | Dense matrix (np.vstack) |
| **Comparison operation** | Set intersection / union | Vector dot product |
| **Score range** | [0, 1] (Jaccard) | [-1, 1] (cosine, practically [0, 1]) |
| **Why both exist** | Catches lazy copy-paste | Catches clever paraphrasing |

> They complement each other in the score fusion layer: if fingerprint says 0.9 and semantic says 0.3, someone probably just copied a template with boilerplate text. If fingerprint says 0.1 and semantic says 0.95, someone paraphrased carefully. Both signals together are much stronger than either alone.

---

## Known Bugs (Not Yet Fixed)

These bugs were identified in the verification report and should be fixed before running:

| File | Line | Bug | Fix |
|---|---|---|---|
| `semantic_index.py` | 6-7 | Type hints without default values | `self._ids: list[str] = []` and `self._matrix: np.ndarray \| None = None` |
| `semantic_index.py` | 7 | `np.array` is a function, not a type | Use `np.ndarray` |
| `semantic_index.py` | 10 | `self.ids` (no underscore) but L23 reads `self._ids` | Change to `self._ids` |
| `semantic_index.py` | 13 | `top_k` has no default value | Add `top_k: int \| None = None` |
| `semantic/` | — | Missing `__init__.py` | Create empty `__init__.py` |
