#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <vector>

using namespace std;

/*
 * Fractional Knapsack and 0/1 Knapsack
 *
 * C++17 optimization engine.
 *
 * Fractional:
 *   Greedy ordering by value-to-weight ratio.
 *
 * 0/1:
 *   Dynamic programming with a one-dimensional
 *   memory-optimized state array.
 */

enum class KnapsackMode {
    FRACTIONAL,
    ZERO_ONE
};

struct Item {
    string id;
    string name;
    double value;
    int weight;

    double ratio() const {
        return value / weight;
    }
};

struct Selection {
    string itemId;
    string name;
    double originalWeight;
    double selectedWeight;
    double fraction;
    double value;
    double ratio;
};

struct Result {
    KnapsackMode mode;
    int capacity;
    double totalWeight;
    double totalValue;
    int remainingCapacity;
    vector<Selection> selections;
};

class KnapsackEngine {
private:
    vector<Item> items;
    int capacity;

    static constexpr double EPSILON = 1e-9;

    void validate() const {
        if (capacity < 0) {
            throw invalid_argument(
                "Capacity cannot be negative."
            );
        }

        if (items.empty()) {
            throw invalid_argument(
                "At least one item is required."
            );
        }

        unordered_set<string> identifiers;

        for (const auto& item : items) {
            if (item.id.empty() || item.name.empty()) {
                throw invalid_argument(
                    "Item ID and name are required."
                );
            }

            if (!identifiers.insert(item.id).second) {
                throw invalid_argument(
                    "Duplicate item identifier: " + item.id
                );
            }

            if (
                !isfinite(item.value) ||
                item.value <= 0 ||
                item.weight <= 0
            ) {
                throw invalid_argument(
                    "Item value and weight must be positive."
                );
            }
        }
    }

public:
    KnapsackEngine(vector<Item> input, int maxCapacity)
        : items(move(input)), capacity(maxCapacity) {
        validate();
    }

    Result fractionalKnapsack() const {
        vector<Item> ordered = items;

        // Sorting requires O(n log n) time.
        sort(
            ordered.begin(),
            ordered.end(),
            [](const Item& a, const Item& b) {
                if (abs(a.ratio() - b.ratio()) > EPSILON) {
                    return a.ratio() > b.ratio();
                }

                return a.id < b.id;
            }
        );

        double remaining = capacity;
        double totalWeight = 0;
        double totalValue = 0;

        vector<Selection> selections;

        for (const auto& item : ordered) {
            if (remaining <= EPSILON) {
                break;
            }

            double selectedWeight = min(
                remaining,
                static_cast<double>(item.weight)
            );

            double fraction =
                selectedWeight / item.weight;

            double selectedValue =
                item.value * fraction;

            selections.push_back({
                item.id,
                item.name,
                static_cast<double>(item.weight),
                selectedWeight,
                fraction,
                selectedValue,
                item.ratio()
            });

            totalWeight += selectedWeight;
            totalValue += selectedValue;
            remaining -= selectedWeight;
        }

        return {
            KnapsackMode::FRACTIONAL,
            capacity,
            totalWeight,
            totalValue,
            static_cast<int>(
                max(0.0, remaining)
            ),
            move(selections)
        };
    }

    Result zeroOneKnapsack() const {
        /*
         * dp[c] stores the maximum value achievable
         * using processed items with capacity c.
         *
         * Descending iteration ensures each item is
         * considered at most once.
         *
         * Time: O(n * capacity).
         * Auxiliary space: O(capacity).
         */

        vector<double> dp(capacity + 1, 0.0);

        // Decision matrix supports reconstruction.
        vector<vector<bool>> selected(
            items.size(),
            vector<bool>(capacity + 1, false)
        );

        for (size_t i = 0; i < items.size(); ++i) {
            int weight = items[i].weight;
            double value = items[i].value;

            for (int c = capacity; c >= weight; --c) {
                double candidate =
                    dp[c - weight] + value;

                if (candidate > dp[c] + EPSILON) {
                    dp[c] = candidate;
                    selected[i][c] = true;
                }
            }
        }

        vector<Selection> selections;

        int remaining = capacity;

        for (int i = static_cast<int>(items.size()) - 1;
             i >= 0;
             --i) {

            if (selected[i][remaining]) {
                const auto& item = items[i];

                selections.push_back({
                    item.id,
                    item.name,
                    static_cast<double>(item.weight),
                    static_cast<double>(item.weight),
                    1.0,
                    item.value,
                    item.ratio()
                });

                remaining -= item.weight;
            }
        }

        reverse(
            selections.begin(),
            selections.end()
        );

        double totalWeight = 0;
        double totalValue = 0;

        for (const auto& selection : selections) {
            totalWeight += selection.selectedWeight;
            totalValue += selection.value;
        }

        return {
            KnapsackMode::ZERO_ONE,
            capacity,
            totalWeight,
            totalValue,
            remaining,
            move(selections)
        };
    }
};

