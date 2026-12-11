#include <algorithm>
#include <cassert>
#include <chrono>
#include <cmath>
#include <functional>
#include <iomanip>
#include <iostream>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

enum class Operation {
    SUM,
    MINIMUM,
    MAXIMUM
};

struct Dependency {
    int previous;
    long long increment;
};

using Choice = vector<Dependency>;

class DPProblem {
private:
    string name;
    int size;
    map<int, long long> baseCases;
    Operation operation;
    function<vector<Choice>(int)> choices;

public:
    DPProblem(
        string problemName,
        int problemSize,
        map<int, long long> bases,
        Operation op,
        function<vector<Choice>(int)> recurrence
    )
        : name(move(problemName)),
          size(problemSize),
          baseCases(move(bases)),
          operation(op),
          choices(move(recurrence)) {
        validate();
    }

    void validate() const {
        if (size < 0) {
            throw invalid_argument("Problem size cannot be negative.");
        }

        if (baseCases.empty()) {
            throw invalid_argument("At least one base case is required.");
        }

        for (const auto& [index, value] : baseCases) {
            if (index < 0 || index > size) {
                throw invalid_argument("Invalid base-case index.");
            }
        }

        for (int i = 0; i <= size; ++i) {
            if (baseCases.count(i)) continue;

            for (const auto& alternative : choices(i)) {
                if (alternative.empty()) {
                    throw invalid_argument("Empty recurrence alternative.");
                }

                for (const auto& dependency : alternative) {
                    if (dependency.previous < 0 ||
                        dependency.previous >= i) {
                        throw invalid_argument(
                            "DP dependency must refer to an earlier state."
                        );
                    }
                }
            }
        }
    }

    void validateTarget(int target) const {
        if (target < 0 || target > size) {
            throw out_of_range("Target outside DP table.");
        }
    }

    long long evaluate(
        int index,
        const function<long long(int)>& lookup
    ) const {
        vector<long long> candidates;

        for (const auto& alternative : choices(index)) {
            long long candidate = 0;

            for (const auto& dependency : alternative) {
                candidate += lookup(dependency.previous)
                           + dependency.increment;
            }

            candidates.push_back(candidate);
        }

        if (candidates.empty()) {
            return numeric_limits<long long>::max() / 4;
        }

        if (operation == Operation::SUM) {
            long long result = 0;
            for (long long value : candidates) result += value;
            return result;
        }

        if (operation == Operation::MINIMUM) {
            return *min_element(candidates.begin(), candidates.end());
        }

        return *max_element(candidates.begin(), candidates.end());
    }

    long long recursive(int target) const {
        validateTarget(target);

        function<long long(int)> solve = [&](int index) -> long long {
            auto base = baseCases.find(index);

            if (base != baseCases.end()) {
                return base->second;
            }

            return evaluate(index, solve);
        };

        return solve(target);
    }

    long long memoized(int target) const {
        validateTarget(target);

        vector<long long> cache(
            size + 1,
            numeric_limits<long long>::lowest()
        );

        vector<bool> computed(size + 1, false);

        function<long long(int)> solve = [&](int index) -> long long {
            if (computed[index]) return cache[index];

            auto base = baseCases.find(index);

            if (base != baseCases.end()) {
                cache[index] = base->second;
            } else {
                cache[index] = evaluate(index, solve);
            }

            computed[index] = true;
            return cache[index];
        };

        return solve(target);
    }

    vector<long long> tabulated() const {
        const long long INF = numeric_limits<long long>::max() / 4;

        vector<long long> dp(size + 1, INF);

        for (const auto& [index, value] : baseCases) {
            dp[index] = value;
        }

        for (int i = 0; i <= size; ++i) {
            if (baseCases.count(i)) continue;

            dp[i] = evaluate(i, [&](int previous) {
                return dp[previous];
            });
        }

        return dp;
    }

    const string& getName() const {
        return name;
    }

    int getSize() const {
        return size;
    }
};

DPProblem fibonacciProblem(int n) {
    return DPProblem(
        "Fibonacci",
        n,
        n >= 1
            ? map<int, long long>{{0, 0}, {1, 1}}
            : map<int, long long>{{0, 0}},
        Operation::SUM,
        [](int i) {
            return vector<Choice>{
                {{i - 1, 0}, {i - 2, 0}}
            };
        }
    );
}

DPProblem climbingStairsProblem(int n) {
    return DPProblem(
        "Climbing Stairs",
        n,
        n >= 1
            ? map<int, long long>{{0, 1}, {1, 1}}
            : map<int, long long>{{0, 1}},
        Operation::SUM,
        [](int i) {
            return vector<Choice>{
                {{i - 1, 0}, {i - 2, 0}}
            };
        }
    );
}

DPProblem minCostProblem(const vector<int>& cost) {
    for (int value : cost) {
        if (value < 0) {
            throw invalid_argument("Costs must be non-negative.");
        }
    }

    int n = static_cast<int>(cost.size());

    return DPProblem(
        "Minimum Cost Climbing Stairs",
        n,
        {{0, 0}, {1, 0}},
        Operation::MINIMUM,
        [cost](int i) {
            return vector<Choice>{
                {{i - 1, cost[i - 1]}},
                {{i - 2, cost[i - 2]}}
            };
        }
    );
}

