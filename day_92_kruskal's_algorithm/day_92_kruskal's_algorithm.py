from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Iterable
import logging
import math
import unittest


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("kruskal")


class GraphError(Exception):
    """Base exception for graph operations."""


class InvalidGraphError(GraphError):
    """Raised when graph input violates structural constraints."""


class DisconnectedGraphError(GraphError):
    """Raised when a spanning tree is required but unavailable."""


class EdgeDecision(Enum):
    SELECTED = "selected"
    CYCLE_REJECTED = "cycle_rejected"


@dataclass(frozen=True)
class Edge:
    source: str
    target: str
    weight: float

    def __post_init__(self):
        if not isinstance(self.source, str) or not self.source.strip():
            raise InvalidGraphError("Source vertex must be a non-empty string.")

        if not isinstance(self.target, str) or not self.target.strip():
            raise InvalidGraphError("Target vertex must be a non-empty string.")

        if self.source == self.target:
            raise InvalidGraphError("Self-loops are not allowed.")

        if isinstance(self.weight, bool) or not isinstance(self.weight, (int, float)):
            raise InvalidGraphError("Edge weight must be numeric.")

        if not math.isfinite(self.weight):
            raise InvalidGraphError("Edge weight must be finite.")


@dataclass(frozen=True)
class EdgeResult:
    edge: Edge
    decision: EdgeDecision
    components_remaining: int


@dataclass
class MSTResult:
    vertices: tuple[str, ...]
    selected_edges: list[Edge]
    total_weight: float
    components: int
    decisions: list[EdgeResult]

    @property
    def is_spanning_tree(self) -> bool:
        return len(self.vertices) == 0 or self.components == 1

    @property
    def is_connected(self) -> bool:
        return self.is_spanning_tree

    def display(self):
        print("\nKRUSKAL MINIMUM SPANNING TREE")
        print("-" * 55)

        for index, edge in enumerate(self.selected_edges, 1):
            print(
                f"{index}. {edge.source} -- {edge.target} "
                f"(weight={edge.weight})"
            )

        print("-" * 55)
        print(f"Vertices: {len(self.vertices)}")
        print(f"Selected edges: {len(self.selected_edges)}")
        print(f"Total weight: {self.total_weight}")
        print(f"Remaining components: {self.components}")
        print(f"Spanning tree: {self.is_spanning_tree}")

        print("\nEdge processing:")
        for result in self.decisions:
            print(
                f"{result.edge.source}-{result.edge.target} "
                f"[{result.edge.weight}] -> "
                f"{result.decision.value}"
            )


class DisjointSetUnion:
    """
    Disjoint Set Union (DSU).

    find():
        Uses path compression.

    union():
        Uses union by rank.

    Amortized complexity:
        O(alpha(n)) per operation.
    """

    def __init__(self, elements: Iterable[str]):
        elements = list(elements)

        if len(elements) != len(set(elements)):
            raise InvalidGraphError("Duplicate DSU elements.")

        self.parent = {element: element for element in elements}
        self.rank = {element: 0 for element in elements}
        self.components = len(elements)

    def find(self, element: str) -> str:
        if element not in self.parent:
            raise InvalidGraphError(f"Unknown vertex: {element}")

        # Iterative path compression avoids recursion-depth problems.
        root = element

        while self.parent[root] != root:
            root = self.parent[root]

        while self.parent[element] != element:
            next_element = self.parent[element]
            self.parent[element] = root
            element = next_element

        return root

    def union(self, first: str, second: str) -> bool:
        root_first = self.find(first)
        root_second = self.find(second)

        if root_first == root_second:
            return False

        # Attach the shallower tree to the deeper tree.
        if self.rank[root_first] < self.rank[root_second]:
            root_first, root_second = root_second, root_first

        self.parent[root_second] = root_first

        if self.rank[root_first] == self.rank[root_second]:
            self.rank[root_first] += 1

        self.components -= 1
        return True

    def connected(self, first: str, second: str) -> bool:
        return self.find(first) == self.find(second)


