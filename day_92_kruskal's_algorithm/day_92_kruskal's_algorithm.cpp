#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <map>
#include <numeric>
#include <set>
#include <stdexcept>
#include <string>
#include <tuple>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

enum class EdgeStatus {
    SELECTED,
    CYCLE_REJECTED
};

struct Edge {
    string source;
    string target;
    double weight;

    Edge(string u, string v, double w)
        : source(move(u)), target(move(v)), weight(w) {

        if (source.empty() || target.empty()) {
            throw invalid_argument("Vertex names cannot be empty.");
        }

        if (source == target) {
            throw invalid_argument("Self-loops are not allowed.");
        }

        if (!isfinite(weight)) {
            throw invalid_argument("Edge weight must be finite.");
        }
    }
};

struct EdgeEvaluation {
    Edge edge;
    EdgeStatus status;
    int componentsRemaining;
};

struct MSTResult {
    vector<Edge> selected;
    vector<Edge> rejected;
    vector<EdgeEvaluation> evaluations;
    double totalWeight = 0.0;
    int components = 0;
    bool spanningTree = false;
};

class DisjointSet {
private:
    vector<int> parent;
    vector<int> rank;
    int componentCount;

public:
    explicit DisjointSet(int n)
        : parent(n), rank(n, 0), componentCount(n) {

        if (n < 0) {
            throw invalid_argument("Negative DSU size.");
        }

        iota(parent.begin(), parent.end(), 0);
    }

    int find(int vertex) {
        if (vertex < 0 || vertex >= static_cast<int>(parent.size())) {
            throw out_of_range("Invalid DSU index.");
        }

        int root = vertex;

        while (parent[root] != root) {
            root = parent[root];
        }

        // Iterative path compression.
        while (parent[vertex] != vertex) {
            int next = parent[vertex];
            parent[vertex] = root;
            vertex = next;
        }

        return root;
    }

    bool unite(int first, int second) {
        int rootA = find(first);
        int rootB = find(second);

        if (rootA == rootB) {
            return false;
        }

        // Union by rank.
        if (rank[rootA] < rank[rootB]) {
            swap(rootA, rootB);
        }

        parent[rootB] = rootA;

        if (rank[rootA] == rank[rootB]) {
            rank[rootA]++;
        }

        componentCount--;
        return true;
    }

    bool connected(int first, int second) {
        return find(first) == find(second);
    }

    int components() const {
        return componentCount;
    }
};

class WeightedGraph {
private:
    set<string> vertices;
    vector<Edge> edges;

public:
    void addVertex(const string& vertex) {
        if (vertex.empty()) {
            throw invalid_argument("Vertex cannot be empty.");
        }

        vertices.insert(vertex);
    }

    void addEdge(const string& source,
                 const string& target,
                 double weight) {

        Edge edge(source, target, weight);

        addVertex(source);
        addVertex(target);

        edges.push_back(move(edge));
    }

    const set<string>& getVertices() const {
        return vertices;
    }

    MSTResult kruskal(bool requireConnected = true) const {
        MSTResult result;

        const int n = static_cast<int>(vertices.size());

        if (n == 0) {
            result.components = 0;
            result.spanningTree = true;
            return result;
        }

        // Map arbitrary vertex labels to compact integer indices.
        unordered_map<string, int> index;
        int nextIndex = 0;

        for (const auto& vertex : vertices) {
            index.emplace(vertex, nextIndex++);
        }

        vector<Edge> sortedEdges = edges;

        // Greedy ordering by ascending weight.
        sort(
            sortedEdges.begin(),
            sortedEdges.end(),
            [](const Edge& a, const Edge& b) {
                if (a.weight != b.weight) {
                    return a.weight < b.weight;
                }

                return tie(a.source, a.target) <
                       tie(b.source, b.target);
            }
        );

        DisjointSet dsu(n);

        for (const auto& edge : sortedEdges) {
            const int u = index.at(edge.source);
            const int v = index.at(edge.target);

            if (dsu.unite(u, v)) {
                result.selected.push_back(edge);
                result.totalWeight += edge.weight;

                result.evaluations.push_back({
                    edge,
                    EdgeStatus::SELECTED,
                    dsu.components()
                });
            } else {
                result.rejected.push_back(edge);

                result.evaluations.push_back({
                    edge,
                    EdgeStatus::CYCLE_REJECTED,
                    dsu.components()
                });
            }

            // A connected graph requires exactly V-1 selected edges.
            if (static_cast<int>(result.selected.size()) == n - 1) {
                break;
            }
        }

        result.components = dsu.components();
        result.spanningTree = result.components == 1;

        if (requireConnected && !result.spanningTree) {
            throw runtime_error(
                "Graph is disconnected. Minimum spanning forest "
                "contains " + to_string(result.components) +
                " components."
            );
        }

        return result;
    }
};

class MergeEligibilityEngine {
public:
    static bool validate(const MSTResult& result,
                         size_t expectedVertices) {

        if (expectedVertices == 0) {
            return result.selected.empty();
        }

        if (!result.spanningTree) {
            return false;
        }

        return result.selected.size() == expectedVertices - 1;
    }
};

