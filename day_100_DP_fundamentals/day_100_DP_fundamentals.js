'use strict';

/*
 * Dynamic Programming Fundamentals
 *
 * Node.js implementation featuring:
 * - Recursive computation
 * - Memoization with Map
 * - Bottom-up tabulation
 * - State transitions
 * - Optimal substructure
 * - Longest common subsequence
 * - Minimum-cost path
 * - Input validation
 * - Asynchronous computation
 * - Event-driven execution
 *
 * Run: node dp_fundamentals.js
 */

const { EventEmitter } = require('node:events');

class DPError extends Error {
    constructor(message) {
        super(message);
        this.name = 'DPError';
    }
}

function validateInteger(value, name, minimum = 0) {
    if (!Number.isSafeInteger(value) || value < minimum) {
        throw new DPError(
            `${name} must be a safe integer >= ${minimum}`
        );
    }
}

function validateArray(values, name) {
    if (!Array.isArray(values)) {
        throw new DPError(`${name} must be an array`);
    }

    if (values.some(value => !Number.isSafeInteger(value))) {
        throw new DPError(`${name} must contain safe integers`);
    }
}

function recursiveFibonacci(n) {
    validateInteger(n, 'n');

    if (n > 35) {
        throw new DPError('Naive recursion limited to n <= 35');
    }

    if (n <= 1) return n;

    return recursiveFibonacci(n - 1) +
        recursiveFibonacci(n - 2);
}

function memoizedFibonacci(n) {
    validateInteger(n, 'n');

    const cache = new Map([
        [0, 0],
        [1, 1]
    ]);

    function solve(state) {
        if (cache.has(state)) {
            return cache.get(state);
        }

        const result = solve(state - 1) + solve(state - 2);
        cache.set(state, result);

        return result;
    }

    return {
        value: solve(n),
        statesEvaluated: cache.size,
        algorithm: 'Top-down memoization'
    };
}

function tabulatedFibonacci(n) {
    validateInteger(n, 'n');

    if (n > 10000) {
        throw new DPError('Tabulation limit exceeded');
    }

    const dp = new Array(n + 1).fill(0);

    if (n >= 1) dp[1] = 1;

    for (let i = 2; i <= n; i++) {
        dp[i] = dp[i - 1] + dp[i - 2];
    }

    return {
        value: dp[n],
        statesEvaluated: dp.length,
        algorithm: 'Bottom-up tabulation'
    };
}

function longestCommonSubsequence(first, second) {
    if (typeof first !== 'string' || typeof second !== 'string') {
        throw new DPError('Inputs must be strings');
    }

    const a = Array.from(first);
    const b = Array.from(second);

    const dp = Array.from(
        { length: a.length + 1 },
        () => new Uint32Array(b.length + 1)
    );

    for (let i = 1; i <= a.length; i++) {
        for (let j = 1; j <= b.length; j++) {
            if (a[i - 1] === b[j - 1]) {
                dp[i][j] = dp[i - 1][j - 1] + 1;
            } else {
                dp[i][j] = Math.max(
                    dp[i - 1][j],
                    dp[i][j - 1]
                );
            }
        }
    }

    // Reconstruct one optimal subsequence.
    let i = a.length;
    let j = b.length;
    const result = [];

    while (i > 0 && j > 0) {
        if (a[i - 1] === b[j - 1]) {
            result.push(a[i - 1]);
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
        length: dp[a.length][b.length],
        subsequence: result.join(''),
        statesEvaluated: (a.length + 1) * (b.length + 1)
    };
}

function minimumCostPath(matrix) {
    if (!Array.isArray(matrix) || matrix.length === 0) {
        throw new DPError('Matrix cannot be empty');
    }

    const columns = matrix[0].length;

    if (columns === 0) {
        throw new DPError('Matrix cannot have empty rows');
    }

    for (const row of matrix) {
        if (!Array.isArray(row) || row.length !== columns) {
            throw new DPError('Matrix must be rectangular');
        }

        if (row.some(value =>
            !Number.isSafeInteger(value) || value < 0
        )) {
            throw new DPError(
                'Matrix costs must be non-negative safe integers'
            );
        }
    }

    const rows = matrix.length;
    const dp = new Array(columns).fill(0);

    dp[0] = matrix[0][0];

    for (let column = 1; column < columns; column++) {
        dp[column] = dp[column - 1] + matrix[0][column];
    }

    for (let row = 1; row < rows; row++) {
        dp[0] += matrix[row][0];

        for (let column = 1; column < columns; column++) {
            dp[column] = matrix[row][column] +
                Math.min(dp[column], dp[column - 1]);
        }
    }

    return dp[columns - 1];
}

class DPExecutionEngine extends EventEmitter {
    constructor() {
        super();
        this.results = new Map();
        this.running = false;
    }

    async execute(name, operation) {
        if (this.running) {
            throw new DPError('An execution is already running');
        }

        if (typeof name !== 'string' || name.length === 0) {
            throw new DPError('Operation name is required');
        }

        if (typeof operation !== 'function') {
            throw new DPError('Operation must be a function');
        }

        this.running = true;
        this.emit('started', name);

        try {
            // Yield control to the event loop before computation.
            await new Promise(resolve => setImmediate(resolve));

            const result = operation();

            this.results.set(name, result);
            this.emit('completed', { name, result });

            return result;
        } catch (error) {
            this.emit('failed', { name, message: error.message });
            throw error;
        } finally {
            this.running = false;
        }
    }
}

async function main() {
    const engine = new DPExecutionEngine();

    engine.on('started', name => {
        console.log(`Started: ${name}`);
    });

    engine.on('completed', ({ name }) => {
        console.log(`Completed: ${name}`);
    });

    engine.on('failed', ({ name, message }) => {
        console.error(`Failed: ${name}: ${message}`);
    });

    console.log('\nDYNAMIC PROGRAMMING FUNDAMENTALS\n');

    console.log('1. Recursive Fibonacci');
    console.log(recursiveFibonacci(10));

    console.log('\n2. Memoization');
    console.log(memoizedFibonacci(40));

    console.log('\n3. Tabulation');
    console.log(tabulatedFibonacci(40));

    console.log('\n4. Longest Common Subsequence');

    const lcs = longestCommonSubsequence(
        'DYNAMICPROGRAMMING',
        'ALGORITHMICPROGRAM'
    );

    console.log(lcs);

    console.log('\n5. Minimum-Cost Path');

    const matrix = [
        [1, 3, 1, 2],
        [1, 5, 1, 1],
        [4, 2, 1, 1]
    ];

    console.log('Minimum cost:', minimumCostPath(matrix));

    console.log('\n6. Event-Driven Execution');

    const result = await engine.execute(
        'fibonacci-optimization',
        () => memoizedFibonacci(50)
    );

    console.log(result);

    console.log('\n7. Verification');

    if (recursiveFibonacci(10) !== 55) {
        throw new DPError('Recursive Fibonacci test failed');
    }

    if (memoizedFibonacci(40).value !== 102334155) {
        throw new DPError('Memoization test failed');
    }

    if (tabulatedFibonacci(40).value !== 102334155) {
        throw new DPError('Tabulation test failed');
    }

    if (lcs.length !== lcs.subsequence.length) {
        throw new DPError('LCS reconstruction test failed');
    }

    if (minimumCostPath(matrix) !== 7) {
        throw new DPError('Minimum-cost path test failed');
    }

    console.log('All tests passed.');
}

main().catch(error => {
    console.error(`${error.name}: ${error.message}`);
    process.exitCode = 1;
});
