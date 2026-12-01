import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.concurrent.atomic.AtomicLong;
import java.util.stream.Collectors;

public class KruskalEnterprise {

    enum EdgeDecision {
        SELECTED,
        CYCLE_REJECTED
    }

    enum GraphStatus {
        EMPTY,
        CONNECTED,
        DISCONNECTED
    }

    enum ConnectivityRequirement {
        SPANNING_TREE_REQUIRED,
        SPANNING_FOREST_ALLOWED
    }

    record Edge(String source, String target, double weight) {

        Edge {
            if (source == null || source.isBlank()) {
                throw new IllegalArgumentException("Invalid source.");
            }

            if (target == null || target.isBlank()) {
                throw new IllegalArgumentException("Invalid target.");
            }

            if (source.equals(target)) {
                throw new IllegalArgumentException("Self-loops are prohibited.");
            }

            if (!Double.isFinite(weight)) {
                throw new IllegalArgumentException("Weight must be finite.");
            }
        }
    }

    record EdgeDecisionRecord(
        Edge edge,
        EdgeDecision decision,
        int remainingComponents
    ) {}

    record GraphSnapshot(
        long revision,
        Set<String> vertices,
        List<Edge> edges
    ) {
        GraphSnapshot {
            vertices = Collections.unmodifiableSet(
                new HashSet<>(vertices)
            );

            edges = List.copyOf(edges);
        }
    }

    record KruskalResult(
        long graphRevision,
        List<Edge> selectedEdges,
        List<Edge> rejectedEdges,
        List<EdgeDecisionRecord> decisions,
        double totalWeight,
        int components,
        GraphStatus status
    ) {
        KruskalResult {
            selectedEdges = List.copyOf(selectedEdges);
            rejectedEdges = List.copyOf(rejectedEdges);
            decisions = List.copyOf(decisions);
        }

        boolean isSpanningTree() {
            return status == GraphStatus.CONNECTED ||
                   status == GraphStatus.EMPTY;
        }
    }

    static class GraphException extends RuntimeException {
        GraphException(String message) {
            super(message);
        }
    }

    static class DisconnectedGraphException extends GraphException {
        DisconnectedGraphException(int components) {
            super("Graph is disconnected. Components: " + components);
        }
    }

    static class WeightedGraph {

        private final Set<String> vertices = new HashSet<>();
        private final List<Edge> edges = new ArrayList<>();
        private final AtomicLong revision = new AtomicLong();

        public synchronized void addVertex(String vertex) {
            if (vertex == null || vertex.isBlank()) {
                throw new IllegalArgumentException("Invalid vertex.");
            }

            if (vertices.add(vertex)) {
                revision.incrementAndGet();
            }
        }

        public synchronized void addEdge(
            String source,
            String target,
            double weight
        ) {
            Edge edge = new Edge(source, target, weight);

            vertices.add(source);
            vertices.add(target);
            edges.add(edge);

            revision.incrementAndGet();
        }

        public synchronized GraphSnapshot snapshot() {
            return new GraphSnapshot(
                revision.get(),
                vertices,
                edges
            );
        }

        public int vertexCount() {
            return snapshot().vertices().size();
        }
    }

    /**
     * DSU with union by size and iterative path compression.
     */
    static final class DisjointSet {

        private final Map<String, String> parent = new HashMap<>();
        private final Map<String, Integer> size = new HashMap<>();

        private int components;

        DisjointSet(Set<String> vertices) {
            for (String vertex : vertices) {
                parent.put(vertex, vertex);
                size.put(vertex, 1);
            }

            components = vertices.size();
        }

        public String find(String vertex) {
            if (!parent.containsKey(vertex)) {
                throw new IllegalArgumentException(
                    "Unknown vertex: " + vertex
                );
            }

            String root = vertex;

            while (!parent.get(root).equals(root)) {
                root = parent.get(root);
            }

            // Iterative path compression.
            String current = vertex;

            while (!current.equals(root)) {
                String next = parent.get(current);
                parent.put(current, root);
                current = next;
            }

            return root;
        }

        public boolean union(String first, String second) {
            String rootA = find(first);
            String rootB = find(second);

            if (rootA.equals(rootB)) {
                return false;
            }

            if (size.get(rootA) < size.get(rootB)) {
                String temporary = rootA;
                rootA = rootB;
                rootB = temporary;
            }

            parent.put(rootB, rootA);

            size.put(
                rootA,
                size.get(rootA) + size.get(rootB)
            );

            components--;
            return true;
        }

