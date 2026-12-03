from datasketch import MinHashLSH, MinHash

from .._types import MinHashSignature
from config import MIN_HASH_NUM_PERM

class LSHIndex:
    def __init__(self, threshold: float = 0.5, num_perm: int = MIN_HASH_NUM_PERM):
        self.threshold = threshold
        self.num_perm = num_perm
        self._index = MinHashLSH(threshold=threshold, num_perm=num_perm)
        self._signatures: dict[str, MinHashSignature] = {}
    
    def insert(self, sig: MinHashSignature):
        if sig.doc_id not in self._signatures:
            self._index.insert(sig.doc_id, sig.minhash)
            self._signatures[sig.doc_id] = sig

    def query(self, sig:MinHashSignature)->list[str]:
        candidates = self._index.query(sig.minhash)
        return [c for c in candidates if c != sig.doc_id]
    
    def get_signature(self, doc_id: str)->MinHashSignature|None:
        return self._signatures.get(doc_id)

    def __len__(self)->int:
        return len(self._signatures)

        
