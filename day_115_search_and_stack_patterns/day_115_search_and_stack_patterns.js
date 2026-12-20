"use strict";
// Day 115: binary search, binary search on answer, monotonic stack and frequency ranking.
function lowerBound(a,target){let l=0,r=a.length;while(l<r){const m=l+Math.floor((r-l)/2);if(a[m]<target)l=m+1;else r=m;}return l;}
function minimumRate(piles,hours){
    if(!Number.isInteger(hours)||hours<0||piles.some(p=>!Number.isInteger(p)||p<=0))throw new RangeError("invalid piles or hours");
    if(!piles.length)return 0;if(hours<piles.length)return -1;
    const feasible=rate=>piles.reduce((sum,p)=>sum+Math.ceil(p/rate),0)<=hours;
    let l=1,r=Math.max(...piles);while(l<r){const m=l+Math.floor((r-l)/2);if(feasible(m))r=m;else l=m+1;}return l;
}
function nextGreater(a){const out=Array(a.length).fill(-1),stack=[];for(let i=0;i<a.length;i++){while(stack.length&&a[stack[stack.length-1]]<a[i])out[stack.pop()]=a[i];stack.push(i);}return out;}
function topKFrequent(a,k){
    if(!Number.isInteger(k)||k<0)throw new RangeError("k must be non-negative");
    const counts=new Map();for(const v of a)counts.set(v,(counts.get(v)||0)+1);
    return [...counts.keys()].sort((x,y)=>counts.get(y)-counts.get(x)||x-y).slice(0,k);
}
console.assert(lowerBound([1,2,2,4,7],2)===1&&lowerBound([1,2,4],3)===2);
console.assert(minimumRate([3,6,7,11],8)===4&&minimumRate([3,6],1)===-1);
console.assert(JSON.stringify(nextGreater([2,1,2,4,3]))==="[4,2,4,-1,-1]");
console.assert(JSON.stringify(topKFrequent([1,1,1,2,2,3],2))==="[1,2]");
console.log("Minimum rate:",minimumRate([3,6,7,11],8),"Next greater:",nextGreater([2,1,2,4,3]));
console.log("All Day 115 checks passed.");
