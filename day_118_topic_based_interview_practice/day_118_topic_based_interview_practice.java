import java.util.*;
// Day 118: interview set distribution and scoring.
class Main{
    static int evaluate(int[]scores){
        if(scores.length!=6)throw new IllegalArgumentException("six rubric dimensions required");
        int total=0;for(int score:scores){if(score<0||score>4)throw new IllegalArgumentException("scores must be 0..4");total+=score;}return total;
    }
    public static void main(String[]args){
        Map<String,Integer>counts=new LinkedHashMap<>();
        counts.put("Arrays",5);counts.put("Strings",5);counts.put("Linked Lists",4);
        counts.put("Stack and Queue",4);counts.put("Hashing",4);counts.put("Trees",5);
        counts.put("Binary Search Trees",3);counts.put("Heap",3);counts.put("Graphs",5);
        counts.put("Greedy",3);counts.put("Dynamic Programming",5);
        int total=0;for(Map.Entry<String,Integer>e:counts.entrySet()){System.out.println(e.getKey()+": "+e.getValue()+" questions");total+=e.getValue();}
        int score=evaluate(new int[]{4,3,3,3,2,3});
        if(total!=46||score!=18)throw new AssertionError("Day 118 validation failed");
        System.out.println("Total questions: "+total);
        System.out.println("Sample score: "+score+"/24; target "+(score>=18?"met":"not met"));
        System.out.println("All Day 118 checks passed.");
    }
}
