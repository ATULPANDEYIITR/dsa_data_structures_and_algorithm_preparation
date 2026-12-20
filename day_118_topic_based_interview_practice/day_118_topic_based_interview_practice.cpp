#include <iostream>
#include <map>
#include <string>
#include <vector>
#include <numeric>
#include <stdexcept>
using namespace std;
// Day 118: topic question counts and a standardized six-part interviewer rubric.
struct Topic {string name;int count;string representative;};
int evaluate(const vector<int>&scores){
    if(scores.size()!=6)throw invalid_argument("six rubric scores required");
    int total=0;for(int x:scores){if(x<0||x>4)throw invalid_argument("scores must be 0..4");total+=x;}return total;
}
int main(){
    vector<Topic> topics={
        {"Arrays",5,"Two Sum / Maximum Subarray"},{"Strings",5,"Anagram / Sliding Window"},
        {"Linked Lists",4,"Reverse / Cycle Detection"},{"Stack and Queue",4,"Parentheses / Monotonic Stack"},
        {"Hashing",4,"LRU Cache / Top K"},{"Trees",5,"Traversal / Diameter / LCA"},
        {"Binary Search Trees",3,"Validate / Kth Smallest / Delete"},{"Heap",3,"Kth Largest / Median"},
        {"Graphs",5,"Islands / Topological Sort / Dijkstra"},{"Greedy",3,"Intervals / Jump Game"},
        {"Dynamic Programming",5,"Coin Change / LCS / Edit Distance"}
    };
    int total=0;for(const auto&t:topics){cout<<t.name<<": "<<t.count<<"\n";total+=t.count;}
    int score=evaluate({4,3,3,3,2,3});
    if(total!=46||score!=18)return 1;
    cout<<"Total questions: "<<total<<"\nSample score: "<<score<<"/24; target "<<(score>=18?"met":"not met")<<"\n";
    cout<<"All Day 118 checks passed.\n";
}
