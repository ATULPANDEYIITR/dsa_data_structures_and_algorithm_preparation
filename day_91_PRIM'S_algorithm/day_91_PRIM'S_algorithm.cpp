#include <iostream>
#include <vector>
#include <queue>
#include <unordered_map>
#include <unordered_set>
#include <string>
#include <stdexcept>
#include <algorithm>
#include <limits>
#include <iomanip>

using namespace std;

/*
 * Prim's Algorithm: Repository Network Infrastructure MST
 *
 * Uses:
 * - Adjacency lists
 * - STL priority_queue as a min-heap
 * - Lazy deletion of outdated candidates
 * - MST construction
 * - Total minimum spanning tree cost
 *
 * Time Complexity: O((V + E) log V)
 * Space Complexity: O(V + E)
 */

struct Edge {
    string destination;
    double weight;
};

struct Candidate {
    double weight;
    string source;
    string destination;
    unsigned long long sequence;
};

struct Compare {
    bool operator()(const Candidate& a, const Candidate& b) const {
        if (a.weight != b.weight) {
            return a.weight > b.weight;
        }

        return a.sequence > b.sequence;
    }
};

struct MSTResult {
    vector<Candidate> edges;
    double totalCost = 0.0;
    size_t vertices = 0;
};


class WeightedGraph {
private:
    unordered_map<string, vector<Edge>> adjacency;

public:
    void addVertex(const string& vertex) {
        if (vertex.empty()) {
            throw invalid_argument("Vertex cannot be empty.");
        }

        adjacency.try_emplace(vertex);
    }

    void addEdge(
        const string& source,
        const string& destination,
        double weight
    ) {
        if (source == destination) {
            throw invalid_argument("Self-loops are not allowed.");
        }

        if (source.empty() || destination.empty()) {
            throw invalid_argument("Vertex names cannot be empty.");
        }

        if (!isfinite(weight)) {
            throw invalid_argument("Weight must be finite.");
        }

        addVertex(source);
        addVertex(destination);

        adjacency[source].push_back({destination, weight});
        adjacency[destination].push_back({source, weight});
    }

    size_t vertexCount() const {
        return adjacency.size();
    }

    MSTResult prim(const string& start) const {
        if (adjacency.empty()) {
            return {};
        }

        if (adjacency.find(start) == adjacency.end()) {
            throw invalid_argument("Starting vertex does not exist.");
        }

        unordered_set<string> visited;

        priority_queue<
            Candidate,
            vector<Candidate>,
            Compare
        > minHeap;

        vector<Candidate> mstEdges;

        unsigned long long sequence = 0;
        double totalCost = 0.0;

        visited.insert(start);

        auto addCandidates = [&](const string& vertex) {
            for (const Edge& edge : adjacency.at(vertex)) {
                if (visited.find(edge.destination) == visited.end()) {
                    minHeap.push({
                        edge.weight,
                        vertex,
                        edge.destination,
                        sequence++
                    });
                }
            }
        };

        addCandidates(start);

        while (!minHeap.empty() && visited.size() < adjacency.size()) {
            Candidate current = minHeap.top();
            minHeap.pop();

            // Ignore stale candidates already connected to the MST.
            if (visited.find(current.destination) != visited.end()) {
                continue;
            }

            visited.insert(current.destination);
            mstEdges.push_back(current);
            totalCost += current.weight;

            addCandidates(current.destination);
        }

        if (visited.size() != adjacency.size()) {
            throw runtime_error(
                "Graph is disconnected. MST cannot span every vertex."
            );
        }

        if (mstEdges.size() != adjacency.size() - 1) {
            throw runtime_error("MST edge-count invariant violated.");
        }

        return {
            mstEdges,
            totalCost,
            adjacency.size()
        };
    }

    void display() const {
        cout << "\nGraph adjacency list:\n";

        for (const auto& [vertex, edges] : adjacency) {
            cout << vertex << ": ";

            for (const Edge& edge : edges) {
                cout << "(" << edge.destination
                     << ", " << edge.weight << ") ";
            }

            cout << '\n';
        }
    }
};


void displayMST(const MSTResult& result) {
    cout << "\nMINIMUM SPANNING TREE\n";
    cout << "------------------------------------------\n";

    for (size_t i = 0; i < result.edges.size(); ++i) {
        const auto& edge = result.edges[i];

        cout << i + 1 << ". "
             << edge.source << " -- "
             << edge.destination
             << " : " << edge.weight << '\n';
    }

    cout << "------------------------------------------\n";

    cout << "Vertices       : " << result.vertices << '\n';
    cout << "Selected edges : " << result.edges.size() << '\n';

    cout << fixed << setprecision(2);
    cout << "Total MST cost : " << result.totalCost << '\n';
}


int main() {
    try {
        WeightedGraph graph;

        // Example: connecting six network infrastructure nodes.
        graph.addEdge("A", "B", 2);
        graph.addEdge("A", "C", 3);
        graph.addEdge("B", "C", 1);
        graph.addEdge("B", "D", 4);
        graph.addEdge("C", "D", 5);
        graph.addEdge("C", "E", 6);
        graph.addEdge("D", "E", 2);
        graph.addEdge("D", "F", 3);
        graph.addEdge("E", "F", 1);

        cout << "PRIM'S ALGORITHM USING PRIORITY QUEUE\n";

        graph.display();

        MSTResult result = graph.prim("A");

        displayMST(result);

        // Validate the MST properties.
        if (result.edges.size() != result.vertices - 1) {
            throw runtime_error("Invalid MST structure.");
        }

        if (result.totalCost != 9.0) {
            throw runtime_error("Unexpected MST cost.");
        }

        cout << "\nMST verification successful.\n";

        // Test disconnected graph handling.
        WeightedGraph disconnected;

        disconnected.addEdge("X", "Y", 5);
        disconnected.addEdge("P", "Q", 7);

        cout << "\nDisconnected graph test:\n";

        try {
            disconnected.prim("X");
        } catch (const exception& error) {
            cout << "Expected failure: " << error.what() << '\n';
        }

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
