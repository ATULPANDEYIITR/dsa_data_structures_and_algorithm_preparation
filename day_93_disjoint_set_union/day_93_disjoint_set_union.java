import java.util.*;
import java.util.stream.Collectors;

public class Main {

    public enum UnionStrategy {
        RANK,
        SIZE
    }

    public record Edge(int source, int target, double weight) {
        public Edge {
            if (!Double.isFinite(weight)) {
                throw new IllegalArgumentException(
                    "Edge weight must be finite."
                );
            }
        }
    }

    public record MergeResult(
        boolean merged,
        int representative,
        int componentCount
    ) {}

    public record SpanningForest(
        List<Edge> edges,
        double totalWeight,
        int componentCount
    ) {
        public SpanningForest {
            edges = List.copyOf(edges);
        }
    }

    public static class DisjointSetUnion {

        private final Map<Integer, Integer> parent =
            new HashMap<>();

        private final Map<Integer, Integer> size =
            new HashMap<>();

        private final Map<Integer, Integer> rank =
            new HashMap<>();

        private int componentCount;

        private final UnionStrategy strategy;

        public DisjointSetUnion(
            Collection<Integer> vertices,
            UnionStrategy strategy
        ) {
            this.strategy = Objects.requireNonNull(strategy);

            for (int vertex : vertices) {
                makeSet(vertex);
            }
        }

        public synchronized void makeSet(int vertex) {
            if (!parent.containsKey(vertex)) {
                parent.put(vertex, vertex);
                size.put(vertex, 1);
                rank.put(vertex, 0);
                componentCount++;
            }
        }

        public synchronized int find(int vertex) {
            requireVertex(vertex);

            int root = vertex;

            while (parent.get(root) != root) {
                root = parent.get(root);
            }

            // Iterative path compression.
            int current = vertex;

            while (current != root) {
                int next = parent.get(current);
                parent.put(current, root);
                current = next;
            }

            return root;
        }

        private void requireVertex(int vertex) {
            if (!parent.containsKey(vertex)) {
                throw new NoSuchElementException(
                    "Unknown vertex: " + vertex
                );
            }
        }

        public synchronized MergeResult union(
            int a,
            int b
        ) {
            int rootA = find(a);
            int rootB = find(b);

            if (rootA == rootB) {
                return new MergeResult(
                    false, rootA, componentCount
                );
            }

            if (strategy == UnionStrategy.SIZE) {
                if (size.get(rootA) < size.get(rootB)) {
                    int temp = rootA;
                    rootA = rootB;
                    rootB = temp;
                }
            } else {
                if (rank.get(rootA) < rank.get(rootB)) {
                    int temp = rootA;
                    rootA = rootB;
                    rootB = temp;
                }
            }

            parent.put(rootB, rootA);

            size.put(
                rootA,
                size.get(rootA) + size.get(rootB)
            );

            size.remove(rootB);

            if (strategy == UnionStrategy.RANK &&
                rank.get(rootA).equals(rank.get(rootB))) {
                rank.put(rootA, rank.get(rootA) + 1);
            }

            componentCount--;

            return new MergeResult(
                true, rootA, componentCount
            );
        }

        public synchronized boolean connected(
            int a,
            int b
        ) {
            return find(a) == find(b);
        }

        public synchronized int componentSize(int vertex) {
            return size.get(find(vertex));
        }

        public synchronized int componentCount() {
            return componentCount;
        }

        public synchronized Map<Integer, List<Integer>> groups() {
            Map<Integer, List<Integer>> groups =
                new HashMap<>();

            for (int vertex : parent.keySet()) {
                int representative = find(vertex);

                groups.computeIfAbsent(
                    representative,
                    key -> new ArrayList<>()
                ).add(vertex);
            }

            Map<Integer, List<Integer>> immutable =
                new HashMap<>();

            groups.forEach((key, value) ->
                immutable.put(key, List.copyOf(value))
            );

            return Map.copyOf(immutable);
        }
    }

    public static class EnterpriseGraph {

        private final Set<Integer> vertices =
            new LinkedHashSet<>();

        private final List<Edge> edges =
            new ArrayList<>();

        public void addVertex(int vertex) {
            vertices.add(vertex);
        }

        public void addEdge(int source, int target, double weight) {
            if (!vertices.contains(source) ||
                !vertices.contains(target)) {
                throw new IllegalArgumentException(
                    "Both endpoints must be registered vertices."
                );
            }

            edges.add(new Edge(source, target, weight));
        }

        public Map<Integer, List<Integer>> connectedComponents() {
            DisjointSetUnion dsu = new DisjointSetUnion(
                vertices, UnionStrategy.SIZE
            );

            edges.forEach(
                edge -> dsu.union(edge.source(), edge.target())
            );

            return dsu.groups();
        }

        public boolean containsCycle() {
            DisjointSetUnion dsu = new DisjointSetUnion(
                vertices, UnionStrategy.RANK
            );

            for (Edge edge : edges) {
                if (!dsu.union(
                    edge.source(), edge.target()
                ).merged()) {
                    return true;
                }
            }

            return false;
        }

