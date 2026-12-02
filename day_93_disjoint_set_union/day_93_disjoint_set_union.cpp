#include <algorithm>
#include <cmath>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include <iomanip>

using namespace std;

class DisjointSetUnion {
private:
    vector<int> parent;
    vector<int> componentSize;
    vector<int> rankValue;
    int componentCount;

    void validate(int vertex) const {
        if (vertex < 0 ||
            vertex >= static_cast<int>(parent.size())) {
            throw out_of_range("Invalid vertex index.");
        }
    }

public:
    explicit DisjointSetUnion(int n)
        : parent(n), componentSize(n, 1),
          rankValue(n, 0), componentCount(n) {

        if (n < 0) {
            throw invalid_argument("Size cannot be negative.");
        }

        iota(parent.begin(), parent.end(), 0);
    }

    void makeSet(int vertex) {
        validate(vertex);

        if (parent[vertex] != vertex ||
            componentSize[vertex] != 1 ||
            rankValue[vertex] != 0) {
            return;
        }
    }

    int find(int vertex) {
        validate(vertex);

        if (parent[vertex] != vertex) {
            parent[vertex] = find(parent[vertex]);
        }

        return parent[vertex];
    }

    bool unite(int a, int b) {
        int rootA = find(a);
        int rootB = find(b);

        if (rootA == rootB) {
            return false;
        }

        // Union by size.
        if (componentSize[rootA] < componentSize[rootB]) {
            swap(rootA, rootB);
        }

        parent[rootB] = rootA;
        componentSize[rootA] += componentSize[rootB];

        // Rank is maintained independently for demonstration.
        if (rankValue[rootA] == rankValue[rootB]) {
            rankValue[rootA]++;
        }

        componentCount--;
        return true;
    }

    bool connected(int a, int b) {
        return find(a) == find(b);
    }

    int sizeOf(int vertex) {
        return componentSize[find(vertex)];
    }

    int count() const {
        return componentCount;
    }
};

struct Edge {
    int source;
    int target;
    double weight;
};

struct MSTResult {
    vector<Edge> selected;
    double totalWeight = 0;
    int components = 0;
};

class Graph {
private:
    int vertexCount;
    vector<Edge> edges;

    void validateVertex(int vertex) const {
        if (vertex < 0 || vertex >= vertexCount) {
            throw out_of_range("Vertex outside graph range.");
        }
    }

public:
    explicit Graph(int n) : vertexCount(n) {
        if (n < 0) {
            throw invalid_argument("Negative graph size.");
        }
    }

    void addEdge(int u, int v, double weight = 1.0) {
        validateVertex(u);
        validateVertex(v);

        if (!isfinite(weight)) {
            throw invalid_argument("Weight must be finite.");
        }

        edges.push_back({u, v, weight});
    }

    int vertices() const {
        return vertexCount;
    }

    const vector<Edge>& getEdges() const {
        return edges;
    }

    vector<vector<int>> connectedComponents() const {
        DisjointSetUnion dsu(vertexCount);

        for (const auto& edge : edges) {
            dsu.unite(edge.source, edge.target);
        }

        unordered_map<int, vector<int>> groups;

        for (int i = 0; i < vertexCount; ++i) {
            groups[dsu.find(i)].push_back(i);
        }

        vector<vector<int>> result;

        for (auto& entry : groups) {
            result.push_back(move(entry.second));
        }

        return result;
    }

    bool hasCycle() const {
        DisjointSetUnion dsu(vertexCount);

        for (const auto& edge : edges) {
            if (!dsu.unite(edge.source, edge.target)) {
                return true;
            }
        }

        return false;
    }

    MSTResult kruskal() const {
        vector<Edge> sortedEdges = edges;

        sort(
            sortedEdges.begin(),
            sortedEdges.end(),
            [](const Edge& a, const Edge& b) {
                return a.weight < b.weight;
            }
        );

        DisjointSetUnion dsu(vertexCount);
        MSTResult result;

        for (const auto& edge : sortedEdges) {
            if (dsu.unite(edge.source, edge.target)) {
                result.selected.push_back(edge);
                result.totalWeight += edge.weight;
            }
        }

        result.components = dsu.count();
        return result;
    }
};

