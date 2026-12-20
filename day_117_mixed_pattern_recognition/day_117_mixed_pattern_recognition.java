import java.util.*;
// Day 117: identify a likely pattern and validate representatives from several phases.
class Main{
    static String classify(String text){
        String s=text.toLowerCase();
        if(s.contains("pair")||s.contains("sum equals"))return "Hash map / Two Sum";
        if(s.contains("sorted")||s.contains("first position")||s.contains("minimum feasible"))return "Binary search";
        if(s.contains("longest substring")||s.contains("window"))return "Sliding window";
        if(s.contains("unweighted shortest path")||s.contains("fewest edges"))return "BFS";
        if(s.contains("minimum number of coins"))return "Dynamic programming";
        return "No confident match: analyze constraints and begin with brute force.";
    }
    static int[] twoSum(int[]a,int target){Map<Integer,Integer>m=new HashMap<>();for(int i=0;i<a.length;i++){if(m.containsKey(target-a[i]))return new int[]{m.get(target-a[i]),i};m.put(a[i],i);}return null;}
    static int lowerBound(int[]a,int x){int l=0,r=a.length;while(l<r){int mid=l+(r-l)/2;if(a[mid]<x)l=mid+1;else r=mid;}return l;}
    static int[] bfs(List<List<Integer>>g,int s){int[]d=new int[g.size()];Arrays.fill(d,-1);Queue<Integer>q=new ArrayDeque<>();d[s]=0;q.add(s);while(!q.isEmpty()){int u=q.remove();for(int v:g.get(u))if(d[v]<0){d[v]=d[u]+1;q.add(v);}}return d;}
    static int minCoins(int[]coins,int amount){int inf=1000000000;int[]dp=new int[amount+1];Arrays.fill(dp,inf);dp[0]=0;for(int x=1;x<=amount;x++)for(int c:coins)if(c>0&&c<=x)dp[x]=Math.min(dp[x],dp[x-c]+1);return dp[amount]==inf?-1:dp[amount];}
    public static void main(String[]args){
        if(!classify("Find the unweighted shortest path with fewest edges").equals("BFS"))throw new AssertionError();
        if(!Arrays.equals(twoSum(new int[]{4,7,1,9},8),new int[]{1,2})||lowerBound(new int[]{1,3,3,5},3)!=1||minCoins(new int[]{1,3,4},6)!=2)throw new AssertionError();
        List<List<Integer>>g=new ArrayList<>();for(int i=0;i<4;i++)g.add(new ArrayList<>());g.get(0).add(1);g.get(1).add(0);g.get(1).add(2);g.get(2).add(1);
        if(!Arrays.equals(bfs(g,0),new int[]{0,1,2,-1}))throw new AssertionError();
        System.out.println("Suggested pattern: "+classify("unweighted shortest path with fewest edges"));System.out.println("All Day 117 checks passed.");
    }
}
