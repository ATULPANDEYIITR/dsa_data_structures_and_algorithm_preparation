#!/usr/bin/env python3
"""Day 113: DSU + coordinate compression + Fenwick Tree inversion counting."""
class DSU:
    def __init__(self,n):
        self.parent=list(range(n));self.size=[1]*n;self.components=n
    def find(self,x):
        if not 0<=x<len(self.parent):raise IndexError("vertex out of range")
        while x!=self.parent[x]:
            self.parent[x]=self.parent[self.parent[x]];x=self.parent[x]
        return x
    def union(self,a,b):
        a=self.find(a);b=self.find(b)
        if a==b:return False
        if self.size[a]<self.size[b]:a,b=b,a
        self.parent[b]=a;self.size[a]+=self.size[b];self.components-=1
        return True
    def connected(self,a,b):return self.find(a)==self.find(b)

class Fenwick:
    def __init__(self,n):self.bit=[0]*(n+1)
    def add(self,i,v):
        while i<len(self.bit):self.bit[i]+=v;i+=i&-i
    def prefix(self,i):
        total=0
        while i:total+=self.bit[i];i-=i&-i
        return total

def count_inversions(values):
    """Count pairs i<j with values[i]>values[j] in O(n log n)."""
    ordered=sorted(set(values));rank={v:i+1 for i,v in enumerate(ordered)}
    bit=Fenwick(len(ordered));answer=0
    for seen,value in enumerate(values):
        r=rank[value]
        answer+=seen-bit.prefix(r)  # prior values strictly larger than this value
        bit.add(r,1)
    return answer

def main():
    d=DSU(5);d.union(0,1);d.union(1,2)
    assert d.connected(0,2) and not d.connected(0,4) and d.components==3
    assert count_inversions([2,4,1,3,5])==3
    assert count_inversions([1,1,1])==0
    print("Connected components:",d.components)
    print("Inversions:",count_inversions([2,4,1,3,5]))
    print("All Day 113 checks passed.")
if __name__=="__main__":main()