void demonstrateBasicOperations() {
    cout << "\n=== DISJOINT SET UNION ===\n";

    DisjointSetUnion dsu(7);

    dsu.unite(0, 1);
    dsu.unite(1, 2);
    dsu.unite(3, 4);
    dsu.unite(2, 4);

    cout << boolalpha;
    cout << "Connected(0,4): "
         << dsu.connected(0, 4) << '\n';

    cout << "Connected(0,6): "
         << dsu.connected(0, 6) << '\n';

    cout << "Component size of 0: "
         << dsu.sizeOf(0) << '\n';

    cout << "Remaining components: "
         << dsu.count() << '\n';

    cout << "Repeated union: "
         << dsu.unite(0, 4) << '\n';
}

void demonstrateGraphAlgorithms() {
    cout << "\n=== GRAPH COMPONENTS ===\n";

    Graph graph(7);

    graph.addEdge(0, 1);
    graph.addEdge(1, 2);
    graph.addEdge(3, 4);
    graph.addEdge(5, 6);

    auto components = graph.connectedComponents();

    for (const auto& group : components) {
        cout << "{ ";

        for (int vertex : group) {
            cout << vertex << ' ';
        }

        cout << "}\n";
    }

    cout << "\n=== CYCLE DETECTION ===\n";

    Graph cyclic(4);
    cyclic.addEdge(0, 1);
    cyclic.addEdge(1, 2);
    cyclic.addEdge(2, 0);

    cout << "Contains cycle: "
         << cyclic.hasCycle() << '\n';

    cout << "\n=== KRUSKAL MST ===\n";

    Graph weighted(6);

    weighted.addEdge(0, 1, 4);
    weighted.addEdge(0, 2, 3);
    weighted.addEdge(1, 2, 2);
    weighted.addEdge(1, 3, 5);
    weighted.addEdge(2, 3, 7);
    weighted.addEdge(2, 4, 6);
    weighted.addEdge(3, 4, 1);
    weighted.addEdge(4, 5, 8);

    MSTResult result = weighted.kruskal();

    for (const auto& edge : result.selected) {
        cout << edge.source << " -- "
             << edge.target << " : "
             << edge.weight << '\n';
    }

    cout << "Total MST weight: "
         << result.totalWeight << '\n';

    cout << "Remaining components: "
         << result.components << '\n';
}

void demonstrateRedundantEdges() {
    cout << "\n=== REDUNDANT CONNECTIONS ===\n";

    Graph graph(5);

    graph.addEdge(0, 1);
    graph.addEdge(1, 2);
    graph.addEdge(2, 3);
    graph.addEdge(0, 3);
    graph.addEdge(3, 4);

    DisjointSetUnion dsu(graph.vertices());

    for (const auto& edge : graph.getEdges()) {
        if (!dsu.unite(edge.source, edge.target)) {
            cout << "Redundant edge: "
                 << edge.source << " -- "
                 << edge.target << '\n';
        }
    }
}

void testEdgeCases() {
    cout << "\n=== VALIDATION ===\n";

    try {
        DisjointSetUnion empty(0);

        cout << "Empty DSU components: "
             << empty.count() << '\n';

        Graph emptyGraph(0);
        MSTResult result = emptyGraph.kruskal();

        cout << "Empty graph MST weight: "
             << result.totalWeight << '\n';

        DisjointSetUnion dsu(3);

        try {
            dsu.find(10);
        } catch (const out_of_range& error) {
            cout << "Invalid vertex handled: "
                 << error.what() << '\n';
        }

        try {
            Graph invalid(-1);
        } catch (const invalid_argument& error) {
            cout << "Invalid graph handled: "
                 << error.what() << '\n';
        }

        Graph disconnected(4);
        disconnected.addEdge(0, 1, 2);

        MSTResult forest = disconnected.kruskal();

        cout << "Disconnected graph forest weight: "
             << forest.totalWeight << '\n';

        cout << "Forest components: "
             << forest.components << '\n';

    } catch (const exception& error) {
        cerr << "Unexpected error: "
             << error.what() << '\n';
    }
}

int main() {
    try {
        demonstrateBasicOperations();
        demonstrateGraphAlgorithms();
        demonstrateRedundantEdges();
        testEdgeCases();

    } catch (const exception& error) {
        cerr << "Fatal error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
