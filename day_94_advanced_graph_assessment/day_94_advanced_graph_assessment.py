from __future__ import annotations

from dataclasses import dataclass, field
from enum import Enum
from collections import defaultdict, deque
from typing import Optional
import heapq
import math
import random
import unittest


class GraphError(Exception):
    pass


class NegativeCycleError(GraphError):
    pass


class Algorithm(Enum):
    DIJKSTRA = "dijkstra"
    BELLMAN_FORD = "bellman_ford"
    KRUSKAL = "kruskal"


@dataclass(frozen=True)
class Edge:
    source: int
    target: int
    weight: float


@dataclass
class Graph:
    directed: bool = False
    vertices: set[int] = field(default_factory=set)
    edges: list[Edge] = field(default_factory=list)
    adjacency: dict[int, list[tuple[int, float]]] = field(
        default_factory=lambda: defaultdict(list)
    )

    def add_vertex(self, vertex: int) -> None:
        if not isinstance(vertex, int) or isinstance(vertex, bool):
            raise GraphError("Vertex identifiers must be integers.")
        self.vertices.add(vertex)

    def add_edge(self, source: int, target: int, weight: float) -> None:
        if not isinstance(source, int) or not isinstance(target, int):
            raise GraphError("Vertex identifiers must be integers.")

        if isinstance(weight, bool) or not isinstance(weight, (int, float)):
            raise GraphError("Edge weight must be numeric.")

        if not math.isfinite(weight):
            raise GraphError("Edge weight must be finite.")

        self.add_vertex(source)
        self.add_vertex(target)

        edge = Edge(source, target, float(weight))
        self.edges.append(edge)
        self.adjacency[source].append((target, float(weight)))

        if not self.directed:
            self.adjacency[target].append((source, float(weight)))

    def validate_vertex(self, vertex: int) -> None:
        if vertex not in self.vertices:
            raise GraphError(f"Unknown vertex: {vertex}")

    def has_negative_edge(self) -> bool:
        return any(edge.weight < 0 for edge in self.edges)

    def neighbors(self, vertex: int):
        self.validate_vertex(vertex)
        return self.adjacency[vertex]


class DisjointSet:
    """Union-Find with path compression and union by size."""

    def __init__(self, vertices):
        self.parent = {v: v for v in vertices}
        self.size = {v: 1 for v in vertices}
        self.components = len(self.parent)

    def find(self, vertex: int) -> int:
        if vertex not in self.parent:
            raise GraphError(f"Unknown vertex: {vertex}")

        if self.parent[vertex] != vertex:
            self.parent[vertex] = self.find(self.parent[vertex])

        return self.parent[vertex]

    def union(self, first: int, second: int) -> bool:
        root_a = self.find(first)
        root_b = self.find(second)

        if root_a == root_b:
            return False

        if self.size[root_a] < self.size[root_b]:
            root_a, root_b = root_b, root_a

        self.parent[root_b] = root_a
        self.size[root_a] += self.size[root_b]
        self.components -= 1
        return True

    def connected(self, first: int, second: int) -> bool:
        return self.find(first) == self.find(second)


def reconstruct_path(
    predecessors: dict[int, Optional[int]],
    source: int,
    target: int
) -> list[int]:
    if target not in predecessors:
        return []

    path = []
    current = target

    while current is not None:
        path.append(current)

        if current == source:
            return path[::-1]

        current = predecessors[current]

    return []


def dijkstra(graph: Graph, source: int) -> dict:
    """Single-source shortest paths for nonnegative edge weights.

    Time: O((V + E) log V) with a binary heap.
    """
    graph.validate_vertex(source)

    if graph.has_negative_edge():
        raise GraphError(
            "Dijkstra cannot process graphs containing negative edges."
        )

    distance = {v: math.inf for v in graph.vertices}
    predecessor = {v: None for v in graph.vertices}
    distance[source] = 0.0

    queue = [(0.0, source)]

    while queue:
        current_distance, vertex = heapq.heappop(queue)

        if current_distance != distance[vertex]:
            continue

        for neighbor, weight in graph.neighbors(vertex):
            candidate = current_distance + weight

            if candidate < distance[neighbor]:
                distance[neighbor] = candidate
                predecessor[neighbor] = vertex
                heapq.heappush(queue, (candidate, neighbor))

    return {
        "algorithm": Algorithm.DIJKSTRA.value,
        "source": source,
        "distances": distance,
        "predecessors": predecessor
    }


