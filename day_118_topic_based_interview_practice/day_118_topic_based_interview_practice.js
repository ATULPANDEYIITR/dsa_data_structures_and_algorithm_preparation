"use strict";
// Day 118: interview question distribution and six-dimension scoring rubric.
const BANK={
 "Arrays":["Two Sum","Maximum Subarray","Product of Array Except Self","Search in Rotated Sorted Array","Subarray Sum Equals K"],
 "Strings":["Valid Anagram","Longest Substring Without Repeating Characters","Group Anagrams","Minimum Window Substring","Longest Palindromic Substring"],
 "Linked Lists":["Reverse Linked List","Linked List Cycle","Merge Two Sorted Lists","Remove Nth Node From End"],
 "Stack and Queue":["Valid Parentheses","Min Stack","Daily Temperatures","Sliding Window Maximum"],
 "Hashing":["LRU Cache","Top K Frequent Elements","Longest Consecutive Sequence","First Unique Character"],
 "Trees":["Maximum Depth of Binary Tree","Binary Tree Level Order Traversal","Diameter of Binary Tree","Lowest Common Ancestor","Serialize and Deserialize Binary Tree"],
 "Binary Search Trees":["Validate Binary Search Tree","Kth Smallest Element in a BST","Delete Node in a BST"],
 "Heap":["Kth Largest Element","Merge K Sorted Lists","Find Median from Data Stream"],
 "Graphs":["Number of Islands","Clone Graph","Course Schedule","Network Delay Time","Redundant Connection"],
 "Greedy":["Maximum Number of Non-overlapping Intervals","Jump Game","Gas Station"],
 "Dynamic Programming":["Climbing Stairs","House Robber","Coin Change","Longest Common Subsequence","Edit Distance"]
};
const DIMENSIONS=["understanding","approach","correctness","complexity","edge_cases","communication"];
function evaluate(scores){
 if(!scores||DIMENSIONS.some(k=>!Number.isInteger(scores[k])||scores[k]<0||scores[k]>4))throw new RangeError("provide six integer scores from 0 to 4");
 const total=DIMENSIONS.reduce((s,k)=>s+scores[k],0);
 return {total,maximum:24,percentage:Math.round(total/24*1000)/10,targetMet:total>=18};
}
const count=Object.values(BANK).reduce((s,a)=>s+a.length,0);
console.assert(count===46&&Object.keys(BANK).length===11);
const sample=evaluate({understanding:4,approach:3,correctness:3,complexity:3,edge_cases:2,communication:3});
console.assert(sample.total===18&&sample.targetMet);
for(const [topic,questions] of Object.entries(BANK))console.log(topic+": "+questions.length+" questions");
console.log("Total:",count,"Sample score:",sample);
console.log("All Day 118 checks passed.");
