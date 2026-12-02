"use strict";

const assert = require("node:assert/strict");
const { EventEmitter } = require("node:events");

class DisjointSetUnion {
    constructor(elements = []) {
        this.parent = new Map();
        this.size = new Map();
        this.components = 0;

        for (const element of elements) {
            this.makeSet(element);
        }
    }

    validateElement(element) {
        if (!Number.isSafeInteger(element)) {
            throw new TypeError(
                "Vertices must be safe integers."
            );
        }
    }

    makeSet(element) {
        this.validateElement(element);

        if (!this.parent.has(element)) {
            this.parent.set(element, element);
            this.size.set(element, 1);
            this.components++;
        }
    }

    find(element) {
        if (!this.parent.has(element)) {
            throw new RangeError(
                `Unknown vertex: ${element}`
            );
        }

        let root = element;

        while (this.parent.get(root) !== root) {
            root = this.parent.get(root);
        }

        // Iterative full path compression.
        let current = element;

        while (current !== root) {
            const next = this.parent.get(current);
            this.parent.set(current, root);
            current = next;
        }

        return root;
    }

    union(a, b) {
        let rootA = this.find(a);
        let rootB = this.find(b);

        if (rootA === rootB) {
            return false;
        }

        if (this.size.get(rootA) < this.size.get(rootB)) {
            [rootA, rootB] = [rootB, rootA];
        }

        this.parent.set(rootB, rootA);
        this.size.set(
            rootA,
            this.size.get(rootA) + this.size.get(rootB)
        );

        this.size.delete(rootB);
        this.components--;

        return true;
    }

    connected(a, b) {
        return this.find(a) === this.find(b);
    }

    componentSize(element) {
        return this.size.get(this.find(element));
    }

    getGroups() {
        const groups = new Map();

        for (const element of this.parent.keys()) {
            const root = this.find(element);

            if (!groups.has(root)) {
                groups.set(root, []);
            }

            groups.get(root).push(element);
        }

        return groups;
    }
}

class Graph {
    constructor(vertices = []) {
        this.vertices = new Set();

        for (const vertex of vertices) {
            this.validateVertex(vertex);
            this.vertices.add(vertex);
        }

        this.adjacency = new Map();

        for (const vertex of this.vertices) {
            this.adjacency.set(vertex, []);
        }
    }

    validateVertex(vertex) {
        if (!Number.isSafeInteger(vertex)) {
            throw new TypeError("Invalid graph vertex.");
        }
    }

    addVertex(vertex) {
        this.validateVertex(vertex);

        if (!this.vertices.has(vertex)) {
            this.vertices.add(vertex);
            this.adjacency.set(vertex, []);
        }
    }

    addEdge(source, target, weight = 1) {
        this.validateVertex(source);
        this.validateVertex(target);

        if (!Number.isFinite(weight)) {
            throw new TypeError("Edge weight must be finite.");
        }

        this.addVertex(source);
        this.addVertex(target);

        this.adjacency.get(source).push({ target, weight });
        this.adjacency.get(target).push({ target: source, weight });
    }

    edges() {
        const result = [];

        for (const [source, neighbors] of this.adjacency) {
            for (const edge of neighbors) {
                if (source < edge.target) {
                    result.push({
                        source,
                        target: edge.target,
                        weight: edge.weight
                    });
                }
            }
        }

        return result;
    }

    connectedComponents() {
        const dsu = new DisjointSetUnion(this.vertices);

        for (const edge of this.edges()) {
            dsu.union(edge.source, edge.target);
        }

        return dsu.getGroups();
    }

    minimumSpanningTree() {
        const dsu = new DisjointSetUnion(this.vertices);
        const sortedEdges = this.edges().sort(
            (a, b) => a.weight - b.weight
        );

        const selected = [];
        let totalWeight = 0;

        for (const edge of sortedEdges) {
            if (dsu.union(edge.source, edge.target)) {
                selected.push(edge);
                totalWeight += edge.weight;
            }
        }

        return {
            edges: selected,
            totalWeight,
            components: dsu.components,
            isSpanningTree:
                this.vertices.size === 0 || dsu.components === 1
        };
    }
}

