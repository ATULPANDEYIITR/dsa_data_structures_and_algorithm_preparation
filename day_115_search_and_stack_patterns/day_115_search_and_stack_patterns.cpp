#include <algorithm>
#include <iostream>
#include <queue>
#include <stdexcept>
#include <unordered_map>
#include <vector>
using namespace std;
// Day 115: binary search and monotonic stack patterns.
int lowerBound(const vector<int>&a,int target){int l=0,r=(int)a.size();while(l<r){int m=l+(r-l)/2;if(a[m]<target)l=m+1;else r=m;}return l;}
int minimumRate(const vector<int>&piles,int hours){
    if(hours<0)throw invalid_argument("hours must be non-negative");for(int p:piles)if(p<=0)throw invalid_argument("piles must be positive");
    if(piles.empty())return 0;if(hours<(int)piles.size())return -1;
    auto feasible=[&](int rate){long long used=0;for(int p:piles)used+=(p+rate-1)/rate;return used<=hours;};
    int l=1,r=*max_element(piles.begin(),piles.end());while(l<r){int m=l+(r-l)/2;if(feasible(m))r=m;else l=m+1;}return l;
}
vector<int> nextGreater(const vector<int>&a){vector<int>out(a.size(),-1),st;for(int i=0;i<(int)a.size();i++){while(!st.empty()&&a[st.back()]<a[i]){out[st.back()]=a[i];st.pop_back();}st.push_back(i);}return out;}
vector<int> topKFrequent(const vector<int>&a,int k){
    if(k<0)throw invalid_argument("k must be non-negative");unordered_map<int,int>f;for(int x:a)f[x]++;
    vector<pair<int,int>>items;for(auto [value,count]:f)items.push_back({value,count});
    sort(items.begin(),items.end(),[](auto x,auto y){return x.second!=y.second?x.second>y.second:x.first<y.first;});
    vector<int>out;for(int i=0;i<k&&i<(int)items.size();i++)out.push_back(items[i].first);return out;
}
int main(){if(lowerBound({1,2,2,4,7},2)!=1||minimumRate({3,6,7,11},8)!=4||minimumRate({3,6},1)!=-1)return 1;
if(nextGreater({2,1,2,4,3})!=vector<int>({4,2,4,-1,-1})||topKFrequent({1,1,1,2,2,3},2)!=vector<int>({1,2}))return 1;
cout<<"Minimum rate: "<<minimumRate({3,6,7,11},8)<<"\\nAll Day 115 checks passed.\\n";}
