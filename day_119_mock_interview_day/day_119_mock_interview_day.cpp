#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
// Day 119: simple session recorder with consistent six-part scoring.
struct Attempt{string title,topic,difficulty,reflection;int minutes;vector<int>scores;};
class MockInterview{
    vector<Attempt> attempts;
public:
    void add(const Attempt&a){
        if(a.title.empty()||a.topic.empty()||a.minutes<=0)throw invalid_argument("invalid attempt metadata");
        if(a.difficulty!="Easy"&&a.difficulty!="Medium"&&a.difficulty!="Hard")throw invalid_argument("difficulty must be Easy, Medium or Hard");
        if(a.scores.size()!=6)throw invalid_argument("six score dimensions required");
        for(int s:a.scores)if(s<0||s>4)throw invalid_argument("scores must be 0..4");
        attempts.push_back(a);
    }
    void report()const{
        int total=0,minutes=0;for(const auto&a:attempts){total+=accumulate(a.scores.begin(),a.scores.end(),0);minutes+=a.minutes;}
        cout<<"Attempts: "<<attempts.size()<<"\\nTotal minutes: "<<minutes<<"\\n";
        cout<<"Average score: "<<(attempts.empty()?0.0:(double)total/attempts.size())<<"/24\\n";
    }
    int weakestDimension()const{
        if(attempts.empty())return -1;double sums[6]={0};
        for(const auto&a:attempts)for(int i=0;i<6;i++)sums[i]+=a.scores[i];
        int best=0;for(int i=1;i<6;i++)if(sums[i]<sums[best])best=i;return best;
    }
};
int main(){
    MockInterview m;
    m.add({"Two Sum","Arrays","Easy","Explain lookup before insert",24,{4,4,4,4,3,4}});
    m.add({"Course Schedule","Graphs","Medium","Explain cycle detection",38,{4,3,3,3,2,3}});
    m.add({"Coin Change","Dynamic Programming","Medium","Clarify state",43,{3,3,3,2,2,3}});
    m.report();if(m.weakestDimension()!=4)return 1;
    cout<<"Weakest dimension index: "<<m.weakestDimension()<<" (4 = edge cases)\\nAll Day 119 checks passed.\\n";
}
