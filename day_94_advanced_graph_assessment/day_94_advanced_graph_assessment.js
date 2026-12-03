"use strict";

const { EventEmitter } = require("node:events");

class GraphError extends Error {}
class NegativeCycleError extends GraphError {}

class Graph {
    constructor({ directed = false } = {}) {
        this.directed = directed;
        this.vertices = new Set();
        this.edges = [];
        this.adjacency = new Map();
        this.version = 0;
    }

    addVertex(vertex) {
        if (!Number.isSafeInteger(vertex)) {
            throw new GraphError("Vertex must be a safe integer.");
        }

        if (!this.vertices.has(vertex)) {
            this.vertices.add(vertex);
            this.adjacency.set(vertex, []);
            this.version++;
        }
    }

    addEdge(source, target, weight) {
        if (!Number.isSafeInteger(source) ||
            !Number.isSafeInteger(target)) {
            throw new GraphError("Invalid vertex identifier.");
        }

        if (typeof weight !== "number" || !Number.isFinite(weight)) {
            throw new GraphError("Weight must be finite.");
        }

        this.addVertex(source);
        this.addVertex(target);

        this.edges.push({ source, target, weight });
        this.adjacency.get(source).push({ vertex: target, weight });

        if (!this.directed) {
            this.adjacency.get(target).push({ vertex: source, weight });
        }

        this.version++;
    }

    validateVertex(vertex) {
        if (!this.vertices.has(vertex)) {
            throw new GraphError(`Unknown vertex: ${vertex}`);
        }
    }

    hasNegativeEdges() {
        return this.edges.some(edge => edge.weight < 0);
    }

    neighbors(vertex) {
        this.validateVertex(vertex);
        return this.adjacency.get(vertex);
    }

    snapshot() {
        return {
            directed: this.directed,
            vertices: new Set(this.vertices),
            edges: this.edges.map(edge => ({ ...edge })),
            adjacency: new Map(
                [...this.adjacency].map(([key, value]) => [
                    key,
                    value.map(item => ({ ...item }))
                ])
            ),
            version: this.version
        };
    }
}

class MinHeap {
    constructor() {
        this.items = [];
    }

    push(item) {
        this.items.push(item);
        let index = this.items.length - 1;

        while (index > 0) {
            const parent = Math.floor((index - 1) / 2);

            if (this.items[parent][0] <= this.items[index][0]) {
                break;
            }

            [this.items[parent], this.items[index]] =
                [this.items[index], this.items[parent]];

            index = parent;
        }
    }

    pop() {
        if (this.items.length === 0) return null;

        const result = this.items[0];
        const last = this.items.pop();

        if (this.items.length > 0) {
            this.items[0] = last;
            let index = 0;

            while (true) {
                const left = 2 * index + 1;
                const right = left + 1;
                let smallest = index;

                if (left < this.items.length &&
                    this.items[left][0] < this.items[smallest][0]) {
                    smallest = left;
                }

                if (right < this.items.length &&
                    this.items[right][0] < this.items[smallest][0]) {
                    smallest = right;
                }

                if (smallest === index) break;

                [this.items[index], this.items[smallest]] =
                    [this.items[smallest], this.items[index]];

                index = smallest;
            }
        }

        return result;
    }

    get size() {
        return this.items.length;
    }
}

