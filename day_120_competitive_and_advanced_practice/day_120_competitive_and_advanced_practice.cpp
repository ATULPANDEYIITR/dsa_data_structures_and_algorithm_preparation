#include <algorithm>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <vector>
using namespace std;
// Day 120: competitive programming toolkit. Compile: g++ -std=c++17 -O2 day_120_competitive_and_advanced_practice.cpp
long long gcdValue(long long a,long long b){if(a<0)a=-a;if(b<0)b=-b;while(b){long long r=a%b;a=b;b=r;}return a;}
long long modPow(long long base,long long exp,long long mod){
    if(exp<0||mod<=0)throw invalid_argument("invalid exponent or modulus");
    long long result=1%mod;base%=mod;if(base<0)base+=mod;
    while(exp){if(exp&1)result=(__int128)result*base%mod;base=(__int128)base*base%mod;exp>>=1;}
    return result;
}
vector<int> sieve(int n){
    if(n<0)throw invalid_argument("limit must be non-negative");
    vector<bool>prime(n+1,true);if(n>=0)prime[0]=false;if(n>=1)prime[1]=false;
    for(int p=2;p*p<=n;p++)if(prime[p])for(int x=p*p;x<=n;x+=p)prime[x]=false;
    vector<int>out;for(int i=2;i<=n;i++)if(prime[i])out.push_back(i);return out;
}
class DSU{
    vector<int>p,sz;
public:
    explicit DSU(int n):p(n),sz(n,1){if(n<0)throw invalid_argument("negative size");iota(p.begin(),p.end(),0);}
    int find(int x){if(x<0||x>=(int)p.size())throw out_of_range("vertex");while(x!=p[x]){p[x]=p[p[x]];x=p[x];}return x;}
    bool unite(int a,int b){a=find(a);b=find(b);if(a==b)return false;if(sz[a]<sz[b])swap(a,b);p[b]=a;sz[a]+=sz[b];return true;}
    bool connected(int a,int b){return find(a)==find(b);}
};
int main(){
    if(gcdValue(-48,18)!=6||modPow(2,10,1000)!=24||sieve(20)!=vector<int>({2,3,5,7,11,13,17,19}))return 1;
    DSU d(4);d.unite(0,1);d.unite(2,3);if(!d.connected(0,1)||d.connected(0,2))return 1;
    cout<<"gcd(48,18): "<<gcdValue(48,18)<<"\\n2^10 mod 1000: "<<modPow(2,10,1000)<<"\\nPrimes <= 30:";
    for(int p:sieve(30))cout<<" "<<p;
    cout<<"\\nAll Day 120 checks passed.\\n";
}
