#!/usr/bin/env python3
"""Day 114: identify two pointers, sliding window, prefix/hash and frequency patterns."""
from typing import List, Optional, Tuple

def two_sum(values: List[int], target: int) -> Optional[Tuple[int,int]]:
    """Return zero-based indices of one pair in expected O(n) time."""
    seen={}
    for i,value in enumerate(values):
        needed=target-value
        if needed in seen:return seen[needed],i
        seen[value]=i
    return None

def longest_unique_substring(text: str) -> Tuple[int,str]:
    """Sliding window with last-seen positions; supports arbitrary Python characters."""
    last_seen={};left=0;best_start=0;best_length=0
    for right,ch in enumerate(text):
        if ch in last_seen and last_seen[ch]>=left:left=last_seen[ch]+1
        last_seen[ch]=right
        length=right-left+1
        if length>best_length:best_start,best_length=left,length
    return best_length,text[best_start:best_start+best_length]

def min_subarray_length(target: int, values: List[int]) -> int:
    """Smallest positive-length window with sum >= target; values must be positive."""
    if target<=0 or any(value<=0 for value in values):
        raise ValueError("target and all array values must be positive")
    left=0;running=0;answer=len(values)+1
    for right,value in enumerate(values):
        running+=value
        while running>=target:
            answer=min(answer,right-left+1)
            running-=values[left];left+=1
    return 0 if answer==len(values)+1 else answer

def main():
    assert two_sum([2,7,11,15],9)==(0,1)
    assert two_sum([1,2],9) is None
    assert longest_unique_substring("abcabcbb")== (3,"abc")
    assert longest_unique_substring("")==(0,"")
    assert min_subarray_length(7,[2,3,1,2,4,3])==2
    assert min_subarray_length(100,[1,2,3])==0
    print("Two-sum indices:",two_sum([2,7,11,15],9))
    print("Longest unique window:",longest_unique_substring("pwwkew"))
    print("Minimum window length:",min_subarray_length(7,[2,3,1,2,4,3]))
    print("All Day 114 checks passed.")
if __name__=="__main__":main()
