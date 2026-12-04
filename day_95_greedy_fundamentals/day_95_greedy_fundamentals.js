'use strict';

const { EventEmitter } = require('node:events');
const assert = require('node:assert/strict');

/*
 * Event-driven greedy coverage planner.
 *
 * Scenario:
 * A security operations team must select monitoring controls
 * to cover as many required risk categories as possible.
 *
 * Greedy choice:
 * Select the control with the highest marginal coverage
 * per unit cost.
 *
 * This is a heuristic for weighted set cover, not a guarantee
 * of minimum total cost for every instance.
 */

class GreedyError extends Error {}

class Control {
    constructor(id, cost, coverage) {
        if (typeof id !== 'string' || !id.trim()) {
            throw new GreedyError('Control ID is required.');
        }

        if (!Number.isFinite(cost) || cost <= 0) {
            throw new GreedyError('Control cost must be positive.');
        }

        if (!Array.isArray(coverage) || coverage.length === 0) {
            throw new GreedyError('Coverage must be nonempty.');
        }

        this.id = id;
        this.cost = cost;
        this.coverage = new Set(coverage);

        Object.freeze(this);
    }
}

class CoveragePlanner extends EventEmitter {
    constructor(requiredCategories, controls) {
        super();

        if (!Array.isArray(requiredCategories) ||
            requiredCategories.length === 0) {
            throw new GreedyError('Required categories cannot be empty.');
        }

        this.required = new Set(requiredCategories);

        if (this.required.size !== requiredCategories.length) {
            throw new GreedyError('Required categories must be unique.');
        }

        if (!Array.isArray(controls)) {
            throw new GreedyError('Controls must be an array.');
        }

        const ids = new Set();

        for (const control of controls) {
            if (!(control instanceof Control)) {
                throw new GreedyError('Invalid control object.');
            }

            if (ids.has(control.id)) {
                throw new GreedyError('Duplicate control ID.');
            }

            ids.add(control.id);

            for (const category of control.coverage) {
                if (!this.required.has(category)) {
                    throw new GreedyError(
                        `Unknown coverage category: ${category}`
                    );
                }
            }
        }

        this.controls = Object.freeze([...controls]);
        this.selected = [];
        this.covered = new Set();
        this.totalCost = 0;
        this.running = false;
    }

    marginalCoverage(control) {
        let count = 0;

        for (const category of control.coverage) {
            if (!this.covered.has(category)) {
                count++;
            }
        }

        return count;
    }

    score(control) {
        const marginal = this.marginalCoverage(control);

        if (marginal === 0) {
            return 0;
        }

        return marginal / control.cost;
    }

    async plan(budget = Infinity) {
        if (this.running) {
            throw new GreedyError('Planner is already running.');
        }

        if (!(budget === Infinity ||
              (Number.isFinite(budget) && budget >= 0))) {
            throw new GreedyError('Invalid budget.');
        }

        this.running = true;

        try {
            const remaining = new Set(this.controls);

            while (remaining.size > 0) {
                const candidates = [...remaining].map(control => ({
                    control,
                    score: this.score(control)
                }));

                candidates.sort((a, b) =>
                    b.score - a.score ||
                    a.control.cost - b.control.cost ||
                    a.control.id.localeCompare(b.control.id)
                );

                const best = candidates[0];

                if (best.score <= 0) {
                    break;
                }

                const control = best.control;
                remaining.delete(control);

                if (this.totalCost + control.cost > budget) {
                    this.emit('rejected', {
                        id: control.id,
                        reason: 'Budget constraint exceeded'
                    });
                    continue;
                }

                const newlyCovered = [];

                for (const category of control.coverage) {
                    if (!this.covered.has(category)) {
                        this.covered.add(category);
                        newlyCovered.push(category);
                    }
                }

                this.selected.push(control.id);
                this.totalCost += control.cost;

                this.emit('selected', {
                    id: control.id,
                    score: best.score,
                    cost: control.cost,
                    newlyCovered,
                    totalCost: this.totalCost
                });

                // Yield to the event loop between decisions.
                await new Promise(resolve => setImmediate(resolve));

                if (this.covered.size === this.required.size) {
                    break;
                }
            }

            const uncovered = [...this.required].filter(
                category => !this.covered.has(category)
            );

            const result = Object.freeze({
                selected: [...this.selected],
                totalCost: this.totalCost,
                covered: [...this.covered],
                uncovered,
                complete: uncovered.length === 0
            });

            this.emit('completed', result);

            return result;
        } finally {
            this.running = false;
        }
    }
}