        public SpanningForest minimumSpanningForest() {
            DisjointSetUnion dsu = new DisjointSetUnion(
                vertices, UnionStrategy.SIZE
            );

            List<Edge> sorted = edges.stream()
                .sorted(
                    Comparator.comparingDouble(Edge::weight)
                )
                .toList();

            List<Edge> selected = new ArrayList<>();
            double total = 0;

            for (Edge edge : sorted) {
                if (dsu.union(
                    edge.source(), edge.target()
                ).merged()) {
                    selected.add(edge);
                    total += edge.weight();
                }
            }

            return new SpanningForest(
                selected,
                total,
                dsu.componentCount()
            );
        }
    }

    public static class NetworkGovernanceService {

        private final DisjointSetUnion connectivity;

        public NetworkGovernanceService(
            Collection<Integer> servers
        ) {
            connectivity = new DisjointSetUnion(
                servers, UnionStrategy.SIZE
            );
        }

        public MergeResult establishLink(
            int serverA,
            int serverB
        ) {
            return connectivity.union(serverA, serverB);
        }

        public boolean canCommunicate(
            int serverA,
            int serverB
        ) {
            return connectivity.connected(serverA, serverB);
        }

        public String networkReport() {
            return connectivity.groups()
                .entrySet()
                .stream()
                .sorted(Map.Entry.comparingByKey())
                .map(entry ->
                    "Cluster " + entry.getKey() +
                    ": " + entry.getValue()
                )
                .collect(Collectors.joining("\n"));
        }
    }

    private static void demonstrateDSU() {
        System.out.println("=== DSU OPERATIONS ===");

        DisjointSetUnion dsu = new DisjointSetUnion(
            List.of(1, 2, 3, 4, 5, 6),
            UnionStrategy.SIZE
        );

        System.out.println(dsu.union(1, 2));
        System.out.println(dsu.union(2, 3));
        System.out.println(dsu.union(4, 5));
        System.out.println(dsu.union(3, 5));

        System.out.println(
            "Connected 1 and 5: " + dsu.connected(1, 5)
        );

        System.out.println(
            "Component size: " + dsu.componentSize(1)
        );

        System.out.println(
            "Components: " + dsu.componentCount()
        );

        System.out.println("Groups: " + dsu.groups());
    }

    private static void demonstrateGraph() {
        System.out.println("\n=== GRAPH ANALYSIS ===");

        EnterpriseGraph graph = new EnterpriseGraph();

        for (int i = 1; i <= 6; i++) {
            graph.addVertex(i);
        }

        graph.addEdge(1, 2, 4);
        graph.addEdge(1, 3, 3);
        graph.addEdge(2, 3, 2);
        graph.addEdge(2, 4, 5);
        graph.addEdge(3, 4, 7);
        graph.addEdge(4, 5, 1);

        System.out.println(
            "Components: " + graph.connectedComponents()
        );

        System.out.println(
            "Contains cycle: " + graph.containsCycle()
        );

        SpanningForest forest =
            graph.minimumSpanningForest();

        System.out.println("Selected edges:");

        forest.edges().forEach(System.out::println);

        System.out.println(
            "Total weight: " + forest.totalWeight()
        );

        System.out.println(
            "Forest components: " + forest.componentCount()
        );
    }

    private static void demonstrateEnterpriseService() {
        System.out.println("\n=== NETWORK GOVERNANCE ===");

        NetworkGovernanceService service =
            new NetworkGovernanceService(
                List.of(101, 102, 103, 104, 105)
            );

        service.establishLink(101, 102);
        service.establishLink(102, 103);
        service.establishLink(104, 105);

        System.out.println(
            "Servers 101 and 103 communicate: " +
            service.canCommunicate(101, 103)
        );

        System.out.println(
            "Servers 101 and 105 communicate: " +
            service.canCommunicate(101, 105)
        );

        System.out.println(service.networkReport());
    }

    private static void testFailures() {
        System.out.println("\n=== FAILURE HANDLING ===");

        DisjointSetUnion dsu = new DisjointSetUnion(
            List.of(1, 2, 3),
            UnionStrategy.RANK
        );

        try {
            dsu.find(999);
        } catch (NoSuchElementException error) {
            System.out.println(
                "Unknown vertex handled: " + error.getMessage()
            );
        }

        try {
            new Edge(1, 2, Double.NaN);
        } catch (IllegalArgumentException error) {
            System.out.println(
                "Invalid weight handled: " + error.getMessage()
            );
        }

        try {
            dsu.union(1, 100);
        } catch (NoSuchElementException error) {
            System.out.println(
                "Invalid union handled: " + error.getMessage()
            );
        }

        DisjointSetUnion empty = new DisjointSetUnion(
            List.of(), UnionStrategy.SIZE
        );

        System.out.println(
            "Empty DSU components: " + empty.componentCount()
        );
    }

    public static void main(String[] args) {
        try {
            demonstrateDSU();
            demonstrateGraph();
            demonstrateEnterpriseService();
            testFailures();
        } catch (RuntimeException error) {
            System.err.println(
                "Application failure: " + error.getMessage()
            );
            System.exit(1);
        }
    }
}
