"use strict";

/*
 * Fractional Knapsack and 0/1 Knapsack
 *
 * Event-driven allocation engine.
 *
 * Features:
 * - Value-to-weight ratio
 * - Greedy ordering
 * - Fractional selection
 * - 0/1 dynamic programming
 * - Allocation events
 * - Policy validation
 * - Asynchronous execution
 * - Audit logging
 * - JSON reporting
 *
 * Runtime: Node.js 18+
 */

const fs = require("node:fs/promises");
const { EventEmitter } = require("node:events");

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class AllocationError extends Error {
    constructor(message) {
        super(message);
        this.name = "AllocationError";
    }
}

const Algorithm = Object.freeze({
    FRACTIONAL: "FRACTIONAL",
    ZERO_ONE: "ZERO_ONE"
});

function validateNumber(value, name, allowZero = false) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        (allowZero ? value < 0 : value <= 0)
    ) {
        throw new ValidationError(
            `${name} must be a finite ${allowZero ? "non-negative" : "positive"} number.`
        );
    }
}

function validateItems(items) {
    if (!Array.isArray(items) || items.length === 0) {
        throw new ValidationError("At least one item is required.");
    }

    const identifiers = new Set();

    for (const item of items) {
        if (!item || typeof item !== "object") {
            throw new ValidationError("Invalid item object.");
        }

        if (
            typeof item.id !== "string" ||
            item.id.trim().length === 0
        ) {
            throw new ValidationError("Item ID is required.");
        }

        if (
            typeof item.name !== "string" ||
            item.name.trim().length === 0
        ) {
            throw new ValidationError("Item name is required.");
        }

        if (identifiers.has(item.id)) {
            throw new ValidationError(
                `Duplicate item ID: ${item.id}`
            );
        }

        identifiers.add(item.id);

        validateNumber(item.value, `Value of ${item.id}`);
        validateNumber(item.weight, `Weight of ${item.id}`);
    }
}

class KnapsackItem {
    constructor(id, name, value, weight) {
        this.id = id;
        this.name = name;
        this.value = value;
        this.weight = weight;

        Object.freeze(this);
    }

    get ratio() {
        return this.value / this.weight;
    }
}

class AllocationEventBus extends EventEmitter {
    publish(event, payload) {
        this.emit(event, Object.freeze({
            timestamp: new Date().toISOString(),
            ...payload
        }));
    }
}

class KnapsackEngine {
    constructor(items, capacity, eventBus = new AllocationEventBus()) {
        validateItems(items);
        validateNumber(capacity, "Capacity", true);

        this.items = Object.freeze([...items]);
        this.capacity = capacity;
        this.events = eventBus;
        this.auditLog = [];
    }

    log(event, details) {
        const record = Object.freeze({
            event,
            details,
            timestamp: new Date().toISOString()
        });

        this.auditLog.push(record);
        this.events.publish(event, details);
    }

    calculateFractional() {
        this.log("ALLOCATION_STARTED", {
            algorithm: Algorithm.FRACTIONAL,
            capacity: this.capacity
        });

        // Deterministic ordering handles equal ratios.
        const ordered = [...this.items].sort(
            (a, b) =>
                b.ratio - a.ratio ||
                a.id.localeCompare(b.id)
        );

        let remaining = this.capacity;
        let totalValue = 0;
        let totalWeight = 0;

        const selections = [];

        for (const item of ordered) {
            if (remaining <= 1e-12) {
                break;
            }

            const selectedWeight = Math.min(
                item.weight,
                remaining
            );

            const fraction = selectedWeight / item.weight;
            const selectedValue = item.value * fraction;

            const selection = Object.freeze({
                itemId: item.id,
                name: item.name,
                originalWeight: item.weight,
                selectedWeight,
                fraction,
                value: selectedValue,
                ratio: item.ratio
            });

            selections.push(selection);

            totalWeight += selectedWeight;
            totalValue += selectedValue;
            remaining -= selectedWeight;

            this.log("ITEM_SELECTED", {
                itemId: item.id,
                fraction,
                value: selectedValue
            });
        }

        const result = this.createResult(
            Algorithm.FRACTIONAL,
            totalWeight,
            totalValue,
            remaining,
            selections
        );

        this.log("ALLOCATION_COMPLETED", {
            algorithm: Algorithm.FRACTIONAL,
            totalValue
        });

        return result;
    }

