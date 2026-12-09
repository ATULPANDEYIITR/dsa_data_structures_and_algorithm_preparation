#include <algorithm>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

/*
 * Dynamic Programming Fundamentals
 *
 * Repository-independent optimization examples:
 * 1. Recursive Fibonacci
 * 2. Memoized Fibonacci
 * 3. Tabulated Fibonacci
 * 4. Weighted interval scheduling
 * 5. State reconstruction
 *
 * Compile:
 * g++ -std=c++17 -O2 -Wall -Wextra -pedantic dp_fundamentals.cpp -o dp
 *
 * Run:
 * ./dp
 */

using Integer = int64_t;

void validateNonNegative(int n, const string& name) {
    if (n < 0) {
        throw invalid_argument(name + " cannot be negative");
    }
}

Integer checkedAdd(Integer a, Integer b) {
    if (b > 0 && a > numeric_limits<Integer>::max() - b) {
        throw overflow_error("Integer addition overflow");
    }

    if (b < 0 && a < numeric_limits<Integer>::min() - b) {
        throw overflow_error("Integer addition underflow");
    }

    return a + b;
}

Integer recursiveFibonacci(int n) {
    validateNonNegative(n, "n");

    if (n > 40) {
        throw invalid_argument("Naive recursion limited to n <= 40");
    }

    if (n <= 1) return n;

    return checkedAdd(
        recursiveFibonacci(n - 1),
        recursiveFibonacci(n - 2)
    );
}

class MemoizedFibonacci {
private:
    unordered_map<int, Integer> cache;

    Integer solve(int n) {
        auto found = cache.find(n);

        if (found != cache.end()) {
            return found->second;
        }

        Integer result = checkedAdd(
            solve(n - 1),
            solve(n - 2)
        );

        cache.emplace(n, result);

        return result;
    }

public:
    MemoizedFibonacci() {
        cache.emplace(0, 0);
        cache.emplace(1, 1);
    }

    Integer calculate(int n) {
        validateNonNegative(n, "n");

        if (n > 90) {
            throw invalid_argument(
                "Fibonacci result exceeds signed 64-bit range"
            );
        }

        return solve(n);
    }

    size_t evaluatedStates() const {
        return cache.size();
    }
};

Integer tabulatedFibonacci(int n) {
    validateNonNegative(n, "n");

    if (n > 90) {
        throw invalid_argument("n exceeds supported range");
    }

    if (n <= 1) return n;

    vector<Integer> dp(n + 1, 0);
    dp[1] = 1;

    for (int i = 2; i <= n; ++i) {
        dp[i] = checkedAdd(dp[i - 1], dp[i - 2]);
    }

    return dp[n];
}

Integer optimizedFibonacci(int n) {
    validateNonNegative(n, "n");

    if (n > 90) {
        throw invalid_argument("n exceeds supported range");
    }

    Integer previous = 0;
    Integer current = 1;

    for (int i = 2; i <= n; ++i) {
        Integer next = checkedAdd(previous, current);
        previous = current;
        current = next;
    }

    return n == 0 ? 0 : current;
}

struct Job {
    int id;
    Integer start;
    Integer finish;
    Integer profit;
};

struct ScheduleResult {
    Integer maximumProfit;
    vector<int> selectedJobs;
};

class WeightedIntervalScheduler {
private:
    vector<Job> jobs;
    vector<int> predecessor;
    vector<Integer> dp;

    static bool compatible(const Job& previous, const Job& current) {
        return previous.finish <= current.start;
    }

public:
    explicit WeightedIntervalScheduler(vector<Job> input)
        : jobs(std::move(input)) {

        for (const auto& job : jobs) {
            if (job.id < 0 ||
                job.start < 0 ||
                job.finish <= job.start ||
                job.profit < 0) {
                throw invalid_argument("Invalid job definition");
            }
        }

        sort(
            jobs.begin(),
            jobs.end(),
            [](const Job& a, const Job& b) {
                if (a.finish != b.finish) {
                    return a.finish < b.finish;
                }

                return a.id < b.id;
            }
        );
    }

    ScheduleResult solve() {
        const int n = static_cast<int>(jobs.size());

        predecessor.assign(n, -1);
        dp.assign(n + 1, 0);

        // Binary search finds the last compatible job.
        for (int i = 0; i < n; ++i) {
            int low = 0;
            int high = i - 1;
            int best = -1;

            while (low <= high) {
                int mid = low + (high - low) / 2;

                if (compatible(jobs[mid], jobs[i])) {
                    best = mid;
                    low = mid + 1;
                } else {
                    high = mid - 1;
                }
            }

            predecessor[i] = best;
        }

        // State: dp[i] is the best profit using the first i jobs.
        for (int i = 1; i <= n; ++i) {
            int index = i - 1;

            Integer excluded = dp[i - 1];

            Integer included = jobs[index].profit;

            if (predecessor[index] >= 0) {
                included = checkedAdd(
                    included,
                    dp[predecessor[index] + 1]
                );
            }

            dp[i] = max(excluded, included);
        }

        // Reconstruct the optimal schedule.
        vector<int> selected;
        int i = n;

        while (i > 0) {
            int index = i - 1;
            Integer included = jobs[index].profit;

            if (predecessor[index] >= 0) {
                included = checkedAdd(
                    included,
                    dp[predecessor[index] + 1]
                );
            }

            if (included > dp[i - 1]) {
                selected.push_back(jobs[index].id);
                i = predecessor[index] + 1;
            } else {
                --i;
            }
        }

        reverse(selected.begin(), selected.end());

        return {dp[n], selected};
    }
};

void demonstrate() {
    cout << "DYNAMIC PROGRAMMING FUNDAMENTALS\n\n";

    cout << "1. Recursive Fibonacci\n";
    cout << "F(10): " << recursiveFibonacci(10) << "\n";

    cout << "\n2. Memoization\n";

    MemoizedFibonacci memo;
    cout << "F(50): " << memo.calculate(50) << "\n";
    cout << "Cached states: " << memo.evaluatedStates() << "\n";

    cout << "\n3. Tabulation\n";
    cout << "F(50): " << tabulatedFibonacci(50) << "\n";

    cout << "\n4. Space Optimization\n";
    cout << "F(50): " << optimizedFibonacci(50) << "\n";

    cout << "\n5. Weighted Interval Scheduling\n";

    vector<Job> jobs = {
        {1, 1, 3, 5},
        {2, 2, 5, 6},
        {3, 4, 6, 5},
        {4, 6, 7, 4},
        {5, 5, 8, 11},
        {6, 7, 9, 2}
    };

    WeightedIntervalScheduler scheduler(jobs);
    ScheduleResult result = scheduler.solve();

    cout << "Maximum profit: " << result.maximumProfit << "\n";
    cout << "Selected job IDs: ";

    for (int id : result.selectedJobs) {
        cout << id << " ";
    }

    cout << "\n";

    cout << "\n6. Verification\n";

    if (recursiveFibonacci(10) != 55 ||
        memo.calculate(10) != 55 ||
        tabulatedFibonacci(10) != 55 ||
        optimizedFibonacci(10) != 55 ||
        result.maximumProfit != 17) {
        throw runtime_error("Verification failed");
    }

    cout << "All tests passed.\n";
}

int main() {
    try {
        demonstrate();
        return 0;
    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }
}
