"use strict";

/*
 * Memoization and recursive problem optimization.
 *
 * Runtime: Node.js 18+
 *
 * Features:
 * - Generic memoization engine
 * - Fibonacci
 * - Climbing stairs
 * - Grid path counting
 * - Cache statistics and eviction
 * - Asynchronous memoization
 * - Concurrent request deduplication
 * - Validation and automated tests
 */

const { performance } = require("node:perf_hooks");

// --------------------------------------------------
// 1. Validation
// --------------------------------------------------

function requireNonNegativeInteger(value, name = "n") {
    if (!Number.isSafeInteger(value)) {
        throw new TypeError(`${name} must be a safe integer`);
    }

    if (value < 0) {
        throw new RangeError(`${name} cannot be negative`);
    }
}

// --------------------------------------------------
// 2. Generic memoization engine
// --------------------------------------------------

class MemoizationCache {
    constructor({ maxEntries = 10000 } = {}) {
        if (!Number.isSafeInteger(maxEntries) || maxEntries <= 0) {
            throw new RangeError("maxEntries must be positive");
        }

        this.cache = new Map();
        this.maxEntries = maxEntries;
        this.hits = 0;
        this.misses = 0;
        this.evictions = 0;
    }

    get(key) {
        if (!this.cache.has(key)) {
            this.misses++;
            return { found: false, value: undefined };
        }

        this.hits++;

        const value = this.cache.get(key);

        // Refresh insertion order to implement LRU behavior.
        this.cache.delete(key);
        this.cache.set(key, value);

        return { found: true, value };
    }

    set(key, value) {
        if (this.cache.has(key)) {
            this.cache.delete(key);
        } else if (this.cache.size >= this.maxEntries) {
            const oldestKey = this.cache.keys().next().value;
            this.cache.delete(oldestKey);
            this.evictions++;
        }

        this.cache.set(key, value);
    }

    clear() {
        this.cache.clear();
        this.hits = 0;
        this.misses = 0;
        this.evictions = 0;
    }

    statistics() {
        return Object.freeze({
            entries: this.cache.size,
            hits: this.hits,
            misses: this.misses,
            evictions: this.evictions
        });
    }
}

// --------------------------------------------------
// 3. Recursive memoization factory
// --------------------------------------------------

function memoizeRecursive(compute, options = {}) {
    const cache = new MemoizationCache(options);

    function solve(...args) {
        const key = JSON.stringify(args);

        const cached = cache.get(key);

        if (cached.found) {
            return cached.value;
        }

        const result = compute(solve, ...args);

        cache.set(key, result);

        return result;
    }

    solve.cache = cache;
    return solve;
}

// --------------------------------------------------
// 4. Fibonacci
// --------------------------------------------------

const fibonacci = memoizeRecursive((solve, n) => {
    requireNonNegativeInteger(n);

    if (n <= 1) {
        return BigInt(n);
    }

    return solve(n - 1) + solve(n - 2);
});

function fibonacciBottomUp(n) {
    requireNonNegativeInteger(n);

    let previous = 0n;
    let current = 1n;

    for (let i = 0; i < n; i++) {
        [previous, current] = [current, previous + current];
    }

    return previous;
}

// --------------------------------------------------
// 5. Climbing stairs
// --------------------------------------------------

const climbingStairs = memoizeRecursive((solve, n) => {
    requireNonNegativeInteger(n);

    if (n <= 1) {
        return 1n;
    }

    return solve(n - 1) + solve(n - 2);
});

function countStairWays(n, steps = [1, 2]) {
    requireNonNegativeInteger(n);

    if (
        !Array.isArray(steps) ||
        steps.length === 0 ||
        steps.some(step => !Number.isSafeInteger(step) || step <= 0)
    ) {
        throw new TypeError("Steps must be a nonempty array of positive integers");
    }

    if (new Set(steps).size !== steps.length) {
        throw new RangeError("Duplicate step sizes are not allowed");
    }

    const allowed = [...steps].sort((a, b) => a - b);
    const memo = new Map([[0, 1n]]);

    function solve(remaining) {
        if (memo.has(remaining)) {
            return memo.get(remaining);
        }

        let result = 0n;

        for (const step of allowed) {
            if (remaining >= step) {
                result += solve(remaining - step);
            }
        }

        memo.set(remaining, result);

        return result;
    }

    return solve(n);
}

// --------------------------------------------------
// 6. Grid path counting
// --------------------------------------------------

class GridPathCounter {
    constructor(rows, columns, blockedCells = []) {
        requireNonNegativeInteger(rows, "rows");
        requireNonNegativeInteger(columns, "columns");

        if (rows === 0 || columns === 0) {
            throw new RangeError("Grid dimensions must be positive");
        }

        this.rows = rows;
        this.columns = columns;
        this.blocked = new Set();

        for (const cell of blockedCells) {
            if (
                !Array.isArray(cell) ||
                cell.length !== 2 ||
                !cell.every(Number.isSafeInteger)
            ) {
                throw new TypeError("Blocked cells must be coordinate pairs");
            }

            const [row, column] = cell;

            if (
                row < 0 || row >= rows ||
                column < 0 || column >= columns
            ) {
                throw new RangeError("Blocked cell is outside the grid");
            }

            this.blocked.add(`${row},${column}`);
        }

        this.memo = new Map();
    }

    count(row = 0, column = 0) {
        if (
            row < 0 || row >= this.rows ||
            column < 0 || column >= this.columns
        ) {
            return 0n;
        }

        const key = `${row},${column}`;

        if (this.blocked.has(key)) {
            return 0n;
        }

        if (
            row === this.rows - 1 &&
            column === this.columns - 1
        ) {
            return 1n;
        }

        if (this.memo.has(key)) {
            return this.memo.get(key);
        }

        const result =
            this.count(row + 1, column) +
            this.count(row, column + 1);

        this.memo.set(key, result);

        return result;
    }
}