class ConnectivityService extends EventEmitter {
    constructor(vertices = []) {
        super();

        this.dsu = new DisjointSetUnion(vertices);
        this.sequence = 0;
    }

    addVertex(vertex) {
        this.dsu.makeSet(vertex);

        this.emit("vertexCreated", {
            vertex,
            sequence: ++this.sequence
        });
    }

    connect(source, target) {
        const merged = this.dsu.union(source, target);

        const event = Object.freeze({
            source,
            target,
            merged,
            componentCount: this.dsu.components,
            sequence: ++this.sequence,
            timestamp: new Date().toISOString()
        });

        this.emit("connectionProcessed", event);

        if (merged) {
            this.emit("componentsMerged", event);
        }

        return event;
    }

    query(source, target) {
        return {
            source,
            target,
            connected: this.dsu.connected(source, target),
            componentSize: this.dsu.componentSize(source)
        };
    }

    snapshot() {
        return {
            sequence: this.sequence,
            components: this.dsu.components,
            groups: [...this.dsu.getGroups().values()]
                .map(group => [...group].sort((a, b) => a - b))
        };
    }
}

async function simulateNetwork() {
    const service = new ConnectivityService([
        1, 2, 3, 4, 5, 6
    ]);

    service.on("componentsMerged", event => {
        console.log(
            `Merged ${event.source} and ${event.target}; ` +
            `${event.componentCount} components remain.`
        );
    });

    service.on("connectionProcessed", event => {
        if (!event.merged) {
            console.log(
                `Redundant connection: ${event.source}-${event.target}`
            );
        }
    });

    const connections = [
        [1, 2],
        [2, 3],
        [4, 5],
        [3, 5],
        [1, 4]
    ];

    // Sequential processing preserves deterministic event order.
    for (const [source, target] of connections) {
        await Promise.resolve();
        service.connect(source, target);
    }

    console.log("\nConnectivity query:");
    console.log(service.query(1, 5));

    console.log("\nNetwork snapshot:");
    console.log(service.snapshot());

    return service;
}

function testDisjointSet() {
    const dsu = new DisjointSetUnion([1, 2, 3, 4]);

    assert.equal(dsu.union(1, 2), true);
    assert.equal(dsu.union(2, 3), true);
    assert.equal(dsu.union(1, 3), false);

    assert.equal(dsu.connected(1, 3), true);
    assert.equal(dsu.connected(1, 4), false);
    assert.equal(dsu.componentSize(1), 3);
    assert.equal(dsu.components, 2);

    assert.throws(
        () => dsu.find(999),
        RangeError
    );

    assert.throws(
        () => dsu.makeSet(1.5),
        TypeError
    );

    const empty = new DisjointSetUnion();
    assert.equal(empty.components, 0);

    console.log("DSU tests passed.");
}

function demonstrateGraph() {
    const graph = new Graph([1, 2, 3, 4, 5, 6]);

    graph.addEdge(1, 2, 4);
    graph.addEdge(1, 3, 3);
    graph.addEdge(2, 3, 2);
    graph.addEdge(2, 4, 5);
    graph.addEdge(3, 4, 7);
    graph.addEdge(4, 5, 1);

    console.log("\nGraph components:");

    for (const group of graph.connectedComponents().values()) {
        console.log(group);
    }

    console.log("\nMinimum spanning forest:");
    console.log(graph.minimumSpanningTree());
}

async function main() {
    try {
        testDisjointSet();
        demonstrateGraph();
        await simulateNetwork();
    } catch (error) {
        console.error("Execution failed:", error.message);
        process.exitCode = 1;
    }
}

main();
