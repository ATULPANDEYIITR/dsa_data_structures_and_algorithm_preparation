#include <algorithm>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <queue>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace std;

struct Edge {
    int u;
    int v;
    double weight;
};

struct MSTResult {
    vector<Edge> edges;
    double totalWeight = 0.0;
    bool connected = false;
    int components = 0;
};

class DisjointSet {
private:
    vector<int> parent;
    vector<int> rank;
    int componentCount;

public:
    explicit DisjointSet(int n)
        : parent(n), rank(n, 0), componentCount(n) {
        iota(parent.begin(), parent.end(), 0);
    }

    int find(int x) {
        if (x < 0 || x >= static_cast<int>(parent.size())) {
            throw out_of_range("Invalid vertex index.");
        }

        if (parent[x] != x) {
            parent[x] = find(parent[x]);
        }

        return parent[x];
    }

    bool unite(int a, int b) {
        int rootA = find(a);
        int rootB = find(b);

        if (rootA == rootB) {
            return false;
        }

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

    int components() const {
        return componentCount;
    }
};

class WeightedGraph {
private:
    int vertexCount;
    vector<Edge> edges;
    vector<vector<pair<int, double>>> adjacency;

    void validateVertex(int vertex) const {
        if (vertex < 0 || vertex >= vertexCount) {
            throw out_of_range("Vertex index is outside graph bounds.");
        }
    }

public:
    explicit WeightedGraph(int n)
        : vertexCount(n), adjacency(n) {
        if (n < 0 || n > 1000000) {
            throw invalid_argument("Invalid vertex count.");
        }
    }

    int size() const {
        return vertexCount;
    }

    const vector<Edge>& getEdges() const {
        return edges;
    }

    const vector<vector<pair<int, double>>>& getAdjacency() const {
        return adjacency;
    }

    void addEdge(int u, int v, double weight) {
        validateVertex(u);
        validateVertex(v);

        if (u == v) {
            throw invalid_argument("Self-loops are not permitted.");
        }

        if (!isfinite(weight)) {
            throw invalid_argument("Edge weight must be finite.");
        }

        edges.push_back({u, v, weight});
        adjacency[u].push_back({v, weight});
        adjacency[v].push_back({u, weight});
    }

    MSTResult kruskal() const {
        MSTResult result;
        result.components = vertexCount;

        if (vertexCount == 0) {
            result.connected = true;
            result.components = 0;
            return result;
        }

        vector<Edge> sortedEdges = edges;

        sort(
            sortedEdges.begin(),
            sortedEdges.end(),
            [](const Edge& a, const Edge& b) {
                if (a.weight != b.weight) {
                    return a.weight < b.weight;
                }
                if (a.u != b.u) {
                    return a.u < b.u;
                }
                return a.v < b.v;
            }
        );

        DisjointSet dsu(vertexCount);

        for (const Edge& edge : sortedEdges) {
            if (dsu.unite(edge.u, edge.v)) {
                result.edges.push_back(edge);
                result.totalWeight += edge.weight;

                if (static_cast<int>(result.edges.size()) ==
                    vertexCount - 1) {
                    break;
                }
            }
        }

        result.components = dsu.components();
        result.connected = (result.components == 1);

        return result;
    }

    MSTResult prim(int start = 0) const {
        MSTResult result;
        result.components = vertexCount;

        if (vertexCount == 0) {
            result.connected = true;
            result.components = 0;
            return result;
        }

        validateVertex(start);

        using Candidate = tuple<double, int, int>;

        priority_queue<
            Candidate,
            vector<Candidate>,
            greater<Candidate>
        > minHeap;

        vector<bool> visited(vertexCount, false);

        visited[start] = true;
        int visitedCount = 1;

        for (const auto& [neighbor, weight] : adjacency[start]) {
            minHeap.push({weight, start, neighbor});
        }

        while (!minHeap.empty() && visitedCount < vertexCount) {
            auto [weight, u, v] = minHeap.top();
            minHeap.pop();

            if (visited[v]) {
                continue;
            }

            visited[v] = true;
            visitedCount++;

            result.edges.push_back({u, v, weight});
            result.totalWeight += weight;

            for (const auto& [neighbor, nextWeight] : adjacency[v]) {
                if (!visited[neighbor]) {
                    minHeap.push({
                        nextWeight,
                        v,
                        neighbor
                    });
                }
            }
        }

        result.connected = (visitedCount == vertexCount);
        result.components = vertexCount - visitedCount + 1;

        return result;
    }

