"use strict";

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");
const path = require("node:path");

class GraphError extends Error {
    constructor(message) {
        super(message);
        this.name = "GraphError";
    }
}

class WeightedGraph {
    #adjacency = new Map();
    #edges = [];

    addVertex(vertex) {
        if (typeof vertex !== "string" || vertex.trim() === "") {
            throw new GraphError("Vertex must be a non-empty string.");
        }

        if (!this.#adjacency.has(vertex)) {
            this.#adjacency.set(vertex, []);
        }
    }

    addEdge(u, v, weight) {
        if (!Number.isFinite(weight)) {
            throw new GraphError("Weight must be finite.");
        }

        if (u === v) {
            throw new GraphError("Self-loops are not accepted.");
        }

        this.addVertex(u);
        this.addVertex(v);

        const edge = Object.freeze({ u, v, weight });

        this.#edges.push(edge);
        this.#adjacency.get(u).push({ vertex: v, weight });
        this.#adjacency.get(v).push({ vertex: u, weight });
    }

    get vertices() {
        return [...this.#adjacency.keys()];
    }

    get edges() {
        return this.#edges.map(edge => ({ ...edge }));
    }

    get adjacency() {
        return new Map(
            [...this.#adjacency.entries()].map(
                ([vertex, neighbors]) => [
                    vertex,
                    neighbors.map(item => ({ ...item }))
                ]
            )
        );
    }
}

class MinHeap {
    #items = [];

    get size() {
        return this.#items.length;
    }

    push(item) {
        this.#items.push(item);
        let index = this.#items.length - 1;

        while (index > 0) {
            const parent = Math.floor((index - 1) / 2);

            if (this.#compare(this.#items[parent], item) <= 0) {
                break;
            }

            this.#items[index] = this.#items[parent];
            index = parent;
        }

        this.#items[index] = item;
    }

    pop() {
        if (this.size === 0) {
            return undefined;
        }

        const minimum = this.#items[0];
        const last = this.#items.pop();

        if (this.size > 0) {
            let index = 0;

            while (true) {
                const left = 2 * index + 1;
                const right = left + 1;

                if (left >= this.size) {
                    break;
                }

                let child = left;

                if (
                    right < this.size &&
                    this.#compare(
                        this.#items[right],
                        this.#items[left]
                    ) < 0
                ) {
                    child = right;
                }

                if (this.#compare(last, this.#items[child]) <= 0) {
                    break;
                }

                this.#items[index] = this.#items[child];
                index = child;
            }

            this.#items[index] = last;
        }

        return minimum;
    }

    #compare(a, b) {
        return (
            a.weight - b.weight ||
            a.u.localeCompare(b.u) ||
            a.v.localeCompare(b.v)
        );
    }
}

class DisjointSet {
    #parent = new Map();
    #rank = new Map();

    constructor(vertices) {
        for (const vertex of vertices) {
            this.#parent.set(vertex, vertex);
            this.#rank.set(vertex, 0);
        }
    }

    find(vertex) {
        if (!this.#parent.has(vertex)) {
            throw new GraphError(`Unknown vertex: ${vertex}`);
        }

        let root = vertex;

        while (root !== this.#parent.get(root)) {
            root = this.#parent.get(root);
        }

        // Iterative path compression avoids recursive call depth.
        while (vertex !== root) {
            const next = this.#parent.get(vertex);
            this.#parent.set(vertex, root);
            vertex = next;
        }

        return root;
    }

    union(a, b) {
        let rootA = this.find(a);
        let rootB = this.find(b);

        if (rootA === rootB) {
            return false;
        }

        if (this.#rank.get(rootA) < this.#rank.get(rootB)) {
            [rootA, rootB] = [rootB, rootA];
        }

        this.#parent.set(rootB, rootA);

        if (this.#rank.get(rootA) === this.#rank.get(rootB)) {
            this.#rank.set(rootA, this.#rank.get(rootA) + 1);
        }

        return true;
    }
}

class MSTService extends EventEmitter {
    constructor(graph) {
        super();

        if (!(graph instanceof WeightedGraph)) {
            throw new GraphError("A WeightedGraph instance is required.");
        }

        this.graph = graph;
    }

