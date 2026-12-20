"use strict";
// Day 113: Disjoint Set Union plus compressed Fenwick frequencies.
class DSU{
    constructor(n){this.parent=Array.from({length:n},(_,i)=>i);this.size=Array(n).fill(1);this.components=n;}
    find(x){if(!Number.isInteger(x)||x<0||x>=this.parent.length)throw new RangeError("vertex out of range");while(x!==this.parent[x]){this.parent[x]=this.parent[this.parent[x]];x=this.parent[x];}return x;}
    union(a,b){a=this.find(a);b=this.find(b);if(a===b)return false;if(this.size[a]<this.size[b])[a,b]=[b,a];this.parent[b]=a;this.size[a]+=this.size[b];this.components--;return true;}
    connected(a,b){return this.find(a)===this.find(b);}
}
class Fenwick{
    constructor(n){this.bit=Array(n+1).fill(0);}
    add(i,v){for(;i<this.bit.length;i+=i&-i)this.bit[i]+=v;}
    prefix(i){let s=0;for(;i>0;i-=i&-i)s+=this.bit[i];return s;}
}
function countInversions(values){
    const unique=[...new Set(values)].sort((a,b)=>a-b);
    const rank=new Map(unique.map((v,i)=>[v,i+1]));
    const bit=new Fenwick(unique.length);let answer=0;
    values.forEach((v,seen)=>{const r=rank.get(v);answer+=seen-bit.prefix(r);bit.add(r,1);});
    return answer;
}
const d=new DSU(5);d.union(0,1);d.union(1,2);
console.assert(d.connected(0,2)&&!d.connected(0,4)&&d.components===3);
console.assert(countInversions([2,4,1,3,5])===3&&countInversions([1,1,1])===0);
console.log("Components:",d.components,"Inversions:",countInversions([2,4,1,3,5]));
console.log("All Day 113 checks passed.");
