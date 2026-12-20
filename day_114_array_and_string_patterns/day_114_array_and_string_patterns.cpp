#include <iostream>
#include <string>
#include <unordered_map>
#include <vector>
#include <optional>
#include <algorithm>
using namespace std;
// Day 114: expected O(n) hashing and linear sliding-window patterns.
optional<pair<int,int>> twoSum(const vector<int>&a,int target){
    unordered_map<int,int> seen;
    for(int i=0;i<(int)a.size();i++){int need=target-a[i];if(seen.count(need))return pair<int,int>{seen[need],i};seen[a[i]]=i;}
    return nullopt;
}
pair<int,string> longestUniqueSubstring(const string&s){
    unordered_map<unsigned char,int> last;int left=0,bestL=0,bestN=0;
    for(int right=0;right<(int)s.size();right++){
        unsigned char ch=s[right];if(last.count(ch)&&last[ch]>=left)left=last[ch]+1;
        last[ch]=right;int len=right-left+1;if(len>bestN){bestN=len;bestL=left;}
    }
    return {bestN,s.substr(bestL,bestN)};
}
int minSubarrayLength(int target,const vector<int>&a){
    if(target<=0)throw invalid_argument("target must be positive");
    for(int v:a)if(v<=0)throw invalid_argument("all values must be positive");
    int left=0,best=(int)a.size()+1;long long sum=0;
    for(int right=0;right<(int)a.size();right++){sum+=a[right];while(sum>=target){best=min(best,right-left+1);sum-=a[left++];}}
    return best==(int)a.size()+1?0:best;
}
int main(){
    auto p=twoSum({2,7,11,15},9);if(!p||p->first!=0||p->second!=1||twoSum({1,2},9))return 1;
    if(longestUniqueSubstring("abcabcbb").first!=3||minSubarrayLength(7,{2,3,1,2,4,3})!=2||minSubarrayLength(100,{1,2,3})!=0)return 1;
    cout<<"Two-sum indices: "<<p->first<<","<<p->second<<"\\n";
    cout<<"Longest unique substring: "<<longestUniqueSubstring("pwwkew").second<<"\\n";
    cout<<"All Day 114 checks passed.\\n";
}