class WeightedUndirectedGraph:
    """Undirected weighted graph for minimum spanning tree computation."""

    def __init__(self):
        self.vertices: set[str] = set()
        self.edges: list[Edge] = []

    def add_vertex(self, vertex: str):
        if not isinstance(vertex, str) or not vertex.strip():
            raise InvalidGraphError("Vertex must be a non-empty string.")

        self.vertices.add(vertex)

    def add_edge(self, source: str, target: str, weight: float):
        edge = Edge(source, target, weight)

        self.vertices.add(source)
        self.vertices.add(target)

        self.edges.append(edge)

    def load_edges(self, edges: Iterable[tuple[str, str, float]]):
        for source, target, weight in edges:
            self.add_edge(source, target, weight)

    def kruskal(self, require_connected: bool = True) -> MSTResult:
        """
        Construct an MST or minimum spanning forest.

        Sorting: O(E log E)
        DSU processing: O(E alpha(V))
        Total: O(E log E)
        """

        vertices = tuple(sorted(self.vertices))

        if not vertices:
            return MSTResult(
                vertices=(),
                selected_edges=[],
                total_weight=0,
                components=0,
                decisions=[]
            )

        dsu = DisjointSetUnion(vertices)

        # Deterministic tie-breaking:
        # weight, source, target.
        sorted_edges = sorted(
            self.edges,
            key=lambda edge: (
                edge.weight,
                min(edge.source, edge.target),
                max(edge.source, edge.target)
            )
        )

        selected = []
        decisions = []
        total_weight = 0.0

        for edge in sorted_edges:
            merged = dsu.union(edge.source, edge.target)

            if merged:
                selected.append(edge)
                total_weight += edge.weight
                decision = EdgeDecision.SELECTED

                logger.debug(
                    "Selected edge %s-%s (%s)",
                    edge.source,
                    edge.target,
                    edge.weight
                )
            else:
                decision = EdgeDecision.CYCLE_REJECTED

                logger.debug(
                    "Rejected cycle-forming edge %s-%s",
                    edge.source,
                    edge.target
                )

            decisions.append(
                EdgeResult(
                    edge=edge,
                    decision=decision,
                    components_remaining=dsu.components
                )
            )

            # A spanning tree contains exactly V-1 edges.
            if len(selected) == len(vertices) - 1:
                break

        result = MSTResult(
            vertices=vertices,
            selected_edges=selected,
            total_weight=total_weight,
            components=dsu.components,
            decisions=decisions
        )

        if require_connected and not result.is_spanning_tree:
            raise DisconnectedGraphError(
                f"Graph is disconnected. "
                f"Minimum spanning forest has "
                f"{result.components} components."
            )

        return result


def demonstrate_dsu():
    print("\nDISJOINT SET UNION DEMONSTRATION")

    dsu = DisjointSetUnion(["A", "B", "C", "D"])

    print("Union A-B:", dsu.union("A", "B"))
    print("Union B-C:", dsu.union("B", "C"))
    print("Union A-C:", dsu.union("A", "C"))
    print("A and C connected:", dsu.connected("A", "C"))
    print("Components remaining:", dsu.components)


def demonstrate_basic_graph():
    graph = WeightedUndirectedGraph()

    graph.load_edges([
        ("A", "B", 4),
        ("A", "C", 3),
        ("B", "C", 1),
        ("B", "D", 2),
        ("C", "D", 4),
        ("C", "E", 5),
        ("D", "E", 2),
        ("D", "F", 6),
        ("E", "F", 3),
    ])

    result = graph.kruskal()
    result.display()

    assert len(result.selected_edges) == len(graph.vertices) - 1
    assert result.total_weight == 11

    return result


