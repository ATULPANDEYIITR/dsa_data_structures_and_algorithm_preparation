#include <algorithm>
#include <cmath>
#include <functional>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <queue>
#include <stdexcept>
#include <tuple>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include <string>

using namespace std;

using Vertex = int;
using Weight = double;

constexpr Weight INF = numeric_limits<Weight>::infinity();
constexpr double EPSILON = 1e-12;

struct Edge {
    Vertex source;
    Vertex target;
    Weight weight;
};

struct ShortestPathResult {
    unordered_map<Vertex, Weight> distance;
    unordered_map<Vertex, Vertex> predecessor;
};

struct MSTResult {
    vector<Edge> edges;
    Weight totalWeight = 0;
    int components = 0;
};

class Graph {
private:
    bool directed_;
    unordered_set<Vertex> vertices_;
    vector<Edge> edges_;
    unordered_map<Vertex, vector<pair<Vertex, Weight>>> adjacency_;

public:
    explicit Graph(bool directed = false)
        : directed_(directed) {}

    bool isDirected() const {
        return directed_;
    }

    const unordered_set<Vertex>& vertices() const {
        return vertices_;
    }

    const vector<Edge>& edges() const {
        return edges_;
    }

    const vector<pair<Vertex, Weight>>& neighbors(Vertex vertex) const {
        auto it = adjacency_.find(vertex);

        if (it == adjacency_.end()) {
            throw invalid_argument("Unknown vertex.");
        }

        return it->second;
    }

    void addVertex(Vertex vertex) {
        vertices_.insert(vertex);
        adjacency_.try_emplace(vertex);
    }

    void addEdge(Vertex source, Vertex target, Weight weight) {
        if (!isfinite(weight)) {
            throw invalid_argument("Edge weight must be finite.");
        }

        addVertex(source);
        addVertex(target);

        edges_.push_back({source, target, weight});
        adjacency_[source].push_back({target, weight});

        if (!directed_) {
            adjacency_[target].push_back({source, weight});
        }
    }

    bool hasNegativeEdges() const {
        return any_of(
            edges_.begin(),
            edges_.end(),
            [](const Edge& edge) {
                return edge.weight < 0;
            }
        );
    }

    void validateVertex(Vertex vertex) const {
        if (!vertices_.count(vertex)) {
            throw invalid_argument("Vertex does not exist.");
        }
    }
};

class DSU {
private:
    unordered_map<Vertex, Vertex> parent_;
    unordered_map<Vertex, int> size_;

public:
    explicit DSU(const unordered_set<Vertex>& vertices) {
        for (Vertex vertex : vertices) {
            parent_[vertex] = vertex;
            size_[vertex] = 1;
        }

        components = static_cast<int>(vertices.size());
    }

    int components = 0;

    Vertex find(Vertex vertex) {
        auto it = parent_.find(vertex);

        if (it == parent_.end()) {
            throw invalid_argument("Unknown DSU vertex.");
        }

        if (it->second != vertex) {
            it->second = find(it->second);
        }

        return it->second;
    }

    bool unite(Vertex first, Vertex second) {
        Vertex rootA = find(first);
        Vertex rootB = find(second);

        if (rootA == rootB) return false;

        if (size_[rootA] < size_[rootB]) {
            swap(rootA, rootB);
        }

        parent_[rootB] = rootA;
        size_[rootA] += size_[rootB];
        --components;

        return true;
    }

    bool connected(Vertex first, Vertex second) {
        return find(first) == find(second);
    }
};

ShortestPathResult dijkstra(const Graph& graph, Vertex source) {
    graph.validateVertex(source);

    if (graph.hasNegativeEdges()) {
        throw invalid_argument(
            "Dijkstra does not support negative edges."
        );
    }

    ShortestPathResult result;

    for (Vertex vertex : graph.vertices()) {
        result.distance[vertex] = INF;
    }

    result.distance[source] = 0;

    using State = pair<Weight, Vertex>;

    priority_queue<
        State,
        vector<State>,
        greater<State>
    > queue;

    queue.push({0, source});

    while (!queue.empty()) {
        auto [distance, vertex] = queue.top();
        queue.pop();

        if (distance > result.distance[vertex]) {
            continue;
        }

        for (auto [neighbor, weight] : graph.neighbors(vertex)) {
            Weight candidate = distance + weight;

            if (candidate < result.distance[neighbor]) {
                result.distance[neighbor] = candidate;
                result.predecessor[neighbor] = vertex;
                queue.push({candidate, neighbor});
            }
        }
    }

    return result;
}

