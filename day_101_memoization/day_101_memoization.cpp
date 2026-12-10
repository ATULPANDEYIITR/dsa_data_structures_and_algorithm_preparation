#include <algorithm>
#include <chrono>
#include <cstdint>
#include <functional>
#include <iostream>
#include <map>
#include <set>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

using Integer = unsigned long long;

// =====================================================
// 1. Validation utilities
// =====================================================

void validateNonNegative(int n, const string& name) {
    if (n < 0) {
        throw invalid_argument(name + " cannot be negative");
    }
}

// =====================================================
// 2. Memoization statistics
// =====================================================

struct CacheStatistics {
    uint64_t hits = 0;
    uint64_t misses = 0;

    void display() const {
        cout << "Hits: " << hits
             << ", Misses: " << misses
             << ", Requests: " << hits + misses
             << '\n';
    }
};

// =====================================================
// 3. Fibonacci service
// =====================================================

class FibonacciService {
private:
    unordered_map<int, Integer> memo;
    CacheStatistics statistics;

public:
    Integer solve(int n) {
        validateNonNegative(n, "Fibonacci input");

        auto found = memo.find(n);

        if (found != memo.end()) {
            statistics.hits++;
            return found->second;
        }

        statistics.misses++;

        Integer result;

        if (n <= 1) {
            result = static_cast<Integer>(n);
        } else {
            // Detect overflow before adding unsigned values.
            Integer first = solve(n - 1);
            Integer second = solve(n - 2);

            if (first > UINT64_MAX - second) {
                throw overflow_error("Fibonacci result exceeds uint64_t");
            }

            result = first + second;
        }

        memo.emplace(n, result);
        return result;
    }

    Integer bottomUp(int n) const {
        validateNonNegative(n, "Fibonacci input");

        Integer previous = 0;
        Integer current = 1;

        for (int i = 0; i < n; ++i) {
            if (previous > UINT64_MAX - current) {
                throw overflow_error("Fibonacci result exceeds uint64_t");
            }

            Integer next = previous + current;
            previous = current;
            current = next;
        }

        return previous;
    }

    void displayStatistics() const {
        statistics.display();
    }
};

// =====================================================
// 4. Climbing stairs service
// =====================================================

class ClimbingStairsService {
private:
    map<int, Integer> memo;

    Integer calculate(int n) {
        auto found = memo.find(n);

        if (found != memo.end()) {
            return found->second;
        }

        Integer first = calculate(n - 1);
        Integer second = calculate(n - 2);

        if (first > UINT64_MAX - second) {
            throw overflow_error("Climbing stairs count overflow");
        }

        Integer result = first + second;
        memo.emplace(n, result);

        return result;
    }

public:
    Integer solve(int n) {
        validateNonNegative(n, "Stair count");

        if (n <= 1) {
            return 1;
        }

        memo[0] = 1;
        memo[1] = 1;

        return calculate(n);
    }

    Integer bottomUp(int n) const {
        validateNonNegative(n, "Stair count");

        Integer previous = 1;
        Integer current = 1;

        for (int i = 2; i <= n; ++i) {
            if (previous > UINT64_MAX - current) {
                throw overflow_error("Climbing stairs count overflow");
            }

            Integer next = previous + current;
            previous = current;
            current = next;
        }

        return current;
    }
};

// =====================================================
// 5. Arbitrary step-size counting
// =====================================================

class GeneralStairCounter {
private:
    vector<int> steps;
    vector<Integer> memo;

    Integer calculate(int remaining) {
        if (remaining == 0) {
            return 1;
        }

        if (memo[remaining] != 0) {
            return memo[remaining];
        }

        Integer result = 0;

        for (int step : steps) {
            if (step > remaining) {
                break;
            }

            Integer ways = calculate(remaining - step);

            if (result > UINT64_MAX - ways) {
                throw overflow_error("Stair count overflow");
            }

            result += ways;
        }

        memo[remaining] = result;
        return result;
    }

public:
    GeneralStairCounter(int n, vector<int> allowedSteps)
        : steps(move(allowedSteps)) {

        validateNonNegative(n, "Stair count");

        if (steps.empty()) {
            throw invalid_argument("At least one step is required");
        }

        for (int step : steps) {
            if (step <= 0) {
                throw invalid_argument("Step sizes must be positive");
            }
        }

        sort(steps.begin(), steps.end());

        if (adjacent_find(steps.begin(), steps.end()) != steps.end()) {
            throw invalid_argument("Duplicate step sizes are not allowed");
        }

        memo.assign(static_cast<size_t>(n) + 1, 0);
    }

    Integer solve(int n) {
        validateNonNegative(n, "Stair count");

        if (static_cast<size_t>(n) >= memo.size()) {
            throw out_of_range("Requested stair count exceeds initialized capacity");
        }

        return calculate(n);
    }
};

// =====================================================
// 6. Grid path counting
// =====================================================

struct Position {
    int row;
    int column;

    bool operator<(const Position& other) const {
        if (row != other.row) {
            return row < other.row;
        }

        return column < other.column;
    }
};