    kruskal() {
        const vertices = this.graph.vertices;
        const edges = this.graph.edges;

        if (vertices.length === 0) {
            return this.#result("Kruskal", [], 0, true);
        }

        const dsu = new DisjointSet(vertices);
        const selected = [];
        let totalWeight = 0;

        edges.sort(
            (a, b) =>
                a.weight - b.weight ||
                a.u.localeCompare(b.u) ||
                a.v.localeCompare(b.v)
        );

        for (const edge of edges) {
            if (dsu.union(edge.u, edge.v)) {
                selected.push(edge);
                totalWeight += edge.weight;

                this.emit("edge:selected", {
                    ...edge,
                    selectedCount: selected.length
                });

                if (selected.length === vertices.length - 1) {
                    break;
                }
            } else {
                this.emit("edge:rejected", {
                    ...edge,
                    reason: "Would create a cycle"
                });
            }
        }

        return this.#result(
            "Kruskal",
            selected,
            totalWeight,
            selected.length === vertices.length - 1
        );
    }

    prim(start) {
        const adjacency = this.graph.adjacency;
        const vertices = [...adjacency.keys()];

        if (vertices.length === 0) {
            return this.#result("Prim", [], 0, true);
        }

        if (start === undefined) {
            start = [...vertices].sort()[0];
        }

        if (!adjacency.has(start)) {
            throw new GraphError(`Unknown starting vertex: ${start}`);
        }

        const visited = new Set([start]);
        const heap = new MinHeap();
        const selected = [];
        let totalWeight = 0;

        const addCandidates = vertex => {
            for (const neighbor of adjacency.get(vertex)) {
                if (!visited.has(neighbor.vertex)) {
                    heap.push({
                        u: vertex,
                        v: neighbor.vertex,
                        weight: neighbor.weight
                    });
                }
            }
        };

        addCandidates(start);

        while (heap.size > 0 && visited.size < vertices.length) {
            const edge = heap.pop();

            if (visited.has(edge.v)) {
                continue;
            }

            visited.add(edge.v);
            selected.push(edge);
            totalWeight += edge.weight;

            this.emit("edge:selected", {
                ...edge,
                selectedCount: selected.length
            });

            addCandidates(edge.v);
        }

        return this.#result(
            "Prim",
            selected,
            totalWeight,
            visited.size === vertices.length
        );
    }

    #result(algorithm, edges, totalWeight, connected) {
        return Object.freeze({
            algorithm,
            edges: edges.map(edge => Object.freeze({ ...edge })),
            totalWeight,
            connected,
            vertexCount: this.graph.vertices.length
        });
    }
}

async function saveResult(result, filename) {
    const destination = path.resolve(filename);
    const temporary = `${destination}.tmp`;

    try {
        await fs.writeFile(
            temporary,
            JSON.stringify(result, null, 2),
            { encoding: "utf8", flag: "w" }
        );

        await fs.rename(temporary, destination);
    } catch (error) {
        await fs.rm(temporary, { force: true }).catch(() => {});
        throw error;
    }
}

async function main() {
    const graph = new WeightedGraph();

    const connections = [
        ["A", "B", 4],
        ["A", "C", 3],
        ["B", "C", 1],
        ["B", "D", 2],
        ["C", "D", 4],
        ["C", "E", 5],
        ["D", "E", 2],
        ["D", "F", 3],
        ["E", "F", 1],
        ["B", "F", 7]
    ];

    for (const [u, v, weight] of connections) {
        graph.addEdge(u, v, weight);
    }

    const service = new MSTService(graph);

    service.on("edge:selected", edge => {
        console.log(
            `SELECTED ${edge.u}-${edge.v} (${edge.weight})`
        );
    });

    service.on("edge:rejected", edge => {
        console.log(
            `REJECTED ${edge.u}-${edge.v}: ${edge.reason}`
        );
    });

    console.log("\nKRUSKAL");

    const kruskalResult = service.kruskal();

    console.log(
        JSON.stringify(kruskalResult, null, 2)
    );

    console.log("\nPRIM");

    const primResult = service.prim("A");

    console.log(
        JSON.stringify(primResult, null, 2)
    );

    if (
        !kruskalResult.connected ||
        !primResult.connected ||
        Math.abs(
            kruskalResult.totalWeight - primResult.totalWeight
        ) > 1e-9
    ) {
        throw new GraphError("MST verification failed.");
    }

    await saveResult(
        kruskalResult,
        "mst_result.json"
    );

    console.log("\nMST results verified and saved.");

    // A disconnected graph produces a minimum spanning forest.
    const disconnected = new WeightedGraph();
    disconnected.addEdge("X", "Y", 5);
    disconnected.addVertex("Z");

    const disconnectedService = new MSTService(disconnected);
    const forest = disconnectedService.kruskal();

    if (forest.connected) {
        throw new GraphError("Disconnected graph was misclassified.");
    }

    console.log(
        `Disconnected graph: ${forest.edges.length} selected edges.`
    );

    // Negative weights are valid in an MST.
    const negative = new WeightedGraph();
    negative.addEdge("P", "Q", -4);
    negative.addEdge("Q", "R", 2);
    negative.addEdge("P", "R", 8);

    const negativeResult = new MSTService(negative).kruskal();

    if (negativeResult.totalWeight !== -2) {
        throw new GraphError("Negative-weight test failed.");
    }

    console.log("Negative-weight test passed.");
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
