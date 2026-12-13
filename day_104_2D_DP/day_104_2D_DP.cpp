#include <algorithm>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

using int64 = int64_t;
using Grid = vector<vector<int64>>;

constexpr size_t MAX_CELLS = 1'000'000;

void validateGrid(const Grid& grid) {
    if (grid.empty() || grid[0].empty()) {
        throw invalid_argument("Grid must not be empty.");
    }

    const size_t rows = grid.size();
    const size_t cols = grid[0].size();

    if (rows > MAX_CELLS / cols) {
        throw invalid_argument("Grid exceeds maximum supported size.");
    }

    for (const auto& row : grid) {
        if (row.size() != cols) {
            throw invalid_argument("Grid must be rectangular.");
        }
    }
}

int64 checkedAdd(int64 a, int64 b) {
    if (b > 0 && a > numeric_limits<int64>::max() - b) {
        throw overflow_error("Integer overflow.");
    }

    if (b < 0 && a < numeric_limits<int64>::min() - b) {
        throw overflow_error("Integer overflow.");
    }

    return a + b;
}

int64 uniquePaths(const Grid& grid) {
    validateGrid(grid);

    const size_t rows = grid.size();
    const size_t cols = grid[0].size();

    for (const auto& row : grid) {
        for (int64 value : row) {
            if (value != 0 && value != 1) {
                throw invalid_argument(
                    "Unique paths accepts only 0 and 1."
                );
            }
        }
    }

    vector<int64> dp(cols, 0);
    dp[0] = 1;

    for (size_t r = 0; r < rows; ++r) {
        for (size_t c = 0; c < cols; ++c) {
            if (grid[r][c] == 1) {
                dp[c] = 0;
            } else if (c > 0) {
                dp[c] = checkedAdd(dp[c], dp[c - 1]);
            }
        }
    }

    return dp.back();
}

int64 minimumPathCost(const Grid& grid) {
    validateGrid(grid);

    const size_t rows = grid.size();
    const size_t cols = grid[0].size();

    vector<int64> dp(cols, 0);

    for (size_t r = 0; r < rows; ++r) {
        for (size_t c = 0; c < cols; ++c) {
            const int64 value = grid[r][c];

            if (r == 0 && c == 0) {
                dp[c] = value;
            } else if (r == 0) {
                dp[c] = checkedAdd(dp[c - 1], value);
            } else if (c == 0) {
                dp[c] = checkedAdd(dp[c], value);
            } else {
                dp[c] = checkedAdd(
                    min(dp[c], dp[c - 1]),
                    value
                );
            }
        }
    }

    return dp.back();
}

int64 maximumCollection(const Grid& grid) {
    validateGrid(grid);

    const size_t rows = grid.size();
    const size_t cols = grid[0].size();

    vector<int64> dp(cols, 0);

    for (size_t r = 0; r < rows; ++r) {
        for (size_t c = 0; c < cols; ++c) {
            const int64 value = grid[r][c];

            if (r == 0 && c == 0) {
                dp[c] = value;
            } else if (r == 0) {
                dp[c] = checkedAdd(dp[c - 1], value);
            } else if (c == 0) {
                dp[c] = checkedAdd(dp[c], value);
            } else {
                dp[c] = checkedAdd(
                    max(dp[c], dp[c - 1]),
                    value
                );
            }
        }
    }

    return dp.back();
}

int64 solve(const string& mode, const Grid& grid) {
    if (mode == "UNIQUE_PATHS") {
        return uniquePaths(grid);
    }

    if (mode == "MIN_PATH_COST") {
        return minimumPathCost(grid);
    }

    if (mode == "MAX_COLLECTION") {
        return maximumCollection(grid);
    }

    throw invalid_argument("Unsupported operation: " + mode);
}

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    try {
        string mode;
        long long rowsInput, colsInput;

        if (!(cin >> mode >> rowsInput >> colsInput)) {
            throw invalid_argument(
                "Expected: MODE ROWS COLS followed by grid values."
            );
        }

        if (rowsInput <= 0 || colsInput <= 0) {
            throw invalid_argument(
                "Rows and columns must be positive."
            );
        }

        const size_t rows = static_cast<size_t>(rowsInput);
        const size_t cols = static_cast<size_t>(colsInput);

        if (rows > MAX_CELLS / cols) {
            throw invalid_argument(
                "Grid exceeds maximum supported size."
            );
        }

        Grid grid(rows, vector<int64>(cols));

        for (size_t r = 0; r < rows; ++r) {
            for (size_t c = 0; c < cols; ++c) {
                if (!(cin >> grid[r][c])) {
                    throw invalid_argument(
                        "Missing or invalid grid value."
                    );
                }
            }
        }

        string extra;

        if (cin >> extra) {
            throw invalid_argument(
                "Unexpected additional input."
            );
        }

        cout << solve(mode, grid) << '\n';

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
