import java.math.BigInteger;
import java.util.*;
// Day 120: competitive programming toolkit. Compile: javac day_120_competitive_and_advanced_practice.java && java Main
class DSU{
    int[]parent,size;
    DSU(int n){if(n<0)throw new IllegalArgumentException("negative size");parent=new int[n];size=new int[n];for(int i=0;i<n;i++){parent[i]=i;size[i]=1;}}
    int find(int x){if(x<0||x>=parent.length)throw new IndexOutOfBoundsException("vertex");while(x!=parent[x]){parent[x]=parent[parent[x]];x=parent[x];}return x;}
    boolean union(int a,int b){a=find(a);b=find(b);if(a==b)return false;if(size[a]<size[b]){int t=a;a=b;b=t;}parent[b]=a;size[a]+=size[b];return true;}
    boolean connected(int a,int b){return find(a)==find(b);}
}
class Main{
    static long gcd(long a,long b){a=Math.abs(a);b=Math.abs(b);while(b!=0){long r=a%b;a=b;b=r;}return a;}
    static BigInteger modPow(BigInteger base,BigInteger exponent,BigInteger modulus){
        if(exponent.signum()<0||modulus.signum()<=0)throw new IllegalArgumentException("invalid exponent or modulus");
        return base.mod(modulus).modPow(exponent,modulus);
    }
    static List<Integer>sieve(int n){
        if(n<0)throw new IllegalArgumentException("limit must be non-negative");boolean[]p=new boolean[n+1];Arrays.fill(p,true);p[0]=false;if(n>=1)p[1]=false;
        for(int x=2;x*x<=n;x++)if(p[x])for(int j=x*x;j<=n;j+=x)p[j]=false;
        List<Integer>out=new ArrayList<>();for(int x=2;x<=n;x++)if(p[x])out.add(x);return out;
    }
    // Fast input: use BufferedInputStream and a byte buffer for large token streams.
    public static void main(String[]args){
        if(gcd(-48,18)!=6||!modPow(BigInteger.valueOf(2),BigInteger.TEN,BigInteger.valueOf(1000)).equals(BigInteger.valueOf(24))||!sieve(20).equals(Arrays.asList(2,3,5,7,11,13,17,19)))throw new AssertionError();
        DSU d=new DSU(4);d.union(0,1);d.union(2,3);if(!d.connected(0,1)||d.connected(0,2))throw new AssertionError();
        System.out.println("gcd(48,18): "+gcd(48,18));System.out.println("2^10 mod 1000: "+modPow(BigInteger.valueOf(2),BigInteger.TEN,BigInteger.valueOf(1000)));System.out.println("Primes <= 30: "+sieve(30));System.out.println("All Day 120 checks passed.");
    }
}
