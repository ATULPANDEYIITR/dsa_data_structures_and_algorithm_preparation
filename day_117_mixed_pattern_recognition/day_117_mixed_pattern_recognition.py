#!/usr/bin/env python3
"""Day 117: mixed practice - classify the likely pattern before choosing an implementation."""
from collections import deque
from math import inf

PATTERN_RULES = [
    (("pair", "sum equals", "complement"), "Hash map / Two Sum"),
    (("sorted", "first position", "minimum feasible", "maximum feasible"), "Binary search"),
    (("longest substring", "contiguous window", "shortest subarray"), "Sliding window"),
    (("unweighted shortest path", "fewest edges", "level by level"), "BFS"),
    (("minimum number of coins", "minimum cost with repeated choices"), "Dynamic programming"),
    (("next greater", "next smaller", "nearest greater"), "Monotonic stack"),
    (("prefix query", "point update", "range sum"), "Fenwick Tree / Segment Tree"),
]

def classify_problem(description):
    text=description.lower()
    matches=[]
    for clues,pattern in PATTERN_RULES:
        if any(clue in text for clue in clues):matches.append(pattern)
    return matches or ["No confident match: derive constraints and build a brute-force baseline."]

def two_sum(values,target):
    seen={}
    for i,v in enumerate(values):
        if target-v in seen:return seen[target-v],i
        seen[v]=i
    return None

def lower_bound(values,target):
    l,r=0,len(values)
    while l<r:
        m=(l+r)//2
        if values[m]<target:l=m+1
        else:r=m
    return l

def bfs_distances(graph,start):
    d=[-1]*len(graph);d[start]=0;q=deque([start])
    while q:
        u=q.popleft()
        for v in graph[u]:
            if d[v]==-1:d[v]=d[u]+1;q.append(v)
    return d

def min_coins(coins,amount):
    dp=[inf]*(amount+1);dp[0]=0
    for x in range(1,amount+1):
        for c in coins:
            if 0<c<=x:dp[x]=min(dp[x],dp[x-c]+1)
    return -1 if dp[amount]==inf else int(dp[amount])

def main():
    assert classify_problem("Find a pair whose sum equals target")[0]=="Hash map / Two Sum"
    assert two_sum([4,7,1,9],8)==(1,2)
    assert lower_bound([1,3,3,5],3)==1
    assert bfs_distances([[1],[0,2],[1],[]],0)==[0,1,2,-1]
    assert min_coins([1,3,4],6)==2
    print("Pattern suggestion:",classify_problem("Find the unweighted shortest path with fewest edges"))
    print("Two Sum:",two_sum([4,7,1,9],8),"Lower bound:",lower_bound([1,3,3,5],3))
    print("All Day 117 checks passed.")
if __name__=="__main__":main()
