"use strict";

/*
 * Knapsack and Subset Sum Toolkit
 * Node.js compatible.
 *
 * Implements:
 * 1. 0/1 Knapsack
 * 2. Subset Sum
 * 3. Equal Partition
 * 4. Minimum Subset Sum Difference
 * 5. Target Sum
 */

function validateNumbers(numbers) {
    if (!Array.isArray(numbers)) {
        throw new TypeError("Input must be an array.");
    }

    if (numbers.some(
        n => !Number.isSafeInteger(n) || n < 0
    )) {
        throw new RangeError(
            "All numbers must be non-negative safe integers."
        );
    }
}

function validateCapacity(capacity) {
    if (!Number.isSafeInteger(capacity) || capacity < 0) {
        throw new RangeError(
            "Capacity must be a non-negative safe integer."
        );
    }
}

function knapsack01(weights, values, capacity) {
    validateNumbers(weights);
    validateCapacity(capacity);

    if (!Array.isArray(values) ||
        values.length !== weights.length) {
        throw new TypeError(
            "Weights and values must be equal-length arrays."
        );
    }

    if (values.some(
        v => !Number.isSafeInteger(v) || v < 0
    )) {
        throw new RangeError(
            "Values must be non-negative safe integers."
        );
    }

    const n = weights.length;
    const dp = new Array(capacity + 1).fill(0);
    const decisions = Array.from(
        { length: n },
        () => new Uint8Array(capacity + 1)
    );

    for (let i = 0; i < n; i++) {
        const weight = weights[i];
        const value = values[i];

        for (let c = capacity; c >= weight; c--) {
            const candidate = dp[c - weight] + value;

            if (candidate > dp[c]) {
                dp[c] = candidate;
                decisions[i][c] = 1;
            }
        }
    }

    const selected = [];
    let remaining = capacity;

    for (let i = n - 1; i >= 0; i--) {
        if (decisions[i][remaining] === 1) {
            selected.push(i);
            remaining -= weights[i];
        }
    }

    selected.reverse();

    return {
        maximumValue: dp[capacity],
        selectedIndices: selected,
        selectedWeights: selected.map(i => weights[i]),
        selectedValues: selected.map(i => values[i]),
        totalWeight: selected.reduce(
            (sum, i) => sum + weights[i], 0
        )
    };
}

function subsetSum(numbers, target) {
    validateNumbers(numbers);
    validateCapacity(target);

    if (target > numbers.reduce((a, b) => a + b, 0)) {
        return { exists: false, selectedIndices: [] };
    }

    const reachable = new Uint8Array(target + 1);
    const parentSum = new Int32Array(target + 1);
    const parentIndex = new Int32Array(target + 1);

    parentSum.fill(-1);
    parentIndex.fill(-1);
    reachable[0] = 1;

    for (let i = 0; i < numbers.length; i++) {
        const number = numbers[i];

        for (let current = target; current >= number; current--) {
            if (!reachable[current] &&
                reachable[current - number]) {
                reachable[current] = 1;
                parentSum[current] = current - number;
                parentIndex[current] = i;
            }
        }
    }

    if (!reachable[target]) {
        return { exists: false, selectedIndices: [] };
    }

    const selected = [];
    let current = target;

    while (current > 0) {
        const index = parentIndex[current];

        if (index < 0) {
            throw new Error("Subset reconstruction failed.");
        }

        selected.push(index);
        current = parentSum[current];
    }

    selected.reverse();

    return {
        exists: true,
        selectedIndices: selected,
        selectedValues: selected.map(i => numbers[i]),
        sum: target
    };
}

function equalPartition(numbers) {
    validateNumbers(numbers);

    const total = numbers.reduce((a, b) => a + b, 0);

    if (total % 2 !== 0) {
        return { canPartition: false, partition: null };
    }

    const result = subsetSum(numbers, total / 2);

    if (!result.exists) {
        return { canPartition: false, partition: null };
    }

    const selected = new Set(result.selectedIndices);

    return {
        canPartition: true,
        partition: [
            numbers.filter((_, i) => selected.has(i)),
            numbers.filter((_, i) => !selected.has(i))
        ]
    };
}

function minimumSubsetDifference(numbers) {
    validateNumbers(numbers);

    const total = numbers.reduce((a, b) => a + b, 0);
    const half = Math.floor(total / 2);
    const reachable = new Uint8Array(half + 1);

    reachable[0] = 1;

    for (const number of numbers) {
        for (let current = half; current >= number; current--) {
            if (reachable[current - number]) {
                reachable[current] = 1;
            }
        }
    }

    let best = half;

    while (!reachable[best]) {
        best--;
    }

    return {
        minimumDifference: total - 2 * best,
        subsetSum: best
    };
}

function targetSum(numbers, target) {
    validateNumbers(numbers);

    if (!Number.isSafeInteger(target)) {
        throw new RangeError("Target must be a safe integer.");
    }

    const total = numbers.reduce((a, b) => a + b, 0);

    if (Math.abs(target) > total ||
        (total + target) % 2 !== 0) {
        return { ways: 0n };
    }

    const required = (total + target) / 2;
    const dp = new Array(required + 1).fill(0n);
    dp[0] = 1n;

    for (const number of numbers) {
        for (let current = required; current >= number; current--) {
            dp[current] += dp[current - number];
        }
    }

    return { ways: dp[required] };
}

function main() {
    console.log("KNAPSACK AND SUBSET SUM TOOLKIT");

    console.log("\n1. 0/1 Knapsack");
    console.log(knapsack01([1, 3, 4, 5], [1, 4, 5, 7], 7));

    console.log("\n2. Subset Sum");
    console.log(subsetSum([3, 34, 4, 12, 5, 2], 9));

    console.log("\n3. Equal Partition");
    console.log(equalPartition([1, 5, 11, 5]));

    console.log("\n4. Minimum Subset Difference");
    console.log(minimumSubsetDifference([1, 6, 11, 5]));

    console.log("\n5. Target Sum");
    console.log(targetSum([1, 1, 1, 1, 1], 3).ways.toString());
}

if (require.main === module) {
    try {
        main();
    } catch (error) {
        console.error("Error:", error.message);
        process.exitCode = 1;
    }
}

module.exports = {
    knapsack01,
    subsetSum,
    equalPartition,
    minimumSubsetDifference,
    targetSum
};