    bool isConnected() const {
        if (vertexCount == 0) {
            return true;
        }

        vector<bool> visited(vertexCount, false);
        queue<int> pending;

        pending.push(0);
        visited[0] = true;

        int count = 0;

        while (!pending.empty()) {
            int current = pending.front();
            pending.pop();
            count++;

            for (const auto& [neighbor, weight] : adjacency[current]) {
                if (!visited[neighbor]) {
                    visited[neighbor] = true;
                    pending.push(neighbor);
                }
            }
        }

        return count == vertexCount;
    }
};

void printResult(const string& algorithm, const MSTResult& result) {
    cout << "\n" << algorithm << "\n";
    cout << string(40, '-') << "\n";

    for (const Edge& edge : result.edges) {
        cout << edge.u << " -- " << edge.v
             << " : " << edge.weight << "\n";
    }

    cout << "Total weight: " << result.totalWeight << "\n";
    cout << "Connected: " << boolalpha << result.connected << "\n";
    cout << "Components: " << result.components << "\n";
}

void verifyResult(
    const MSTResult& result,
    int vertexCount
) {
    if (!result.connected) {
        throw runtime_error(
            "A spanning tree does not exist for this graph."
        );
    }

    if (static_cast<int>(result.edges.size()) != vertexCount - 1) {
        throw runtime_error("MST must contain exactly V-1 edges.");
    }

    DisjointSet dsu(vertexCount);

    for (const Edge& edge : result.edges) {
        if (!dsu.unite(edge.u, edge.v)) {
            throw runtime_error("Cycle detected in MST.");
        }
    }

    if (dsu.components() != 1) {
        throw runtime_error("MST is disconnected.");
    }
}

int main() {
    try {
        cout << fixed << setprecision(2);

        // Six data centers connected by weighted network links.
        WeightedGraph graph(6);

        graph.addEdge(0, 1, 4);
        graph.addEdge(0, 2, 3);
        graph.addEdge(1, 2, 1);
        graph.addEdge(1, 3, 2);
        graph.addEdge(2, 3, 4);
        graph.addEdge(2, 4, 5);
        graph.addEdge(3, 4, 2);
        graph.addEdge(3, 5, 3);
        graph.addEdge(4, 5, 1);
        graph.addEdge(1, 5, 7);

        cout << "MINIMUM SPANNING TREE ENGINE\n";
        cout << "Vertices: " << graph.size() << "\n";
        cout << "Edges: " << graph.getEdges().size() << "\n";
        cout << "Graph connected: "
             << boolalpha << graph.isConnected() << "\n";

        MSTResult kruskal = graph.kruskal();
        MSTResult prim = graph.prim(0);

        verifyResult(kruskal, graph.size());
        verifyResult(prim, graph.size());

        printResult("KRUSKAL ALGORITHM", kruskal);
        printResult("PRIM ALGORITHM", prim);

        if (abs(kruskal.totalWeight - prim.totalWeight) > 1e-9) {
            throw runtime_error("Algorithms produced different costs.");
        }

        cout << "\nCUT PROPERTY\n";

        // Cut S={0,1,2}, V-S={3,4,5}.
        vector<Edge> crossing;

        for (const Edge& edge : graph.getEdges()) {
            bool firstInS = edge.u <= 2;
            bool secondInS = edge.v <= 2;

            if (firstInS != secondInS) {
                crossing.push_back(edge);
            }
        }

        sort(
            crossing.begin(),
            crossing.end(),
            [](const Edge& a, const Edge& b) {
                return a.weight < b.weight;
            }
        );

        if (crossing.empty()) {
            throw runtime_error("No edge crosses the selected cut.");
        }

        cout << "Minimum crossing edge: "
             << crossing.front().u << " -- "
             << crossing.front().v
             << " : " << crossing.front().weight << "\n";

        // Disconnected graph: a minimum spanning forest is returned.
        WeightedGraph disconnected(3);
        disconnected.addEdge(0, 1, 5);

        MSTResult forest = disconnected.kruskal();

        if (forest.connected || forest.components != 2) {
            throw runtime_error(
                "Disconnected graph handling failed."
            );
        }

        cout << "\nDisconnected graph components: "
             << forest.components << "\n";

        // Negative weights are allowed.
        WeightedGraph negative(3);
        negative.addEdge(0, 1, -4);
        negative.addEdge(1, 2, 2);
        negative.addEdge(0, 2, 8);

        MSTResult negativeResult = negative.kruskal();

        if (abs(negativeResult.totalWeight - (-2.0)) > 1e-9) {
            throw runtime_error("Negative-weight test failed.");
        }

        cout << "Negative-weight test passed.\n";
        cout << "All MST validations passed.\n";

    } catch (const exception& error) {
        cerr << "ERROR: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
