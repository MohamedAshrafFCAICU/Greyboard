from datasketch import MinHash

from config import MIN_HASH_NUM_PERM
from ...features.text_features._types import NgramResult  # canonical; TokenNgramResult is an alias
from .._types import MinHashSignature


                
def _shingle_to_bytes(shingle: tuple[str, ...])->bytes:
    
    return "\x00".join(shingle).encode("utf-8")

def build_minhash(ngram: NgramResult, num_perm: int=MIN_HASH_NUM_PERM)->MinHash:
    
    m = MinHash(num_perm)
    for shingle in ngram.shingles:
        m.update(_shingle_to_bytes(shingle))
    return m

def compute_minhash_signature(ngram: NgramResult, doc_id: str, num_perm: int=MIN_HASH_NUM_PERM)->MinHashSignature:
    
    return MinHashSignature(
        minhash=build_minhash(ngram, num_perm),
        doc_id=doc_id
    )

def estimate_jaccard(sig_a: MinHashSignature, sig_b: MinHashSignature)->float:
    
    return sig_a.minhash.jaccard(sig_b.minhash)