#!/usr/bin/env python3
"""Fenwick Tree: point additions and prefix/range sums; positions are 1-based."""
class FenwickTree:
    def __init__(self, values):
        self.n=len(values); self.bit=[0]*(self.n+1)
        for i,v in enumerate(values,1): self.add(i,v)
    def add(self,i,delta):
        if not 1<=i<=self.n: raise IndexError("index must be in 1..n")
        while i<=self.n: self.bit[i]+=delta; i+=i&-i
    def prefix_sum(self,i):
        if not 0<=i<=self.n: raise IndexError("prefix index must be in 0..n")
        total=0
        while i: total+=self.bit[i]; i-=i&-i
        return total
    def range_sum(self,l,r):
        if not 1<=l<=r<=self.n: raise IndexError("invalid inclusive range")
        return self.prefix_sum(r)-self.prefix_sum(l-1)
def main():
    bit=FenwickTree([2,1,5,3,4])
    assert bit.prefix_sum(3)==8 and bit.range_sum(2,4)==9
    bit.add(3,5)
    assert bit.range_sum(2,4)==14 and bit.prefix_sum(5)==20
    print("Updated range [2,4]:",bit.range_sum(2,4))
    print("All Day 111 checks passed.")
if __name__=="__main__": main()
