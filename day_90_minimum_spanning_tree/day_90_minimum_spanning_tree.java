import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.Set;
import java.util.Objects;

public class MinimumSpanningTree {

    enum Algorithm {
        KRUSKAL,
        PRIM
    }

    record Edge(String source, String destination, double weight) {
        Edge {
            if (source == null || source.isBlank()
                    || destination == null || destination.isBlank()) {
                throw new IllegalArgumentException(
                    "Vertex names cannot be empty."
                );
            }

            if (source.equals(destination)) {
                throw new IllegalArgumentException(
                    "Self-loops are not permitted."
                );
            }

            if (!Double.isFinite(weight)) {
                throw new IllegalArgumentException(
                    "Edge weight must be finite."
                );
            }
        }
    }

    record Neighbor(String vertex, double weight) {}

    record MSTResult(
        Algorithm algorithm,
        List<Edge> edges,
        double totalWeight,
        boolean connected,
        int components
    ) {
        MSTResult {
            edges = List.copyOf(edges);
        }
    }

    static final class GraphException extends RuntimeException {
        GraphException(String message) {
            super(message);
        }
    }

    static final class WeightedGraph {
        private final Set<String> vertices = new HashSet<>();
        private final List<Edge> edges = new ArrayList<>();
        private final Map<String, List<Neighbor>> adjacency =
            new HashMap<>();

        public void addVertex(String vertex) {
            if (vertex == null || vertex.isBlank()) {
                throw new IllegalArgumentException(
                    "Vertex must be non-empty."
                );
            }

            vertices.add(vertex);
            adjacency.computeIfAbsent(
                vertex,
                ignored -> new ArrayList<>()
            );
        }

        public void addEdge(String u, String v, double weight) {
            Edge edge = new Edge(u, v, weight);

            addVertex(u);
            addVertex(v);

            edges.add(edge);

            adjacency.get(u).add(
                new Neighbor(v, weight)
            );

            adjacency.get(v).add(
                new Neighbor(u, weight)
            );
        }

        public Set<String> vertices() {
            return Set.copyOf(vertices);
        }

        public List<Edge> edges() {
            return List.copyOf(edges);
        }

        public Map<String, List<Neighbor>> adjacency() {
            Map<String, List<Neighbor>> copy = new HashMap<>();

            adjacency.forEach(
                (vertex, neighbors) ->
                    copy.put(vertex, List.copyOf(neighbors))
            );

            return Map.copyOf(copy);
        }
    }

    static final class DisjointSet {
        private final Map<String, String> parent = new HashMap<>();
        private final Map<String, Integer> rank = new HashMap<>();
        private int components;

        DisjointSet(Set<String> vertices) {
            for (String vertex : vertices) {
                parent.put(vertex, vertex);
                rank.put(vertex, 0);
            }

            components = vertices.size();
        }

        String find(String vertex) {
            if (!parent.containsKey(vertex)) {
                throw new GraphException(
                    "Unknown vertex: " + vertex
                );
            }

            String root = vertex;

            while (!root.equals(parent.get(root))) {
                root = parent.get(root);
            }

            while (!vertex.equals(root)) {
                String next = parent.get(vertex);
                parent.put(vertex, root);
                vertex = next;
            }

            return root;
        }

        boolean union(String a, String b) {
            String rootA = find(a);
            String rootB = find(b);

            if (rootA.equals(rootB)) {
                return false;
            }

            int rankA = rank.get(rootA);
            int rankB = rank.get(rootB);

            if (rankA < rankB) {
                String temporary = rootA;
                rootA = rootB;
                rootB = temporary;
            }

            parent.put(rootB, rootA);

            if (rankA == rankB) {
                rank.put(rootA, rankA + 1);
            }

            components--;
            return true;
        }

        int components() {
            return components;
        }
    }

    static final class MSTService {
        private final WeightedGraph graph;

        private static final Comparator<Edge> EDGE_ORDER =
            Comparator.comparingDouble(Edge::weight)
                .thenComparing(Edge::source)
                .thenComparing(Edge::destination);

        MSTService(WeightedGraph graph) {
            this.graph = Objects.requireNonNull(graph);
        }

        MSTResult kruskal() {
            Set<String> vertices = graph.vertices();

            if (vertices.isEmpty()) {
                return new MSTResult(
                    Algorithm.KRUSKAL,
                    List.of(),
                    0,
                    true,
                    0
                );
            }

            DisjointSet dsu = new DisjointSet(vertices);
            List<Edge> candidates = new ArrayList<>(graph.edges());

            candidates.sort(EDGE_ORDER);

            List<Edge> selected = new ArrayList<>();
            double totalWeight = 0;

            for (Edge edge : candidates) {
                if (dsu.union(edge.source(), edge.destination())) {
                    selected.add(edge);
                    totalWeight += edge.weight();

                    if (selected.size() == vertices.size() - 1) {
                        break;
                    }
                }
            }

            boolean connected =
                selected.size() == vertices.size() - 1;

            return new MSTResult(
                Algorithm.KRUSKAL,
                selected,
                totalWeight,
                connected,
                dsu.components()
            );
        }

