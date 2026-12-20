"use strict";
// Day 120: BigInt arithmetic, sieve, DSU and fast input.
function gcd(a,b){a=a<0n?-a:a;b=b<0n?-b:b;while(b!==0n)[a,b]=[b,a%b];return a;}
function modPow(base,exponent,modulus){
    if(exponent<0n||modulus<=0n)throw new RangeError("exponent must be non-negative and modulus positive");
    let result=1n%modulus;base=((base%modulus)+modulus)%modulus;
    while(exponent>0n){if(exponent&1n)result=(result*base)%modulus;base=(base*base)%modulus;exponent>>=1n;}
    return result;
}
function sieve(limit){
    if(!Number.isInteger(limit)||limit<0)throw new RangeError("limit must be non-negative");
    const prime=new Uint8Array(limit+1);prime.fill(1);prime[0]=0;if(limit>=1)prime[1]=0;
    for(let p=2;p*p<=limit;p++)if(prime[p])for(let x=p*p;x<=limit;x+=p)prime[x]=0;
    return Array.from({length:limit+1},(_,i)=>i).filter(i=>prime[i]);
}
class DSU{
    constructor(n){if(n<0)throw new RangeError("n must be non-negative");this.parent=Array.from({length:n},(_,i)=>i);this.size=Array(n).fill(1);}
    find(x){if(!Number.isInteger(x)||x<0||x>=this.parent.length)throw new RangeError("vertex out of range");while(x!==this.parent[x]){this.parent[x]=this.parent[this.parent[x]];x=this.parent[x];}return x;}
    union(a,b){a=this.find(a);b=this.find(b);if(a===b)return false;if(this.size[a]<this.size[b])[a,b]=[b,a];this.parent[b]=a;this.size[a]+=this.size[b];return true;}
    connected(a,b){return this.find(a)===this.find(b);}
}
// Fast input pattern for Node.js batch problems:
// const tokens = require("fs").readFileSync(0,"utf8").trim().split(/\\s+/).map(Number);
console.assert(gcd(-48n,18n)===6n&&modPow(2n,10n,1000n)===24n);
console.assert(JSON.stringify(sieve(20))==="[2,3,5,7,11,13,17,19]");
const d=new DSU(4);d.union(0,1);d.union(2,3);console.assert(d.connected(0,1)&&!d.connected(0,2));
console.log("gcd(48,18):",String(gcd(48n,18n)));
console.log("2^10 mod 1000:",String(modPow(2n,10n,1000n)));
console.log("Primes <= 30:",sieve(30));
console.log("All Day 120 checks passed.");
