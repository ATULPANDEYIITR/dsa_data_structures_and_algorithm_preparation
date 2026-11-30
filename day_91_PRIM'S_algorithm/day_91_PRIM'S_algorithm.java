import java.util.*;

/*
 * Prim's Algorithm: Enterprise Network Cost Optimization
 *
 * Java 17 implementation.
 *
 * Features:
 * - Domain-specific graph modeling
 * - Immutable edge and result records
 * - Priority queue based MST construction
 * - Network connectivity validation
 * - Minimum spanning tree cost calculation
 * - Exception-based failure handling
 * - MST verification
 *
 * Time Complexity: O((V + E) log V)
 * Space Complexity: O(V + E)
 */

public class Main {

    enum NetworkStatus {
        UNVISITED,
        INCLUDED_IN_MST
    }

    record Edge(String source, String destination, double weight) {

        Edge {
            if (source == null || source.isBlank()) {
                throw new IllegalArgumentException(
                    "Source vertex cannot be empty."
                );
            }

            if (destination == null || destination.isBlank()) {
                throw new IllegalArgumentException(
                    "Destination vertex cannot be empty."
                );
            }

            if (source.equals(destination)) {
                throw new IllegalArgumentException(
                    "Self-loops are not allowed."
                );
            }

            if (!Double.isFinite(weight)) {
                throw new IllegalArgumentException(
                    "Weight must be finite."
                );
            }
        }
    }

    record Candidate(
        String source,
        String destination,
        double weight,
        long sequence
    ) {}

    record MSTResult(
        List<Edge> edges,
        double totalCost,
        int vertexCount
    ) {
        MSTResult {
            edges = List.copyOf(edges);
        }

        void display() {
            System.out.println("\nMINIMUM SPANNING TREE");
            System.out.println("--------------------------------");

            int index = 1;

            for (Edge edge : edges) {
                System.out.printf(
                    "%d. %s -- %s : %.2f%n",
                    index++,
                    edge.source(),
                    edge.destination(),
                    edge.weight()
                );
            }

            System.out.println("--------------------------------");

            System.out.println("Vertices: " + vertexCount);
            System.out.println("MST edges: " + edges.size());

            System.out.printf(
                "Total MST cost: %.2f%n",
                totalCost
            );
        }
    }


    static class GraphValidationException extends RuntimeException {
        GraphValidationException(String message) {
            super(message);
        }
    }


    static class DisconnectedGraphException extends RuntimeException {
        DisconnectedGraphException(String message) {
            super(message);
        }
    }


    static class WeightedGraph {

        private final Map<String, List<Edge>> adjacency =
            new LinkedHashMap<>();

        public void addVertex(String vertex) {
            if (vertex == null || vertex.isBlank()) {
                throw new GraphValidationException(
                    "Vertex cannot be empty."
                );
            }

            adjacency.putIfAbsent(vertex, new ArrayList<>());
        }

        public void addEdge(
            String source,
            String destination,
            double weight
        ) {
            Edge edge = new Edge(source, destination, weight);

            addVertex(source);
            addVertex(destination);

            adjacency.get(source).add(edge);

            // Store the reverse representation for an undirected graph.
            adjacency.get(destination).add(
                new Edge(destination, source, weight)
            );
        }

        public int size() {
            return adjacency.size();
        }