ShortestPathResult bellmanFord(
    const Graph& graph,
    Vertex source
) {
    graph.validateVertex(source);

    vector<Edge> edges;

    for (const Edge& edge : graph.edges()) {
        edges.push_back(edge);

        if (!graph.isDirected()) {
            edges.push_back({
                edge.target,
                edge.source,
                edge.weight
            });
        }
    }

    ShortestPathResult result;

    for (Vertex vertex : graph.vertices()) {
        result.distance[vertex] = INF;
    }

    result.distance[source] = 0;

    const size_t n = graph.vertices().size();

    for (size_t iteration = 1; iteration < n; ++iteration) {
        bool changed = false;

        for (const Edge& edge : edges) {
            Weight current = result.distance[edge.source];

            if (isinf(current)) continue;

            Weight candidate = current + edge.weight;

            if (candidate < result.distance[edge.target]) {
                result.distance[edge.target] = candidate;
                result.predecessor[edge.target] = edge.source;
                changed = true;
            }
        }

        if (!changed) break;
    }

    for (const Edge& edge : edges) {
        Weight current = result.distance[edge.source];

        if (!isinf(current) &&
            current + edge.weight < result.distance[edge.target]) {
            throw runtime_error("Reachable negative cycle detected.");
        }
    }

    return result;
}

vector<Vertex> reconstructPath(
    const ShortestPathResult& result,
    Vertex source,
    Vertex target
) {
    vector<Vertex> path;
    Vertex current = target;

    if (isinf(result.distance.at(target))) {
        return path;
    }

    for (size_t steps = 0; steps <= result.distance.size(); ++steps) {
        path.push_back(current);

        if (current == source) {
            reverse(path.begin(), path.end());
            return path;
        }

        auto it = result.predecessor.find(current);

        if (it == result.predecessor.end()) {
            return {};
        }

        current = it->second;
    }

    throw runtime_error("Invalid predecessor chain.");
}

MSTResult kruskal(const Graph& graph) {
    if (graph.isDirected()) {
        throw invalid_argument("MST requires an undirected graph.");
    }

    vector<Edge> sorted = graph.edges();

    sort(
        sorted.begin(),
        sorted.end(),
        [](const Edge& a, const Edge& b) {
            return a.weight < b.weight;
        }
    );

    DSU dsu(graph.vertices());
    MSTResult result;

    for (const Edge& edge : sorted) {
        if (dsu.unite(edge.source, edge.target)) {
            result.edges.push_back(edge);
            result.totalWeight += edge.weight;
        }
    }

    result.components = dsu.components;
    return result;
}

MSTResult prim(const Graph& graph) {
    if (graph.isDirected()) {
        throw invalid_argument("Prim requires an undirected graph.");
    }

    using State = tuple<Weight, Vertex, Vertex>;

    priority_queue<
        State,
        vector<State>,
        greater<State>
    > queue;

    unordered_set<Vertex> visited;
    MSTResult result;

    for (Vertex root : graph.vertices()) {
        if (visited.count(root)) continue;

        visited.insert(root);
        ++result.components;

        for (auto [neighbor, weight] : graph.neighbors(root)) {
            queue.push({weight, root, neighbor});
        }

        while (!queue.empty()) {
            auto [weight, source, target] = queue.top();
            queue.pop();

            if (visited.count(target)) continue;

            visited.insert(target);
            result.edges.push_back({source, target, weight});
            result.totalWeight += weight;

            for (auto [neighbor, nextWeight] : graph.neighbors(target)) {
                if (!visited.count(neighbor)) {
                    queue.push({nextWeight, target, neighbor});
                }
            }
        }
    }

    return result;
}

