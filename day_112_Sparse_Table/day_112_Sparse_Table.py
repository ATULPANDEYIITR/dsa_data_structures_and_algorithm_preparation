#!/usr/bin/env python3
"""Sparse Table: O(n log n) preprocessing and O(1) static range-minimum queries."""
class SparseTable:
    def __init__(self,values):
        self.n=len(values);self.logs=[0]*(self.n+1);self.table=[]
        for i in range(2,self.n+1):self.logs[i]=self.logs[i//2]+1
        if self.n:
            self.table.append(list(values))
            k=1
            while (1<<k)<=self.n:
                half=1<<(k-1);span=1<<k;prev=self.table[k-1]
                self.table.append([min(prev[i],prev[i+half]) for i in range(self.n-span+1)])
                k+=1
    def query_min(self,l,r):
        if not 0<=l<=r<self.n:raise IndexError("invalid query range")
        length=r-l+1;k=self.logs[length];span=1<<k
        return min(self.table[k][l],self.table[k][r-span+1])
def main():
    st=SparseTable([7,2,3,0,5,10,3,12,18])
    assert st.query_min(0,4)==0 and st.query_min(1,6)==0
    assert st.query_min(5,7)==3 and st.query_min(8,8)==18
    print("Minimum in [5,7]:",st.query_min(5,7))
    print("All Day 112 checks passed.")
if __name__=="__main__":main()
