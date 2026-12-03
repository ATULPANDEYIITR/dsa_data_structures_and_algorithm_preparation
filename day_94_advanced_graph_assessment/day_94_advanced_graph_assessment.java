import java.util.*;
import java.util.function.Supplier;

public class AdvancedGraphAssessment {

    private static final double INF = Double.POSITIVE_INFINITY;
    private static final double EPSILON = 1e-10;

    enum GraphType {
        DIRECTED,
        UNDIRECTED
    }

    enum Algorithm {
        DIJKSTRA,
        BELLMAN_FORD,
        KRUSKAL,
        PRIM,
        FLOYD_WARSHALL
    }

    record Edge(int source, int target, double weight) {}

    record QueueEntry(int vertex, double distance) {}

    record MSTResult(
        List<Edge> edges,
        double totalWeight,
        int components,
        boolean spanningTree
    ) {}

    record PathResult(
        List<Integer> path,
        double distance,
        Algorithm algorithm
    ) {}

    static class GraphException extends RuntimeException {
        GraphException(String message) {
            super(message);
        }
    }

    static class NegativeCycleException extends GraphException {
        NegativeCycleException(String message) {
            super(message);
        }
    }

    static class Graph {
        private final GraphType type;
        private final Set<Integer> vertices = new LinkedHashSet<>();
        private final List<Edge> edges = new ArrayList<>();

        private final Map<Integer, List<Edge>> adjacency =
            new HashMap<>();

        Graph(GraphType type) {
            this.type = Objects.requireNonNull(type);
        }

        void addVertex(int vertex) {
            if (vertices.add(vertex)) {
                adjacency.put(vertex, new ArrayList<>());
            }
        }

        void addEdge(int source, int target, double weight) {
            if (!Double.isFinite(weight)) {
                throw new GraphException("Weight must be finite.");
            }

            addVertex(source);
            addVertex(target);

            Edge edge = new Edge(source, target, weight);

            edges.add(edge);
            adjacency.get(source).add(edge);

            if (type == GraphType.UNDIRECTED) {
                adjacency.get(target).add(
                    new Edge(target, source, weight)
                );
            }
        }

        void validateVertex(int vertex) {
            if (!vertices.contains(vertex)) {
                throw new GraphException(
                    "Unknown vertex: " + vertex
                );
            }
        }

        List<Edge> neighbors(int vertex) {
            validateVertex(vertex);
            return Collections.unmodifiableList(
                adjacency.get(vertex)
            );
        }

        Set<Integer> vertices() {
            return Collections.unmodifiableSet(vertices);
        }

        List<Edge> edges() {
            return Collections.unmodifiableList(edges);
        }

        boolean directed() {
            return type == GraphType.DIRECTED;
        }

        boolean hasNegativeEdges() {
            return edges.stream().anyMatch(
                edge -> edge.weight() < 0
            );
        }
    }

    static class DisjointSet {
        private final Map<Integer, Integer> parent = new HashMap<>();
        private final Map<Integer, Integer> size = new HashMap<>();
        private int components;

        DisjointSet(Collection<Integer> vertices) {
            components = vertices.size();

            for (int vertex : vertices) {
                parent.put(vertex, vertex);
                size.put(vertex, 1);
            }
        }

        int find(int vertex) {
            Integer p = parent.get(vertex);

            if (p == null) {
                throw new GraphException("Unknown DSU vertex.");
            }

            if (p != vertex) {
                parent.put(vertex, find(p));
            }

            return parent.get(vertex);
        }

        boolean union(int first, int second) {
            int rootA = find(first);
            int rootB = find(second);

            if (rootA == rootB) return false;

            if (size.get(rootA) < size.get(rootB)) {
                int temp = rootA;
                rootA = rootB;
                rootB = temp;
            }

            parent.put(rootB, rootA);
            size.put(
                rootA,
                size.get(rootA) + size.get(rootB)
            );

            components--;
            return true;
        }

        int components() {
            return components;
        }
    }

    record ShortestPaths(
        Map<Integer, Double> distances,
        Map<Integer, Integer> predecessors
    ) {}

