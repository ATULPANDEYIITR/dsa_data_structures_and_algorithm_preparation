
"use strict";

const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class HuffmanError extends Error {}
class ValidationError extends HuffmanError {}
class DecodeError extends HuffmanError {}

class MinPriorityQueue {
    constructor() {
        this.items = [];
    }

    get size() {
        return this.items.length;
    }

    compare(a, b) {
        if (a.frequency !== b.frequency) {
            return a.frequency - b.frequency;
        }

        return a.minimumSymbol.localeCompare(b.minimumSymbol);
    }

    push(item) {
        this.items.push(item);

        let index = this.items.length - 1;

        while (index > 0) {
            const parent = Math.floor((index - 1) / 2);

            if (this.compare(
                this.items[parent],
                this.items[index]
            ) <= 0) break;

            [this.items[parent], this.items[index]] =
                [this.items[index], this.items[parent]];

            index = parent;
        }
    }

    pop() {
        if (!this.items.length) {
            throw new HuffmanError("Priority queue is empty.");
        }

        const minimum = this.items[0];
        const last = this.items.pop();

        if (this.items.length) {
            this.items[0] = last;
            this.heapify(0);
        }

        return minimum;
    }

    heapify(index) {
        const length = this.items.length;

        while (true) {
            const left = 2 * index + 1;
            const right = left + 1;
            let smallest = index;

            if (
                left < length &&
                this.compare(
                    this.items[left],
                    this.items[smallest]
                ) < 0
            ) smallest = left;

            if (
                right < length &&
                this.compare(
                    this.items[right],
                    this.items[smallest]
                ) < 0
            ) smallest = right;

            if (smallest === index) return;

            [this.items[index], this.items[smallest]] =
                [this.items[smallest], this.items[index]];

            index = smallest;
        }
    }
}

class HuffmanEngine extends EventEmitter {
    constructor() {
        super();
        this.root = null;
        this.codes = new Map();
        this.frequencies = new Map();
        this.mergeHistory = [];
        this.revision = 0;
    }

    validateFrequencies(frequencies) {
        if (!(frequencies instanceof Map) || frequencies.size === 0) {
            throw new ValidationError(
                "A nonempty Map of frequencies is required."
            );
        }

        for (const [symbol, frequency] of frequencies) {
            if (
                typeof symbol !== "string" ||
                Array.from(symbol).length !== 1
            ) {
                throw new ValidationError(
                    "Each key must be one Unicode character."
                );
            }

            if (
                !Number.isSafeInteger(frequency) ||
                frequency <= 0
            ) {
                throw new ValidationError(
                    `Invalid frequency for ${symbol}.`
                );
            }
        }

        const total = Array.from(frequencies.values())
            .reduce((sum, value) => sum + value, 0);

        if (!Number.isSafeInteger(total)) {
            throw new ValidationError(
                "Total frequency exceeds safe integer precision."
            );
        }
    }

    build(frequencies) {
        this.validateFrequencies(frequencies);

        const queue = new MinPriorityQueue();

        for (const [symbol, frequency] of frequencies) {
            queue.push({
                symbol,
                frequency,
                minimumSymbol: symbol,
                left: null,
                right: null
            });
        }

        const history = [];

        while (queue.size > 1) {
            const first = queue.pop();
            const second = queue.pop();

            const parent = {
                symbol: null,
                frequency: first.frequency + second.frequency,
                minimumSymbol: [
                    first.minimumSymbol,
                    second.minimumSymbol
                ].sort()[0],
                left: first,
                right: second
            };

            history.push({
                first: first.frequency,
                second: second.frequency,
                merged: parent.frequency
            });

            queue.push(parent);
        }

        const root = queue.pop();
        const codes = new Map();

        const visit = (node, prefix) => {
            if (node.left === null && node.right === null) {
                codes.set(node.symbol, prefix || "0");
                return;
            }

            visit(node.left, prefix + "0");
            visit(node.right, prefix + "1");
        };

        visit(root, "");

        // Publish the new model only after successful construction.
        this.root = root;
        this.codes = codes;
        this.frequencies = new Map(frequencies);
        this.mergeHistory = history;
        this.revision++;

        this.emit("modelBuilt", {
            revision: this.revision,
            symbols: codes.size
        });

        return this.report();
    }

    encode(message) {
        if (typeof message !== "string") {
            throw new ValidationError("Message must be a string.");
        }

        const output = [];

        for (const character of message) {
            const code = this.codes.get(character);

            if (code === undefined) {
                throw new ValidationError(
                    `Unknown symbol: ${character}`
                );
            }

            output.push(code);
        }

        return output.join("");
    }