def bellman_ford(graph: Graph, source: int) -> dict:
    """Shortest paths with negative edges and negative-cycle detection.

    Time: O(VE).
    A reachable negative cycle makes finite shortest distances undefined.
    """
    graph.validate_vertex(source)

    distance = {v: math.inf for v in graph.vertices}
    predecessor = {v: None for v in graph.vertices}
    distance[source] = 0.0

    directed_edges = []

    for edge in graph.edges:
        directed_edges.append((edge.source, edge.target, edge.weight))

        if not graph.directed:
            directed_edges.append(
                (edge.target, edge.source, edge.weight)
            )

    vertices_count = len(graph.vertices)

    for _ in range(max(0, vertices_count - 1)):
        changed = False

        for source_vertex, target_vertex, weight in directed_edges:
            if distance[source_vertex] == math.inf:
                continue

            candidate = distance[source_vertex] + weight

            if candidate < distance[target_vertex]:
                distance[target_vertex] = candidate
                predecessor[target_vertex] = source_vertex
                changed = True

        if not changed:
            break

    for source_vertex, target_vertex, weight in directed_edges:
        if distance[source_vertex] != math.inf:
            if distance[source_vertex] + weight < distance[target_vertex]:
                raise NegativeCycleError(
                    "A negative-weight cycle is reachable from the source."
                )

    return {
        "algorithm": Algorithm.BELLMAN_FORD.value,
        "source": source,
        "distances": distance,
        "predecessors": predecessor
    }


def floyd_warshall(graph: Graph) -> dict:
    """All-pairs shortest paths.

    Time: O(V^3).
    Space: O(V^2).
    """
    vertices = sorted(graph.vertices)
    distance = {
        u: {v: math.inf for v in vertices}
        for u in vertices
    }

    for vertex in vertices:
        distance[vertex][vertex] = 0.0

    for edge in graph.edges:
        distance[edge.source][edge.target] = min(
            distance[edge.source][edge.target],
            edge.weight
        )

        if not graph.directed:
            distance[edge.target][edge.source] = min(
                distance[edge.target][edge.source],
                edge.weight
            )

    for intermediate in vertices:
        for source in vertices:
            if distance[source][intermediate] == math.inf:
                continue

            for target in vertices:
                candidate = (
                    distance[source][intermediate]
                    + distance[intermediate][target]
                )

                if candidate < distance[source][target]:
                    distance[source][target] = candidate

    negative_vertices = [
        vertex for vertex in vertices
        if distance[vertex][vertex] < 0
    ]

    if negative_vertices:
        raise NegativeCycleError(
            f"Negative cycles detected through vertices: {negative_vertices}"
        )

    return distance


def kruskal(graph: Graph) -> dict:
    """Minimum spanning forest using Kruskal's algorithm.

    Time: O(E log E).
    Works with negative weights and disconnected undirected graphs.
    """
    if graph.directed:
        raise GraphError("MST requires an undirected graph.")

    dsu = DisjointSet(graph.vertices)
    selected = []
    total_weight = 0.0

    for edge in sorted(graph.edges, key=lambda item: item.weight):
        if dsu.union(edge.source, edge.target):
            selected.append(edge)
            total_weight += edge.weight

    return {
        "edges": selected,
        "total_weight": total_weight,
        "components": dsu.components,
        "is_spanning_tree": (
            len(graph.vertices) > 0 and dsu.components == 1
        )
    }


