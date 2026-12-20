"use strict";
// Sparse Table for immutable range-minimum queries.
class SparseTable{
    constructor(a){
        this.n=a.length;this.logs=Array(this.n+1).fill(0);this.table=[];
        for(let i=2;i<=this.n;i++)this.logs[i]=this.logs[Math.floor(i/2)]+1;
        if(this.n){
            this.table.push(a.slice());
            for(let k=1;(1<<k)<=this.n;k++){
                const half=1<<(k-1),span=1<<k,prev=this.table[k-1],row=[];
                for(let i=0;i+span<=this.n;i++)row.push(Math.min(prev[i],prev[i+half]));
                this.table.push(row);
            }
        }
    }
    queryMin(l,r){
        if(!Number.isInteger(l)||!Number.isInteger(r)||l<0||l>r||r>=this.n)throw new RangeError("invalid query");
        const len=r-l+1,k=this.logs[len],span=1<<k;
        return Math.min(this.table[k][l],this.table[k][r-span+1]);
    }
}
const s=new SparseTable([7,2,3,0,5,10,3,12,18]);
console.assert(s.queryMin(0,4)===0&&s.queryMin(1,6)===0&&s.queryMin(5,7)===3&&s.queryMin(8,8)===18);
console.log("Minimum in [5,7]:",s.queryMin(5,7));
console.log("All Day 112 checks passed.");
