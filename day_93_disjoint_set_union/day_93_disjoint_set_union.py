from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable
from collections import defaultdict
import random


class DisjointSetUnion:
    """Disjoint Set Union with path compression and union by size."""

    def __init__(self, elements: Iterable[int] = ()):
        self.parent: dict[int, int] = {}
        self.size: dict[int, int] = {}
        self.components = 0

        for element in elements:
            self.make_set(element)

    def make_set(self, x: int) -> None:
        """Create a singleton set. Existing elements are unchanged."""
        if not isinstance(x, int) or isinstance(x, bool):
            raise TypeError("Elements must be integers.")

        if x not in self.parent:
            self.parent[x] = x
            self.size[x] = 1
            self.components += 1

    def find(self, x: int) -> int:
        """Find representative using iterative path compression."""
        if x not in self.parent:
            raise KeyError(f"Element {x} does not exist.")

        root = x

        while root != self.parent[root]:
            root = self.parent[root]

        # Compress the entire traversed path.
        while x != root:
            next_node = self.parent[x]
            self.parent[x] = root
            x = next_node

        return root

    def union(self, a: int, b: int) -> bool:
        """Merge two sets using union by size."""
        root_a = self.find(a)
        root_b = self.find(b)

        if root_a == root_b:
            return False

        if self.size[root_a] < self.size[root_b]:
            root_a, root_b = root_b, root_a

        self.parent[root_b] = root_a
        self.size[root_a] += self.size[root_b]
        del self.size[root_b]

        self.components -= 1
        return True

    def connected(self, a: int, b: int) -> bool:
        return self.find(a) == self.find(b)

    def component_size(self, x: int) -> int:
        return self.size[self.find(x)]

    def groups(self) -> dict[int, list[int]]:
        result = defaultdict(list)

        for element in self.parent:
            result[self.find(element)].append(element)

        return dict(result)

    def __len__(self) -> int:
        return len(self.parent)


@dataclass(frozen=True)
class Edge:
    source: int
    target: int
    weight: float = 1.0


class GraphAlgorithms:
    """Graph algorithms using Disjoint Set Union."""

    @staticmethod
    def connected_components(
        vertices: Iterable[int],
        edges: Iterable[Edge]
    ) -> dict[int, list[int]]:

        dsu = DisjointSetUnion(vertices)

        for edge in edges:
            dsu.union(edge.source, edge.target)

        return dsu.groups()

    @staticmethod
    def has_cycle(
        vertices: Iterable[int],
        edges: Iterable[Edge]
    ) -> bool:
        """Detect cycles in an undirected graph."""
        dsu = DisjointSetUnion(vertices)

        for edge in edges:
            if not dsu.union(edge.source, edge.target):
                return True

        return False

    @staticmethod
    def kruskal(
        vertices: Iterable[int],
        edges: Iterable[Edge]
    ) -> tuple[list[Edge], float]:

        vertices = list(vertices)
        dsu = DisjointSetUnion(vertices)

        if not vertices:
            return [], 0.0

        if len(set(vertices)) != len(vertices):
            raise ValueError("Duplicate vertices are not allowed.")

        for edge in edges:
            if edge.source not in dsu.parent:
                raise ValueError(f"Unknown vertex: {edge.source}")
            if edge.target not in dsu.parent:
                raise ValueError(f"Unknown vertex: {edge.target}")
            if edge.weight != edge.weight or abs(edge.weight) == float("inf"):
                raise ValueError("Edge weights must be finite.")

        minimum_spanning_tree = []
        total_weight = 0.0

        # Sorting costs O(E log E).
        for edge in sorted(edges, key=lambda item: item.weight):
            if dsu.union(edge.source, edge.target):
                minimum_spanning_tree.append(edge)
                total_weight += edge.weight

                if len(minimum_spanning_tree) == len(vertices) - 1:
                    break

        return minimum_spanning_tree, total_weight

    @staticmethod
    def redundant_connections(
        edges: Iterable[Edge]
    ) -> list[Edge]:
        """Return edges that connect already-connected vertices."""
        vertices = set()

        for edge in edges:
            vertices.add(edge.source)
            vertices.add(edge.target)

        dsu = DisjointSetUnion(vertices)
        redundant = []

        for edge in edges:
            if not dsu.union(edge.source, edge.target):
                redundant.append(edge)

        return redundant


