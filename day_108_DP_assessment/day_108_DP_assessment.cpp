#include <algorithm>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>
using namespace std;
// Day 108: DP assessment. Compile: g++ -std=c++17 -O2 day_108_DP_assessment.cpp
int minCoins(const vector<int>& coins, int amount) {
    if (amount < 0) throw invalid_argument("amount must be non-negative");
    for (int c : coins) if (c <= 0) throw invalid_argument("coins must be positive");
    const int INF = numeric_limits<int>::max() / 4;
    vector<int> dp(amount + 1, INF); dp[0] = 0;
    for (int x = 1; x <= amount; ++x)
        for (int c : coins) if (c <= x && dp[x-c] != INF) dp[x] = min(dp[x], dp[x-c] + 1);
    return dp[amount] == INF ? -1 : dp[amount];
}
long long uniquePaths(int rows, int cols) {
    if (rows < 0 || cols < 0) throw invalid_argument("dimensions must be non-negative");
    if (!rows || !cols) return 0;
    vector<long long> dp(cols, 1);
    for (int r=1; r<rows; ++r) for (int c=1; c<cols; ++c) dp[c] += dp[c-1];
    return dp.back();
}
int lcsLength(const string& a, const string& b) {
    vector<int> prev(b.size()+1,0), cur(b.size()+1,0);
    for (char x : a) {
        fill(cur.begin(),cur.end(),0);
        for (size_t j=1; j<=b.size(); ++j)
            cur[j] = x==b[j-1] ? prev[j-1]+1 : max(prev[j],cur[j-1]);
        swap(prev,cur);
    }
    return prev.back();
}
int main() {
    if (minCoins({1,3,4},6)!=2 || minCoins({2},3)!=-1 || uniquePaths(3,7)!=28 ||
        lcsLength("ABCBDAB","BDCABA")!=4 || lcsLength("","abc")!=0) return 1;
    cout << "Minimum coins: " << minCoins({1,3,4},6) << '\\n';
    cout << "Unique paths: " << uniquePaths(3,7) << '\\n';
    cout << "LCS length: " << lcsLength("ABCBDAB","BDCABA") << '\\n';
    cout << "All Day 108 checks passed.\\n";
}