vector<vector<Vertex>> connectedComponents(const Graph& graph) {
    if (graph.isDirected()) {
        throw invalid_argument("Requires an undirected graph.");
    }

    unordered_set<Vertex> visited;
    vector<vector<Vertex>> components;

    for (Vertex start : graph.vertices()) {
        if (visited.count(start)) continue;

        vector<Vertex> component;
        queue<Vertex> pending;

        pending.push(start);
        visited.insert(start);

        while (!pending.empty()) {
            Vertex current = pending.front();
            pending.pop();

            component.push_back(current);

            for (auto [neighbor, weight] : graph.neighbors(current)) {
                if (!visited.count(neighbor)) {
                    visited.insert(neighbor);
                    pending.push(neighbor);
                }
            }
        }

        components.push_back(component);
    }

    return components;
}

vector<vector<Vertex>> stronglyConnectedComponents(
    const Graph& graph
) {
    if (!graph.isDirected()) {
        throw invalid_argument("Requires a directed graph.");
    }

    unordered_set<Vertex> visited;
    vector<Vertex> order;

    function<void(Vertex)> dfs = [&](Vertex vertex) {
        visited.insert(vertex);

        for (auto [neighbor, weight] : graph.neighbors(vertex)) {
            if (!visited.count(neighbor)) {
                dfs(neighbor);
            }
        }

        order.push_back(vertex);
    };

    for (Vertex vertex : graph.vertices()) {
        if (!visited.count(vertex)) {
            dfs(vertex);
        }
    }

    Graph reverse(true);

    for (Vertex vertex : graph.vertices()) {
        reverse.addVertex(vertex);
    }

    for (const Edge& edge : graph.edges()) {
        reverse.addEdge(
            edge.target,
            edge.source,
            edge.weight
        );
    }

    visited.clear();
    vector<vector<Vertex>> components;

    function<void(Vertex, vector<Vertex>&)> collect =
        [&](Vertex vertex, vector<Vertex>& component) {
            visited.insert(vertex);
            component.push_back(vertex);

            for (auto [neighbor, weight] : reverse.neighbors(vertex)) {
                if (!visited.count(neighbor)) {
                    collect(neighbor, component);
                }
            }
        };

    reverse(order.begin(), order.end());

    for (Vertex vertex : order) {
        if (!visited.count(vertex)) {
            vector<Vertex> component;
            collect(vertex, component);
            components.push_back(component);
        }
    }

    return components;
}

vector<vector<Weight>> floydWarshall(const Graph& graph) {
    vector<Vertex> vertices(
        graph.vertices().begin(),
        graph.vertices().end()
    );

    sort(vertices.begin(), vertices.end());

    const size_t n = vertices.size();

    unordered_map<Vertex, size_t> index;

    for (size_t i = 0; i < n; ++i) {
        index[vertices[i]] = i;
    }

    vector<vector<Weight>> distance(
        n,
        vector<Weight>(n, INF)
    );

    for (size_t i = 0; i < n; ++i) {
        distance[i][i] = 0;
    }

    for (const Edge& edge : graph.edges()) {
        size_t u = index.at(edge.source);
        size_t v = index.at(edge.target);

        distance[u][v] = min(distance[u][v], edge.weight);

        if (!graph.isDirected()) {
            distance[v][u] = min(distance[v][u], edge.weight);
        }
    }

    for (size_t k = 0; k < n; ++k) {
        for (size_t i = 0; i < n; ++i) {
            if (isinf(distance[i][k])) continue;

            for (size_t j = 0; j < n; ++j) {
                if (isinf(distance[k][j])) continue;

                distance[i][j] = min(
                    distance[i][j],
                    distance[i][k] + distance[k][j]
                );
            }
        }
    }

    for (size_t i = 0; i < n; ++i) {
        if (distance[i][i] < 0) {
            throw runtime_error("Negative cycle detected.");
        }
    }

    return distance;
}