string modeName(KnapsackMode mode) {
    return mode == KnapsackMode::FRACTIONAL
        ? "Fractional Knapsack"
        : "0/1 Knapsack";
}

void displayResult(const Result& result) {
    cout << "\n========================================\n";
    cout << modeName(result.mode) << "\n";
    cout << "========================================\n";

    cout << left
         << setw(15) << "Item"
         << right
         << setw(12) << "Weight"
         << setw(12) << "Fraction"
         << setw(12) << "Value"
         << setw(12) << "Ratio"
         << "\n";

    for (const auto& selection : result.selections) {
        cout << left
             << setw(15) << selection.name
             << right
             << setw(12) << fixed << setprecision(2)
             << selection.selectedWeight
             << setw(11) << setprecision(1)
             << selection.fraction * 100 << "%"
             << setw(12) << setprecision(2)
             << selection.value
             << setw(12) << selection.ratio
             << "\n";
    }

    cout << "----------------------------------------\n";
    cout << "Capacity: " << result.capacity << "\n";
    cout << "Used weight: " << result.totalWeight << "\n";
    cout << "Remaining: " << result.remainingCapacity << "\n";
    cout << "Maximum value: " << result.totalValue << "\n";
}

void runTests() {
    vector<Item> items = {
        {"I1", "Gold", 60, 10},
        {"I2", "Silver", 100, 20},
        {"I3", "Diamond", 120, 30}
    };

    KnapsackEngine engine(items, 50);

    Result fractional = engine.fractionalKnapsack();
    Result zeroOne = engine.zeroOneKnapsack();

    if (abs(fractional.totalValue - 240.0) > 1e-9) {
        throw runtime_error("Fractional test failed.");
    }

    if (abs(zeroOne.totalValue - 220.0) > 1e-9) {
        throw runtime_error("0/1 test failed.");
    }

    if (fractional.totalValue < zeroOne.totalValue) {
        throw runtime_error("Comparison test failed.");
    }

    if (fractional.totalWeight > 50.0 + 1e-9) {
        throw runtime_error("Capacity test failed.");
    }

    bool rejected = false;

    try {
        KnapsackEngine invalid(
            {{"X", "Invalid", 10, 0}},
            10
        );
    } catch (const invalid_argument&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Validation test failed.");
    }

    cout << "\nAll tests passed.\n";
}

int main() {
    try {
        vector<Item> inventory = {
            {"I1", "Gold", 60, 10},
            {"I2", "Silver", 100, 20},
            {"I3", "Diamond", 120, 30},
            {"I4", "Platinum", 80, 40},
            {"I5", "Copper", 30, 5}
        };

        const int capacity = 50;

        KnapsackEngine engine(inventory, capacity);

        Result fractional = engine.fractionalKnapsack();
        Result zeroOne = engine.zeroOneKnapsack();

        displayResult(fractional);
        displayResult(zeroOne);

        cout << "\nOPTIMAL VALUE COMPARISON\n";

        cout << "Fractional: "
             << fractional.totalValue << "\n";

        cout << "0/1: "
             << zeroOne.totalValue << "\n";

        cout << "Fractional advantage: "
             << fractional.totalValue - zeroOne.totalValue
             << "\n";

        if (
            fractional.totalValue + 1e-9 <
            zeroOne.totalValue
        ) {
            throw runtime_error(
                "Fractional optimality invariant violated."
            );
        }

        runTests();

    } catch (const exception& error) {
        cerr << "ERROR: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