class GridPathService {
private:
    int rows;
    int columns;

    set<Position> blocked;
    map<Position, Integer> memo;

    Integer calculate(int row, int column) {
        if (row >= rows || column >= columns) {
            return 0;
        }

        Position position{row, column};

        if (blocked.count(position)) {
            return 0;
        }

        if (row == rows - 1 && column == columns - 1) {
            return 1;
        }

        auto found = memo.find(position);

        if (found != memo.end()) {
            return found->second;
        }

        Integer fromBelow = calculate(row + 1, column);
        Integer fromRight = calculate(row, column + 1);

        if (fromBelow > UINT64_MAX - fromRight) {
            throw overflow_error("Grid path count overflow");
        }

        Integer result = fromBelow + fromRight;

        memo.emplace(position, result);

        return result;
    }

public:
    GridPathService(
        int gridRows,
        int gridColumns,
        const set<Position>& obstacles = {}
    ) : rows(gridRows), columns(gridColumns), blocked(obstacles) {

        if (rows <= 0 || columns <= 0) {
            throw invalid_argument("Grid dimensions must be positive");
        }

        for (const auto& cell : blocked) {
            if (
                cell.row < 0 || cell.row >= rows ||
                cell.column < 0 || cell.column >= columns
            ) {
                throw invalid_argument("Blocked cell outside grid");
            }
        }
    }

    Integer solve() {
        return calculate(0, 0);
    }

    Integer bottomUp() const {
        vector<Integer> dp(columns, 0);

        for (int row = 0; row < rows; ++row) {
            for (int column = 0; column < columns; ++column) {
                Position position{row, column};

                if (blocked.count(position)) {
                    dp[column] = 0;
                    continue;
                }

                if (row == 0 && column == 0) {
                    dp[column] = 1;
                    continue;
                }

                Integer fromLeft =
                    column > 0 ? dp[column - 1] : 0;

                if (dp[column] > UINT64_MAX - fromLeft) {
                    throw overflow_error("Grid path count overflow");
                }

                dp[column] += fromLeft;
            }
        }

        return dp.back();
    }

    size_t cachedStates() const {
        return memo.size();
    }
};

// =====================================================
// 7. Timing utility
// =====================================================

template <typename Function>
void benchmark(const string& name, Function operation) {
    auto start = chrono::steady_clock::now();

    Integer result = operation();

    auto end = chrono::steady_clock::now();

    auto elapsed =
        chrono::duration<double, milli>(end - start).count();

    cout << name
         << ": " << result
         << " | " << elapsed << " ms\n";
}

// =====================================================
// 8. Tests
// =====================================================

void runTests() {
    FibonacciService fibonacci;

    if (fibonacci.solve(10) != 55) {
        throw runtime_error("Fibonacci test failed");
    }

    if (fibonacci.bottomUp(20) != 6765) {
        throw runtime_error("Fibonacci tabulation test failed");
    }

    ClimbingStairsService stairs;

    if (stairs.solve(5) != 8) {
        throw runtime_error("Climbing stairs test failed");
    }

    GeneralStairCounter general(5, {1, 2, 3});

    if (general.solve(5) != 13) {
        throw runtime_error("General stair counter test failed");
    }

    GridPathService grid(3, 3);

    if (grid.solve() != 6) {
        throw runtime_error("Grid path test failed");
    }

    GridPathService blockedGrid(
        3,
        3,
        {{1, 1}}
    );

    if (blockedGrid.solve() != 2) {
        throw runtime_error("Blocked grid test failed");
    }

    bool rejected = false;

    try {
        fibonacci.solve(-1);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Negative input validation failed");
    }

    cout << "All tests passed.\n";
}

// =====================================================
// 9. Application
// =====================================================

int main() {
    try {
        cout << "========== FIBONACCI ==========\n";

        FibonacciService fibonacci;

        benchmark("Memoized Fibonacci", [&]() {
            return fibonacci.solve(40);
        });

        benchmark("Bottom-up Fibonacci", [&]() {
            return fibonacci.bottomUp(40);
        });

        fibonacci.displayStatistics();

        cout << "\n========== CLIMBING STAIRS ==========\n";

        ClimbingStairsService stairs;

        benchmark("Memoized stairs", [&]() {
            return stairs.solve(40);
        });

        benchmark("Bottom-up stairs", [&]() {
            return stairs.bottomUp(40);
        });

        GeneralStairCounter general(20, {1, 2, 3});

        benchmark("Three-step combinations", [&]() {
            return general.solve(20);
        });

        cout << "\n========== GRID PATHS ==========\n";

        GridPathService grid(
            8,
            8,
            {{2, 3}, {3, 3}, {5, 4}}
        );

        benchmark("Memoized grid paths", [&]() {
            return grid.solve();
        });

        benchmark("Bottom-up grid paths", [&]() {
            return grid.bottomUp();
        });

        cout << "Cached states: " << grid.cachedStates() << '\n';

        cout << "\n========== VALIDATION ==========\n";

        runTests();

        cout << "\nExecution completed successfully.\n";

    } catch (const exception& error) {
        cerr << "Application error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
