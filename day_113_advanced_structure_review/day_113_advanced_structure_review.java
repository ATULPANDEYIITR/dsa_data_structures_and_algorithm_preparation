import java.util.*;
// Day 113: DSU and Fenwick-based inversion counting after coordinate compression.
class DSU{
    int[] parent,size;int components;
    DSU(int n){parent=new int[n];size=new int[n];components=n;for(int i=0;i<n;i++){parent[i]=i;size[i]=1;}}
    int find(int x){if(x<0||x>=parent.length)throw new IndexOutOfBoundsException("vertex");while(x!=parent[x]){parent[x]=parent[parent[x]];x=parent[x];}return x;}
    boolean union(int a,int b){a=find(a);b=find(b);if(a==b)return false;if(size[a]<size[b]){int t=a;a=b;b=t;}parent[b]=a;size[a]+=size[b];components--;return true;}
    boolean connected(int a,int b){return find(a)==find(b);}
}
class Fenwick{
    int[] bit;Fenwick(int n){bit=new int[n+1];}
    void add(int i){for(;i<bit.length;i+=i&-i)bit[i]++;}
    int prefix(int i){int s=0;for(;i>0;i-=i&-i)s+=bit[i];return s;}
}
class Main{
    static long countInversions(long[] a){
        long[] sorted=a.clone();Arrays.sort(sorted);List<Long> unique=new ArrayList<>();
        for(long v:sorted)if(unique.isEmpty()||unique.get(unique.size()-1).longValue()!=v)unique.add(v);
        Fenwick bit=new Fenwick(unique.size());long answer=0;
        for(int seen=0;seen<a.length;seen++){int rank=Collections.binarySearch(unique,a[seen])+1;answer+=seen-bit.prefix(rank);bit.add(rank);}
        return answer;
    }
    public static void main(String[]args){
        DSU d=new DSU(5);d.union(0,1);d.union(1,2);
        if(!d.connected(0,2)||d.connected(0,4)||d.components!=3)throw new AssertionError();
        if(countInversions(new long[]{2,4,1,3,5})!=3||countInversions(new long[]{1,1,1})!=0)throw new AssertionError();
        System.out.println("Components: "+d.components+" Inversions: "+countInversions(new long[]{2,4,1,3,5}));
        System.out.println("All Day 113 checks passed.");
    }
}
