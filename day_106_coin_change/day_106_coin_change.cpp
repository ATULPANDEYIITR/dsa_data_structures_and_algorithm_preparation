#include <algorithm>
#include <iostream>
#include <limits>
#include <set>
#include <stdexcept>
#include <vector>

using namespace std;

constexpr int MAX_TARGET = 1000000;

void validateInput(const vector<int>& coins, int target) {
    if (target < 0 || target > MAX_TARGET) {
        throw invalid_argument("Target must be between 0 and 1000000.");
    }

    if (coins.empty()) {
        throw invalid_argument("At least one denomination is required.");
    }

    set<int> seen;

    for (int coin : coins) {
        if (coin <= 0) {
            throw invalid_argument("Coin denominations must be positive.");
        }

        if (!seen.insert(coin).second) {
            throw invalid_argument("Duplicate denominations are not allowed.");
        }
    }
}

int minimumCoins(const vector<int>& coins, int target) {
    const int INF = target + 1;

    vector<int> dp(target + 1, INF);
    dp[0] = 0;

    for (int amount = 1; amount <= target; ++amount) {
        for (int coin : coins) {
            if (coin <= amount) {
                dp[amount] = min(
                    dp[amount],
                    dp[amount - coin] + 1
                );
            }
        }
    }

    return dp[target] == INF ? -1 : dp[target];
}

unsigned long long countCombinations(
    const vector<int>& coins,
    int target
) {
    vector<unsigned long long> dp(target + 1, 0);
    dp[0] = 1;

    vector<int> sortedCoins = coins;
    sort(sortedCoins.begin(), sortedCoins.end());

    for (int coin : sortedCoins) {
        for (int amount = coin; amount <= target; ++amount) {
            if (dp[amount - coin] >
                numeric_limits<unsigned long long>::max() - dp[amount]) {
                throw overflow_error("Combination count overflow.");
            }

            dp[amount] += dp[amount - coin];
        }
    }

    return dp[target];
}

unsigned long long countPermutations(
    const vector<int>& coins,
    int target
) {
    vector<unsigned long long> dp(target + 1, 0);
    dp[0] = 1;

    for (int amount = 1; amount <= target; ++amount) {
        for (int coin : coins) {
            if (coin <= amount) {
                if (dp[amount - coin] >
                    numeric_limits<unsigned long long>::max() - dp[amount]) {
                    throw overflow_error("Permutation count overflow.");
                }

                dp[amount] += dp[amount - coin];
            }
        }
    }

    return dp[target];
}

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    try {
        int n, target;

        if (!(cin >> n >> target)) {
            throw invalid_argument("Expected denomination count and target.");
        }

        if (n <= 0 || n > 100000) {
            throw invalid_argument("Invalid denomination count.");
        }

        vector<int> coins(n);

        for (int i = 0; i < n; ++i) {
            if (!(cin >> coins[i])) {
                throw invalid_argument("Missing coin denomination.");
            }
        }

        string extra;

        if (cin >> extra) {
            throw invalid_argument("Unexpected extra input.");
        }

        validateInput(coins, target);

        cout << "Minimum coins: "
             << minimumCoins(coins, target) << '\n';

        cout << "Number of combinations: "
             << countCombinations(coins, target) << '\n';

        cout << "Number of permutations: "
             << countPermutations(coins, target) << '\n';

    } catch (const exception& error) {
        cerr << "Input error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
