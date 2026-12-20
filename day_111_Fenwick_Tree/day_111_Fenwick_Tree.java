// Fenwick Tree; compile: javac day_111_Fenwick_Tree.java && java Main
class FenwickTree{
    private final int n;private final long[] bit;
    FenwickTree(long[]a){n=a.length;bit=new long[n+1];for(int i=1;i<=n;i++)add(i,a[i-1]);}
    void add(int i,long d){if(i<1||i>n)throw new IndexOutOfBoundsException("index must be in 1..n");for(;i<=n;i+=i&-i)bit[i]+=d;}
    long prefixSum(int i){if(i<0||i>n)throw new IndexOutOfBoundsException("prefix index must be in 0..n");long s=0;for(;i>0;i-=i&-i)s+=bit[i];return s;}
    long rangeSum(int l,int r){if(l<1||l>r||r>n)throw new IndexOutOfBoundsException("invalid range");return prefixSum(r)-prefixSum(l-1);}
}
class Main{public static void main(String[]args){FenwickTree b=new FenwickTree(new long[]{2,1,5,3,4});if(b.prefixSum(3)!=8||b.rangeSum(2,4)!=9)throw new AssertionError();b.add(3,5);if(b.rangeSum(2,4)!=14||b.prefixSum(5)!=20)throw new AssertionError();System.out.println("Updated range [2,4]: "+b.rangeSum(2,4));System.out.println("All Day 111 checks passed.");}}