    static ShortestPaths dijkstra(Graph graph, int source) {
        graph.validateVertex(source);

        if (graph.hasNegativeEdges()) {
            throw new GraphException(
                "Dijkstra cannot process negative weights."
            );
        }

        Map<Integer, Double> distance = new HashMap<>();
        Map<Integer, Integer> predecessor = new HashMap<>();

        for (int vertex : graph.vertices()) {
            distance.put(vertex, INF);
        }

        distance.put(source, 0.0);

        PriorityQueue<QueueEntry> queue = new PriorityQueue<>(
            Comparator.comparingDouble(QueueEntry::distance)
        );

        queue.add(new QueueEntry(source, 0));

        while (!queue.isEmpty()) {
            QueueEntry current = queue.poll();

            if (current.distance() > distance.get(current.vertex())) {
                continue;
            }

            for (Edge edge : graph.neighbors(current.vertex())) {
                double candidate =
                    current.distance() + edge.weight();

                if (candidate < distance.get(edge.target())) {
                    distance.put(edge.target(), candidate);
                    predecessor.put(
                        edge.target(),
                        current.vertex()
                    );

                    queue.add(
                        new QueueEntry(edge.target(), candidate)
                    );
                }
            }
        }

        return new ShortestPaths(
            Map.copyOf(distance),
            Map.copyOf(predecessor)
        );
    }

    static ShortestPaths bellmanFord(Graph graph, int source) {
        graph.validateVertex(source);

        List<Edge> edges = new ArrayList<>();

        for (Edge edge : graph.edges()) {
            edges.add(edge);

            if (!graph.directed()) {
                edges.add(
                    new Edge(
                        edge.target(),
                        edge.source(),
                        edge.weight()
                    )
                );
            }
        }

        Map<Integer, Double> distance = new HashMap<>();
        Map<Integer, Integer> predecessor = new HashMap<>();

        for (int vertex : graph.vertices()) {
            distance.put(vertex, INF);
        }

        distance.put(source, 0.0);

        for (int i = 0; i < graph.vertices().size() - 1; i++) {
            boolean changed = false;

            for (Edge edge : edges) {
                double current = distance.get(edge.source());

                if (Double.isInfinite(current)) continue;

                double candidate = current + edge.weight();

                if (candidate < distance.get(edge.target())) {
                    distance.put(edge.target(), candidate);
                    predecessor.put(
                        edge.target(),
                        edge.source()
                    );

                    changed = true;
                }
            }

            if (!changed) break;
        }

        for (Edge edge : edges) {
            double current = distance.get(edge.source());

            if (!Double.isInfinite(current) &&
                current + edge.weight() < distance.get(edge.target())) {
                throw new NegativeCycleException(
                    "Reachable negative cycle detected."
                );
            }
        }

        return new ShortestPaths(
            Map.copyOf(distance),
            Map.copyOf(predecessor)
        );
    }

    static List<Integer> reconstructPath(
        ShortestPaths result,
        int source,
        int target
    ) {
        if (Double.isInfinite(result.distances().get(target))) {
            return List.of();
        }

        List<Integer> path = new ArrayList<>();
        Integer current = target;

        for (int steps = 0;
             steps <= result.distances().size();
             steps++) {

            path.add(current);

            if (current == source) {
                Collections.reverse(path);
                return List.copyOf(path);
            }

            current = result.predecessors().get(current);

            if (current == null) return List.of();
        }

        throw new GraphException("Invalid predecessor chain.");
    }

    static PathResult shortestPath(
        Graph graph,
        int source,
        int target
    ) {
        graph.validateVertex(target);

        boolean negative = graph.hasNegativeEdges();

        ShortestPaths result = negative
            ? bellmanFord(graph, source)
            : dijkstra(graph, source);

        return new PathResult(
            reconstructPath(result, source, target),
            result.distances().get(target),
            negative
                ? Algorithm.BELLMAN_FORD
                : Algorithm.DIJKSTRA
        );
    }

    static MSTResult kruskal(Graph graph) {
        if (graph.directed()) {
            throw new GraphException(
                "Kruskal requires an undirected graph."
            );
        }

        DisjointSet dsu = new DisjointSet(graph.vertices());

        List<Edge> sorted = new ArrayList<>(graph.edges());

        sorted.sort(
            Comparator.comparingDouble(Edge::weight)
        );

        List<Edge> selected = new ArrayList<>();
        double total = 0;

        for (Edge edge : sorted) {
            if (dsu.union(edge.source(), edge.target())) {
                selected.add(edge);
                total += edge.weight();
            }
        }

        return new MSTResult(
            List.copyOf(selected),
            total,
            dsu.components(),
            !graph.vertices().isEmpty() && dsu.components() == 1
        );
    }