void displayResult(const MSTResult& result) {
    cout << "\nKRUSKAL ALGORITHM\n";
    cout << string(60, '-') << '\n';

    cout << fixed << setprecision(2);

    for (size_t i = 0; i < result.selected.size(); ++i) {
        const Edge& edge = result.selected[i];

        cout << i + 1 << ". "
             << edge.source << " -- " << edge.target
             << " : " << edge.weight << '\n';
    }

    cout << string(60, '-') << '\n';
    cout << "Total weight: " << result.totalWeight << '\n';
    cout << "Components: " << result.components << '\n';
    cout << "Spanning tree: "
         << (result.spanningTree ? "YES" : "NO") << '\n';

    cout << "\nEdge evaluation:\n";

    for (const auto& evaluation : result.evaluations) {
        cout << evaluation.edge.source << "-"
             << evaluation.edge.target << " ("
             << evaluation.edge.weight << ") -> ";

        cout << (
            evaluation.status == EdgeStatus::SELECTED
                ? "SELECTED"
                : "CYCLE REJECTED"
        );

        cout << ", components="
             << evaluation.componentsRemaining << '\n';
    }
}

void demonstrateBasicGraph() {
    WeightedGraph graph;

    graph.addEdge("A", "B", 4);
    graph.addEdge("A", "C", 3);
    graph.addEdge("B", "C", 1);
    graph.addEdge("B", "D", 2);
    graph.addEdge("C", "D", 4);
    graph.addEdge("C", "E", 5);
    graph.addEdge("D", "E", 2);
    graph.addEdge("D", "F", 6);
    graph.addEdge("E", "F", 3);

    MSTResult result = graph.kruskal();

    displayResult(result);

    if (result.totalWeight != 11.0) {
        throw runtime_error("Unexpected MST weight.");
    }

    if (!MergeEligibilityEngine::validate(
            result, graph.getVertices().size())) {
        throw runtime_error("MST structural validation failed.");
    }
}

void demonstrateNegativeWeights() {
    WeightedGraph graph;

    graph.addEdge("P", "Q", -5);
    graph.addEdge("Q", "R", 2);
    graph.addEdge("P", "R", 4);
    graph.addEdge("R", "S", -1);
    graph.addEdge("Q", "S", 3);

    MSTResult result = graph.kruskal();

    cout << "\nNEGATIVE WEIGHT GRAPH\n";
    displayResult(result);

    if (result.totalWeight != -4.0) {
        throw runtime_error("Negative-weight calculation failed.");
    }
}

void demonstrateDisconnectedGraph() {
    WeightedGraph graph;

    graph.addEdge("A", "B", 2);
    graph.addEdge("B", "C", 3);
    graph.addEdge("X", "Y", 1);

    cout << "\nDISCONNECTED GRAPH\n";

    MSTResult forest = graph.kruskal(false);
    displayResult(forest);

    try {
        graph.kruskal(true);
        throw runtime_error("Expected disconnected graph rejection.");
    } catch (const runtime_error& error) {
        if (string(error.what()).find("disconnected") == string::npos) {
            throw;
        }

        cout << "Expected error: " << error.what() << '\n';
    }
}

void demonstrateEdgeCases() {
    // Empty graph.
    WeightedGraph empty;
    MSTResult emptyResult = empty.kruskal();

    if (!emptyResult.spanningTree) {
        throw runtime_error("Empty graph handling failed.");
    }

    // Single vertex.
    WeightedGraph single;
    single.addVertex("A");

    if (!single.kruskal().selected.empty()) {
        throw runtime_error("Single vertex handling failed.");
    }

    // Parallel edges.
    WeightedGraph parallel;
    parallel.addEdge("A", "B", 10);
    parallel.addEdge("A", "B", 2);

    if (parallel.kruskal().totalWeight != 2.0) {
        throw runtime_error("Parallel edge handling failed.");
    }

    // Invalid self-loop.
    bool rejected = false;

    try {
        Edge invalid("A", "A", 5);
    } catch (const invalid_argument&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Self-loop validation failed.");
    }

    // Invalid infinite weight.
    rejected = false;

    try {
        Edge invalid("A", "B", numeric_limits<double>::infinity());
    } catch (const invalid_argument&) {
        rejected = true;
    }

    if (!rejected) {
        throw runtime_error("Infinite weight validation failed.");
    }

    cout << "\nAll edge-case checks passed.\n";
}

void demonstrateDSU() {
    cout << "\nDSU OPERATIONS\n";

    DisjointSet dsu(4);

    cout << "Union 0-1: " << dsu.unite(0, 1) << '\n';
    cout << "Union 1-2: " << dsu.unite(1, 2) << '\n';
    cout << "Union 0-2: " << dsu.unite(0, 2) << '\n';

    cout << "Connected 0-2: "
         << dsu.connected(0, 2) << '\n';

    cout << "Components: " << dsu.components() << '\n';
}

int main() {
    try {
        demonstrateDSU();
        demonstrateBasicGraph();
        demonstrateNegativeWeights();
        demonstrateDisconnectedGraph();
        demonstrateEdgeCases();

        cout << "\nAll demonstrations completed successfully.\n";
        return 0;
    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }
}