class DisjointSet {
    constructor(vertices) {
        this.parent = new Map();
        this.sizes = new Map();
        this.components = vertices.length;

        for (const vertex of vertices) {
            this.parent.set(vertex, vertex);
            this.sizes.set(vertex, 1);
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

        while (vertex !== root) {
            const next = this.parent.get(vertex);
            this.parent.set(vertex, root);
            vertex = next;
        }

        return root;
    }

    union(a, b) {
        let rootA = this.find(a);
        let rootB = this.find(b);

        if (rootA === rootB) return false;

        if (this.sizes.get(rootA) < this.sizes.get(rootB)) {
            [rootA, rootB] = [rootB, rootA];
        }

        this.parent.set(rootB, rootA);
        this.sizes.set(
            rootA,
            this.sizes.get(rootA) + this.sizes.get(rootB)
        );

        this.components--;
        return true;
    }
}

function dijkstra(graph, source) {
    graph.validateVertex(source);

    if (graph.hasNegativeEdges()) {
        throw new GraphError("Dijkstra requires nonnegative weights.");
    }

    const distance = new Map();
    const predecessor = new Map();
    const heap = new MinHeap();

    for (const vertex of graph.vertices) {
        distance.set(vertex, Infinity);
        predecessor.set(vertex, null);
    }

    distance.set(source, 0);
    heap.push([0, source]);

    while (heap.size > 0) {
        const [currentDistance, vertex] = heap.pop();

        if (currentDistance !== distance.get(vertex)) continue;

        for (const edge of graph.neighbors(vertex)) {
            const candidate = currentDistance + edge.weight;

            if (candidate < distance.get(edge.vertex)) {
                distance.set(edge.vertex, candidate);
                predecessor.set(edge.vertex, vertex);
                heap.push([candidate, edge.vertex]);
            }
        }
    }

    return { distance, predecessor };
}

function bellmanFord(graph, source) {
    graph.validateVertex(source);

    const vertices = [...graph.vertices];
    const edges = [];

    for (const edge of graph.edges) {
        edges.push(edge);

        if (!graph.directed) {
            edges.push({
                source: edge.target,
                target: edge.source,
                weight: edge.weight
            });
        }
    }

    const distance = new Map(vertices.map(v => [v, Infinity]));
    const predecessor = new Map(vertices.map(v => [v, null]));

    distance.set(source, 0);

    for (let i = 0; i < vertices.length - 1; i++) {
        let changed = false;

        for (const edge of edges) {
            const current = distance.get(edge.source);

            if (current === Infinity) continue;

            const candidate = current + edge.weight;

            if (candidate < distance.get(edge.target)) {
                distance.set(edge.target, candidate);
                predecessor.set(edge.target, edge.source);
                changed = true;
            }
        }

        if (!changed) break;
    }

    for (const edge of edges) {
        const current = distance.get(edge.source);

        if (current !== Infinity &&
            current + edge.weight < distance.get(edge.target)) {
            throw new NegativeCycleError(
                "Reachable negative cycle detected."
            );
        }
    }

    return { distance, predecessor };
}

function reconstructPath(predecessor, source, target) {
    const path = [];
    let current = target;

    while (current !== null) {
        path.push(current);

        if (current === source) {
            return path.reverse();
        }

        current = predecessor.get(current);
    }

    return [];
}

function shortestPath(graph, source, target) {
    graph.validateVertex(target);

    const result = graph.hasNegativeEdges()
        ? bellmanFord(graph, source)
        : dijkstra(graph, source);

    const distance = result.distance.get(target);

    return {
        distance,
        path: Number.isFinite(distance)
            ? reconstructPath(result.predecessor, source, target)
            : []
    };
}

function kruskal(graph) {
    if (graph.directed) {
        throw new GraphError("Kruskal requires an undirected graph.");
    }

    const dsu = new DisjointSet([...graph.vertices]);
    const sorted = [...graph.edges].sort(
        (a, b) => a.weight - b.weight
    );

    const selected = [];
    let totalWeight = 0;

    for (const edge of sorted) {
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
            graph.vertices.size > 0 && dsu.components === 1
    };
}

function prim(graph, start = null) {
    if (graph.directed) {
        throw new GraphError("Prim requires an undirected graph.");
    }

    if (start !== null) graph.validateVertex(start);

    const visited = new Set();
    const selected = [];
    let totalWeight = 0;

    const roots = start === null
        ? [...graph.vertices]
        : [start, ...[...graph.vertices].filter(v => v !== start)];

    for (const root of roots) {
        if (visited.has(root)) continue;

        visited.add(root);
        const heap = new MinHeap();

        for (const edge of graph.neighbors(root)) {
            heap.push([edge.weight, root, edge.vertex]);
        }

        while (heap.size > 0) {
            const [weight, source, target] = heap.pop();

            if (visited.has(target)) continue;

            visited.add(target);
            selected.push({ source, target, weight });
            totalWeight += weight;

            for (const edge of graph.neighbors(target)) {
                if (!visited.has(edge.vertex)) {
                    heap.push([
                        edge.weight,
                        target,
                        edge.vertex
                    ]);
                }
            }
        }
    }

    return {
        edges: selected,
        totalWeight,
        isSpanningTree:
            graph.vertices.size > 0 &&
            selected.length === graph.vertices.size - 1
    };
}

function connectedComponents(graph) {
    if (graph.directed) {
        throw new GraphError("Requires an undirected graph.");
    }

    const visited = new Set();
    const components = [];

    for (const start of graph.vertices) {
        if (visited.has(start)) continue;

        const component = [];
        const queue = [start];
        visited.add(start);

        for (let head = 0; head < queue.length; head++) {
            const vertex = queue[head];
            component.push(vertex);

            for (const edge of graph.neighbors(vertex)) {
                if (!visited.has(edge.vertex)) {
                    visited.add(edge.vertex);
                    queue.push(edge.vertex);
                }
            }
        }

        components.push(component);
    }

    return components;
}

function stronglyConnectedComponents(graph) {
    if (!graph.directed) {
        throw new GraphError("Requires a directed graph.");
    }

    const visited = new Set();
    const order = [];

    function dfs(vertex) {
        visited.add(vertex);

        for (const edge of graph.neighbors(vertex)) {
            if (!visited.has(edge.vertex)) dfs(edge.vertex);
        }

        order.push(vertex);
    }

    for (const vertex of graph.vertices) {
        if (!visited.has(vertex)) dfs(vertex);
    }

    const reverse = new Graph({ directed: true });

    for (const vertex of graph.vertices) reverse.addVertex(vertex);

    for (const edge of graph.edges) {
        reverse.addEdge(edge.target, edge.source, edge.weight);
    }

    visited.clear();
    const components = [];

    function collect(vertex, component) {
        visited.add(vertex);
        component.push(vertex);

        for (const edge of reverse.neighbors(vertex)) {
            if (!visited.has(edge.vertex)) {
                collect(edge.vertex, component);
            }
        }
    }

    for (const vertex of order.reverse()) {
        if (!visited.has(vertex)) {
            const component = [];
            collect(vertex, component);
            components.push(component);
        }
    }

    return components;
}

function floydWarshall(graph) {
    const vertices = [...graph.vertices];
    const distance = new Map();

    for (const u of vertices) {
        const row = new Map();

        for (const v of vertices) {
            row.set(v, u === v ? 0 : Infinity);
        }

        distance.set(u, row);
    }

    for (const edge of graph.edges) {
        const row = distance.get(edge.source);
        row.set(edge.target, Math.min(row.get(edge.target), edge.weight));

        if (!graph.directed) {
            const reverse = distance.get(edge.target);
            reverse.set(
                edge.source,
                Math.min(reverse.get(edge.source), edge.weight)
            );
        }
    }

    for (const k of vertices) {
        for (const i of vertices) {
            for (const j of vertices) {
                const candidate =
                    distance.get(i).get(k) + distance.get(k).get(j);

                if (candidate < distance.get(i).get(j)) {
                    distance.get(i).set(j, candidate);
                }
            }
        }
    }

    for (const vertex of vertices) {
        if (distance.get(vertex).get(vertex) < 0) {
            throw new NegativeCycleError("Negative cycle detected.");
        }
    }

    return distance;
}

class GraphAssessment extends EventEmitter {
    constructor(graph) {
        super();
        this.graph = graph;
        this.revision = graph.version;
        this.results = new Map();
    }