        public MSTResult prim(String start) {

            if (adjacency.isEmpty()) {
                return new MSTResult(List.of(), 0.0, 0);
            }

            if (!adjacency.containsKey(start)) {
                throw new GraphValidationException(
                    "Starting vertex does not exist."
                );
            }

            Map<String, NetworkStatus> status = new HashMap<>();

            adjacency.keySet().forEach(
                vertex -> status.put(
                    vertex,
                    NetworkStatus.UNVISITED
                )
            );

            Comparator<Candidate> comparator =
                Comparator.comparingDouble(Candidate::weight)
                    .thenComparingLong(Candidate::sequence);

            PriorityQueue<Candidate> queue =
                new PriorityQueue<>(comparator);

            List<Edge> mstEdges = new ArrayList<>();

            long sequence = 0;
            double totalCost = 0.0;

            status.put(start, NetworkStatus.INCLUDED_IN_MST);

            for (Edge edge : adjacency.get(start)) {
                queue.offer(
                    new Candidate(
                        edge.source(),
                        edge.destination(),
                        edge.weight(),
                        sequence++
                    )
                );
            }

            while (!queue.isEmpty() &&
                   mstEdges.size() < adjacency.size() - 1) {

                Candidate candidate = queue.poll();

                // Ignore candidates that point to an included vertex.
                if (status.get(candidate.destination()) ==
                    NetworkStatus.INCLUDED_IN_MST) {
                    continue;
                }

                status.put(
                    candidate.destination(),
                    NetworkStatus.INCLUDED_IN_MST
                );

                mstEdges.add(
                    new Edge(
                        candidate.source(),
                        candidate.destination(),
                        candidate.weight()
                    )
                );

                totalCost += candidate.weight();

                String current = candidate.destination();

                for (Edge edge : adjacency.get(current)) {

                    if (status.get(edge.destination()) ==
                        NetworkStatus.UNVISITED) {

                        queue.offer(
                            new Candidate(
                                current,
                                edge.destination(),
                                edge.weight(),
                                sequence++
                            )
                        );
                    }
                }
            }

            if (mstEdges.size() != adjacency.size() - 1) {
                List<String> unreachable = status.entrySet()
                    .stream()
                    .filter(entry ->
                        entry.getValue() == NetworkStatus.UNVISITED
                    )
                    .map(Map.Entry::getKey)
                    .toList();

                throw new DisconnectedGraphException(
                    "Graph is disconnected. Unreachable vertices: " +
                    unreachable
                );
            }

            return new MSTResult(
                mstEdges,
                totalCost,
                adjacency.size()
            );
        }
    }


    static class MSTVerificationService {

        static void verify(MSTResult result) {

            if (result.edges().size() != result.vertexCount() - 1) {
                throw new IllegalStateException(
                    "MST must contain exactly V - 1 edges."
                );
            }

            if (!Double.isFinite(result.totalCost())) {
                throw new IllegalStateException(
                    "MST cost is not finite."
                );
            }

            double calculatedCost = result.edges()
                .stream()
                .mapToDouble(Edge::weight)
                .sum();

            if (Math.abs(calculatedCost - result.totalCost()) > 1e-9) {
                throw new IllegalStateException(
                    "MST cost verification failed."
                );
            }

            System.out.println("MST integrity verification passed.");
        }
    }


    public static void main(String[] args) {

        try {
            WeightedGraph graph = new WeightedGraph();

            // Enterprise network infrastructure connections.
            graph.addEdge("A", "B", 2);
            graph.addEdge("A", "C", 3);
            graph.addEdge("B", "C", 1);
            graph.addEdge("B", "D", 4);
            graph.addEdge("C", "D", 5);
            graph.addEdge("C", "E", 6);
            graph.addEdge("D", "E", 2);
            graph.addEdge("D", "F", 3);
            graph.addEdge("E", "F", 1);

            System.out.println(
                "PRIM'S ALGORITHM: NETWORK COST OPTIMIZATION"
            );

            MSTResult result = graph.prim("A");

            result.display();

            MSTVerificationService.verify(result);

            if (Math.abs(result.totalCost() - 9.0) > 1e-9) {
                throw new IllegalStateException(
                    "Unexpected MST cost."
                );
            }

            // Demonstrate disconnected graph handling.
            System.out.println("\nDisconnected graph test:");

            WeightedGraph disconnected = new WeightedGraph();

            disconnected.addEdge("X", "Y", 5);
            disconnected.addEdge("P", "Q", 7);

            try {
                disconnected.prim("X");
            } catch (DisconnectedGraphException error) {
                System.out.println(
                    "Expected failure: " + error.getMessage()
                );
            }

        } catch (RuntimeException error) {
            System.err.println(
                "Execution failed: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
