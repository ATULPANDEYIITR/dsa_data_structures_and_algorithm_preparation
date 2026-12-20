import java.util.Arrays;
// Day 108: DP assessment. Compile: javac day_108_DP_assessment.java; run: java Main
class Main {
    static int minCoins(int[] coins, int amount) {
        if (amount < 0) throw new IllegalArgumentException("amount must be non-negative");
        for (int c : coins) if (c <= 0) throw new IllegalArgumentException("coins must be positive");
        int inf = Integer.MAX_VALUE / 4;
        int[] dp = new int[amount+1]; Arrays.fill(dp,inf); dp[0]=0;
        for (int x=1; x<=amount; x++) for (int c : coins)
            if (c<=x && dp[x-c]!=inf) dp[x]=Math.min(dp[x],dp[x-c]+1);
        return dp[amount]==inf ? -1 : dp[amount];
    }
    static long uniquePaths(int rows, int cols) {
        if (rows<0 || cols<0) throw new IllegalArgumentException("dimensions must be non-negative");
        if (rows==0 || cols==0) return 0;
        long[] dp=new long[cols]; Arrays.fill(dp,1L);
        for (int r=1;r<rows;r++) for (int c=1;c<cols;c++) dp[c]+=dp[c-1];
        return dp[cols-1];
    }
    static int lcsLength(String a,String b) {
        int[] prev=new int[b.length()+1], cur=new int[b.length()+1];
        for (int i=0;i<a.length();i++) {
            Arrays.fill(cur,0);
            for (int j=1;j<=b.length();j++)
                cur[j]=a.charAt(i)==b.charAt(j-1)?prev[j-1]+1:Math.max(prev[j],cur[j-1]);
            int[] t=prev; prev=cur; cur=t;
        }
        return prev[b.length()];
    }
    public static void main(String[] args) {
        if (minCoins(new int[]{1,3,4},6)!=2 || minCoins(new int[]{2},3)!=-1 ||
            uniquePaths(3,7)!=28 || lcsLength("ABCBDAB","BDCABA")!=4 || lcsLength("","abc")!=0)
            throw new AssertionError("Day 108 test failed");
        System.out.println("Minimum coins: "+minCoins(new int[]{1,3,4},6));
        System.out.println("Unique paths: "+uniquePaths(3,7));
        System.out.println("LCS length: "+lcsLength("ABCBDAB","BDCABA"));
        System.out.println("All Day 108 checks passed.");
    }
}
