"use strict";
// Day 117: lightweight clue matching plus tested representatives from mixed topics.
const RULES=[
    {words:["pair","sum equals","complement"],pattern:"Hash map / Two Sum"},
    {words:["sorted","first position","minimum feasible","maximum feasible"],pattern:"Binary search"},
    {words:["longest substring","contiguous window","shortest subarray"],pattern:"Sliding window"},
    {words:["unweighted shortest path","fewest edges","level by level"],pattern:"BFS"},
    {words:["minimum number of coins","minimum cost with repeated choices"],pattern:"Dynamic programming"},
    {words:["next greater","next smaller","nearest greater"],pattern:"Monotonic stack"},
    {words:["prefix query","point update","range sum"],pattern:"Fenwick Tree / Segment Tree"}
];
function classifyProblem(description){
    const text=description.toLowerCase(),matches=RULES.filter(r=>r.words.some(w=>text.includes(w))).map(r=>r.pattern);
    return matches.length?matches:["No confident match: derive constraints and start with brute force."];
}
function twoSum(a,target){const seen=new Map();for(let i=0;i<a.length;i++){const need=target-a[i];if(seen.has(need))return [seen.get(need),i];seen.set(a[i],i);}return null;}
function lowerBound(a,target){let l=0,r=a.length;while(l<r){const m=l+Math.floor((r-l)/2);if(a[m]<target)l=m+1;else r=m;}return l;}
function bfsDistances(g,start){const d=Array(g.length).fill(-1),q=[start];d[start]=0;for(let h=0;h<q.length;h++){const u=q[h];for(const v of g[u])if(d[v]===-1){d[v]=d[u]+1;q.push(v);}}return d;}
function minCoins(coins,amount){const dp=Array(amount+1).fill(Infinity);dp[0]=0;for(let x=1;x<=amount;x++)for(const c of coins)if(c>0&&c<=x)dp[x]=Math.min(dp[x],dp[x-c]+1);return Number.isFinite(dp[amount])?dp[amount]:-1;}
console.assert(classifyProblem("Find a pair whose sum equals target")[0]==="Hash map / Two Sum");
console.assert(JSON.stringify(twoSum([4,7,1,9],8))==="[1,2]"&&lowerBound([1,3,3,5],3)===1);
console.assert(JSON.stringify(bfsDistances([[1],[0,2],[1],[]],0))==="[0,1,2,-1]"&&minCoins([1,3,4],6)===2);
console.log("Pattern suggestion:",classifyProblem("Find the unweighted shortest path with fewest edges"));
console.log("All Day 117 checks passed.");