        public int components() {
            return components;
        }
    }

    interface GraphValidationPolicy {
        void validate(KruskalResult result);
    }

    static final class ConnectivityPolicy
        implements GraphValidationPolicy {

        private final ConnectivityRequirement requirement;

        ConnectivityPolicy(ConnectivityRequirement requirement) {
            this.requirement = Objects.requireNonNull(requirement);
        }

        @Override
        public void validate(KruskalResult result) {
            if (
                requirement ==
                ConnectivityRequirement.SPANNING_TREE_REQUIRED &&
                result.status() == GraphStatus.DISCONNECTED
            ) {
                throw new DisconnectedGraphException(
                    result.components()
                );
            }
        }
    }

    static final class KruskalService {

        private static final Comparator<Edge> EDGE_ORDER =
            Comparator.comparingDouble(Edge::weight)
                .thenComparing(Edge::source)
                .thenComparing(Edge::target);

        private final GraphValidationPolicy policy;

        KruskalService(GraphValidationPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        public KruskalResult execute(GraphSnapshot snapshot) {

            List<Edge> orderedEdges = snapshot.edges().stream()
                .sorted(EDGE_ORDER)
                .collect(Collectors.toCollection(ArrayList::new));

            DisjointSet dsu = new DisjointSet(snapshot.vertices());

            List<Edge> selected = new ArrayList<>();
            List<Edge> rejected = new ArrayList<>();
            List<EdgeDecisionRecord> decisions = new ArrayList<>();

            double totalWeight = 0.0;

            for (Edge edge : orderedEdges) {
                boolean merged = dsu.union(
                    edge.source(),
                    edge.target()
                );

                EdgeDecision decision;

                if (merged) {
                    selected.add(edge);
                    totalWeight += edge.weight();
                    decision = EdgeDecision.SELECTED;
                } else {
                    rejected.add(edge);
                    decision = EdgeDecision.CYCLE_REJECTED;
                }

                decisions.add(
                    new EdgeDecisionRecord(
                        edge,
                        decision,
                        dsu.components()
                    )
                );

                // Stop when a spanning tree has been formed.
                if (
                    !snapshot.vertices().isEmpty() &&
                    selected.size() == snapshot.vertices().size() - 1
                ) {
                    break;
                }
            }

            GraphStatus status;

            if (snapshot.vertices().isEmpty()) {
                status = GraphStatus.EMPTY;
            } else if (dsu.components() == 1) {
                status = GraphStatus.CONNECTED;
            } else {
                status = GraphStatus.DISCONNECTED;
            }

            KruskalResult result = new KruskalResult(
                snapshot.revision(),
                selected,
                rejected,
                decisions,
                totalWeight,
                dsu.components(),
                status
            );

            policy.validate(result);

            return result;
        }
    }

    static class GraphReportingService {

        public void print(KruskalResult result) {
            System.out.println("\nKRUSKAL ENTERPRISE REPORT");
            System.out.println("======================================");

            for (Edge edge : result.selectedEdges()) {
                System.out.printf(
                    "%s -- %s : %.2f%n",
                    edge.source(),
                    edge.target(),
                    edge.weight()
                );
            }

            System.out.println("--------------------------------------");
            System.out.println("Total weight: " + result.totalWeight());
            System.out.println("Components: " + result.components());
            System.out.println("Status: " + result.status());
            System.out.println(
                "Selected edges: " + result.selectedEdges().size()
            );

            System.out.println("\nEdge decisions:");

            for (EdgeDecisionRecord record : result.decisions()) {
                System.out.printf(
                    "%s-%s: %s%n",
                    record.edge().source(),
                    record.edge().target(),
                    record.decision()
                );
            }
        }
    }

    private static WeightedGraph createEnterpriseGraph() {
        WeightedGraph graph = new WeightedGraph();

        graph.addEdge("DataCenter-A", "DataCenter-B", 4);
        graph.addEdge("DataCenter-A", "DataCenter-C", 3);
        graph.addEdge("DataCenter-B", "DataCenter-C", 1);
        graph.addEdge("DataCenter-B", "DataCenter-D", 2);
        graph.addEdge("DataCenter-C", "DataCenter-D", 4);
        graph.addEdge("DataCenter-C", "DataCenter-E", 5);
        graph.addEdge("DataCenter-D", "DataCenter-E", 2);
        graph.addEdge("DataCenter-D", "DataCenter-F", 6);
        graph.addEdge("DataCenter-E", "DataCenter-F", 3);

        return graph;
    }