        MSTResult prim(String start) {
            Map<String, List<Neighbor>> adjacency =
                graph.adjacency();

            Set<String> vertices = graph.vertices();

            if (vertices.isEmpty()) {
                return new MSTResult(
                    Algorithm.PRIM,
                    List.of(),
                    0,
                    true,
                    0
                );
            }

            if (!vertices.contains(start)) {
                throw new GraphException(
                    "Starting vertex does not exist: " + start
                );
            }

            Set<String> visited = new HashSet<>();
            List<Edge> selected = new ArrayList<>();

            PriorityQueue<Edge> candidates =
                new PriorityQueue<>(EDGE_ORDER);

            visited.add(start);

            for (Neighbor neighbor : adjacency.get(start)) {
                candidates.add(
                    new Edge(
                        start,
                        neighbor.vertex(),
                        neighbor.weight()
                    )
                );
            }

            double totalWeight = 0;

            while (!candidates.isEmpty()
                    && visited.size() < vertices.size()) {

                Edge edge = candidates.poll();

                if (visited.contains(edge.destination())) {
                    continue;
                }

                visited.add(edge.destination());
                selected.add(edge);
                totalWeight += edge.weight();

                for (Neighbor neighbor :
                        adjacency.get(edge.destination())) {

                    if (!visited.contains(neighbor.vertex())) {
                        candidates.add(
                            new Edge(
                                edge.destination(),
                                neighbor.vertex(),
                                neighbor.weight()
                            )
                        );
                    }
                }
            }

            boolean connected = visited.size() == vertices.size();

            return new MSTResult(
                Algorithm.PRIM,
                selected,
                totalWeight,
                connected,
                vertices.size() - visited.size() + 1
            );
        }
    }

    static void verify(MSTResult result, int vertexCount) {
        if (!result.connected()) {
            throw new GraphException(
                "Graph does not have a spanning tree."
            );
        }

        if (result.edges().size() != vertexCount - 1) {
            throw new GraphException(
                "MST must contain exactly V-1 edges."
            );
        }

        Set<String> vertices = new HashSet<>();

        for (Edge edge : result.edges()) {
            vertices.add(edge.source());
            vertices.add(edge.destination());
        }

        // Reconstruct the selected graph and independently test cycles.
        DisjointSet dsu = new DisjointSet(vertices);

        for (Edge edge : result.edges()) {
            if (!dsu.union(edge.source(), edge.destination())) {
                throw new GraphException(
                    "Cycle detected in selected edges."
                );
            }
        }

        if (dsu.components() != 1) {
            throw new GraphException(
                "Selected edges are disconnected."
            );
        }
    }

    static void printResult(MSTResult result) {
        System.out.println("\n" + result.algorithm());

        for (Edge edge : result.edges()) {
            System.out.printf(
                "%s -- %s : %.2f%n",
                edge.source(),
                edge.destination(),
                edge.weight()
            );
        }

        System.out.printf(
            "Total weight: %.2f%n",
            result.totalWeight()
        );

        System.out.println(
            "Connected: " + result.connected()
        );

        System.out.println(
            "Components: " + result.components()
        );
    }

    public static void main(String[] args) {
        try {
            WeightedGraph graph = new WeightedGraph();

            graph.addEdge("A", "B", 4);
            graph.addEdge("A", "C", 3);
            graph.addEdge("B", "C", 1);
            graph.addEdge("B", "D", 2);
            graph.addEdge("C", "D", 4);
            graph.addEdge("C", "E", 5);
            graph.addEdge("D", "E", 2);
            graph.addEdge("D", "F", 3);
            graph.addEdge("E", "F", 1);
            graph.addEdge("B", "F", 7);

            System.out.println("ENTERPRISE NETWORK MST");
            System.out.println("Vertices: " + graph.vertices().size());
            System.out.println("Edges: " + graph.edges().size());

            MSTService service = new MSTService(graph);

            MSTResult kruskal = service.kruskal();
            MSTResult prim = service.prim("A");

            verify(kruskal, graph.vertices().size());
            verify(prim, graph.vertices().size());

            printResult(kruskal);
            printResult(prim);

            if (Math.abs(
                kruskal.totalWeight() - prim.totalWeight()
            ) > 1e-9) {
                throw new GraphException(
                    "Algorithm verification failed."
                );
            }

            System.out.println("\nCUT PROPERTY");

            Set<String> left = Set.of("A", "B", "C");
            Set<String> right = Set.of("D", "E", "F");

            graph.edges().stream()
                .filter(edge ->
                    (left.contains(edge.source())
                        && right.contains(edge.destination()))
                    ||
                    (right.contains(edge.source())
                        && left.contains(edge.destination()))
                )
                .min(EDGE_COMPARATOR)
                .ifPresent(edge ->
                    System.out.println(
                        "Minimum crossing edge: "
                        + edge.source() + " -- "
                        + edge.destination() + " = "
                        + edge.weight()
                    )
                );

            // Disconnected graph returns a forest, not a spanning tree.
            WeightedGraph disconnected = new WeightedGraph();
            disconnected.addEdge("X", "Y", 5);
            disconnected.addVertex("Z");

            MSTResult forest =
                new MSTService(disconnected).kruskal();

            if (forest.connected() || forest.components() != 2) {
                throw new GraphException(
                    "Disconnected graph test failed."
                );
            }

            System.out.println(
                "Disconnected graph components: "
                + forest.components()
            );

            // Negative edge weights are valid.
            WeightedGraph negative = new WeightedGraph();
            negative.addEdge("P", "Q", -4);
            negative.addEdge("Q", "R", 2);
            negative.addEdge("P", "R", 8);

            MSTResult negativeResult =
                new MSTService(negative).kruskal();

            if (negativeResult.totalWeight() != -2) {
                throw new GraphException(
                    "Negative-weight test failed."
                );
            }

            System.out.println("All validations passed.");

        } catch (RuntimeException exception) {
            System.err.println(
                "Execution error: " + exception.getMessage()
            );

            System.exit(1);
        }
    }

    private static final Comparator<Edge> EDGE_COMPARATOR =
        Comparator.comparingDouble(Edge::weight)
            .thenComparing(Edge::source)
            .thenComparing(Edge::destination);
}