def prim(graph: Graph, start: Optional[int] = None) -> dict:
    """Prim's algorithm, producing a minimum spanning forest.

    Uses a heap and supports negative edge weights.
    """
    if graph.directed:
        raise GraphError("Prim requires an undirected graph.")

    if start is not None:
        graph.validate_vertex(start)

    visited = set()
    selected = []
    total_weight = 0.0

    roots = []

    if start is not None:
        roots.append(start)

    roots.extend(sorted(graph.vertices - set(roots)))

    for root in roots:
        if root in visited:
            continue

        visited.add(root)
        queue = []

        for neighbor, weight in graph.neighbors(root):
            heapq.heappush(queue, (weight, root, neighbor))

        while queue:
            weight, source, target = heapq.heappop(queue)

            if target in visited:
                continue

            visited.add(target)
            selected.append(Edge(source, target, weight))
            total_weight += weight

            for neighbor, next_weight in graph.neighbors(target):
                if neighbor not in visited:
                    heapq.heappush(
                        queue,
                        (next_weight, target, neighbor)
                    )

    return {
        "edges": selected,
        "total_weight": total_weight,
        "components": len(roots) if graph.vertices else 0,
        "is_spanning_tree": (
            bool(graph.vertices)
            and len(selected) == len(graph.vertices) - 1
        )
    }


def connected_components(graph: Graph) -> list[set[int]]:
    """Connected components for undirected graphs using BFS."""
    if graph.directed:
        raise GraphError(
            "Use strongly connected components for directed graphs."
        )

    visited = set()
    components = []

    for start in sorted(graph.vertices):
        if start in visited:
            continue

        component = set()
        queue = deque([start])
        visited.add(start)

        while queue:
            vertex = queue.popleft()
            component.add(vertex)

            for neighbor, _ in graph.neighbors(vertex):
                if neighbor not in visited:
                    visited.add(neighbor)
                    queue.append(neighbor)

        components.append(component)

    return components


def strongly_connected_components(graph: Graph) -> list[set[int]]:
    """Kosaraju's algorithm for directed graphs.

    Time: O(V + E).
    """
    if not graph.directed:
        raise GraphError("This algorithm requires a directed graph.")

    visited = set()
    order = []

    def first_dfs(vertex):
        visited.add(vertex)

        for neighbor, _ in graph.neighbors(vertex):
            if neighbor not in visited:
                first_dfs(neighbor)

        order.append(vertex)

    for vertex in graph.vertices:
        if vertex not in visited:
            first_dfs(vertex)

    reverse_graph = Graph(directed=True)

    for vertex in graph.vertices:
        reverse_graph.add_vertex(vertex)

    for edge in graph.edges:
        reverse_graph.add_edge(
            edge.target,
            edge.source,
            edge.weight
        )

    visited.clear()
    components = []

    def second_dfs(vertex, component):
        visited.add(vertex)
        component.add(vertex)

        for neighbor, _ in reverse_graph.neighbors(vertex):
            if neighbor not in visited:
                second_dfs(neighbor, component)

    for vertex in reversed(order):
        if vertex not in visited:
            component = set()
            second_dfs(vertex, component)
            components.append(component)

    return components


def maximum_spanning_tree(graph: Graph) -> dict:
    """Maximum spanning forest by reversing the edge ordering."""
    if graph.directed:
        raise GraphError("Maximum spanning tree requires an undirected graph.")

    dsu = DisjointSet(graph.vertices)
    selected = []
    total_weight = 0.0

    for edge in sorted(
        graph.edges,
        key=lambda item: item.weight,
        reverse=True
    ):
        if dsu.union(edge.source, edge.target):
            selected.append(edge)
            total_weight += edge.weight

    return {
        "edges": selected,
        "total_weight": total_weight,
        "components": dsu.components
    }


def shortest_path(graph: Graph, source: int, target: int) -> dict:
    graph.validate_vertex(target)

    result = (
        bellman_ford(graph, source)
        if graph.has_negative_edge()
        else dijkstra(graph, source)
    )

    distance = result["distances"][target]

    return {
        "algorithm": result["algorithm"],
        "distance": distance,
        "path": (
            reconstruct_path(
                result["predecessors"], source, target
            )
            if distance != math.inf
            else []
        )
    }


