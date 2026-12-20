// Day 110: Segment Tree. Compile: javac day_110_Segment_Tree.java && java Main
class SegmentTree {
    private final int n; private final long[] tree;
    SegmentTree(long[] a){n=a.length;tree=new long[Math.max(1,4*n)];if(n>0)build(1,0,n-1,a);}
    private void build(int p,int l,int r,long[] a){if(l==r){tree[p]=a[l];return;}int m=l+(r-l)/2;build(p*2,l,m,a);build(p*2+1,m+1,r,a);tree[p]=tree[p*2]+tree[p*2+1];}
    void update(int i,long v){if(i<0||i>=n)throw new IndexOutOfBoundsException("invalid update index");change(1,0,n-1,i,v);}
    private void change(int p,int l,int r,int i,long v){if(l==r){tree[p]=v;return;}int m=l+(r-l)/2;if(i<=m)change(p*2,l,m,i,v);else change(p*2+1,m+1,r,i,v);tree[p]=tree[p*2]+tree[p*2+1];}
    long query(int ql,int qr){if(ql<0||ql>qr||qr>=n)throw new IndexOutOfBoundsException("invalid query range");return sum(1,0,n-1,ql,qr);}
    private long sum(int p,int l,int r,int ql,int qr){if(ql<=l&&r<=qr)return tree[p];if(r<ql||qr<l)return 0;int m=l+(r-l)/2;return sum(p*2,l,m,ql,qr)+sum(p*2+1,m+1,r,ql,qr);}
}
class Main{public static void main(String[]args){SegmentTree t=new SegmentTree(new long[]{2,1,5,3,4,7});if(t.query(1,4)!=13)throw new AssertionError();t.update(2,10);if(t.query(1,4)!=18||t.query(0,5)!=27)throw new AssertionError();System.out.println("Updated range [1,4]: "+t.query(1,4));System.out.println("All Day 110 checks passed.");}}