    evaluate(name, operation) {
        if (this.graph.version !== this.revision) {
            this.results.clear();
            this.revision = this.graph.version;
        }

        try {
            const result = operation();
            this.results.set(name, {
                success: true,
                result,
                revision: this.revision
            });

            this.emit("completed", { name, result });
            return result;
        } catch (error) {
            this.results.set(name, {
                success: false,
                error: error.message,
                revision: this.revision
            });

            this.emit("failed", { name, error });
            throw error;
        }
    }

    async evaluateAsync(name, operation) {
        return Promise.resolve().then(
            () => this.evaluate(name, operation)
        );
    }

    report() {
        return [...this.results.entries()];
    }
}

async function main() {
    const graph = new Graph();

    [
        [1, 2, 4],
        [1, 3, 2],
        [2, 3, 1],
        [2, 4, 5],
        [3, 4, 8],
        [3, 5, 10],
        [4, 5, 2],
        [4, 6, 6],
        [5, 6, 3],
        [7, 8, -2]
    ].forEach(([u, v, w]) => graph.addEdge(u, v, w));

    const assessment = new GraphAssessment(graph);

    assessment.on("completed", ({ name }) => {
        process.stdout.write(`Completed: ${name}\n`);
    });

    assessment.on("failed", ({ name, error }) => {
        process.stderr.write(`${name}: ${error.message}\n`);
    });

    assessment.evaluate(
        "Connected components",
        () => connectedComponents(graph)
    );

    assessment.evaluate(
        "Minimum spanning forest",
        () => kruskal(graph)
    );

    assessment.evaluate(
        "Prim",
        () => prim(graph, 1)
    );

    assessment.evaluate(
        "Maximum spanning forest",
        () => {
            const reversed = new Graph();

            for (const vertex of graph.vertices) {
                reversed.addVertex(vertex);
            }

            for (const edge of graph.edges) {
                reversed.addEdge(
                    edge.source,
                    edge.target,
                    -edge.weight
                );
            }

            const result = kruskal(reversed);

            return {
                edges: result.edges,
                totalWeight: -result.totalWeight
            };
        }
    );

    const directed = new Graph({ directed: true });

    [
        [1, 2, 5],
        [1, 3, 2],
        [3, 2, -1],
        [2, 4, 3],
        [3, 4, 10]
    ].forEach(([u, v, w]) => directed.addEdge(u, v, w));

    const shortest = new GraphAssessment(directed);

    const path = await shortest.evaluateAsync(
        "Negative-edge shortest path",
        () => shortestPath(directed, 1, 4)
    );

    console.log("\nShortest path:", path);

    console.log("\nAll-pairs shortest paths:");

    for (const [source, row] of floydWarshall(directed)) {
        console.log(source, Object.fromEntries(row));
    }

    console.log("\nDirected components:");

    const sccGraph = new Graph({ directed: true });

    [
        [1, 2], [2, 3], [3, 1],
        [3, 4], [4, 5], [5, 4],
        [5, 6]
    ].forEach(([u, v]) => sccGraph.addEdge(u, v, 1));

    console.log(stronglyConnectedComponents(sccGraph));

    console.log("\nAssessment report:", assessment.report());
}

function runTests() {
    const graph = new Graph({ directed: true });

    graph.addEdge(1, 2, 4);
    graph.addEdge(1, 3, 5);
    graph.addEdge(3, 2, -4);

    console.assert(
        bellmanFord(graph, 1).distance.get(2) === 1,
        "Bellman-Ford test failed"
    );

    const mstGraph = new Graph();

    mstGraph.addEdge(1, 2, 4);
    mstGraph.addEdge(2, 3, 2);
    mstGraph.addEdge(1, 3, 3);

    console.assert(
        kruskal(mstGraph).totalWeight === 5,
        "Kruskal test failed"
    );

    const negativeCycle = new Graph({ directed: true });

    negativeCycle.addEdge(1, 2, 1);
    negativeCycle.addEdge(2, 3, -3);
    negativeCycle.addEdge(3, 1, 1);

    console.assert(
        (() => {
            try {
                bellmanFord(negativeCycle, 1);
                return false;
            } catch (error) {
                return error instanceof NegativeCycleError;
            }
        })(),
        "Negative cycle test failed"
    );

    console.log("Basic automated tests completed.");
}

if (require.main === module) {
    runTests();
    main().catch(error => {
        console.error("Assessment failed:", error.message);
        process.exitCode = 1;
    });
}

module.exports = {
    Graph,
    DisjointSet,
    dijkstra,
    bellmanFord,
    floydWarshall,
    kruskal,
    prim,
    connectedComponents,
    stronglyConnectedComponents,
    shortestPath
};
