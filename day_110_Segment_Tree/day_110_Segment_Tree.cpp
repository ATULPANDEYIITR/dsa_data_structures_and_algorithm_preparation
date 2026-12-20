#include <algorithm>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
// Day 110: Segment Tree. Compile: g++ -std=c++17 -O2 day_110_Segment_Tree.cpp
class SegmentTree {
    int n; vector<long long> tree;
    void build(int p,int l,int r,const vector<long long>& a) {
        if(l==r){tree[p]=a[l];return;} int m=l+(r-l)/2;
        build(p*2,l,m,a); build(p*2+1,m+1,r,a); tree[p]=tree[p*2]+tree[p*2+1];
    }
    void change(int p,int l,int r,int i,long long v) {
        if(l==r){tree[p]=v;return;} int m=l+(r-l)/2;
        if(i<=m)change(p*2,l,m,i,v);else change(p*2+1,m+1,r,i,v);
        tree[p]=tree[p*2]+tree[p*2+1];
    }
    long long sum(int p,int l,int r,int ql,int qr) const {
        if(ql<=l&&r<=qr)return tree[p]; if(r<ql||qr<l)return 0;
        int m=l+(r-l)/2; return sum(p*2,l,m,ql,qr)+sum(p*2+1,m+1,r,ql,qr);
    }
public:
    explicit SegmentTree(const vector<long long>& a):n((int)a.size()),tree(max(1,4*(int)a.size()),0){if(n)build(1,0,n-1,a);}
    void update(int i,long long v){if(i<0||i>=n)throw out_of_range("invalid update index");change(1,0,n-1,i,v);}
    long long query(int l,int r)const{if(l<0||l>r||r>=n)throw out_of_range("invalid query");return sum(1,0,n-1,l,r);}
};
int main(){
    SegmentTree t({2,1,5,3,4,7});
    if(t.query(1,4)!=13)return 1;
    t.update(2,10);
    if(t.query(1,4)!=18||t.query(0,5)!=27)return 1;
    cout<<"Updated range [1,4]: "<<t.query(1,4)<<"\n";
    cout<<"All Day 110 checks passed.\n";
}