void printMST(const MSTResult& result) {
    for (const Edge& edge : result.edges) {
        cout << edge.source << " -- "
             << edge.target << " : "
             << edge.weight << '\n';
    }

    cout << "Total weight: " << result.totalWeight << '\n';
    cout << "Components: " << result.components << '\n';
}

void runTests() {
    Graph graph(true);

    graph.addEdge(1, 2, 4);
    graph.addEdge(1, 3, 5);
    graph.addEdge(3, 2, -4);

    auto result = bellmanFord(graph, 1);

    if (abs(result.distance[2] - 1.0) > EPSILON) {
        throw runtime_error("Bellman-Ford test failed.");
    }

    Graph mstGraph;

    mstGraph.addEdge(1, 2, 4);
    mstGraph.addEdge(2, 3, 2);
    mstGraph.addEdge(1, 3, 3);

    auto mst = kruskal(mstGraph);

    if (abs(mst.totalWeight - 5.0) > EPSILON) {
        throw runtime_error("Kruskal test failed.");
    }

    Graph negativeCycle(true);

    negativeCycle.addEdge(1, 2, 1);
    negativeCycle.addEdge(2, 3, -3);
    negativeCycle.addEdge(3, 1, 1);

    bool detected = false;

    try {
        bellmanFord(negativeCycle, 1);
    } catch (const runtime_error&) {
        detected = true;
    }

    if (!detected) {
        throw runtime_error("Negative cycle test failed.");
    }

    cout << "All tests passed.\n";
}

int main() {
    try {
        cout << fixed << setprecision(2);

        runTests();

        Graph graph;

        vector<Edge> sample = {
            {1, 2, 4},
            {1, 3, 2},
            {2, 3, 1},
            {2, 4, 5},
            {3, 4, 8},
            {3, 5, 10},
            {4, 5, 2},
            {4, 6, 6},
            {5, 6, 3},
            {7, 8, -2}
        };

        for (const Edge& edge : sample) {
            graph.addEdge(
                edge.source,
                edge.target,
                edge.weight
            );
        }

        cout << "\nCONNECTED COMPONENTS\n";

        auto components = connectedComponents(graph);

        for (const auto& component : components) {
            for (Vertex vertex : component) {
                cout << vertex << " ";
            }
            cout << '\n';
        }

        cout << "\nKRUSKAL MINIMUM SPANNING FOREST\n";
        printMST(kruskal(graph));

        cout << "\nPRIM MINIMUM SPANNING FOREST\n";
        printMST(prim(graph));

        cout << "\nDIJKSTRA SHORTEST PATHS\n";

        Graph positive(true);

        positive.addEdge(1, 2, 4);
        positive.addEdge(1, 3, 2);
        positive.addEdge(3, 2, 1);
        positive.addEdge(2, 4, 5);
        positive.addEdge(3, 4, 8);

        auto shortest = dijkstra(positive, 1);

        for (const auto& [vertex, distance] : shortest.distance) {
            cout << "Vertex " << vertex
                 << " = " << distance << '\n';
        }

        cout << "\nBELLMAN-FORD WITH NEGATIVE EDGE\n";

        Graph negative(true);

        negative.addEdge(1, 2, 5);
        negative.addEdge(1, 3, 2);
        negative.addEdge(3, 2, -1);
        negative.addEdge(2, 4, 3);
        negative.addEdge(3, 4, 10);

        auto bf = bellmanFord(negative, 1);

        for (const auto& [vertex, distance] : bf.distance) {
            cout << "Vertex " << vertex
                 << " = " << distance << '\n';
        }

        cout << "\nALL-PAIRS SHORTEST PATHS\n";

        auto allPairs = floydWarshall(negative);

        for (const auto& row : allPairs) {
            for (Weight value : row) {
                if (isinf(value)) {
                    cout << setw(8) << "INF";
                } else {
                    cout << setw(8) << value;
                }
            }
            cout << '\n';
        }

        cout << "\nGRAPH ASSESSMENT COMPLETED\n";

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
