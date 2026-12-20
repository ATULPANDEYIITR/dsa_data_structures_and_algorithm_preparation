import java.util.*;
// Day 119: timed mock interview tracker and review dimensions.
class Attempt{
    String title,topic,difficulty,reflection;int minutes;int[]scores;
    Attempt(String t,String p,String d,int m,int[]s,String r){title=t;topic=p;difficulty=d;minutes=m;scores=s;reflection=r;}
}
class MockInterview{
    static final String[]DIMENSIONS={"understanding","approach","correctness","complexity","edge_cases","communication"};
    List<Attempt> attempts=new ArrayList<>();
    void add(Attempt a){
        if(a.title==null||a.title.isBlank()||a.topic==null||a.minutes<=0)throw new IllegalArgumentException("invalid attempt metadata");
        if(!Arrays.asList("Easy","Medium","Hard").contains(a.difficulty)||a.scores.length!=6)throw new IllegalArgumentException("invalid difficulty or score dimensions");
        for(int x:a.scores)if(x<0||x>4)throw new IllegalArgumentException("scores must be 0..4");
        attempts.add(a);
    }
    int[] summary(){int total=0,minutes=0;for(Attempt a:attempts){for(int x:a.scores)total+=x;minutes+=a.minutes;}return new int[]{attempts.size(),minutes,attempts.isEmpty()?0:total/attempts.size()};}
    int weakestDimension(){if(attempts.isEmpty())return -1;double[]avg=new double[6];for(Attempt a:attempts)for(int i=0;i<6;i++)avg[i]+=a.scores[i];for(int i=0;i<6;i++)avg[i]/=attempts.size();int w=0;for(int i=1;i<6;i++)if(avg[i]<avg[w])w=i;return w;}
}
class Main{
    public static void main(String[]args){
        MockInterview m=new MockInterview();
        m.add(new Attempt("Two Sum","Arrays","Easy",24,new int[]{4,4,4,4,3,4},"Explain lookup before insertion."));
        m.add(new Attempt("Course Schedule","Graphs","Medium",38,new int[]{4,3,3,3,2,3},"Practice cycle detection."));
        m.add(new Attempt("Coin Change","Dynamic Programming","Medium",43,new int[]{3,3,3,2,2,3},"Clarify state and transition."));
        int[]s=m.summary();if(s[0]!=3||s[1]!=105||m.weakestDimension()!=4)throw new AssertionError();
        System.out.println("Attempts: "+s[0]+" Total minutes: "+s[1]+" Average score: "+s[2]+"/24");
        System.out.println("Weakest dimension: "+MockInterview.DIMENSIONS[m.weakestDimension()]);
        System.out.println("All Day 119 checks passed.");
    }
}
