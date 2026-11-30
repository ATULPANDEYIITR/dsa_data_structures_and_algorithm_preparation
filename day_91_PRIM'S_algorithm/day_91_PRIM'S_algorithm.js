"use strict";

/*
 * Prim's Algorithm using a Binary Min-Heap.
 *
 * Implements:
 * - Weighted undirected graph
 * - Custom binary min-heap
 * - Priority queue based MST construction
 * - Asynchronous execution and progress events
 * - Total MST cost calculation
 * - Disconnected graph detection
 *
 * Runtime: Node.js 18+
 * Complexity: O((V + E) log V)
 */

const { EventEmitter } = require("node:events");

class MinHeap {
    constructor() {
        this.items = [];
    }

    get size() {
        return this.items.length;
    }

    less(a, b) {
        if (a.weight !== b.weight) {
            return a.weight < b.weight;
        }

        return a.sequence < b.sequence;
    }

    push(item) {
        this.items.push(item);

        let index = this.items.length - 1;

        while (index > 0) {
            const parent = Math.floor((index - 1) / 2);

            if (!this.less(this.items[index], this.items[parent])) {
                break;
            }

            [this.items[index], this.items[parent]] =
                [this.items[parent], this.items[index]];

            index = parent;
        }
    }

    pop() {
        if (this.items.length === 0) {
            return null;
        }

        const minimum = this.items[0];
        const last = this.items.pop();

        if (this.items.length > 0) {
            this.items[0] = last;
            this.heapifyDown(0);
        }

        return minimum;
    }

    heapifyDown(index) {
        const length = this.items.length;

        while (true) {
            let smallest = index;
            const left = 2 * index + 1;
            const right = 2 * index + 2;

            if (
                left < length &&
                this.less(this.items[left], this.items[smallest])
            ) {
                smallest = left;
            }

            if (
                right < length &&
                this.less(this.items[right], this.items[smallest])
            ) {
                smallest = right;
            }

            if (smallest === index) {
                break;
            }

            [this.items[index], this.items[smallest]] =
                [this.items[smallest], this.items[index]];

            index = smallest;
        }
    }
}


class WeightedGraph extends EventEmitter {
    constructor() {
        super();
        this.adjacency = new Map();
        this.sequence = 0;
    }

    addVertex(vertex) {
        if (
            typeof vertex !== "string" ||
            vertex.trim().length === 0
        ) {
            throw new TypeError("Vertex must be a non-empty string.");
        }

        if (!this.adjacency.has(vertex)) {
            this.adjacency.set(vertex, []);
        }
    }

    addEdge(source, destination, weight) {
        if (source === destination) {
            throw new Error("Self-loops are not allowed.");
        }

        if (
            typeof weight !== "number" ||
            !Number.isFinite(weight)
        ) {
            throw new TypeError("Weight must be a finite number.");
        }

        this.addVertex(source);
        this.addVertex(destination);

        this.adjacency.get(source).push({
            vertex: destination,
            weight
        });

        this.adjacency.get(destination).push({
            vertex: source,
            weight
        });

        this.emit("edgeAdded", {
            source,
            destination,
            weight
        });
    }

    async prim(start) {
        const vertexCount = this.adjacency.size;

        if (vertexCount === 0) {
            return {
                edges: [],
                totalCost: 0,
                vertices: 0
            };
        }

        if (start === undefined) {
            start = this.adjacency.keys().next().value;
        }

        if (!this.adjacency.has(start)) {
            throw new Error(`Unknown starting vertex: ${start}`);
        }

        const visited = new Set([start]);
        const heap = new MinHeap();

        const mstEdges = [];
        let totalCost = 0;

        const addCandidates = (vertex) => {
            for (const edge of this.adjacency.get(vertex)) {
                if (!visited.has(edge.vertex)) {
                    heap.push({
                        source: vertex,
                        destination: edge.vertex,
                        weight: edge.weight,
                        sequence: this.sequence++
                    });
                }
            }
        };

        addCandidates(start);

        while (heap.size > 0 && visited.size < vertexCount) {
            const edge = heap.pop();

            // Lazy deletion: discard candidates that are no longer useful.
            if (visited.has(edge.destination)) {
                continue;
            }

            visited.add(edge.destination);

            mstEdges.push({
                source: edge.source,
                destination: edge.destination,
                weight: edge.weight
            });

            totalCost += edge.weight;

            this.emit("edgeSelected", {
                ...edge,
                totalCost
            });

            addCandidates(edge.destination);

            // Yield execution periodically for event-loop responsiveness.
            if (mstEdges.length % 1000 === 0) {
                await new Promise(resolve => setImmediate(resolve));
            }
        }

        if (visited.size !== vertexCount) {
            const unreachable = [...this.adjacency.keys()]
                .filter(vertex => !visited.has(vertex));

            throw new Error(
                `Disconnected graph. Unreachable: ${unreachable.join(", ")}`
            );
        }

        const result = {
            edges: mstEdges,
            totalCost,
            vertices: vertexCount
        };

        this.emit("mstCompleted", result);

        return result;
    }
}


async function main() {
    const graph = new WeightedGraph();

    graph.on("edgeAdded", edge => {
        console.log(
            `Added: ${edge.source} -- ${edge.destination} (${edge.weight})`
        );
    });

    graph.on("edgeSelected", edge => {
        console.log(
            `Selected: ${edge.source} -- ${edge.destination}, ` +
            `weight=${edge.weight}`
        );
    });

    graph.on("mstCompleted", result => {
        console.log("\nMST construction completed.");
        console.log(`Total cost: ${result.totalCost}`);
    });

    const edges = [
        ["A", "B", 2],
        ["A", "C", 3],
        ["B", "C", 1],
        ["B", "D", 4],
        ["C", "D", 5],
        ["C", "E", 6],
        ["D", "E", 2],
        ["D", "F", 3],
        ["E", "F", 1]
    ];

    for (const [source, destination, weight] of edges) {
        graph.addEdge(source, destination, weight);
    }

    console.log("\nRunning Prim's algorithm...\n");

    const result = await graph.prim("A");

    console.log("\nMinimum Spanning Tree:");

    for (const edge of result.edges) {
        console.log(
            `${edge.source} -- ${edge.destination} : ${edge.weight}`
        );
    }

    console.log(`\nVertices: ${result.vertices}`);
    console.log(`MST edges: ${result.edges.length}`);
    console.log(`Total MST cost: ${result.totalCost}`);

    if (result.edges.length !== result.vertices - 1) {
        throw new Error("MST edge-count verification failed.");
    }

    if (result.totalCost !== 9) {
        throw new Error("MST cost verification failed.");
    }

    console.log("\nVerification successful.");

    // Verify disconnected graph handling.
    const disconnected = new WeightedGraph();

    disconnected.addEdge("X", "Y", 5);
    disconnected.addEdge("P", "Q", 7);

    try {
        await disconnected.prim("X");
    } catch (error) {
        console.log(`\nExpected failure: ${error.message}`);
    }
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
