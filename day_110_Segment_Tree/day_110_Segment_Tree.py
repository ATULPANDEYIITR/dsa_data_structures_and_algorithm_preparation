#!/usr/bin/env python3
"""Day 110: Segment Tree for inclusive range sums and point assignment."""
class SegmentTree:
    def __init__(self, values):
        self.n=len(values); self.tree=[0]*(4*self.n) if self.n else []
        if self.n: self._build(1,0,self.n-1,values)
    def _build(self,p,l,r,a):
        if l==r: self.tree[p]=a[l]; return
        m=(l+r)//2; self._build(p*2,l,m,a); self._build(p*2+1,m+1,r,a)
        self.tree[p]=self.tree[p*2]+self.tree[p*2+1]
    def update(self,index,value):
        if not 0<=index<self.n: raise IndexError("invalid update index")
        self._update(1,0,self.n-1,index,value)
    def _update(self,p,l,r,i,v):
        if l==r: self.tree[p]=v; return
        m=(l+r)//2
        if i<=m: self._update(p*2,l,m,i,v)
        else: self._update(p*2+1,m+1,r,i,v)
        self.tree[p]=self.tree[p*2]+self.tree[p*2+1]
    def query(self,ql,qr):
        if not 0<=ql<=qr<self.n: raise IndexError("invalid inclusive query range")
        return self._query(1,0,self.n-1,ql,qr)
    def _query(self,p,l,r,ql,qr):
        if ql<=l and r<=qr: return self.tree[p]
        if r<ql or qr<l: return 0
        m=(l+r)//2
        return self._query(p*2,l,m,ql,qr)+self._query(p*2+1,m+1,r,ql,qr)

def main():
    t=SegmentTree([2,1,5,3,4,7])
    assert t.query(1,4)==13
    t.update(2,10)
    assert t.query(1,4)==18 and t.query(0,5)==27
    print("Updated range [1,4]:",t.query(1,4))
    print("All Day 110 checks passed.")
if __name__=="__main__": main()
