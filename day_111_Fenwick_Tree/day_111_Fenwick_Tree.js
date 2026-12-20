"use strict";
// Fenwick Tree (Binary Indexed Tree); public positions are 1-based.
class FenwickTree {
    constructor(values){this.n=values.length;this.bit=Array(this.n+1).fill(0);values.forEach((v,i)=>this.add(i+1,v));}
    add(i,delta){if(!Number.isInteger(i)||i<1||i>this.n)throw new RangeError("index must be in 1..n");for(;i<=this.n;i+=i&-i)this.bit[i]+=delta;}
    prefixSum(i){if(!Number.isInteger(i)||i<0||i>this.n)throw new RangeError("prefix index must be in 0..n");let s=0;for(;i>0;i-=i&-i)s+=this.bit[i];return s;}
    rangeSum(l,r){if(l<1||l>r||r>this.n)throw new RangeError("invalid range");return this.prefixSum(r)-this.prefixSum(l-1);}
}
const bit=new FenwickTree([2,1,5,3,4]);
console.assert(bit.prefixSum(3)===8&&bit.rangeSum(2,4)===9);
bit.add(3,5);console.assert(bit.rangeSum(2,4)===14&&bit.prefixSum(5)===20);
console.log("Updated range [2,4]:",bit.rangeSum(2,4));
console.log("All Day 111 checks passed.");
