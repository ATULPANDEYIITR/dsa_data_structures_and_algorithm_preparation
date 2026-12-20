"use strict";
// Day 114: array and string patterns. JavaScript strings are traversed by UTF-16 code point iteration.
function twoSum(values,target){
    const seen=new Map();
    for(let i=0;i<values.length;i++){const need=target-values[i];if(seen.has(need))return [seen.get(need),i];seen.set(values[i],i);}
    return null;
}
function longestUniqueSubstring(text){
    const last=new Map();let left=0,bestStart=0,bestLength=0;
    const chars=Array.from(text);
    for(let right=0;right<chars.length;right++){
        const ch=chars[right];if(last.has(ch)&&last.get(ch)>=left)left=last.get(ch)+1;
        last.set(ch,right);const len=right-left+1;
        if(len>bestLength){bestStart=left;bestLength=len;}
    }
    return {length:bestLength,substring:chars.slice(bestStart,bestStart+bestLength).join("")};
}
function minSubarrayLength(target,values){
    if(!Number.isFinite(target)||target<=0||values.some(v=>!Number.isFinite(v)||v<=0))throw new RangeError("target and values must be positive");
    let left=0,sum=0,best=values.length+1;
    for(let right=0;right<values.length;right++){sum+=values[right];while(sum>=target){best=Math.min(best,right-left+1);sum-=values[left++];}}
    return best===values.length+1?0:best;
}
console.assert(JSON.stringify(twoSum([2,7,11,15],9))==="[0,1]"&&twoSum([1,2],9)===null);
console.assert(longestUniqueSubstring("abcabcbb").length===3&&longestUniqueSubstring("").length===0);
console.assert(minSubarrayLength(7,[2,3,1,2,4,3])===2&&minSubarrayLength(100,[1,2,3])===0);
console.log("Two-sum:",twoSum([2,7,11,15],9));
console.log("Longest unique:",longestUniqueSubstring("pwwkew"));
console.log("All Day 114 checks passed.");
