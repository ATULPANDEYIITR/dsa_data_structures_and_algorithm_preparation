"use strict";

/*
 * Bottom-Up Dynamic Programming: 1D Practice Lab
 *
 * Node.js 18+
 *
 * Progression:
 * Recursive -> Memoized -> Tabulated -> Space Optimized
 *
 * Problems:
 * Fibonacci, Climbing Stairs, Minimum Cost Climbing Stairs,
 * House Robber, Coin Change.
 */

const { performance } = require("node:perf_hooks");
const assert = require("node:assert/strict");

class DPError extends Error {
    constructor(message) {
        super(message);
        this.name = "DPError";
    }
}

const Operation = Object.freeze({
    SUM: "sum",
    MIN: "min",
    MAX: "max"
});

function validateInteger(value, name, minimum = 0) {
    if (!Number.isSafeInteger(value) || value < minimum) {
        throw new DPError(
            `${name} must be a safe integer >= ${minimum}.`
        );
    }
}

function validateArray(values, name) {
    if (!Array.isArray(values)) {
        throw new DPError(`${name} must be an array.`);
    }

    for (const value of values) {
        validateInteger(value, `${name} element`);
    }
}

class DPProblem {
    constructor({ name, size, baseCases, operation, choices }) {
        validateInteger(size, "Problem size");

        if (!Object.values(Operation).includes(operation)) {
            throw new DPError("Unknown DP operation.");
        }

        if (!(baseCases instanceof Map) || baseCases.size === 0) {
            throw new DPError("At least one base case is required.");
        }

        this.name = name;
        this.size = size;
        this.baseCases = new Map(baseCases);
        this.operation = operation;
        this.choices = choices;

        this.validate();
    }

    validate() {
        for (const [index, value] of this.baseCases) {
            if (!Number.isInteger(index) ||
                index < 0 || index > this.size) {
                throw new DPError("Invalid base-case index.");
            }

            if (typeof value !== "number" || Number.isNaN(value)) {
                throw new DPError("Invalid base-case value.");
            }
        }

        for (let i = 0; i <= this.size; i++) {
            if (this.baseCases.has(i)) continue;

            const alternatives = this.choices(i);

            if (!Array.isArray(alternatives) || alternatives.length === 0) {
                if (this.operation === Operation.MIN) continue;
                throw new DPError(`State ${i} has no valid recurrence.`);
            }

            for (const alternative of alternatives) {
                if (!Array.isArray(alternative) ||
                    alternative.length === 0) {
                    throw new DPError("Invalid recurrence alternative.");
                }

                for (const [previous, increment] of alternative) {
                    if (!Number.isInteger(previous) ||
                        previous < 0 || previous >= i) {
                        throw new DPError(
                            "Dependencies must reference earlier states."
                        );
                    }

                    if (!Number.isSafeInteger(increment)) {
                        throw new DPError("Invalid recurrence increment.");
                    }
                }
            }
        }
    }

    evaluate(index, lookup) {
        const candidates = this.choices(index).map(alternative =>
            alternative.reduce(
                (sum, [previous, increment]) =>
                    sum + lookup(previous) + increment,
                0
            )
        );

        if (candidates.length === 0) return Infinity;

        if (this.operation === Operation.SUM) {
            return candidates.reduce((a, b) => a + b, 0);
        }

        if (this.operation === Operation.MIN) {
            return Math.min(...candidates);
        }

        return Math.max(...candidates);
    }

    recursive(target) {
        this.validateTarget(target);

        const solve = index => {
            if (this.baseCases.has(index)) {
                return this.baseCases.get(index);
            }

            return this.evaluate(index, solve);
        };

        return solve(target);
    }

    memoized(target) {
        this.validateTarget(target);

        const cache = new Map();

        const solve = index => {
            if (cache.has(index)) return cache.get(index);

            if (this.baseCases.has(index)) {
                return this.baseCases.get(index);
            }

            const value = this.evaluate(index, solve);
            cache.set(index, value);
            return value;
        };

        return solve(target);
    }

    tabulated() {
        const dp = Array(this.size + 1).fill(Infinity);

        for (const [index, value] of this.baseCases) {
            dp[index] = value;
        }

        for (let i = 0; i <= this.size; i++) {
            if (this.baseCases.has(i)) continue;

            dp[i] = this.evaluate(i, previous => dp[previous]);
        }

        return dp;
    }

    validateTarget(target) {
        validateInteger(target, "Target");
        if (target > this.size) {
            throw new DPError("Target exceeds the problem size.");
        }
    }
}

function fibonacciProblem(n) {
    return new DPProblem({
        name: "Fibonacci",
        size: n,
        baseCases: new Map([[0, 0], [1, 1]].filter(([i]) => i <= n)),
        operation: Operation.SUM,
        choices: i => [[
            [i - 1, 0],
            [i - 2, 0]
        ]]
    });
}

function climbingStairsProblem(n) {
    return new DPProblem({
        name: "Climbing Stairs",
        size: n,
        baseCases: new Map([[0, 1], [1, 1]].filter(([i]) => i <= n)),
        operation: Operation.SUM,
        choices: i => [[
            [i - 1, 0],
            [i - 2, 0]
        ]]
    });
}