    calculateZeroOne() {
        if (
            !Number.isSafeInteger(this.capacity)
        ) {
            throw new ValidationError(
                "0/1 capacity must be a safe integer."
            );
        }

        if (
            this.items.some(
                item => !Number.isSafeInteger(item.weight)
            )
        ) {
            throw new ValidationError(
                "0/1 dynamic programming requires integer weights."
            );
        }

        if (this.capacity > 100000) {
            throw new ValidationError(
                "Capacity exceeds the configured DP resource limit."
            );
        }

        const n = this.items.length;
        const capacity = this.capacity;

        const dp = Array.from(
            { length: n + 1 },
            () => new Float64Array(capacity + 1)
        );

        for (let i = 1; i <= n; i++) {
            const item = this.items[i - 1];

            for (let c = 0; c <= capacity; c++) {
                dp[i][c] = dp[i - 1][c];

                if (item.weight <= c) {
                    const candidate =
                        dp[i - 1][c - item.weight] + item.value;

                    dp[i][c] = Math.max(
                        dp[i][c],
                        candidate
                    );
                }
            }
        }

        let remaining = capacity;
        const selections = [];

        for (let i = n; i > 0; i--) {
            if (
                dp[i][remaining] >
                dp[i - 1][remaining] + 1e-12
            ) {
                const item = this.items[i - 1];

                selections.push(Object.freeze({
                    itemId: item.id,
                    name: item.name,
                    originalWeight: item.weight,
                    selectedWeight: item.weight,
                    fraction: 1,
                    value: item.value,
                    ratio: item.ratio
                }));

                remaining -= item.weight;
            }
        }

        selections.reverse();

        const totalWeight = selections.reduce(
            (sum, selection) => sum + selection.selectedWeight,
            0
        );

        const totalValue = selections.reduce(
            (sum, selection) => sum + selection.value,
            0
        );

        const result = this.createResult(
            Algorithm.ZERO_ONE,
            totalWeight,
            totalValue,
            remaining,
            selections
        );

        this.log("ALLOCATION_COMPLETED", {
            algorithm: Algorithm.ZERO_ONE,
            totalValue
        });

        return result;
    }

    createResult(mode, weight, value, remaining, selections) {
        return Object.freeze({
            mode,
            capacity: this.capacity,
            totalWeight: weight,
            totalValue: value,
            remainingCapacity: Math.max(0, remaining),
            selections: Object.freeze(selections)
        });
    }

    async execute(mode) {
        // Yield to the event loop before computational work.
        await new Promise(resolve => setImmediate(resolve));

        if (mode === Algorithm.FRACTIONAL) {
            return this.calculateFractional();
        }

        if (mode === Algorithm.ZERO_ONE) {
            return this.calculateZeroOne();
        }

        throw new AllocationError(
            `Unsupported algorithm: ${mode}`
        );
    }

    getAuditLog() {
        return Object.freeze([...this.auditLog]);
    }
}

class AllocationService {
    constructor() {
        this.events = new AllocationEventBus();

        this.events.on("ALLOCATION_STARTED", event => {
            console.log(
                `[START] ${event.algorithm}: capacity ${event.capacity}`
            );
        });

        this.events.on("ITEM_SELECTED", event => {
            console.log(
                `[SELECT] ${event.itemId}: ${(event.fraction * 100).toFixed(2)}%`
            );
        });

        this.events.on("ALLOCATION_COMPLETED", event => {
            console.log(
                `[COMPLETE] ${event.algorithm}: value ${event.totalValue.toFixed(2)}`
            );
        });
    }

    async compare(items, capacity) {
        const fractionalEngine = new KnapsackEngine(
            items,
            capacity,
            this.events
        );

        const fractional = await fractionalEngine.execute(
            Algorithm.FRACTIONAL
        );

        const zeroOneEngine = new KnapsackEngine(
            items,
            capacity,
            this.events
        );

        const zeroOne = await zeroOneEngine.execute(
            Algorithm.ZERO_ONE
        );

        if (
            fractional.totalValue + 1e-9 <
            zeroOne.totalValue
        ) {
            throw new AllocationError(
                "Fractional optimal value cannot be lower than 0/1 optimal value."
            );
        }

        return {
            fractional,
            zeroOne,
            difference:
                fractional.totalValue - zeroOne.totalValue
        };
    }
}

async function runTests(items) {
    const engine = new KnapsackEngine(items, 50);

    const fractional = engine.calculateFractional();
    const zeroOne = engine.calculateZeroOne();

    if (Math.abs(fractional.totalValue - 240) > 1e-9) {
        throw new Error("Fractional algorithm test failed.");
    }

    if (Math.abs(zeroOne.totalValue - 220) > 1e-9) {
        throw new Error("0/1 algorithm test failed.");
    }

    if (fractional.totalWeight > 50 + 1e-9) {
        throw new Error("Capacity constraint violated.");
    }

    if (fractional.totalValue < zeroOne.totalValue - 1e-9) {
        throw new Error("Optimality comparison failed.");
    }

    let invalidInputDetected = false;

    try {
        new KnapsackEngine([], 10);
    } catch (error) {
        invalidInputDetected = error instanceof ValidationError;
    }

    if (!invalidInputDetected) {
        throw new Error("Input validation test failed.");
    }

    console.log("All tests passed.");
}

async function main() {
    const items = [
        new KnapsackItem("I1", "Gold", 60, 10),
        new KnapsackItem("I2", "Silver", 100, 20),
        new KnapsackItem("I3", "Diamond", 120, 30),
        new KnapsackItem("I4", "Platinum", 80, 40),
        new KnapsackItem("I5", "Copper", 30, 5)
    ];

    const service = new AllocationService();

    const comparison = await service.compare(items, 50);

    console.log("\nCOMPARISON REPORT");
    console.log(JSON.stringify(comparison, null, 2));

    await fs.writeFile(
        "knapsack_report.json",
        JSON.stringify(comparison, null, 2),
        { encoding: "utf8", mode: 0o600 }
    );

    console.log("\nReport saved to knapsack_report.json");

    await runTests(items);
}

main().catch(error => {
    console.error(
        `[ERROR] ${error.name}: ${error.message}`
    );

    process.exitCode = 1;
});
