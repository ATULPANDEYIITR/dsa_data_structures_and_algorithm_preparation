#!/usr/bin/env python3
"""Day 115: lower bound, binary search on answer, monotonic stack and top-K."""
from collections import Counter
import heapq

def lower_bound(values,target):
    """First index i with values[i] >= target; values must be sorted."""
    left,right=0,len(values)
    while left<right:
        mid=left+(right-left)//2
        if values[mid]<target:left=mid+1
        else:right=mid
    return left

def minimum_rate(piles,hours):
    """Minimum integer processing rate that completes positive piles within hours."""
    if hours<0 or any(p<=0 for p in piles):raise ValueError("hours and piles must be valid")
    if not piles:return 0
    if hours<len(piles):return -1
    def feasible(rate):return sum((p+rate-1)//rate for p in piles)<=hours
    left,right=1,max(piles)
    while left<right:
        mid=(left+right)//2
        if feasible(mid):right=mid
        else:left=mid+1
    return left

def next_greater(values):
    """For each position, return the first strictly greater value to its right, else -1."""
    answer=[-1]*len(values);stack=[]
    for i,value in enumerate(values):
        while stack and values[stack[-1]]<value:answer[stack.pop()]=value
        stack.append(i)
    return answer

def top_k_frequent(values,k):
    if k<0:raise ValueError("k must be non-negative")
    counts=Counter(values)
    # Deterministic tie-break: larger frequency first, then smaller value.
    return sorted(counts,key=lambda x:(-counts[x],x))[:k]

def main():
    assert lower_bound([1,2,2,4,7],2)==1 and lower_bound([1,2,4],3)==2
    assert minimum_rate([3,6,7,11],8)==4 and minimum_rate([3,6],1)==-1
    assert next_greater([2,1,2,4,3])==[4,2,4,-1,-1]
    assert top_k_frequent([1,1,1,2,2,3],2)==[1,2]
    print("Minimum feasible rate:",minimum_rate([3,6,7,11],8))
    print("Next greater:",next_greater([2,1,2,4,3]))
    print("Top frequent:",top_k_frequent([1,1,1,2,2,3],2))
    print("All Day 115 checks passed.")
if __name__=="__main__":main()