function minCostProblem(cost) {
    validateArray(cost, "Cost");

    const n = cost.length;

    return new DPProblem({
        name: "Minimum Cost Climbing Stairs",
        size: n,
        baseCases: new Map([[0, 0], [1, 0]]),
        operation: Operation.MIN,
        choices: i => [
            [[i - 1, cost[i - 1]]],
            [[i - 2, cost[i - 2]]]
        ]
    });
}

function houseRobberProblem(values) {
    validateArray(values, "House values");

    const n = values.length;
    const base = new Map([[0, 0]]);

    if (n > 0) base.set(1, values[0]);

    return new DPProblem({
        name: "House Robber",
        size: n,
        baseCases: base,
        operation: Operation.MAX,
        choices: i => [
            [[i - 1, 0]],
            [[i - 2, values[i - 1]]]
        ]
    });
}

function coinChangeProblem(coins, amount) {
    validateInteger(amount, "Amount");
    validateArray(coins, "Coins");

    if (coins.length === 0 && amount !== 0) {
        throw new DPError("At least one denomination is required.");
    }

    if (coins.some(coin => coin === 0)) {
        throw new DPError("Coin denominations must be positive.");
    }

    const denominations = [...new Set(coins)].sort((a, b) => a - b);

    return new DPProblem({
        name: "Coin Change",
        size: amount,
        baseCases: new Map([[0, 0]]),
        operation: Operation.MIN,
        choices: i => denominations
            .filter(coin => coin <= i)
            .map(coin => [[i - coin, 1]])
    });
}

function fibonacciOptimized(n) {
    validateInteger(n, "n");

    let previous = 0;
    let current = 1;

    for (let i = 0; i < n; i++) {
        [previous, current] = [current, previous + current];
    }

    return previous;
}

function stairsOptimized(n) {
    validateInteger(n, "n");

    let previous = 1;
    let current = 1;

    for (let i = 0; i < n; i++) {
        [previous, current] = [current, previous + current];
    }

    return previous;
}

function report(problem, target = problem.size) {
    problem.validateTarget(target);

    const startMemo = performance.now();
    const memoResult = problem.memoized(target);
    const memoDuration = performance.now() - startMemo;

    const startTable = performance.now();
    const table = problem.tabulated();
    const tableDuration = performance.now() - startTable;

    const tableResult = table[target];

    assert.equal(memoResult, tableResult);

    console.log(`\n${problem.name}`);
    console.log("=".repeat(45));
    console.log("Target:", target);
    console.log("Memoized:", memoResult);
    console.log("Tabulated:", tableResult);
    console.log("Memoized time:", memoDuration.toFixed(5), "ms");
    console.log("Tabulation time:", tableDuration.toFixed(5), "ms");
    console.log("DP table:", table);
    console.log("Reachable:", Number.isFinite(tableResult));
}

function runTests() {
    assert.equal(fibonacciOptimized(10), 55);
    assert.equal(fibonacciOptimized(0), 0);
    assert.equal(stairsOptimized(5), 8);

    assert.equal(minCostProblem([10, 15, 20]).tabulated().at(-1), 15);
    assert.equal(houseRobberProblem([2, 7, 9, 3, 1]).tabulated().at(-1), 12);
    assert.equal(coinChangeProblem([1, 2, 5], 11).tabulated().at(-1), 3);
    assert.equal(coinChangeProblem([2, 4], 7).tabulated().at(-1), Infinity);
    assert.equal(houseRobberProblem([]).tabulated()[0], 0);

    assert.throws(() => fibonacciProblem(-1), DPError);
    assert.throws(() => coinChangeProblem([0, 2], 5), DPError);
    assert.throws(() => minCostProblem([-1, 2]), DPError);

    console.log("All JavaScript assertions passed.");
}

async function runExamples() {
    console.log("BOTTOM-UP DYNAMIC PROGRAMMING");
    console.log("Recursive -> Memoized -> Tabulated");

    const problems = [
        fibonacciProblem(10),
        climbingStairsProblem(8),
        minCostProblem([10, 15, 20]),
        houseRobberProblem([2, 7, 9, 3, 1]),
        coinChangeProblem([1, 2, 5], 11),
        coinChangeProblem([2, 4], 7)
    ];

    for (const problem of problems) {
        report(problem);
        await Promise.resolve();
    }

    console.log("\nOptimized Fibonacci:", fibonacciOptimized(10));
    console.log("Optimized stairs:", stairsOptimized(8));

    // Event-driven execution example.
    const events = new EventTarget();

    events.addEventListener("dp-complete", event => {
        console.log("Event received:", event.detail);
    });

    events.dispatchEvent(new CustomEvent("dp-complete", {
        detail: {
            problem: "Fibonacci",
            result: fibonacciOptimized(10)
        }
    }));
}

async function main() {
    try {
        runTests();
        await runExamples();
    } catch (error) {
        console.error(`${error.name}: ${error.message}`);
        process.exitCode = 1;
    }
}

main();