    static MSTResult prim(Graph graph) {
        if (graph.directed()) {
            throw new GraphException(
                "Prim requires an undirected graph."
            );
        }

        Set<Integer> visited = new HashSet<>();
        List<Edge> selected = new ArrayList<>();

        PriorityQueue<Edge> queue = new PriorityQueue<>(
            Comparator.comparingDouble(Edge::weight)
        );

        double total = 0;
        int components = 0;

        for (int root : graph.vertices()) {
            if (visited.contains(root)) continue;

            components++;
            visited.add(root);
            queue.addAll(graph.neighbors(root));

            while (!queue.isEmpty()) {
                Edge edge = queue.poll();

                if (visited.contains(edge.target())) continue;

                visited.add(edge.target());
                selected.add(edge);
                total += edge.weight();

                for (Edge next : graph.neighbors(edge.target())) {
                    if (!visited.contains(next.target())) {
                        queue.add(next);
                    }
                }
            }
        }

        return new MSTResult(
            List.copyOf(selected),
            total,
            components,
            !graph.vertices().isEmpty() &&
                selected.size() == graph.vertices().size() - 1
        );
    }

    static List<Set<Integer>> connectedComponents(Graph graph) {
        if (graph.directed()) {
            throw new GraphException(
                "Use strongly connected components for directed graphs."
            );
        }

        Set<Integer> visited = new HashSet<>();
        List<Set<Integer>> components = new ArrayList<>();

        for (int start : graph.vertices()) {
            if (visited.contains(start)) continue;

            Set<Integer> component = new LinkedHashSet<>();
            Queue<Integer> queue = new ArrayDeque<>();

            queue.add(start);
            visited.add(start);

            while (!queue.isEmpty()) {
                int vertex = queue.poll();
                component.add(vertex);

                for (Edge edge : graph.neighbors(vertex)) {
                    if (visited.add(edge.target())) {
                        queue.add(edge.target());
                    }
                }
            }

            components.add(Set.copyOf(component));
        }

        return List.copyOf(components);
    }

    static List<Set<Integer>> stronglyConnectedComponents(
        Graph graph
    ) {
        if (!graph.directed()) {
            throw new GraphException(
                "Requires a directed graph."
            );
        }

        Set<Integer> visited = new HashSet<>();
        List<Integer> order = new ArrayList<>();

        class DFS {
            void visit(Graph current, int vertex) {
                visited.add(vertex);

                for (Edge edge : current.neighbors(vertex)) {
                    if (!visited.contains(edge.target())) {
                        visit(current, edge.target());
                    }
                }

                order.add(vertex);
            }
        }

        DFS dfs = new DFS();

        for (int vertex : graph.vertices()) {
            if (!visited.contains(vertex)) {
                dfs.visit(graph, vertex);
            }
        }

        Graph reverse = new Graph(GraphType.DIRECTED);

        for (int vertex : graph.vertices()) {
            reverse.addVertex(vertex);
        }

        for (Edge edge : graph.edges()) {
            reverse.addEdge(
                edge.target(),
                edge.source(),
                edge.weight()
            );
        }

        visited.clear();
        Collections.reverse(order);

        List<Set<Integer>> components = new ArrayList<>();

        class Collector {
            void visit(int vertex, Set<Integer> component) {
                visited.add(vertex);
                component.add(vertex);

                for (Edge edge : reverse.neighbors(vertex)) {
                    if (!visited.contains(edge.target())) {
                        visit(edge.target(), component);
                    }
                }
            }
        }

        Collector collector = new Collector();

        for (int vertex : order) {
            if (!visited.contains(vertex)) {
                Set<Integer> component = new LinkedHashSet<>();
                collector.visit(vertex, component);
                components.add(Set.copyOf(component));
            }
        }

        return List.copyOf(components);
    }

