import java.util.*;
// Day 115: search and stack patterns.
class Main{
    static int lowerBound(int[]a,int target){int l=0,r=a.length;while(l<r){int m=l+(r-l)/2;if(a[m]<target)l=m+1;else r=m;}return l;}
    static int minimumRate(int[]piles,int hours){
        if(hours<0)throw new IllegalArgumentException("hours must be non-negative");for(int p:piles)if(p<=0)throw new IllegalArgumentException("piles must be positive");
        if(piles.length==0)return 0;if(hours<piles.length)return -1;
        int l=1,r=Arrays.stream(piles).max().orElse(0);
        while(l<r){int m=l+(r-l)/2;long used=0;for(int p:piles)used+=(p+m-1)/m;if(used<=hours)r=m;else l=m+1;}return l;
    }
    static int[] nextGreater(int[]a){int[]out=new int[a.length],st=new int[a.length];Arrays.fill(out,-1);int top=0;for(int i=0;i<a.length;i++){while(top>0&&a[st[top-1]]<a[i])out[st[--top]]=a[i];st[top++]=i;}return out;}
    static List<Integer> topKFrequent(int[]a,int k){
        if(k<0)throw new IllegalArgumentException("k must be non-negative");Map<Integer,Integer>f=new HashMap<>();for(int x:a)f.merge(x,1,Integer::sum);
        List<Integer>items=new ArrayList<>(f.keySet());items.sort((x,y)->f.get(x).equals(f.get(y))?Integer.compare(x,y):Integer.compare(f.get(y),f.get(x)));
        return items.subList(0,Math.min(k,items.size()));
    }
    public static void main(String[]args){
        if(lowerBound(new int[]{1,2,2,4,7},2)!=1||minimumRate(new int[]{3,6,7,11},8)!=4||minimumRate(new int[]{3,6},1)!=-1)throw new AssertionError();
        if(!Arrays.equals(nextGreater(new int[]{2,1,2,4,3}),new int[]{4,2,4,-1,-1})||!topKFrequent(new int[]{1,1,1,2,2,3},2).equals(Arrays.asList(1,2)))throw new AssertionError();
        System.out.println("Top frequent: "+topKFrequent(new int[]{1,1,1,2,2,3},2));System.out.println("All Day 115 checks passed.");
    }
}
