# Syntax Package — Detailed Walkthrough

> **Package path:** `core/detection/syntax/`
>
> This package implements **syntax-level (string-based) plagiarism detection**.
> It compares documents by looking at the literal textual overlap of their
> token sequences, using two complementary algorithms — **N-gram Overlap** and
> **Longest Common Subsequence (LCS)**. The raw results produced here are
> passed to the separate **score** layer for final fusion and thresholding.

---

## Table of Contents

1. [Package Overview & Architecture](#1-package-overview--architecture)
2. [Shared Types — `_types.py`](#2-shared-types--_typespy)
3. [File 1 — `__init__.py`](#3-file-1--__init__py)
4. [File 2 — `lcs.py`](#4-file-2--lcspy)
5. [File 3 — `ngram_overlap.py`](#5-file-3--ngram_overlappy)
6. [File 4 — `string_match.py`](#6-file-4--string_matchpy)
7. [Configuration Constants](#7-configuration-constants)
8. [Data Flow Diagram](#8-data-flow-diagram)

---

## 1. Package Overview & Architecture

The syntax package sits inside the broader detection layer:

```
core/
└── detection/
    ├── _types.py          ← shared NamedTuples (result types)
    ├── fingerprint/       ← MinHash / Jaccard detection
    ├── semantic/          ← embedding-based detection
    └── syntax/            ← THIS PACKAGE
        ├── __init__.py    ← public API surface
        ├── lcs.py         ← Longest Common Subsequence algorithm
        ├── ngram_overlap.py ← N-gram set-overlap (precision/recall/F1)
        └── string_match.py  ← orchestrator: combines LCS + N-gram
```

**Key idea:** Two documents are compared by:
1. Measuring how much their **n-gram shingle sets** overlap (precision, recall, F1).
2. Measuring the **longest common subsequence** of their token streams.

> Scoring (weighted combination, thresholding, ranking) is **not** done here —
> it is the responsibility of the `core.score` layer.

---

## 2. Shared Types — `_types.py`

> **File path:** `core/detection/_types.py`
>
> This file lives one level up from the syntax package and defines the
> `NamedTuple` result types that **all** detection sub-packages share.
> Only the types relevant to the syntax package are covered here.

```python
from typing import NamedTuple                                   # Line 2
```

- Imports `NamedTuple` from the standard library. Every result type in this
  file is a lightweight, immutable, typed tuple.

---

### `NGramOverlapResult` (Lines 19–24)

```python
class NGramOverlapResult(NamedTuple):
    query_id: str
    candidate_id: str
    precision: float    # matched shingles / query shingles
    recall: float       # matched shingles / candidate shingles
    f1: float           # harmonic mean of precision + recall
```

| Field          | Meaning |
|----------------|---------|
| `query_id`     | Identifier (file path) of the query document. |
| `candidate_id` | Identifier (file path) of the candidate document. |
| `precision`    | What fraction of the **query's** shingles also appear in the candidate. High precision means "almost everything in the query was copied." |
| `recall`       | What fraction of the **candidate's** shingles also appear in the query. High recall means "almost everything in the candidate came from the query." |
| `f1`           | The harmonic mean `2·P·R / (P+R)`. Balances both directions into one score in [0, 1]. |

---

### `LCSResult` (Lines 26–30)

```python
class LCSResult(NamedTuple):
    query_id: str
    candidate_id: str
    length: int         # raw LCS length in tokens
    coverage: float     # LCS length / min(len(query), len(candidate)) in [0, 1]
```

| Field          | Meaning |
|----------------|---------|
| `query_id`     | Identifier of the query document. |
| `candidate_id` | Identifier of the candidate document. |
| `length`       | The absolute number of tokens in the longest common subsequence. |
| `coverage`     | Normalised score: `length / min(|query|, |candidate|)`. A value of 1.0 means the shorter document is entirely contained (in order) within the longer one. |

> **Note:** The `StringMatchResult` type (defined in `_types.py`) bundles an
> `NGramOverlapResult` and an `LCSResult` together. The **scoring,
> thresholding, and ranking** are handled by the dedicated `core.score`
> layer — see that package’s walkthrough for details.

---

## 3. File 1 — `__init__.py`

> **File path:** `core/detection/syntax/__init__.py` — 2 lines

```python
from .string_match import compare_pair, query_string_match, all_pairs_string_match   # Line 1
                                                                                      # Line 2 (blank)
```

### Line-by-line

| Line | Code | Explanation |
|------|------|-------------|
| 1 | `from .string_match import compare_pair, query_string_match, all_pairs_string_match` | **Relative import** from the `string_match` module inside this same package. It re-exports exactly three public functions so that external code can do `from core.detection.syntax import compare_pair` without knowing the internal module layout. |
| 2 | *(blank)* | PEP 8 trailing newline. |

### Design Notes

- `lcs.py` and `ngram_overlap.py` are **not** exported here — they are internal
  implementation details. Only `string_match.py` (the orchestrator) exposes the
  three public entry points.
- This is a classic **Facade pattern**: the `__init__.py` hides complexity and
  presents a clean, minimal API.

---

## 4. File 2 — `lcs.py`

> **File path:** `core/detection/syntax/lcs.py` — 37 lines
>
> Implements the **Longest Common Subsequence** algorithm using dynamic
> programming with space optimisation (two-row technique).

### Full Source with Annotations

```python
from .._types import LCSResult                                  # Line 1
```

**Line 1 — Import:** Brings in `LCSResult` from `core/detection/_types.py`
(two levels up via `..`). This is the return type for `compute_lcs`.

---

### Function `_lcs_length` (Lines 4–23)

```python
def _lcs_length(a: list[str], b: list[str]) -> int:             # Line 4
```

**Line 4 — Signature:**
- **Private** function (leading underscore).
- Takes two lists of string tokens and returns an `int`: the length of their
  longest common subsequence.

```python
    if not a or not b:                                           # Line 5
        return 0                                                 # Line 6
```

**Lines 5–6 — Base case:** If either list is empty, no common subsequence
exists, so return 0 immediately.

```python
    if len(a) < len(b):                                          # Line 8
        a, b = b, a                                              # Line 9
```

**Lines 8–9 — Space optimisation:** The algorithm only keeps **two rows** of
the DP table (previous and current), each of length `len(b) + 1`. By ensuring
`b` is the shorter list, we minimise the memory footprint from `O(n*m)` to
`O(min(n, m))`.

```python
    m = len(b)                                                   # Line 11
    prev = [0] * (m + 1)                                         # Line 12
    curr = [0] * (m + 1)                                         # Line 13
```

**Lines 11–13 — DP initialisation:**
- `m` = length of the shorter sequence.
- `prev` = the previous row of the DP table, all zeros (base case: comparing
  against an empty prefix of `a`).
- `curr` = the current row being computed, also initialised to zeros.

```python
    for token_a in a:                                            # Line 15
        for j, token_b in enumerate(b, start=1):                # Line 16
```

**Lines 15–16 — Main nested loop:**
- Outer loop iterates over every token in `a` (the longer sequence).
- Inner loop iterates over every token in `b` with 1-based indexing (`start=1`)
  so that `curr[0]` always stays 0 (base case: empty prefix of `b`).

```python
            if token_a == token_b:                               # Line 17
                curr[j] = prev[j - 1] + 1                       # Line 18
```

**Lines 17–18 — Match case:** When the two tokens are equal, extend the LCS
found up to the previous positions by 1. This is the classic DP recurrence:
`LCS(i, j) = LCS(i-1, j-1) + 1`.

```python
            else:                                                # Line 19
                curr[j] = max(prev[j], curr[j - 1])             # Line 20
```

**Lines 19–20 — No-match case:** Take the better of:
- `prev[j]` — skip `token_a` (use the LCS up to previous row, same column).
- `curr[j-1]` — skip `token_b` (use the LCS already computed for the current
  row, previous column).

```python
        prev, curr = curr, [0] * (m + 1)                        # Line 21
```

**Line 21 — Row swap:** After finishing one full inner pass, the current row
becomes the previous row for the next iteration. A fresh zero-filled list is
allocated for the new current row.

```python
    return prev[m]                                               # Line 23
```

**Line 23 — Return:** After all outer iterations complete, `prev` holds the
last fully computed row. The answer sits at index `m` (full length of `b`).

> **Time complexity:** O(n * m) where n = len(a), m = len(b).
> **Space complexity:** O(min(n, m)) thanks to the two-row optimisation.

---

### Function `compute_lcs` (Lines 26–36)

```python
def compute_lcs(
    query_tokens: list[str],
    candidate_tokens: list[str],
    query_id: str,
    candidate_id: str
) -> LCSResult:                                                  # Line 26
```

**Line 26 — Signature:** Public function. Takes the token lists for two
documents plus their identifiers, and returns a structured `LCSResult`.

```python
    length = _lcs_length(query_tokens, candidate_tokens)         # Line 27
```

**Line 27:** Delegates to the private DP function to get the raw LCS length.

```python
    min_len = min(len(query_tokens), len(candidate_tokens))      # Line 28
    coverage = length / min_len if min_len else 0.0              # Line 29
```

**Lines 28–29 — Coverage calculation:**
- `min_len`: the length of the shorter document. Used as the denominator so
  that coverage is relative to the smaller document (a value of 1.0 means the
  shorter document is entirely a subsequence of the longer one).
- Guard against division by zero: if either document is empty, coverage = 0.

```python
    return LCSResult(
        query_id=query_id,
        candidate_id=candidate_id,
        length=length,
        coverage=coverage,
    )                                                            # Lines 31–36
```

**Lines 31–36:** Constructs and returns the immutable result tuple.

---

## 5. File 3 — `ngram_overlap.py`

> **File path:** `core/detection/syntax/ngram_overlap.py` — 30 lines
>
> Computes **set-based overlap metrics** (precision, recall, F1) between two
> documents' n-gram shingle sets.

### Full Source with Annotations

```python
from .._types import NGramOverlapResult                          # Line 1
from ...features.text_features._types import NgramResult         # Line 2
```

**Line 1:** Imports the result type from `core/detection/_types.py`.

**Line 2:** Imports `NgramResult` from `core/features/text_features/_types.py`.
A `NgramResult` is a `NamedTuple` containing:
- `shingles: set[tuple[str, ...]]` — the set of n-gram tuples.
- `n: int` — the n-gram size (e.g. 3 for trigrams).

---

### Function `compute_ngram_overlap` (Lines 5–29)

```python
def compute_ngram_overlap(
    query: NgramResult,
    candidate: NgramResult,
    query_id: str,
    candidate_id: str
) -> NGramOverlapResult:                                         # Line 5
```

**Line 5 — Signature:** Takes two `NgramResult` objects (each carrying a shingle
set) and their IDs. Returns an `NGramOverlapResult`.

```python
    q_set = query.shingles                                       # Line 6
    c_set = candidate.shingles                                   # Line 7
```

**Lines 6–7:** Extract the shingle sets for convenience. Each shingle is a
`tuple[str, ...]`, e.g. `("the", "quick", "brown")` for a 3-gram.

```python
    if not q_set and not c_set:                                  # Line 9
        return NGramOverlapResult(
            query_id=query_id,
            candidate_id=candidate_id,
            precision=1.0,
            recall=1.0,
            f1=1.0,
        )                                                        # Lines 10–16
```

**Lines 9–16 — Both-empty edge case:** If both documents produced zero
shingles (e.g. both are empty or too short to form any n-gram), they are
considered **identical** with perfect scores (1.0). This avoids a 0/0 division
and matches the mathematical convention that two empty sets have a Jaccard
similarity of 1.

```python
    matched = len(q_set & c_set)                                 # Line 18
```

**Line 18 — Set intersection:** Python's `&` operator on two `set` objects
returns their intersection. `matched` is the count of shingles present in
**both** documents.

```python
    precision = matched / len(q_set) if q_set else 0.0           # Line 19
```

**Line 19 — Precision:** "Of the query's shingles, how many were found in the
candidate?" Guards against an empty query set.

```python
    recall = matched / len(c_set) if c_set else 0.0              # Line 20
```

**Line 20 — Recall:** "Of the candidate's shingles, how many were found in the
query?" Guards against an empty candidate set.

```python
    f1 = (2 * precision * recall / (precision + recall)) if (precision + recall) else 0.0
                                                                 # Line 21
```

**Line 21 — F1 score:** The harmonic mean of precision and recall:
`F1 = 2PR / (P + R)`. If both are zero, F1 is zero (avoids division by zero).

```python
    return NGramOverlapResult(
        query_id=query_id,
        candidate_id=candidate_id,
        precision=precision,
        recall=recall,
        f1=f1,
    )                                                            # Lines 23–29
```

**Lines 23–29:** Packs all computed metrics into the result tuple.

---

## 6. File 4 — `string_match.py`

> **File path:** `core/detection/syntax/string_match.py` — 63 lines
>
> The **orchestrator** module. It ties together N-gram overlap and LCS into a
> single detection pipeline and provides three public entry points.

### Imports (Lines 1–4)

```python
from .._types import StringMatchResult                           # Line 1
from ...features.text_features._types import TextFeatures        # Line 2
from .ngram_overlap import compute_ngram_overlap                 # Line 3
from .lcs import compute_lcs                                     # Line 4
```

| Line | Import | Purpose |
|------|--------|---------|
| 1 | `StringMatchResult` | The composite result type this module returns. |
| 2 | `TextFeatures` | The input type — a bundle of all extracted features for one document (tfidf, ngrams, embedding, file_path, lang_code). |
| 3 | `compute_ngram_overlap` | The N-gram overlap function from this package. |
| 4 | `compute_lcs` | The LCS function from this package. |

---

### Helper `_tokens_from_shingles` (Lines 10–18)

```python
def _tokens_from_shingles(shingles: set[tuple[str, ...]]) -> list[str]:   # Line 10
    seen: set[str] = set()                                                # Line 11
    tokens: list[str] = []                                                # Line 12
    for shingle in sorted(shingles):                                      # Line 13
        for token in shingle:                                             # Line 14
            if token not in seen:                                         # Line 15
                seen.add(token)                                           # Line 16
                tokens.append(token)                                      # Line 17
    return tokens                                                         # Line 18
```

**Purpose:** Converts a **set of n-gram tuples** into a **flat, deduplicated,
ordered list of tokens** suitable for the LCS algorithm.

| Line | Explanation |
|------|-------------|
| 10 | Private helper. Input: the shingle set from an `NgramResult`. Output: ordered token list. |
| 11 | `seen` — a set that tracks which tokens have already been added, ensuring no duplicates. |
| 12 | `tokens` — the output list, preserving insertion order. |
| 13 | `sorted(shingles)` — sorts the shingle tuples lexicographically. This guarantees **deterministic ordering** because Python sets are unordered. Without sorting, the same shingle set could produce different token orders on different runs, leading to inconsistent LCS results. |
| 14 | Iterates over every token inside the current shingle tuple. |
| 15–16 | If the token hasn't been seen before, mark it as seen and... |
| 17 | ...append it to the output list. |
| 18 | Return the deduplicated, deterministically ordered token list. |

> **Why deduplicate?** Shingles overlap: the 3-grams `("a","b","c")` and
> `("b","c","d")` share tokens `"b"` and `"c"`. Without deduplication the
> LCS would count those tokens multiple times, inflating the score.

---

### Function `compare_pair` (Lines 21–40)

```python
def compare_pair(
    query: TextFeatures,
    candidate: TextFeatures
) -> StringMatchResult:                                          # Line 21
```

**Line 21 — Signature:** Compares **one pair** of documents. This is the
core building block used by the other two public functions.

```python
    ngram_result = compute_ngram_overlap(
        query.ngrams, candidate.ngrams,
        query.file_path, candidate.file_path,
    )                                                            # Lines 23–26
```

**Lines 23–26 — N-gram overlap step:**
- Passes `query.ngrams` and `candidate.ngrams` to the overlap calculator.

```python
    lcs_result = compute_lcs(
        _tokens_from_shingles(query.ngrams.shingles),
        _tokens_from_shingles(candidate.ngrams.shingles),
        query.file_path, candidate.file_path,
    )                                                            # Lines 27–31
```

**Lines 27–31 — LCS step:**
- Converts each document’s shingle set into a flat token list via the
  `_tokens_from_shingles` helper.
- Computes the LCS length and coverage between those token lists.
- Returns an `LCSResult`.

```python
    return StringMatchResult(
        query_id=query.file_path,
        candidate_id=candidate.file_path,
        ngram_overlap=ngram_result,
        lcs=lcs_result,
    )                                                            # Lines 32–37
```

**Lines 32–37:** Assembles and returns the composite result, nesting both
sub-results so that the downstream `score` layer has access to all raw metrics.

---

### Function `query_string_match` (Lines 40–47)

```python
def query_string_match(
    query: TextFeatures,
    candidates: list[TextFeatures],
) -> list[StringMatchResult]:                                    # Line 40
```

**Line 40 — Signature:** **One-to-many** comparison. Takes a single query
document and a list of candidates. Returns all results unfiltered —
**thresholding and ranking are done in the `score` layer**.

```python
    results = []                                                 # Line 41
    for cand in candidates:                                      # Line 42
        if cand.file_path == query.file_path:                    # Line 43
            continue                                             # Line 44
```

**Lines 41–44:**
- Initialises an empty results list.
- Iterates over every candidate.
- **Self-comparison guard** (Line 43): Skips the candidate if its file path
  matches the query’s. This prevents a document from being compared against
  itself.

```python
        result = compare_pair(query, cand)                       # Line 45
        results.append(result)                                   # Line 46
```

**Lines 45–46:**
- Compares the query against the current candidate.
- Appends the result unconditionally — no filtering is applied.

```python
    return results                                               # Line 47
```

**Line 47:** Returns all results. Sorting and filtering are handled by the
downstream `core.score` layer.

---

### Function `all_pairs_string_match` (Lines 50–57)

```python
def all_pairs_string_match(
    docs: list[TextFeatures],
) -> list[StringMatchResult]:                                    # Line 50
```

**Line 50 — Signature:** **All-pairs** comparison. Takes a full corpus and
compares every unique pair. Useful for batch plagiarism sweeps. Returns all
results unfiltered.

```python
    results = []                                                 # Line 51
    n = len(docs)                                                # Line 52
    for i in range(n):                                           # Line 53
        for j in range(i + 1, n):                                # Line 54
```

**Lines 51–54 — Upper-triangle loop:** The nested loop uses `j = i+1..n-1` so
that each pair `(docs[i], docs[j])` is compared **exactly once**. This avoids:
- Self-comparisons (`i == j`).
- Duplicate comparisons (`(i,j)` and `(j,i)`).

Total comparisons: `n * (n-1) / 2`.

```python
            result = compare_pair(docs[i], docs[j])              # Line 55
            results.append(result)                               # Line 56
```

**Lines 55–56:** Compare and append unconditionally.

```python
    return results                                               # Line 57
```

**Line 57:** Returns all results. Sorting, ranking, and thresholding are
handled by the downstream `core.score` layer.

---

## 7. Configuration Constants

These constants are defined in `config.py` at the project root and are
referenced by the syntax package:

| Constant | Value | Used In | Purpose |
|----------|-------|---------|---------|
| `DEFAULT_NGRAM` | `3` | Feature extraction (upstream) | The n-gram size used to build shingle sets. Not directly used in this package but determines the shingles this package consumes. |

> **Note:** Scoring constants (`DEFAULT_STRING_MATCH_THRESHOLD`,
> `DEFAULT_NGRAM_WEIGHT`, `DEFAULT_LCS_WEIGHT`) have been removed from the
> detection layer. They now belong to the dedicated `core.score` layer.

---

## 8. Data Flow Diagram

```
                    TextFeatures (query)
                    TextFeatures (candidate)
                            |
                            v
                    +-----------------+
                    |  compare_pair() |
                    +-----------------+
                     /              \
                    v                v
    +-------------------------+   +---------------------------+
    | compute_ngram_overlap() |   | _tokens_from_shingles()   |
    | (set intersection on    |   | (flatten shingles to      |
    |  shingle sets)          |   |  ordered token list)      |
    +-------------------------+   +---------------------------+
              |                              |
              v                              v
    +------------------+          +---------------------+
    | NGramOverlapResult|         | compute_lcs()       |
    | precision         |         |   -> _lcs_length()  |
    | recall            |         |      (DP algorithm) |
    | f1                |         +---------------------+
    +------------------+                    |
              |                              v
              |                   +------------------+
              |                   | LCSResult        |
              |                   | length           |
              |                   | coverage         |
              |                   +------------------+
              |                              |
              v                              v
            +----------------------------------+
            |    StringMatchResult              |
            |  (bundles both sub-results)       |
            +----------------------------------+
                          |
                          v
              +---------------------+
              |   core.score layer  |
              | (fusion, threshold, |
              |  ranking)           |
              +---------------------+
```

### End-to-end flow

1. **Input:** Two `TextFeatures` objects (produced by the upstream
   `core.features.text_features` pipeline).
2. **N-gram branch:** The shingle sets are intersected to compute precision,
   recall, and F1.
3. **LCS branch:** The shingle sets are flattened into ordered token lists,
   then the classic DP algorithm finds the longest common subsequence and
   normalises it into a coverage ratio.
4. **Output:** A `StringMatchResult` carrying both sub-results, ready for
   the `core.score` layer to perform final fusion, thresholding, and ranking.

---

> **End of Walkthrough**