/*
 * Greedy activity selection using the earliest-finish rule.
 */
function selectActivities(activities) {
    if (!Array.isArray(activities)) {
        throw new GreedyError('Activities must be an array.');
    }

    const ids = new Set();

    for (const activity of activities) {
        if (!activity ||
            typeof activity.id !== 'string' ||
            !activity.id.trim() ||
            !Number.isFinite(activity.start) ||
            !Number.isFinite(activity.finish) ||
            activity.start < 0 ||
            activity.finish <= activity.start) {
            throw new GreedyError('Invalid activity.');
        }

        if (ids.has(activity.id)) {
            throw new GreedyError('Duplicate activity ID.');
        }

        ids.add(activity.id);
    }

    const ordered = [...activities].sort((a, b) =>
        a.finish - b.finish ||
        a.start - b.start ||
        a.id.localeCompare(b.id)
    );

    const selected = [];
    let lastFinish = -1;

    for (const activity of ordered) {
        if (activity.start >= lastFinish) {
            selected.push(activity);
            lastFinish = activity.finish;
        }
    }

    return selected;
}

/*
 * Demonstrate the failure of a local choice that ignores
 * the global objective.
 */
function demonstrateFailure() {
    const denominations = [1, 3, 4];
    const amount = 6;

    let remaining = amount;
    const greedyCoins = [];

    for (const coin of [...denominations].sort((a, b) => b - a)) {
        while (remaining >= coin) {
            greedyCoins.push(coin);
            remaining -= coin;
        }
    }

    const dp = Array(amount + 1).fill(Infinity);
    dp[0] = 0;

    for (let current = 1; current <= amount; current++) {
        for (const coin of denominations) {
            if (coin <= current) {
                dp[current] = Math.min(
                    dp[current],
                    dp[current - coin] + 1
                );
            }
        }
    }

    return {
        greedyCoins,
        greedyCount: greedyCoins.length,
        optimalCount: dp[amount],
        optimalityGap: greedyCoins.length - dp[amount]
    };
}

async function main() {
    const controls = [
        new Control('Network Monitor', 5, [
            'network', 'intrusion'
        ]),
        new Control('Endpoint Monitor', 4, [
            'endpoint', 'malware'
        ]),
        new Control('Central Analytics', 8, [
            'network', 'endpoint', 'malware', 'intrusion'
        ]),
        new Control('Identity Monitor', 3, [
            'identity'
        ])
    ];

    const planner = new CoveragePlanner(
        ['network', 'endpoint', 'malware', 'intrusion', 'identity'],
        controls
    );

    planner.on('selected', event => {
        console.log(
            'SELECTED:',
            event.id,
            'new coverage:',
            event.newlyCovered,
            'cost:',
            event.cost
        );
    });

    planner.on('rejected', event => {
        console.log('REJECTED:', event.id, event.reason);
    });

    planner.on('completed', event => {
        console.log('PLAN COMPLETED:', event.complete);
    });

    const result = await planner.plan(15);

    assert.equal(result.totalCost <= 15, true);
    assert.equal(result.complete, true);
    assert.equal(result.uncovered.length, 0);

    console.log('\nCoverage report:', result);

    const activities = [
        { id: 'A', start: 1, finish: 4 },
        { id: 'B', start: 3, finish: 5 },
        { id: 'C', start: 0, finish: 6 },
        { id: 'D', start: 5, finish: 7 },
        { id: 'E', start: 8, finish: 9 }
    ];

    console.log(
        '\nSelected activities:',
        selectActivities(activities).map(item => item.id)
    );

    const failure = demonstrateFailure();

    console.log('\nGreedy failure example:', failure);

    assert.equal(failure.greedyCount, 3);
    assert.equal(failure.optimalCount, 2);

    console.log('\nAll JavaScript assertions passed.');
}

main().catch(error => {
    console.error('Execution failed:', error.message);
    process.exitCode = 1;
});
