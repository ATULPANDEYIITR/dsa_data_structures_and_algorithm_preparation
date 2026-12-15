"use strict";

/*
 * Coin Change:
 * 1. Minimum coins
 * 2. Number of combinations
 * 3. Number of permutations
 *
 * Input:
 * 3 5
 * 1 2 5
 */

const readline = require("readline");

const MAX_TARGET = 1000000;

function validateInput(coins, target) {
    if (!Number.isSafeInteger(target) || target < 0 ||
        target > MAX_TARGET) {
        throw new Error("Target must be between 0 and 1000000.");
    }

    if (!Array.isArray(coins) || coins.length === 0) {
        throw new Error("At least one denomination is required.");
    }

    const seen = new Set();

    for (const coin of coins) {
        if (!Number.isSafeInteger(coin) || coin <= 0) {
            throw new Error("Coin denominations must be positive integers.");
        }

        if (seen.has(coin)) {
            throw new Error("Duplicate denominations are not allowed.");
        }

        seen.add(coin);
    }
}

function minimumCoins(coins, target) {
    const dp = new Array(target + 1).fill(Infinity);
    dp[0] = 0;

    for (let amount = 1; amount <= target; amount++) {
        for (const coin of coins) {
            if (coin <= amount) {
                dp[amount] = Math.min(
                    dp[amount],
                    dp[amount - coin] + 1
                );
            }
        }
    }

    return Number.isFinite(dp[target]) ? dp[target] : -1;
}

function countCombinations(coins, target) {
    const dp = new Array(target + 1).fill(0);
    dp[0] = 1;

    const sortedCoins = [...coins].sort((a, b) => a - b);

    for (const coin of sortedCoins) {
        for (let amount = coin; amount <= target; amount++) {
            dp[amount] += dp[amount - coin];
        }
    }

    return dp[target];
}

function countPermutations(coins, target) {
    const dp = new Array(target + 1).fill(0);
    dp[0] = 1;

    for (let amount = 1; amount <= target; amount++) {
        for (const coin of coins) {
            if (coin <= amount) {
                dp[amount] += dp[amount - coin];
            }
        }
    }

    return dp[target];
}

function main(input) {
    const lines = input.trim().split(/\r?\n/);

    if (lines.length !== 2) {
        throw new Error("Expected exactly two input lines.");
    }

    const first = lines[0].trim().split(/\s+/).map(Number);
    const denominations = lines[1].trim().split(/\s+/).map(Number);

    if (first.length !== 2 || first.some(x => !Number.isSafeInteger(x))) {
        throw new Error("First line must contain two integers.");
    }

    const [n, target] = first;

    if (n <= 0 || denominations.length !== n ||
        denominations.some(x => !Number.isSafeInteger(x))) {
        throw new Error("Invalid denomination count or input.");
    }

    validateInput(denominations, target);

    console.log("Minimum coins:", minimumCoins(denominations, target));
    console.log("Number of combinations:", countCombinations(denominations, target));
    console.log("Number of permutations:", countPermutations(denominations, target));
}

const rl = readline.createInterface({
    input: process.stdin,
    terminal: false
});

let input = "";

rl.on("line", line => {
    input += line + "\n";
});

rl.on("close", () => {
    try {
        main(input);
    } catch (error) {
        console.error("Input error:", error.message);
        process.exitCode = 1;
    }
});
