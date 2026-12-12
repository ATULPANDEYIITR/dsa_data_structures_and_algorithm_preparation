"use strict";

/**
 * 1D Dynamic Programming Practice
 * Fibonacci, Climbing Stairs, House Robber,
 * Maximum Non-Adjacent Sum.
 *
 * Run: node solution.js
 */

const readline = require("node:readline");

function validateInteger(value, name, minimum = 0) {
    if (!Number.isSafeInteger(value)) {
        throw new TypeError(`${name} must be a safe integer.`);
    }

    if (value < minimum) {
        throw new RangeError(`${name} must be at least ${minimum}.`);
    }
}

function fibonacci(n) {
    validateInteger(n, "n");

    let previous = 0n;
    let current = 1n;

    for (let i = 0; i < n; i++) {
        [previous, current] = [current, previous + current];
    }

    return previous;
}

function climbingStairs(n) {
    validateInteger(n, "n");

    if (n <= 1) return 1n;

    let previous = 1n;
    let current = 1n;

    for (let i = 2; i <= n; i++) {
        [previous, current] = [current, previous + current];
    }

    return current;
}

function maximumNonAdjacentSum(numbers) {
    if (!Array.isArray(numbers)) {
        throw new TypeError("numbers must be an array.");
    }

    let previousTwo = 0n;
    let previousOne = 0n;

    for (let i = 0; i < numbers.length; i++) {
        const value = numbers[i];

        if (typeof value !== "bigint") {
            throw new TypeError(
                `numbers[${i}] must be a BigInt.`
            );
        }

        const current = [
            previousOne,
            previousTwo + value
        ].reduce((a, b) => a > b ? a : b);

        previousTwo = previousOne;
        previousOne = current;
    }

    return previousOne;
}

function houseRobber(houses) {
    if (!Array.isArray(houses)) {
        throw new TypeError("houses must be an array.");
    }

    for (let i = 0; i < houses.length; i++) {
        if (typeof houses[i] !== "bigint") {
            throw new TypeError(
                `houses[${i}] must be a BigInt.`
            );
        }

        if (houses[i] < 0n) {
            throw new RangeError(
                "House values cannot be negative."
            );
        }
    }

    return maximumNonAdjacentSum(houses);
}

function runTests() {
    const fibExpected = [0n, 1n, 1n, 2n, 3n, 5n, 8n, 13n];

    fibExpected.forEach((expected, index) => {
        if (fibonacci(index) !== expected) {
            throw new Error("Fibonacci test failed.");
        }
    });

    const stairsExpected = [1n, 1n, 2n, 3n, 5n, 8n];

    stairsExpected.forEach((expected, index) => {
        if (climbingStairs(index) !== expected) {
            throw new Error("Climbing stairs test failed.");
        }
    });

    const cases = [
        [[2n, 7n, 9n, 3n, 1n], 12n],
        [[3n, 2n, 5n, 10n, 7n], 15n],
        [[-5n, -2n, -8n], 0n],
        [[], 0n]
    ];

    for (const [input, expected] of cases) {
        if (maximumNonAdjacentSum(input) !== expected) {
            throw new Error("Non-adjacent sum test failed.");
        }
    }

    if (houseRobber([1n, 2n, 3n, 1n]) !== 4n) {
        throw new Error("House robber test failed.");
    }

    console.log("All tests passed.");
}

function parseBigIntArray(input) {
    if (!input.trim()) return [];

    return input.trim().split(/\s+/).map((value) => {
        if (!/^-?\d+$/.test(value)) {
            throw new Error(`Invalid integer: ${value}`);
        }

        return BigInt(value);
    });
}

async function main() {
    runTests();

    const rl = readline.createInterface({
        input: process.stdin,
        output: process.stdout
    });

    const ask = (question) => new Promise((resolve) => {
        rl.question(question, resolve);
    });

    try {
        console.log("\n1D Dynamic Programming");
        console.log("1. Fibonacci");
        console.log("2. Climbing Stairs");
        console.log("3. House Robber");
        console.log("4. Maximum Non-Adjacent Sum");

        const choice = (await ask("Select problem (1-4): ")).trim();

        if (choice === "1" || choice === "2") {
            const n = Number((await ask("Enter n: ")).trim());

            const result = choice === "1"
                ? fibonacci(n)
                : climbingStairs(n);

            console.log("Result:", result.toString());

        } else if (choice === "3" || choice === "4") {
            const input = await ask(
                "Enter array values separated by spaces: "
            );

            const values = parseBigIntArray(input);

            const result = choice === "3"
                ? houseRobber(values)
                : maximumNonAdjacentSum(values);

            console.log("Result:", result.toString());

        } else {
            console.log("Invalid selection.");
        }
    } catch (error) {
        console.error("Input error:", error.message);
        process.exitCode = 1;
    } finally {
        rl.close();
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    fibonacci,
    climbingStairs,
    houseRobber,
    maximumNonAdjacentSum
};
