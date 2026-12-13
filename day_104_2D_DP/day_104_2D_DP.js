"use strict";

/**
 * 2D Dynamic Programming Toolkit
 *
 * Supported operations:
 * UNIQUE_PATHS
 * MIN_PATH_COST
 * MAX_COLLECTION
 *
 * Movement: Right and Down.
 */

const fs = require("node:fs");

const MAX_CELLS = 1_000_000;

function validateGrid(grid) {
    if (!Array.isArray(grid) || grid.length === 0) {
        throw new Error("Grid must contain at least one row.");
    }

    if (!Array.isArray(grid[0]) || grid[0].length === 0) {
        throw new Error("Grid must contain at least one column.");
    }

    const rows = grid.length;
    const cols = grid[0].length;

    if (rows * cols > MAX_CELLS) {
        throw new Error("Grid exceeds the maximum supported size.");
    }

    for (const row of grid) {
        if (!Array.isArray(row) || row.length !== cols) {
            throw new Error("Grid must be rectangular.");
        }

        for (const value of row) {
            if (!Number.isSafeInteger(value)) {
                throw new Error("Grid values must be safe integers.");
            }
        }
    }

    return { rows, cols };
}

function checkedAdd(a, b) {
    const result = a + b;

    if (!Number.isSafeInteger(result)) {
        throw new Error("Numeric overflow: result exceeds safe integer range.");
    }

    return result;
}

function uniquePaths(grid) {
    const { rows, cols } = validateGrid(grid);

    for (const row of grid) {
        for (const value of row) {
            if (value !== 0 && value !== 1) {
                throw new Error("Unique paths accepts only 0 and 1.");
            }
        }
    }

    const dp = Array(cols).fill(0);
    dp[0] = 1;

    for (let r = 0; r < rows; r++) {
        for (let c = 0; c < cols; c++) {
            if (grid[r][c] === 1) {
                dp[c] = 0;
            } else if (c > 0) {
                dp[c] = checkedAdd(dp[c], dp[c - 1]);
            }
        }
    }

    return dp[cols - 1];
}

function minimumPathCost(grid) {
    const { rows, cols } = validateGrid(grid);

    const dp = Array(cols).fill(0);

    for (let r = 0; r < rows; r++) {
        for (let c = 0; c < cols; c++) {
            const value = grid[r][c];

            if (r === 0 && c === 0) {
                dp[c] = value;
            } else if (r === 0) {
                dp[c] = checkedAdd(dp[c - 1], value);
            } else if (c === 0) {
                dp[c] = checkedAdd(dp[c], value);
            } else {
                dp[c] = checkedAdd(
                    Math.min(dp[c], dp[c - 1]),
                    value
                );
            }
        }
    }

    return dp[cols - 1];
}

function maximumCollection(grid) {
    const { rows, cols } = validateGrid(grid);

    const dp = Array(cols).fill(0);

    for (let r = 0; r < rows; r++) {
        for (let c = 0; c < cols; c++) {
            const value = grid[r][c];

            if (r === 0 && c === 0) {
                dp[c] = value;
            } else if (r === 0) {
                dp[c] = checkedAdd(dp[c - 1], value);
            } else if (c === 0) {
                dp[c] = checkedAdd(dp[c], value);
            } else {
                dp[c] = checkedAdd(
                    Math.max(dp[c], dp[c - 1]),
                    value
                );
            }
        }
    }

    return dp[cols - 1];
}

function solve(mode, grid) {
    const operations = {
        UNIQUE_PATHS: uniquePaths,
        MIN_PATH_COST: minimumPathCost,
        MAX_COLLECTION: maximumCollection
    };

    const operation = operations[mode];

    if (!operation) {
        throw new Error(`Unsupported operation: ${mode}`);
    }

    return operation(grid);
}

function main() {
    try {
        const tokens = fs.readFileSync(0, "utf8").trim().split(/\s+/);

        if (tokens.length < 3 || tokens[0] === "") {
            throw new Error("Expected: MODE ROWS COLS followed by grid values.");
        }

        const mode = tokens[0].toUpperCase();
        const rows = Number(tokens[1]);
        const cols = Number(tokens[2]);

        if (!Number.isSafeInteger(rows) || !Number.isSafeInteger(cols)) {
            throw new Error("Dimensions must be valid integers.");
        }

        if (rows <= 0 || cols <= 0 || rows * cols > MAX_CELLS) {
            throw new Error("Invalid grid dimensions.");
        }

        if (tokens.length !== 3 + rows * cols) {
            throw new Error("Incorrect number of grid values.");
        }

        const values = tokens.slice(3).map(token => {
            if (!/^-?\d+$/.test(token)) {
                throw new Error(`Invalid integer: ${token}`);
            }

            const value = Number(token);

            if (!Number.isSafeInteger(value)) {
                throw new Error("Grid value exceeds safe integer range.");
            }

            return value;
        });

        const grid = [];

        for (let r = 0; r < rows; r++) {
            grid.push(values.slice(r * cols, (r + 1) * cols));
        }

        console.log(solve(mode, grid));

    } catch (error) {
        console.error(`Error: ${error.message}`);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    uniquePaths,
    minimumPathCost,
    maximumCollection,
    solve
};