def demonstrate_basic_operations() -> None:
    print("\n=== BASIC DSU OPERATIONS ===")

    dsu = DisjointSetUnion([1, 2, 3, 4, 5, 6])

    print("Initial components:", dsu.components)

    operations = [
        (1, 2),
        (2, 3),
        (4, 5),
        (3, 5),
    ]

    for a, b in operations:
        print(f"Union({a}, {b}):", dsu.union(a, b))

    print("Connected(1, 5):", dsu.connected(1, 5))
    print("Connected(1, 6):", dsu.connected(1, 6))
    print("Size of component containing 1:", dsu.component_size(1))
    print("Number of components:", dsu.components)
    print("Groups:", dsu.groups())

    print("Repeated union:", dsu.union(1, 5))

    dsu.make_set(7)
    print("After MakeSet(7):", dsu.groups())


def demonstrate_graph_algorithms() -> None:
    print("\n=== CONNECTED COMPONENTS ===")

    vertices = list(range(1, 9))

    edges = [
        Edge(1, 2),
        Edge(2, 3),
        Edge(4, 5),
        Edge(5, 6),
        Edge(7, 8),
    ]

    components = GraphAlgorithms.connected_components(
        vertices, edges
    )

    for index, group in enumerate(components.values(), 1):
        print(f"Component {index}: {sorted(group)}")

    print("\n=== CYCLE DETECTION ===")

    cyclic_edges = [
        Edge(1, 2),
        Edge(2, 3),
        Edge(3, 4),
        Edge(4, 1),
    ]

    acyclic_edges = [
        Edge(1, 2),
        Edge(2, 3),
        Edge(3, 4),
    ]

    print(
        "Cyclic graph:",
        GraphAlgorithms.has_cycle([1, 2, 3, 4], cyclic_edges)
    )

    print(
        "Acyclic graph:",
        GraphAlgorithms.has_cycle([1, 2, 3, 4], acyclic_edges)
    )

    print("\n=== KRUSKAL MINIMUM SPANNING TREE ===")

    weighted_edges = [
        Edge(1, 2, 4),
        Edge(1, 3, 3),
        Edge(2, 3, 2),
        Edge(2, 4, 5),
        Edge(3, 4, 7),
        Edge(3, 5, 6),
        Edge(4, 5, 1),
    ]

    mst, total = GraphAlgorithms.kruskal(
        [1, 2, 3, 4, 5],
        weighted_edges
    )

    for edge in mst:
        print(
            f"{edge.source} -- {edge.target}: {edge.weight}"
        )

    print("Minimum spanning tree weight:", total)

    print("\n=== REDUNDANT CONNECTIONS ===")

    redundant = GraphAlgorithms.redundant_connections([
        Edge(1, 2),
        Edge(2, 3),
        Edge(3, 4),
        Edge(1, 4),
        Edge(4, 5),
    ])

    for edge in redundant:
        print(f"Redundant edge: {edge.source} -- {edge.target}")


def randomized_validation() -> None:
    print("\n=== RANDOMIZED VALIDATION ===")

    random.seed(42)

    count = 100
    dsu = DisjointSetUnion(range(count))

    successful_unions = 0

    for _ in range(300):
        a = random.randrange(count)
        b = random.randrange(count)

        if dsu.union(a, b):
            successful_unions += 1

    assert dsu.components == count - successful_unions

    for group in dsu.groups().values():
        representative = dsu.find(group[0])

        for element in group:
            assert dsu.find(element) == representative

    print("Elements:", count)
    print("Successful unions:", successful_unions)
    print("Remaining components:", dsu.components)
    print("All connectivity assertions passed.")


def demonstrate_edge_cases() -> None:
    print("\n=== EDGE CASES ===")

    dsu = DisjointSetUnion()

    dsu.make_set(10)
    dsu.make_set(10)

    print("Duplicate MakeSet:", len(dsu))
    print("Self union:", dsu.union(10, 10))
    print("Singleton component size:", dsu.component_size(10))

    try:
        dsu.find(999)
    except KeyError as error:
        print("Missing element handled:", error)

    try:
        dsu.make_set(True)
    except TypeError as error:
        print("Invalid element handled:", error)

    mst, weight = GraphAlgorithms.kruskal([], [])
    print("Empty graph MST:", mst, weight)

    disconnected_mst, weight = GraphAlgorithms.kruskal(
        [1, 2, 3],
        [Edge(1, 2, 5)]
    )

    print("Disconnected graph MST:", disconnected_mst)
    print("Forest weight:", weight)


def main() -> None:
    demonstrate_basic_operations()
    demonstrate_graph_algorithms()
    randomized_validation()
    demonstrate_edge_cases()


if __name__ == "__main__":
    main()
