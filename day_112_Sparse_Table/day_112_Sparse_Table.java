// Sparse Table for static range minimum. Compile: javac day_112_Sparse_Table.java && java Main
class SparseTable{
    private final int n;private final int[] logs;private final long[][] st;
    SparseTable(long[]a){
        n=a.length;logs=new int[n+1];for(int i=2;i<=n;i++)logs[i]=logs[i/2]+1;
        int levels=n==0?0:logs[n]+1;st=new long[levels][];
        if(n>0)st[0]=a.clone();
        for(int k=1;k<levels;k++){int span=1<<k,half=span/2;st[k]=new long[n-span+1];for(int i=0;i+span<=n;i++)st[k][i]=Math.min(st[k-1][i],st[k-1][i+half]);}
    }
    long queryMin(int l,int r){
        if(l<0||l>r||r>=n)throw new IndexOutOfBoundsException("invalid query");
        int len=r-l+1,k=logs[len],span=1<<k;return Math.min(st[k][l],st[k][r-span+1]);
    }
}
class Main{public static void main(String[]args){SparseTable s=new SparseTable(new long[]{7,2,3,0,5,10,3,12,18});if(s.queryMin(0,4)!=0||s.queryMin(1,6)!=0||s.queryMin(5,7)!=3||s.queryMin(8,8)!=18)throw new AssertionError();System.out.println("Minimum in [5,7]: "+s.queryMin(5,7));System.out.println("All Day 112 checks passed.");}}
