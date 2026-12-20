"use strict";
// Day 108: DP assessment. Run: node day_108_DP_assessment.js
function minCoins(coins, amount) {
    if (!Number.isInteger(amount) || amount < 0) throw new RangeError("amount must be non-negative");
    if (!Array.isArray(coins) || coins.some(c => !Number.isInteger(c) || c <= 0))
        throw new TypeError("coins must be positive integers");
    const dp = Array(amount + 1).fill(Infinity); dp[0] = 0;
    for (let value = 1; value <= amount; value++)
        for (const coin of coins)
            if (coin <= value && Number.isFinite(dp[value - coin]))
                dp[value] = Math.min(dp[value], dp[value - coin] + 1);
    return Number.isFinite(dp[amount]) ? dp[amount] : -1;
}
function uniquePaths(rows, columns) {
    if (!Number.isInteger(rows) || !Number.isInteger(columns) || rows < 0 || columns < 0)
        throw new RangeError("dimensions must be non-negative integers");
    if (!rows || !columns) return 0;
    const dp = Array(columns).fill(1);
    for (let r = 1; r < rows; r++)
        for (let c = 1; c < columns; c++) dp[c] += dp[c - 1];
    return dp[columns - 1];
}
function lcsLength(first, second) {
    let previous = Array(second.length + 1).fill(0);
    for (const a of first) {
        const current = Array(second.length + 1).fill(0);
        for (let j = 1; j <= second.length; j++)
            current[j] = a === second[j - 1] ? previous[j - 1] + 1 : Math.max(previous[j], current[j - 1]);
        previous = current;
    }
    return previous[second.length];
}
console.assert(minCoins([1,3,4],6) === 2 && minCoins([2],3) === -1);
console.assert(uniquePaths(3,7) === 28 && uniquePaths(1,1) === 1);
console.assert(lcsLength("ABCBDAB","BDCABA") === 4 && lcsLength("","abc") === 0);
console.log("Minimum coins:", minCoins([1,3,4],6));
console.log("Unique paths:", uniquePaths(3,7));
console.log("LCS length:", lcsLength("ABCBDAB","BDCABA"));
console.log("All Day 108 checks passed.");
