#include <algorithm>
#include <cstdint>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

using Int64 = long long;
using BigInt = unsigned __int128;

void validateNumbers(const vector<int>& numbers) {
    for (int number : numbers) {
        if (number < 0) {
            throw invalid_argument(
                "Numbers must be non-negative."
            );
        }
    }
}

void validateNonNegative(int value, const string& name) {
    if (value < 0) {
        throw invalid_argument(
            name + " must be non-negative."
        );
    }
}

Int64 checkedSum(const vector<int>& numbers) {
    Int64 total = 0;

    for (int number : numbers) {
        if (total > numeric_limits<Int64>::max() - number) {
            throw overflow_error("Sum overflow.");
        }
        total += number;
    }

    return total;
}

struct KnapsackResult {
    Int64 maximumValue;
    vector<int> selectedIndices;
    Int64 totalWeight;
};

KnapsackResult knapsack01(
    const vector<int>& weights,
    const vector<Int64>& values,
    int capacity
) {
    validateNumbers(weights);
    validateNonNegative(capacity, "Capacity");

    if (weights.size() != values.size()) {
        throw invalid_argument(
            "Weights and values must have equal lengths."
        );
    }

    for (Int64 value : values) {
        if (value < 0) {
            throw invalid_argument(
                "Values must be non-negative."
            );
        }
    }

    const size_t n = weights.size();

    vector<Int64> dp(capacity + 1, 0);
    vector<vector<bool>> selected(
        n, vector<bool>(capacity + 1, false)
    );

    for (size_t i = 0; i < n; ++i) {
        for (int c = capacity; c >= weights[i]; --c) {
            Int64 previous = dp[c - weights[i]];

            if (values[i] >
                numeric_limits<Int64>::max() - previous) {
                throw overflow_error("Knapsack value overflow.");
            }

            Int64 candidate = previous + values[i];

            if (candidate > dp[c]) {
                dp[c] = candidate;
                selected[i][c] = true;
            }
        }
    }

    vector<int> indices;
    int remaining = capacity;
    Int64 totalWeight = 0;

    for (int i = static_cast<int>(n) - 1; i >= 0; --i) {
        if (selected[i][remaining]) {
            indices.push_back(i);
            remaining -= weights[i];
            totalWeight += weights[i];
        }
    }

    reverse(indices.begin(), indices.end());

    return {dp[capacity], indices, totalWeight};
}

struct SubsetResult {
    bool exists;
    vector<int> selectedIndices;
};

SubsetResult subsetSum(
    const vector<int>& numbers,
    int target
) {
    validateNumbers(numbers);
    validateNonNegative(target, "Target");

    if (target > checkedSum(numbers)) {
        return {false, {}};
    }

    vector<bool> reachable(target + 1, false);
    vector<int> parentSum(target + 1, -1);
    vector<int> parentIndex(target + 1, -1);

    reachable[0] = true;

    for (int i = 0; i < static_cast<int>(numbers.size()); ++i) {
        int number = numbers[i];

        for (int current = target; current >= number; --current) {
            if (!reachable[current] &&
                reachable[current - number]) {
                reachable[current] = true;
                parentSum[current] = current - number;
                parentIndex[current] = i;
            }
        }
    }

    if (!reachable[target]) {
        return {false, {}};
    }

    vector<int> indices;
    int current = target;

    while (current > 0) {
        int index = parentIndex[current];

        if (index < 0) {
            throw logic_error("Subset reconstruction failed.");
        }

        indices.push_back(index);
        current = parentSum[current];
    }

    reverse(indices.begin(), indices.end());

    return {true, indices};
}

struct PartitionResult {
    bool possible;
    vector<int> first;
    vector<int> second;
};

PartitionResult equalPartition(const vector<int>& numbers) {
    validateNumbers(numbers);

    Int64 total = checkedSum(numbers);

    if (total % 2 != 0) {
        return {false, {}, {}};
    }

    if (total / 2 > numeric_limits<int>::max()) {
        throw length_error("Partition target is too large.");
    }

    auto result = subsetSum(
        numbers, static_cast<int>(total / 2)
    );

    if (!result.exists) {
        return {false, {}, {}};
    }

    vector<bool> chosen(numbers.size(), false);

    for (int index : result.selectedIndices) {
        chosen[index] = true;
    }

    vector<int> first, second;

    for (size_t i = 0; i < numbers.size(); ++i) {
        if (chosen[i]) {
            first.push_back(numbers[i]);
        } else {
            second.push_back(numbers[i]);
        }
    }

    return {true, first, second};
}

Int64 minimumSubsetDifference(
    const vector<int>& numbers
) {
    validateNumbers(numbers);

    Int64 total = checkedSum(numbers);
    Int64 half = total / 2;

    if (half > numeric_limits<int>::max()) {
        throw length_error("DP target is too large.");
    }

    vector<bool> reachable(
        static_cast<size_t>(half) + 1, false
    );

    reachable[0] = true;

    for (int number : numbers) {
        for (Int64 current = half; current >= number; --current) {
            if (reachable[current - number]) {
                reachable[current] = true;
            }
        }
    }

    for (Int64 current = half; current >= 0; --current) {
        if (reachable[current]) {
            return total - 2 * current;
        }
    }

    return total;
}

BigInt targetSum(
    const vector<int>& numbers,
    Int64 target
) {
    validateNumbers(numbers);

    Int64 total = checkedSum(numbers);

    if (target < -total || target > total) {
        return 0;
    }

    Int64 transformed = total + target;

    if (transformed % 2 != 0) {
        return 0;
    }

    Int64 required = transformed / 2;

    if (required > numeric_limits<int>::max()) {
        throw length_error("Target DP size is too large.");
    }

    vector<BigInt> dp(
        static_cast<size_t>(required) + 1, 0
    );

    dp[0] = 1;

    for (int number : numbers) {
        for (Int64 current = required; current >= number; --current) {
            dp[current] += dp[current - number];
        }
    }

    return dp[required];
}

string toString(BigInt value) {
    if (value == 0) return "0";

    string result;

    while (value > 0) {
        result.push_back('0' + value % 10);
        value /= 10;
    }

    reverse(result.begin(), result.end());
    return result;
}

void printIndices(const vector<int>& indices) {
    cout << "[";

    for (size_t i = 0; i < indices.size(); ++i) {
        if (i) cout << ", ";
        cout << indices[i];
    }

    cout << "]";
}

int main() {
    try {
        cout << "KNAPSACK AND SUBSET SUM TOOLKIT\n";

        cout << "\n1. 0/1 Knapsack\n";

        auto k = knapsack01(
            {1, 3, 4, 5},
            {1, 4, 5, 7},
            7
        );

        cout << "Maximum value: " << k.maximumValue << "\n";
        cout << "Selected indices: ";
        printIndices(k.selectedIndices);
        cout << "\nTotal weight: " << k.totalWeight << "\n";

        cout << "\n2. Subset Sum\n";

        auto s = subsetSum({3, 34, 4, 12, 5, 2}, 9);

        cout << "Exists: " << boolalpha << s.exists << "\n";
        cout << "Selected indices: ";
        printIndices(s.selectedIndices);
        cout << "\n";

        cout << "\n3. Equal Partition\n";

        auto p = equalPartition({1, 5, 11, 5});

        cout << "Possible: " << p.possible << "\n";

        cout << "\n4. Minimum Subset Difference\n";

        cout << minimumSubsetDifference({1, 6, 11, 5})
             << "\n";

        cout << "\n5. Target Sum\n";

        cout << toString(
            targetSum({1, 1, 1, 1, 1}, 3)
        ) << "\n";

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
