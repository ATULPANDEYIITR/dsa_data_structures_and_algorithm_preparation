#!/usr/bin/env python3
"""Day 118: topic-based interview bank and consistent evaluation rubric."""
QUESTION_BANK = {
    "Arrays": ["Two Sum","Maximum Subarray","Product of Array Except Self","Search in Rotated Sorted Array","Subarray Sum Equals K"],
    "Strings": ["Valid Anagram","Longest Substring Without Repeating Characters","Group Anagrams","Minimum Window Substring","Longest Palindromic Substring"],
    "Linked Lists": ["Reverse Linked List","Linked List Cycle","Merge Two Sorted Lists","Remove Nth Node From End"],
    "Stack and Queue": ["Valid Parentheses","Min Stack","Daily Temperatures","Sliding Window Maximum"],
    "Hashing": ["LRU Cache","Top K Frequent Elements","Longest Consecutive Sequence","First Unique Character"],
    "Trees": ["Maximum Depth of Binary Tree","Binary Tree Level Order Traversal","Diameter of Binary Tree","Lowest Common Ancestor","Serialize and Deserialize Binary Tree"],
    "Binary Search Trees": ["Validate Binary Search Tree","Kth Smallest Element in a BST","Delete Node in a BST"],
    "Heap": ["Kth Largest Element","Merge K Sorted Lists","Find Median from Data Stream"],
    "Graphs": ["Number of Islands","Clone Graph","Course Schedule","Network Delay Time","Redundant Connection"],
    "Greedy": ["Maximum Number of Non-overlapping Intervals","Jump Game","Gas Station"],
    "Dynamic Programming": ["Climbing Stairs","House Robber","Coin Change","Longest Common Subsequence","Edit Distance"],
}
DIMENSIONS = ("understanding","approach","correctness","complexity","edge_cases","communication")

def evaluate(scores):
    """Each of six dimensions is scored 0..4; 18/24 is a practice target."""
    if set(scores) != set(DIMENSIONS): raise ValueError("provide all six rubric dimensions")
    if any(not isinstance(scores[k], int) or not 0 <= scores[k] <= 4 for k in DIMENSIONS):
        raise ValueError("each rubric score must be an integer from 0 to 4")
    total=sum(scores.values())
    return {"total":total,"maximum":24,"percentage":round(total/24*100,1),"target_met":total>=18}

def main():
    total=sum(map(len,QUESTION_BANK.values()))
    assert total==46 and len(QUESTION_BANK)==11
    sample={"understanding":4,"approach":3,"correctness":3,"complexity":3,"edge_cases":2,"communication":3}
    result=evaluate(sample);assert result["total"]==18 and result["target_met"]
    for topic,questions in QUESTION_BANK.items():print(f"{topic}: {len(questions)} questions")
    print("Total questions:",total)
    print("Sample score:",result)
    print("All Day 118 checks passed.")

if __name__=="__main__":main()