// --------------------------------------------------
// 7. Asynchronous memoization
// --------------------------------------------------

class AsyncMemoizer {
    constructor() {
        this.cache = new Map();
    }

    async execute(key, operation) {
        if (typeof key !== "string" || key.length === 0) {
            throw new TypeError("Cache key must be a nonempty string");
        }

        if (typeof operation !== "function") {
            throw new TypeError("Operation must be a function");
        }

        if (this.cache.has(key)) {
            return this.cache.get(key);
        }

        // Store the Promise immediately so concurrent callers
        // share the same in-flight operation.
        const pending = Promise.resolve().then(operation);

        this.cache.set(key, pending);

        try {
            return await pending;
        } catch (error) {
            // Failed computations are not permanently cached.
            if (this.cache.get(key) === pending) {
                this.cache.delete(key);
            }

            throw error;
        }
    }

    clear() {
        this.cache.clear();
    }
}

// --------------------------------------------------
// 8. Bottom-up grid implementation
// --------------------------------------------------

function gridPathsBottomUp(rows, columns, blocked = []) {
    requireNonNegativeInteger(rows, "rows");
    requireNonNegativeInteger(columns, "columns");

    if (rows === 0 || columns === 0) {
        throw new RangeError("Grid dimensions must be positive");
    }

    const obstacles = new Set();

    for (const cell of blocked) {
        if (
            !Array.isArray(cell) ||
            cell.length !== 2 ||
            !cell.every(Number.isSafeInteger)
        ) {
            throw new TypeError("Invalid blocked cell");
        }

        const [r, c] = cell;

        if (r < 0 || r >= rows || c < 0 || c >= columns) {
            throw new RangeError("Blocked cell outside grid");
        }

        obstacles.add(`${r},${c}`);
    }

    const dp = Array(columns).fill(0n);

    for (let row = 0; row < rows; row++) {
        for (let column = 0; column < columns; column++) {
            if (obstacles.has(`${row},${column}`)) {
                dp[column] = 0n;
            } else if (row === 0 && column === 0) {
                dp[column] = 1n;
            } else {
                const fromLeft = column > 0 ? dp[column - 1] : 0n;
                dp[column] += fromLeft;
            }
        }
    }

    return dp[columns - 1];
}

// --------------------------------------------------
// 9. Performance measurement
// --------------------------------------------------

function benchmark(label, operation) {
    const start = performance.now();
    const result = operation();
    const elapsed = performance.now() - start;

    console.log(
        `${label}: ${result} | ${elapsed.toFixed(4)} ms`
    );

    return result;
}

// --------------------------------------------------
// 10. Automated tests
// --------------------------------------------------

async function runTests() {
    console.log("\n========== TESTS ==========");

    console.assert(fibonacci(0) === 0n);
    console.assert(fibonacci(10) === 55n);
    console.assert(fibonacci(40) === 102334155n);

    console.assert(fibonacciBottomUp(10) === 55n);

    console.assert(climbingStairs(5) === 8n);
    console.assert(climbingStairs(0) === 1n);

    console.assert(countStairWays(5, [1, 2, 3]) === 13n);

    const grid = new GridPathCounter(3, 3);
    console.assert(grid.count() === 6n);

    const blockedGrid = new GridPathCounter(
        3,
        3,
        [[1, 1]]
    );

    console.assert(blockedGrid.count() === 2n);

    console.assert(gridPathsBottomUp(3, 3) === 6n);

    try {
        fibonacci(-1);
        throw new Error("Negative input was not rejected");
    } catch (error) {
        console.log("Negative input validation:", error.name);
    }

    try {
        countStairWays(5, [0, 1]);
        throw new Error("Invalid step was not rejected");
    } catch (error) {
        console.log("Step validation:", error.name);
    }

    // Concurrent calls share a single in-flight Promise.
    const memoizer = new AsyncMemoizer();
    let executions = 0;

    const operation = async () => {
        executions++;
        return 42;
    };

    const results = await Promise.all([
        memoizer.execute("answer", operation),
        memoizer.execute("answer", operation),
        memoizer.execute("answer", operation)
    ]);

    console.assert(results.every(value => value === 42));
    console.assert(executions === 1);

    console.log("Concurrent Promise deduplication: PASS");
    console.log("All tests completed.");
}

// --------------------------------------------------
// 11. Main execution
// --------------------------------------------------

async function main() {
    console.log("========== FIBONACCI ==========");

    benchmark("Memoized Fibonacci", () => fibonacci(100));
    benchmark("Bottom-up Fibonacci", () => fibonacciBottomUp(100));

    console.log("Cache:", fibonacci.cache.statistics());

    console.log("\n========== CLIMBING STAIRS ==========");

    benchmark("Memoized stairs", () => climbingStairs(50));
    benchmark("Three-step combinations", () =>
        countStairWays(30, [1, 2, 3])
    );

    console.log("Cache:", climbingStairs.cache.statistics());

    console.log("\n========== GRID PATHS ==========");

    const grid = new GridPathCounter(
        8,
        8,
        [[2, 3], [3, 3], [5, 4]]
    );

    benchmark("Memoized grid paths", () => grid.count());

    benchmark("Bottom-up grid paths", () =>
        gridPathsBottomUp(8, 8, [[2, 3], [3, 3], [5, 4]])
    );

    await runTests();
}

main().catch(error => {
    console.error("Application failed:", error.message);
    process.exitCode = 1;
});