DPProblem houseRobberProblem(const vector<int>& houses) {
    for (int value : houses) {
        if (value < 0) {
            throw invalid_argument("House values cannot be negative.");
        }
    }

    int n = static_cast<int>(houses.size());
    map<int, long long> bases{{0, 0}};

    if (n > 0) bases[1] = houses[0];

    return DPProblem(
        "House Robber",
        n,
        bases,
        Operation::MAXIMUM,
        [houses](int i) {
            return vector<Choice>{
                {{i - 1, 0}},
                {{i - 2, houses[i - 1]}}
            };
        }
    );
}

DPProblem coinChangeProblem(
    vector<int> coins,
    int amount
) {
    if (amount < 0) {
        throw invalid_argument("Amount cannot be negative.");
    }

    for (int coin : coins) {
        if (coin <= 0) {
            throw invalid_argument(
                "Coin denominations must be positive."
            );
        }
    }

    sort(coins.begin(), coins.end());
    coins.erase(unique(coins.begin(), coins.end()), coins.end());

    if (coins.empty() && amount != 0) {
        throw invalid_argument("At least one denomination is required.");
    }

    return DPProblem(
        "Coin Change",
        amount,
        {{0, 0}},
        Operation::MINIMUM,
        [coins](int i) {
            vector<Choice> result;

            for (int coin : coins) {
                if (coin <= i) {
                    result.push_back({{i - coin, 1}});
                }
            }

            return result;
        }
    );
}

long long fibonacciOptimized(int n) {
    if (n < 0) throw invalid_argument("Negative Fibonacci index.");

    long long previous = 0;
    long long current = 1;

    for (int i = 0; i < n; ++i) {
        long long next = previous + current;
        previous = current;
        current = next;
    }

    return previous;
}

long long stairsOptimized(int n) {
    if (n < 0) throw invalid_argument("Negative stair count.");

    long long previous = 1;
    long long current = 1;

    for (int i = 0; i < n; ++i) {
        long long next = previous + current;
        previous = current;
        current = next;
    }

    return previous;
}

void report(const DPProblem& problem) {
    using Clock = chrono::steady_clock;

    auto start = Clock::now();
    long long memoResult = problem.memoized(problem.getSize());
    auto memoEnd = Clock::now();

    start = Clock::now();
    vector<long long> dp = problem.tabulated();
    auto tableEnd = Clock::now();

    long long tableResult = dp.back();

    if (memoResult != tableResult) {
        throw logic_error("Memoization and tabulation disagree.");
    }

    cout << "\n" << problem.getName() << "\n";
    cout << string(48, '-') << "\n";

    cout << "Target:       " << problem.getSize() << "\n";
    cout << "Memoized:     " << memoResult << "\n";
    cout << "Tabulated:    " << tableResult << "\n";

    cout << fixed << setprecision(6);

    cout << "Memo time:    "
         << chrono::duration<double, milli>(memoEnd - start).count()
         << " ms\n";

    cout << "Table time:   "
         << chrono::duration<double, milli>(tableEnd - memoEnd).count()
         << " ms\n";

    cout << "DP states:    ";

    for (long long value : dp) {
        if (value >= numeric_limits<long long>::max() / 4) {
            cout << "INF ";
        } else {
            cout << value << " ";
        }
    }

    cout << "\n";
}

void runTests() {
    assert(fibonacciOptimized(0) == 0);
    assert(fibonacciOptimized(10) == 55);
    assert(stairsOptimized(5) == 8);

    assert(minCostProblem({10, 15, 20}).tabulated().back() == 15);
    assert(houseRobberProblem({2, 7, 9, 3, 1}).tabulated().back() == 12);
    assert(coinChangeProblem({1, 2, 5}, 11).tabulated().back() == 3);

    const long long INF = numeric_limits<long long>::max() / 4;
    assert(coinChangeProblem({2, 4}, 7).tabulated().back() == INF);

    assert(houseRobberProblem({}).tabulated().back() == 0);
    assert(minCostProblem({}).tabulated().back() == 0);

    bool rejected = false;

    try {
        coinChangeProblem({0, 1}, 5);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    assert(rejected);

    rejected = false;

    try {
        fibonacciProblem(-1);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    assert(rejected);

    cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        runTests();

        cout << "\nBOTTOM-UP DYNAMIC PROGRAMMING\n";
        cout << "Recursive -> Memoized -> Tabulated\n";

        report(fibonacciProblem(10));
        report(climbingStairsProblem(8));
        report(minCostProblem({10, 15, 20}));
        report(houseRobberProblem({2, 7, 9, 3, 1}));
        report(coinChangeProblem({1, 2, 5}, 11));
        report(coinChangeProblem({2, 4}, 7));
        report(houseRobberProblem({}));

        cout << "\nSpace-optimized Fibonacci: "
             << fibonacciOptimized(10) << "\n";

        cout << "Space-optimized stairs: "
             << stairsOptimized(8) << "\n";

        cout << "\nExecution completed successfully.\n";
    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