    private static void demonstrateNegativeWeights() {
        WeightedGraph graph = new WeightedGraph();

        graph.addEdge("P", "Q", -5);
        graph.addEdge("Q", "R", 2);
        graph.addEdge("P", "R", 4);
        graph.addEdge("R", "S", -1);
        graph.addEdge("Q", "S", 3);

        KruskalService service = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_TREE_REQUIRED
            )
        );

        KruskalResult result = service.execute(graph.snapshot());

        System.out.println("\nNEGATIVE WEIGHT SCENARIO");
        new GraphReportingService().print(result);

        if (result.totalWeight() != -4.0) {
            throw new IllegalStateException("Incorrect negative MST weight.");
        }
    }

    private static void demonstrateDisconnectedGraph() {
        WeightedGraph graph = new WeightedGraph();

        graph.addEdge("A", "B", 2);
        graph.addEdge("B", "C", 3);
        graph.addEdge("X", "Y", 1);

        System.out.println("\nDISCONNECTED GRAPH");

        KruskalService forestService = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_FOREST_ALLOWED
            )
        );

        KruskalResult forest = forestService.execute(graph.snapshot());
        new GraphReportingService().print(forest);

        KruskalService strictService = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_TREE_REQUIRED
            )
        );

        try {
            strictService.execute(graph.snapshot());
            throw new IllegalStateException(
                "Disconnected graph should have been rejected."
            );
        } catch (DisconnectedGraphException expected) {
            System.out.println(
                "Expected policy rejection: " + expected.getMessage()
            );
        }
    }

    private static void demonstrateEdgeCases() {
        WeightedGraph empty = new WeightedGraph();

        KruskalResult emptyResult = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_TREE_REQUIRED
            )
        ).execute(empty.snapshot());

        if (emptyResult.status() != GraphStatus.EMPTY) {
            throw new IllegalStateException("Empty graph test failed.");
        }

        WeightedGraph single = new WeightedGraph();
        single.addVertex("OnlyNode");

        KruskalResult singleResult = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_TREE_REQUIRED
            )
        ).execute(single.snapshot());

        if (!singleResult.selectedEdges().isEmpty()) {
            throw new IllegalStateException("Single vertex test failed.");
        }

        WeightedGraph parallel = new WeightedGraph();
        parallel.addEdge("A", "B", 10);
        parallel.addEdge("A", "B", 2);

        KruskalResult parallelResult = new KruskalService(
            new ConnectivityPolicy(
                ConnectivityRequirement.SPANNING_TREE_REQUIRED
            )
        ).execute(parallel.snapshot());

        if (parallelResult.totalWeight() != 2.0) {
            throw new IllegalStateException("Parallel edge test failed.");
        }

        try {
            new Edge("A", "A", 4);
            throw new IllegalStateException("Self-loop accepted.");
        } catch (IllegalArgumentException expected) {
            System.out.println("Self-loop correctly rejected.");
        }

        try {
            new Edge("A", "B", Double.NaN);
            throw new IllegalStateException("NaN weight accepted.");
        } catch (IllegalArgumentException expected) {
            System.out.println("NaN weight correctly rejected.");
        }

        System.out.println("Edge-case tests passed.");
    }

    public static void main(String[] args) {

        try {
            WeightedGraph graph = createEnterpriseGraph();

            KruskalService service = new KruskalService(
                new ConnectivityPolicy(
                    ConnectivityRequirement.SPANNING_TREE_REQUIRED
                )
            );

            KruskalResult result = service.execute(graph.snapshot());

            new GraphReportingService().print(result);

            if (result.totalWeight() != 11.0) {
                throw new IllegalStateException("Unexpected MST weight.");
            }

            if (
                result.selectedEdges().size() !=
                graph.vertexCount() - 1
            ) {
                throw new IllegalStateException("Invalid MST edge count.");
            }

            demonstrateNegativeWeights();
            demonstrateDisconnectedGraph();
            demonstrateEdgeCases();

            System.out.println("\nAll enterprise graph tests passed.");

        } catch (GraphException error) {
            System.err.println("Graph processing failure: " + error.getMessage());
            System.exit(1);
        } catch (Exception error) {
            System.err.println("System failure: " + error.getMessage());
            System.exit(1);
        }
    }
}
