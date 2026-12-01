"use strict";

const { EventEmitter } = require("node:events");
const { performance } = require("node:perf_hooks");

class GraphError extends Error {
    constructor(message) {
        super(message);
        this.name = "GraphError";
    }
}

class DisconnectedGraphError extends GraphError {
    constructor(components) {
        super(`Graph is disconnected. Remaining components: ${components}`);
        this.name = "DisconnectedGraphError";
        this.components = components;
    }
}

class Edge {
    constructor(source, target, weight) {
        if (typeof source !== "string" || !source.trim()) {
            throw new GraphError("Invalid source vertex.");
        }

        if (typeof target !== "string" || !target.trim()) {
            throw new GraphError("Invalid target vertex.");
        }

        if (source === target) {
            throw new GraphError("Self-loops are not permitted.");
        }

        if (typeof weight !== "number" || !Number.isFinite(weight)) {
            throw new GraphError("Weight must be a finite number.");
        }

        this.source = source;
        this.target = target;
        this.weight = weight;

        Object.freeze(this);
    }
}

/**
 * Disjoint Set Union with:
 * 1. Path compression.
 * 2. Union by size.
 */
class DisjointSet {
    constructor(vertices) {
        this.parent = new Map();
        this.size = new Map();
        this.components = vertices.length;

        for (const vertex of vertices) {
            if (this.parent.has(vertex)) {
                throw new GraphError(`Duplicate vertex: ${vertex}`);
            }

            this.parent.set(vertex, vertex);
            this.size.set(vertex, 1);
        }
    }

    find(vertex) {
        if (!this.parent.has(vertex)) {
            throw new GraphError(`Unknown vertex: ${vertex}`);
        }

        let root = vertex;

        while (this.parent.get(root) !== root) {
            root = this.parent.get(root);
        }

        // Compress every node on the traversed path.
        let current = vertex;

        while (current !== root) {
            const next = this.parent.get(current);
            this.parent.set(current, root);
            current = next;
        }

        return root;
    }

    union(first, second) {
        let rootA = this.find(first);
        let rootB = this.find(second);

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

        this.components--;
        return true;
    }

    connected(first, second) {
        return this.find(first) === this.find(second);
    }
}

class WeightedGraph extends EventEmitter {
    constructor() {
        super();

        this.vertices = new Set();
        this.edges = [];
        this.revision = 0;
    }

    addVertex(vertex) {
        if (typeof vertex !== "string" || !vertex.trim()) {
            throw new GraphError("Vertex must be a non-empty string.");
        }

        if (!this.vertices.has(vertex)) {
            this.vertices.add(vertex);
            this.revision++;
            this.emit("vertexAdded", { vertex, revision: this.revision });
        }
    }

    addEdge(source, target, weight) {
        const edge = new Edge(source, target, weight);

        this.addVertex(source);
        this.addVertex(target);

        this.edges.push(edge);
        this.revision++;

        this.emit("edgeAdded", {
            edge,
            revision: this.revision
        });
    }

    snapshot() {
        return Object.freeze({
            revision: this.revision,
            vertices: Object.freeze([...this.vertices].sort()),
            edges: Object.freeze([...this.edges])
        });
    }
}

/**
 * Independent policy object.
 * It decides whether a disconnected graph is acceptable.
 */
class ConnectivityPolicy {
    constructor({ requireConnected = true } = {}) {
        this.requireConnected = requireConnected;
    }

    validate(componentCount) {
        if (this.requireConnected && componentCount > 1) {
            throw new DisconnectedGraphError(componentCount);
        }
    }
}

/**
 * Kruskal execution service.
 * Uses an immutable graph snapshot so changes to the original graph
 * cannot alter the computation already in progress.
 */
class KruskalEngine extends EventEmitter {
    constructor(policy = new ConnectivityPolicy()) {
        super();
        this.policy = policy;
    }

    async execute(graph, options = {}) {
        if (!(graph instanceof WeightedGraph)) {
            throw new GraphError("Expected a WeightedGraph.");
        }

        const { signal } = options;
        const snapshot = graph.snapshot();

        const started = performance.now();

        const vertices = snapshot.vertices;
        const edges = [...snapshot.edges];

        const dsu = new DisjointSet(vertices);

        // Stable deterministic ordering.
        edges.sort((a, b) =>
            a.weight - b.weight ||
            a.source.localeCompare(b.source) ||
            a.target.localeCompare(b.target)
        );

        const selectedEdges = [];
        const rejectedEdges = [];
        const processingEvents = [];

        let totalWeight = 0;

        for (let index = 0; index < edges.length; index++) {
            // Cooperative cancellation between edge evaluations.
            if (signal?.aborted) {
                throw new Error("Kruskal execution cancelled.");
            }

            const edge = edges[index];
            const selected = dsu.union(edge.source, edge.target);

            const event = Object.freeze({
                edge,
                selected,
                componentsRemaining: dsu.components,
                revision: snapshot.revision
            });

            processingEvents.push(event);

            if (selected) {
                selectedEdges.push(edge);
                totalWeight += edge.weight;

                this.emit("edgeSelected", event);
            } else {
                rejectedEdges.push(edge);

                this.emit("cycleRejected", event);
            }

            // Yield periodically for event-loop responsiveness.
            if ((index + 1) % 1000 === 0) {
                await new Promise(resolve => setImmediate(resolve));
            }

            if (selectedEdges.length === vertices.length - 1) {
                break;
            }
        }

        this.policy.validate(dsu.components);

        const result = {
            graphRevision: snapshot.revision,
            vertices: [...vertices],
            selectedEdges,
            rejectedEdges,
            processingEvents,
            totalWeight,
            components: dsu.components,
            isSpanningTree:
                vertices.length === 0 || dsu.components === 1,
            durationMs: performance.now() - started
        };

        this.emit("completed", result);

        return Object.freeze(result);
    }
}