    decode(bits) {
        if (!/^[01]*$/.test(bits)) {
            throw new DecodeError("Invalid binary input.");
        }

        if (!this.root) {
            if (bits.length) {
                throw new DecodeError("No Huffman tree exists.");
            }
            return "";
        }

        if (!this.root.left && !this.root.right) {
            if (!/^0*$/.test(bits)) {
                throw new DecodeError("Invalid single-symbol encoding.");
            }

            return this.root.symbol.repeat(bits.length);
        }

        let node = this.root;
        let output = "";

        for (const bit of bits) {
            node = bit === "0" ? node.left : node.right;

            if (!node) {
                throw new DecodeError("Invalid tree traversal.");
            }

            if (!node.left && !node.right) {
                output += node.symbol;
                node = this.root;
            }
        }

        if (node !== this.root) {
            throw new DecodeError("Incomplete final codeword.");
        }

        return output;
    }

    report() {
        const total = Array.from(this.frequencies.values())
            .reduce((sum, value) => sum + value, 0);

        const weightedCost = Array.from(this.codes.entries())
            .reduce((sum, [symbol, code]) => {
                return sum +
                    this.frequencies.get(symbol) * code.length;
            }, 0);

        const entropy = Array.from(this.frequencies.values())
            .reduce((sum, frequency) => {
                const probability = frequency / total;
                return sum - probability * Math.log2(probability);
            }, 0);

        return {
            revision: this.revision,
            codes: Object.fromEntries(this.codes),
            merges: this.mergeHistory,
            totalFrequency: total,
            weightedCost,
            averageLength: weightedCost / total,
            entropy
        };
    }
}

class GreedyPolicy {
    static validatePrefixCodes(codes) {
        const values = Array.from(codes.values());

        if (values.some(
            code => !/^[01]+$/.test(code)
        )) return false;

        if (new Set(values).size !== values.length) {
            return false;
        }

        for (let i = 0; i < values.length; i++) {
            for (let j = 0; j < values.length; j++) {
                if (
                    i !== j &&
                    values[j].startsWith(values[i])
                ) return false;
            }
        }

        return true;
    }

    static assess(frequencies, candidate, optimalCost) {
        if (
            !(frequencies instanceof Map) ||
            !(candidate instanceof Map)
        ) {
            throw new ValidationError("Maps are required.");
        }

        if (
            frequencies.size !== candidate.size ||
            [...frequencies.keys()].some(
                symbol => !candidate.has(symbol)
            )
        ) {
            return {
                valid: false,
                status: "INVALID",
                reason: "Alphabet mismatch"
            };
        }

        if (!this.validatePrefixCodes(candidate)) {
            return {
                valid: false,
                status: "INVALID",
                reason: "Code is not prefix-free"
            };
        }

        let cost = 0;

        for (const [symbol, frequency] of frequencies) {
            if (
                !Number.isSafeInteger(frequency) ||
                frequency <= 0
            ) {
                throw new ValidationError("Invalid frequency.");
            }

            cost += frequency * candidate.get(symbol).length;
        }

        return {
            valid: true,
            status: cost === optimalCost
                ? "OPTIMAL"
                : "VALID_BUT_NOT_OPTIMAL",
            candidateCost: cost,
            optimalCost,
            gap: cost - optimalCost
        };
    }
}

async function runAssessment() {
    const engine = new HuffmanEngine();

    engine.on("modelBuilt", event => {
        process.stdout.write(
            `Model revision ${event.revision}: ` +
            `${event.symbols} symbols\n`
        );
    });

    const frequencies = new Map([
        ["a", 45],
        ["b", 13],
        ["c", 12],
        ["d", 16],
        ["e", 9],
        ["f", 5]
    ]);

    const report = engine.build(frequencies);

    console.log("\nHUFFMAN REPORT");
    console.log(JSON.stringify(report, null, 2));

    const message = "face";
    const encoded = engine.encode(message);
    const decoded = engine.decode(encoded);

    console.log("\nEncoding:", encoded);
    console.log("Decoded:", decoded);

    assert.equal(decoded, message);

    const assessment = GreedyPolicy.assess(
        frequencies,
        engine.codes,
        report.weightedCost
    );

    console.log("\nGREEDY ASSESSMENT");
    console.log(assessment);

    assert.equal(assessment.status, "OPTIMAL");

    const inefficientCodes = new Map([
        ["a", "00"],
        ["b", "01"],
        ["c", "10"],
        ["d", "110"],
        ["e", "1110"],
        ["f", "1111"]
    ]);

    console.log("\nAlternative valid prefix code:");
    console.log(
        GreedyPolicy.assess(
            frequencies,
            inefficientCodes,
            report.weightedCost
        )
    );

    // Single-symbol edge case.
    const single = new HuffmanEngine();
    single.build(new Map([["x", 20]]));

    assert.equal(single.decode(single.encode("xxxx")), "xxxx");

    console.log("\nAll runtime assertions passed.");
}

runAssessment().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