def demonstrate_negative_weights():
    graph = WeightedUndirectedGraph()

    graph.load_edges([
        ("P", "Q", -5),
        ("Q", "R", 2),
        ("P", "R", 4),
        ("R", "S", -1),
        ("Q", "S", 3)
    ])

    result = graph.kruskal()

    print("\nNEGATIVE WEIGHT GRAPH")
    result.display()

    assert result.total_weight == -4


def demonstrate_disconnected_graph():
    graph = WeightedUndirectedGraph()

    graph.load_edges([
        ("A", "B", 2),
        ("B", "C", 3),
        ("X", "Y", 1)
    ])

    print("\nDISCONNECTED GRAPH")

    forest = graph.kruskal(require_connected=False)
    forest.display()

    try:
        graph.kruskal(require_connected=True)
    except DisconnectedGraphError as error:
        print("Expected failure:", error)


def demonstrate_edge_cases():
    print("\nEDGE CASES")

    # Empty graph.
    empty = WeightedUndirectedGraph()
    assert empty.kruskal().total_weight == 0

    # Single vertex.
    single = WeightedUndirectedGraph()
    single.add_vertex("A")
    assert single.kruskal().is_spanning_tree

    # Parallel edges.
    parallel = WeightedUndirectedGraph()
    parallel.load_edges([
        ("A", "B", 10),
        ("A", "B", 2),
        ("B", "C", 3)
    ])

    result = parallel.kruskal()
    assert result.total_weight == 5

    # Negative weights are valid.
    negative = WeightedUndirectedGraph()
    negative.load_edges([
        ("A", "B", -10),
        ("B", "C", -5)
    ])

    assert negative.kruskal().total_weight == -15

    # Self-loops are invalid.
    try:
        Edge("A", "A", 5)
        raise AssertionError("Self-loop should have failed.")
    except InvalidGraphError:
        pass

    # Infinite weights are invalid.
    try:
        Edge("A", "B", float("inf"))
        raise AssertionError("Infinite weight should have failed.")
    except InvalidGraphError:
        pass

    print("All edge-case checks passed.")


class KruskalTests(unittest.TestCase):

    def test_basic_mst(self):
        graph = WeightedUndirectedGraph()
        graph.load_edges([
            ("A", "B", 4),
            ("A", "C", 3),
            ("B", "C", 1),
            ("B", "D", 2),
            ("C", "D", 4)
        ])

        result = graph.kruskal()
        self.assertEqual(result.total_weight, 6)
        self.assertEqual(len(result.selected_edges), 3)

    def test_disconnected_forest(self):
        graph = WeightedUndirectedGraph()
        graph.load_edges([
            ("A", "B", 1),
            ("C", "D", 2)
        ])

        result = graph.kruskal(require_connected=False)
        self.assertEqual(result.components, 2)

    def test_disconnected_rejection(self):
        graph = WeightedUndirectedGraph()
        graph.load_edges([("A", "B", 1), ("C", "D", 2)])

        with self.assertRaises(DisconnectedGraphError):
            graph.kruskal()

    def test_negative_weights(self):
        graph = WeightedUndirectedGraph()
        graph.load_edges([
            ("A", "B", -3),
            ("B", "C", -2),
            ("A", "C", 5)
        ])

        self.assertEqual(graph.kruskal().total_weight, -5)

    def test_parallel_edges(self):
        graph = WeightedUndirectedGraph()
        graph.load_edges([
            ("A", "B", 8),
            ("A", "B", 2)
        ])

        self.assertEqual(graph.kruskal().total_weight, 2)


def run_tests():
    print("\nUNIT TESTS")
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(KruskalTests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)

    if not result.wasSuccessful():
        raise SystemExit(1)


def main():
    demonstrate_dsu()
    demonstrate_basic_graph()
    demonstrate_negative_weights()
    demonstrate_disconnected_graph()
    demonstrate_edge_cases()
    run_tests()


if __name__ == "__main__":
    main()