function printResult(result) {
    console.log("\nKRUSKAL RESULT");
    console.log("------------------------------");

    for (const edge of result.selectedEdges) {
        console.log(
            `${edge.source} -- ${edge.target}: ${edge.weight}`
        );
    }

    console.log("------------------------------");
    console.log("Total weight:", result.totalWeight);
    console.log("Components:", result.components);
    console.log("Spanning tree:", result.isSpanningTree);
    console.log("Graph revision:", result.graphRevision);
    console.log("Execution time:", result.durationMs.toFixed(3), "ms");

    console.log("\nRejected edges:");

    for (const edge of result.rejectedEdges) {
        console.log(
            `${edge.source} -- ${edge.target}: ${edge.weight}`
        );
    }
}

async function demonstrateBasicGraph() {
    const graph = new WeightedGraph();

    graph.on("edgeAdded", ({ edge }) => {
        console.log(
            `Registered edge: ${edge.source}-${edge.target} (${edge.weight})`
        );
    });

    graph.addEdge("A", "B", 4);
    graph.addEdge("A", "C", 3);
    graph.addEdge("B", "C", 1);
    graph.addEdge("B", "D", 2);
    graph.addEdge("C", "D", 4);
    graph.addEdge("C", "E", 5);
    graph.addEdge("D", "E", 2);
    graph.addEdge("D", "F", 6);
    graph.addEdge("E", "F", 3);

    const engine = new KruskalEngine();

    engine.on("edgeSelected", ({ edge }) => {
        console.log(
            `Selected: ${edge.source}-${edge.target}`
        );
    });

    engine.on("cycleRejected", ({ edge }) => {
        console.log(
            `Cycle rejected: ${edge.source}-${edge.target}`
        );
    });

    const result = await engine.execute(graph);

    printResult(result);

    if (result.totalWeight !== 11) {
        throw new Error("Unexpected MST weight.");
    }

    if (result.selectedEdges.length !== graph.vertices.size - 1) {
        throw new Error("Invalid MST edge count.");
    }
}

async function demonstrateDisconnectedGraph() {
    const graph = new WeightedGraph();

    graph.addEdge("A", "B", 2);
    graph.addEdge("B", "C", 3);
    graph.addEdge("X", "Y", 1);

    const forestEngine = new KruskalEngine(
        new ConnectivityPolicy({ requireConnected: false })
    );

    const forest = await forestEngine.execute(graph);

    console.log("\nMINIMUM SPANNING FOREST");
    printResult(forest);

    const strictEngine = new KruskalEngine();

    try {
        await strictEngine.execute(graph);
    } catch (error) {
        console.log("\nExpected disconnected graph error:", error.message);
    }
}

async function demonstrateNegativeWeights() {
    const graph = new WeightedGraph();

    graph.addEdge("P", "Q", -5);
    graph.addEdge("Q", "R", 2);
    graph.addEdge("P", "R", 4);
    graph.addEdge("R", "S", -1);

    const result = await new KruskalEngine().execute(graph);

    console.log("\nNEGATIVE WEIGHTS");
    printResult(result);

    if (result.totalWeight !== -4) {
        throw new Error("Negative-weight test failed.");
    }
}

async function demonstrateCancellation() {
    const graph = new WeightedGraph();

    for (let i = 0; i < 2000; i++) {
        graph.addEdge(`V${i}`, `V${i + 1}`, i + 1);
    }

    const controller = new AbortController();
    controller.abort();

    try {
        await new KruskalEngine().execute(graph, {
            signal: controller.signal
        });
    } catch (error) {
        console.log("\nCancellation handled:", error.message);
    }
}

async function runTests() {
    console.log("\nRUNNING TESTS");

    // DSU connectivity.
    const dsu = new DisjointSet(["A", "B", "C", "D"]);

    console.assert(dsu.union("A", "B"));
    console.assert(dsu.union("B", "C"));
    console.assert(!dsu.union("A", "C"));
    console.assert(dsu.connected("A", "C"));
    console.assert(dsu.components === 2);

    // Empty graph.
    const empty = new WeightedGraph();
    const emptyResult = await new KruskalEngine().execute(empty);
    console.assert(emptyResult.totalWeight === 0);

    // Single vertex.
    const single = new WeightedGraph();
    single.addVertex("A");

    const singleResult = await new KruskalEngine().execute(single);
    console.assert(singleResult.isSpanningTree);

    // Parallel edges.
    const parallel = new WeightedGraph();
    parallel.addEdge("A", "B", 10);
    parallel.addEdge("A", "B", 2);

    const parallelResult = await new KruskalEngine().execute(parallel);
    console.assert(parallelResult.totalWeight === 2);

    // Invalid self-loop.
    let invalidRejected = false;

    try {
        new Edge("A", "A", 5);
    } catch (error) {
        invalidRejected = true;
    }

    console.assert(invalidRejected);

    // Invalid non-finite weight.
    invalidRejected = false;

    try {
        new Edge("A", "B", Infinity);
    } catch (error) {
        invalidRejected = true;
    }

    console.assert(invalidRejected);

    console.log("Tests completed.");
}

async function main() {
    try {
        await demonstrateBasicGraph();
        await demonstrateDisconnectedGraph();
        await demonstrateNegativeWeights();
        await demonstrateCancellation();
        await runTests();
    } catch (error) {
        console.error("Execution failed:", error.message);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    Edge,
    DisjointSet,
    WeightedGraph,
    ConnectivityPolicy,
    KruskalEngine,
    GraphError,
    DisconnectedGraphError
};