    static Map<Integer, Map<Integer, Double>> floydWarshall(
        Graph graph
    ) {
        List<Integer> vertices = new ArrayList<>(graph.vertices());
        Map<Integer, Map<Integer, Double>> distance = new HashMap<>();

        for (int u : vertices) {
            Map<Integer, Double> row = new HashMap<>();

            for (int v : vertices) {
                row.put(v, u == v ? 0.0 : INF);
            }

            distance.put(u, row);
        }

        for (Edge edge : graph.edges()) {
            distance.get(edge.source()).merge(
                edge.target(),
                edge.weight(),
                Math::min
            );

            if (!graph.directed()) {
                distance.get(edge.target()).merge(
                    edge.source(),
                    edge.weight(),
                    Math::min
                );
            }
        }

        for (int k : vertices) {
            for (int i : vertices) {
                if (Double.isInfinite(distance.get(i).get(k))) {
                    continue;
                }

                for (int j : vertices) {
                    double candidate =
                        distance.get(i).get(k) +
                        distance.get(k).get(j);

                    if (candidate < distance.get(i).get(j)) {
                        distance.get(i).put(j, candidate);
                    }
                }
            }
        }

        for (int vertex : vertices) {
            if (distance.get(vertex).get(vertex) < 0) {
                throw new NegativeCycleException(
                    "Negative cycle detected."
                );
            }
        }

        Map<Integer, Map<Integer, Double>> immutable =
            new HashMap<>();

        distance.forEach(
            (vertex, row) -> immutable.put(
                vertex,
                Map.copyOf(row)
            )
        );

        return Map.copyOf(immutable);
    }

    static class GraphAssessmentService {
        private final Map<String, Object> audit = new LinkedHashMap<>();

        <T> T evaluate(String name, Supplier<T> operation) {
            try {
                T result = operation();
                audit.put(name, result);
                return result;
            } catch (RuntimeException exception) {
                audit.put(name, "FAILED: " + exception.getMessage());
                throw exception;
            }
        }

        Map<String, Object> auditReport() {
            return Collections.unmodifiableMap(audit);
        }
    }

    static void testAlgorithms() {
        Graph graph = new Graph(GraphType.DIRECTED);

        graph.addEdge(1, 2, 4);
        graph.addEdge(1, 3, 5);
        graph.addEdge(3, 2, -4);

        ShortestPaths result = bellmanFord(graph, 1);

        if (Math.abs(result.distances().get(2) - 1.0) > EPSILON) {
            throw new AssertionError("Bellman-Ford failed.");
        }

        Graph mstGraph = new Graph(GraphType.UNDIRECTED);

        mstGraph.addEdge(1, 2, 4);
        mstGraph.addEdge(2, 3, 2);
        mstGraph.addEdge(1, 3, 3);

        if (Math.abs(kruskal(mstGraph).totalWeight() - 5.0) > EPSILON) {
            throw new AssertionError("Kruskal failed.");
        }

        Graph negativeCycle = new Graph(GraphType.DIRECTED);

        negativeCycle.addEdge(1, 2, 1);
        negativeCycle.addEdge(2, 3, -3);
        negativeCycle.addEdge(3, 1, 1);

        try {
            bellmanFord(negativeCycle, 1);
            throw new AssertionError("Negative cycle was not detected.");
        } catch (NegativeCycleException expected) {
            System.out.println("Negative cycle test passed.");
        }

        System.out.println("Algorithm tests passed.");
    }

    public static void main(String[] args) {
        testAlgorithms();

        GraphAssessmentService service =
            new GraphAssessmentService();

        Graph graph = new Graph(GraphType.UNDIRECTED);

        double[][] edges = {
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

        for (double[] edge : edges) {
            graph.addEdge(
                (int) edge[0],
                (int) edge[1],
                edge[2]
            );
        }

        System.out.println("\nCONNECTED COMPONENTS");

        System.out.println(
            service.evaluate(
                "Connected components",
                () -> connectedComponents(graph)
            )
        );

        System.out.println("\nKRUSKAL");

        System.out.println(
            service.evaluate(
                "Kruskal",
                () -> kruskal(graph)
            )
        );

        System.out.println("\nPRIM");

        System.out.println(
            service.evaluate(
                "Prim",
                () -> prim(graph)
            )
        );

        Graph directed = new Graph(GraphType.DIRECTED);

        directed.addEdge(1, 2, 5);
        directed.addEdge(1, 3, 2);
        directed.addEdge(3, 2, -1);
        directed.addEdge(2, 4, 3);
        directed.addEdge(3, 4, 10);

        System.out.println("\nSHORTEST PATH");

        System.out.println(
            service.evaluate(
                "Negative-edge shortest path",
                () -> shortestPath(directed, 1, 4)
            )
        );

        System.out.println("\nALL-PAIRS SHORTEST PATHS");

        System.out.println(
            service.evaluate(
                "Floyd-Warshall",
                () -> floydWarshall(directed)
            )
        );

        System.out.println("\nAUDIT REPORT");

        service.auditReport().forEach(
            (name, result) -> System.out.println(
                name + " => " + result
            )
        );
    }
}
