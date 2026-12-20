#!/usr/bin/env python3
"""Day 116: BFS, DFS, Kahn topological sort and recursive subset generation."""
from collections import deque
from typing import List, Tuple

def validate_graph(graph):
    n=len(graph)
    for neighbours in graph:
        for v in neighbours:
            if not 0<=v<n:raise ValueError("edge endpoint outside graph")

def bfs_distances(graph,start):
    validate_graph(graph);n=len(graph)
    if not 0<=start<n:raise IndexError("start vertex out of range")
    distance=[-1]*n;distance[start]=0;queue=deque([start])
    while queue:
        u=queue.popleft()
        for v in graph[u]:
            if distance[v]==-1:distance[v]=distance[u]+1;queue.append(v)
    return distance

def dfs_order(graph,start):
    validate_graph(graph);n=len(graph)
    if not 0<=start<n:raise IndexError("start vertex out of range")
    visited=[False]*n;order=[];stack=[start]
    while stack:
        u=stack.pop()
        if visited[u]:continue
        visited[u]=True;order.append(u)
        for v in reversed(graph[u]):
            if not visited[v]:stack.append(v)
    return order

def topological_sort(graph):
    """Return a topological order for a directed acyclic graph; reject cycles."""
    validate_graph(graph);n=len(graph);indegree=[0]*n
    for neighbours in graph:
        for v in neighbours:indegree[v]+=1
    queue=deque(i for i,d in enumerate(indegree) if d==0);order=[]
    while queue:
        u=queue.popleft();order.append(u)
        for v in graph[u]:
            indegree[v]-=1
            if indegree[v]==0:queue.append(v)
    if len(order)!=n:raise ValueError("graph contains a directed cycle")
    return order

def subsets(values):
    """Generate all 2^n subsets using include/exclude backtracking."""
    result=[];current=[]
    def backtrack(index):
        if index==len(values):result.append(current.copy());return
        backtrack(index+1)
        current.append(values[index]);backtrack(index+1);current.pop()
    backtrack(0)
    return result

def main():
    graph=[[1,2],[0,3],[0,3],[1,2,4],[3],[]]
    assert bfs_distances(graph,0)==[0,1,1,2,3,-1]
    assert dfs_order(graph,0)[0]==0
    dag=[[1,2],[3],[3],[]];order=topological_sort(dag)
    position={v:i for i,v in enumerate(order)}
    assert all(position[u]<position[v] for u in range(4) for v in dag[u])
    assert len(subsets([1,2,3]))==8
    try:topological_sort([[1],[0]])
    except ValueError:pass
    else:raise AssertionError("cycle was not detected")
    print("BFS distances:",bfs_distances(graph,0))
    print("Topological order:",order)
    print("Subsets generated:",len(subsets([1,2,3])))
    print("All Day 116 checks passed.")
if __name__=="__main__":main()