def demonstrate():
    print("\nADVANCED GRAPH ASSESSMENT")
    print("=" * 55)

    graph = Graph(directed=False)

    edges = [
        (1, 2, 4),
        (1, 3, 2),
        (2, 3, 1),
        (2, 4, 5),
        (3, 4, 8),
        (3, 5, 10),
        (4, 5, 2),
        (4, 6, 6),
        (5, 6, 3),
        (7, 8, -2)
    ]

    for source, target, weight in edges:
        graph.add_edge(source, target, weight)

    print("\n1. Connected components")
    print(connected_components(graph))

    print("\n2. Dijkstra shortest paths")
    result = dijkstra(graph, 1)

    for vertex in sorted(graph.vertices):
        print(vertex, result["distances"][vertex])

    print("\n3. Kruskal minimum spanning forest")
    mst = kruskal(graph)

    for edge in mst["edges"]:
        print(edge)

    print("Total weight:", mst["total_weight"])
    print("Components:", mst["components"])

    print("\n4. Prim minimum spanning forest")
    prim_result = prim(graph, 1)
    print("Total weight:", prim_result["total_weight"])

    print("\n5. Maximum spanning forest")
    maximum = maximum_spanning_tree(graph)
    print("Total weight:", maximum["total_weight"])

    print("\n6. Shortest path")
    positive_graph = Graph(directed=True)

    for source, target, weight in [
        (1, 2, 5),
        (1, 3, 2),
        (3, 2, -1),
        (2, 4, 3),
        (3, 4, 10)
    ]:
        positive_graph.add_edge(source, target, weight)

    print(shortest_path(positive_graph, 1, 4))

    print("\n7. All-pairs shortest paths")
    print(floyd_warshall(positive_graph))

    print("\n8. Strongly connected components")
    directed = Graph(directed=True)

    for source, target in [
        (1, 2), (2, 3), (3, 1),
        (3, 4), (4, 5), (5, 4),
        (5, 6)
    ]:
        directed.add_edge(source, target, 1)

    print(strongly_connected_components(directed))


class GraphTests(unittest.TestCase):

    def test_dijkstra(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, 4)
        graph.add_edge(1, 3, 1)
        graph.add_edge(3, 2, 2)

        result = dijkstra(graph, 1)
        self.assertEqual(result["distances"][2], 3)

    def test_negative_edges(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, 4)
        graph.add_edge(1, 3, 5)
        graph.add_edge(3, 2, -4)

        result = bellman_ford(graph, 1)
        self.assertEqual(result["distances"][2], 1)

    def test_negative_cycle(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, 1)
        graph.add_edge(2, 3, -3)
        graph.add_edge(3, 1, 1)

        with self.assertRaises(NegativeCycleError):
            bellman_ford(graph, 1)

    def test_unreachable_vertex(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, 3)
        graph.add_vertex(5)

        result = dijkstra(graph, 1)
        self.assertEqual(result["distances"][5], math.inf)

    def test_kruskal(self):
        graph = Graph()
        graph.add_edge(1, 2, 4)
        graph.add_edge(2, 3, 2)
        graph.add_edge(1, 3, 3)

        result = kruskal(graph)
        self.assertEqual(result["total_weight"], 5)
        self.assertTrue(result["is_spanning_tree"])

    def test_disconnected_mst(self):
        graph = Graph()
        graph.add_edge(1, 2, 3)
        graph.add_vertex(4)

        result = kruskal(graph)
        self.assertEqual(result["components"], 2)
        self.assertFalse(result["is_spanning_tree"])

    def test_dijkstra_rejects_negative(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, -1)

        with self.assertRaises(GraphError):
            dijkstra(graph, 1)

    def test_path(self):
        graph = Graph(directed=True)
        graph.add_edge(1, 2, 2)
        graph.add_edge(2, 3, 3)

        result = shortest_path(graph, 1, 3)
        self.assertEqual(result["path"], [1, 2, 3])
        self.assertEqual(result["distance"], 5)


if __name__ == "__main__":
    demonstrate()

    print("\nRUNNING AUTOMATED TESTS")
    unittest.main(argv=["graph_assessment"], exit=False)
