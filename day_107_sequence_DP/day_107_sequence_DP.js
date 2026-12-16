"use strict";

const readline = require("readline");

function longestCommonSubsequence(first, second) {
    const m = first.length;
    const n = second.length;

    const dp = Array.from(
        { length: m + 1 },
        () => new Uint32Array(n + 1)
    );

    for (let i = 1; i <= m; i++) {
        for (let j = 1; j <= n; j++) {
            if (first[i - 1] === second[j - 1]) {
                dp[i][j] = dp[i - 1][j - 1] + 1;
            } else {
                dp[i][j] = Math.max(
                    dp[i - 1][j],
                    dp[i][j - 1]
                );
            }
        }
    }

    const result = [];
    let i = m;
    let j = n;

    while (i > 0 && j > 0) {
        if (first[i - 1] === second[j - 1]) {
            result.push(first[i - 1]);
            i--;
            j--;
        } else if (dp[i - 1][j] >= dp[i][j - 1]) {
            i--;
        } else {
            j--;
        }
    }

    result.reverse();

    return {
        length: dp[m][n],
        sequence: result
    };
}

function longestIncreasingSubsequence(sequence) {
    const n = sequence.length;

    if (n === 0) {
        return { length: 0, sequence: [] };
    }

    const tails = [];
    const tailIndices = [];
    const previous = new Int32Array(n).fill(-1);

    for (let i = 0; i < n; i++) {
        const value = sequence[i];

        let left = 0;
        let right = tails.length;

        // Find the first position whose value is >= current value.
        while (left < right) {
            const mid = left + Math.floor((right - left) / 2);

            if (tails[mid] < value) {
                left = mid + 1;
            } else {
                right = mid;
            }
        }

        const position = left;

        if (position > 0) {
            previous[i] = tailIndices[position - 1];
        }

        if (position === tails.length) {
            tails.push(value);
            tailIndices.push(i);
        } else {
            tails[position] = value;
            tailIndices[position] = i;
        }
    }

    const result = [];
    let index = tailIndices[tails.length - 1];

    while (index !== -1) {
        result.push(sequence[index]);
        index = previous[index];
    }

    result.reverse();

    return {
        length: tails.length,
        sequence: result
    };
}

function parseSequence(line) {
    if (line.trim() === "") {
        return [];
    }

    const values = line.trim().split(/\s+/);

    return values.map(value => {
        if (!/^[+-]?\d+$/.test(value)) {
            throw new Error(`Invalid integer: ${value}`);
        }

        const number = Number(value);

        if (!Number.isSafeInteger(number)) {
            throw new Error(`Integer outside safe range: ${value}`);
        }

        return number;
    });
}

async function main() {
    const rl = readline.createInterface({
        input: process.stdin,
        output: process.stdout
    });

    const lines = [];

    for await (const line of rl) {
        lines.push(line);
    }

    try {
        if (lines.length < 2) {
            throw new Error("Enter two sequences on separate lines.");
        }

        const first = parseSequence(lines[0]);
        const second = parseSequence(lines[1]);

        if (first.length > 5000 || second.length > 5000) {
            throw new Error("Sequence length must not exceed 5000.");
        }

        const lcs = longestCommonSubsequence(first, second);
        const lis = longestIncreasingSubsequence(first);

        console.log("\nLongest Common Subsequence");
        console.log("Length:", lcs.length);
        console.log("Sequence:", lcs.sequence);

        console.log("\nLongest Increasing Subsequence");
        console.log("Length:", lis.length);
        console.log("Sequence:", lis.sequence);

    } catch (error) {
        console.error("Input error:", error.message);
        process.exitCode = 1;
    }
}

main();
