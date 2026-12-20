"use strict";
// Day 110: Segment Tree. Run: node day_110_Segment_Tree.js
class SegmentTree {
    constructor(values) {
        this.n=values.length; this.tree=Array(this.n?4*this.n:0).fill(0);
        if(this.n) this.build(1,0,this.n-1,values);
    }
    build(p,l,r,a) {
        if(l===r){this.tree[p]=a[l];return;}
        const m=Math.floor((l+r)/2); this.build(p*2,l,m,a); this.build(p*2+1,m+1,r,a);
        this.tree[p]=this.tree[p*2]+this.tree[p*2+1];
    }
    update(i,v) {
        if(!Number.isInteger(i)||i<0||i>=this.n) throw new RangeError("invalid update index");
        this._update(1,0,this.n-1,i,v);
    }
    _update(p,l,r,i,v) {
        if(l===r){this.tree[p]=v;return;}
        const m=Math.floor((l+r)/2);
        if(i<=m)this._update(p*2,l,m,i,v);else this._update(p*2+1,m+1,r,i,v);
        this.tree[p]=this.tree[p*2]+this.tree[p*2+1];
    }
    query(ql,qr) {
        if(!Number.isInteger(ql)||!Number.isInteger(qr)||ql<0||ql>qr||qr>=this.n) throw new RangeError("invalid query range");
        return this._query(1,0,this.n-1,ql,qr);
    }
    _query(p,l,r,ql,qr) {
        if(ql<=l&&r<=qr)return this.tree[p];
        if(r<ql||qr<l)return 0;
        const m=Math.floor((l+r)/2);
        return this._query(p*2,l,m,ql,qr)+this._query(p*2+1,m+1,r,ql,qr);
    }
}
const t=new SegmentTree([2,1,5,3,4,7]);
console.assert(t.query(1,4)===13); t.update(2,10);
console.assert(t.query(1,4)===18&&t.query(0,5)===27);
console.log("Updated range [1,4]:",t.query(1,4));
console.log("All Day 110 checks passed.");
