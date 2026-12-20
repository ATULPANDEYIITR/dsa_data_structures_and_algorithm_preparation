import java.util.*;
// Day 114: two pointers, hashing and sliding windows.
class Main{
    static int[] twoSum(int[]a,int target){Map<Integer,Integer>seen=new HashMap<>();for(int i=0;i<a.length;i++){int need=target-a[i];if(seen.containsKey(need))return new int[]{seen.get(need),i};seen.put(a[i],i);}return null;}
    static String longestUniqueSubstring(String s){
        Map<Character,Integer>last=new HashMap<>();int left=0,bestStart=0,best=0;
        for(int right=0;right<s.length();right++){char ch=s.charAt(right);if(last.containsKey(ch)&&last.get(ch)>=left)left=last.get(ch)+1;last.put(ch,right);int len=right-left+1;if(len>best){best=len;bestStart=left;}}
        return s.substring(bestStart,bestStart+best);
    }
    static int minSubarrayLength(int target,int[]a){
        if(target<=0)throw new IllegalArgumentException("target must be positive");for(int v:a)if(v<=0)throw new IllegalArgumentException("values must be positive");
        int left=0,best=a.length+1;long sum=0;
        for(int right=0;right<a.length;right++){sum+=a[right];while(sum>=target){best=Math.min(best,right-left+1);sum-=a[left++];}}
        return best==a.length+1?0:best;
    }
    public static void main(String[]args){
        int[]p=twoSum(new int[]{2,7,11,15},9);if(p==null||p[0]!=0||p[1]!=1||twoSum(new int[]{1,2},9)!=null)throw new AssertionError();
        if(longestUniqueSubstring("abcabcbb").length()!=3||minSubarrayLength(7,new int[]{2,3,1,2,4,3})!=2||minSubarrayLength(100,new int[]{1,2,3})!=0)throw new AssertionError();
        System.out.println("Two-sum: "+Arrays.toString(p));System.out.println("Longest unique substring: "+longestUniqueSubstring("pwwkew"));System.out.println("All Day 114 checks passed.");
    }
}
