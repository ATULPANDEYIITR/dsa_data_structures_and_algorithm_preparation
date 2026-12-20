"use strict";
// Day 116: graph traversal and recursive subset generation.
function validateGraph(g){for(const row of g)for(const v of row)if(!Number.isInteger(v)||v<0||v>=g.length)throw new RangeError("invalid edge endpoint");}
function bfsDistances(g,start){
    validateGraph(g);if(start<0||start>=g.length)throw new RangeError("invalid start");
    const d=Array(g.length).fill(-1),q=[start];d[start]=0;
    for(let head=0;head<q.length;head++){const u=q[head];for(const v of g[u])if(d[v]===-1){d[v]=d[u]+1;q.push(v);}}
    return d;
}
function dfsOrder(g,start){
    validateGraph(g);if(start<0||start>=g.length)throw new RangeError("invalid start");
    const seen=Array(g.length).fill(false),out=[],stack=[start];
    while(stack.length){const u=stack.pop();if(seen[u])continue;seen[u]=true;out.push(u);for(let i=g[u].length-1;i>=0;i--)if(!seen[g[u][i]])stack.push(g[u][i]);}
    return out;
}
function topologicalSort(g){
    validateGraph(g);const degree=Array(g.length).fill(0);for(const row of g)for(const v of row)degree[v]++;
    const q=[];degree.forEach((d,i)=>{if(d===0)q.push(i);});const out=[];
    for(let h=0;h<q.length;h++){const u=q[h];out.push(u);for(const v of g[u])if(--degree[v]===0)q.push(v);}
    if(out.length!==g.length)throw new Error("graph contains a directed cycle");return out;
}
function subsets(values){
    const result=[],current=[];
    function visit(i){if(i===values.length){result.push(current.slice());return;}visit(i+1);current.push(values[i]);visit(i+1);current.pop();}
    visit(0);return result;
}
const g=[[1,2],[0,3],[0,3],[1,2,4],[3],[]];
console.assert(JSON.stringify(bfsDistances(g,0))==="[0,1,1,2,3,-1]");
const dag=[[1,2],[3],[3],[]],order=topologicalSort(dag),pos=new Map(order.map((v,i)=>[v,i]));
console.assert(dag.every((row,u)=>row.every(v=>pos.get(u)<pos.get(v)))&&subsets([1,2,3]).length===8);
let cycleDetected=false;try{topologicalSort([[1],[0]]);}catch(e){cycleDetected=true;}console.assert(cycleDetected);
console.log("BFS distances:",bfsDistances(g,0),"Topological order:",order);
console.log("All Day 116 checks passed.");
