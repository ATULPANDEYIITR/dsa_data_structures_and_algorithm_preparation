from __future__ import annotations

import heapq
import json
import logging
import math
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Iterable


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("minimum_spanning_tree")


@dataclass(frozen=True)
class Edge:
    u: str
    v: str
    weight: float

    def __post_init__(self) -> None:
        if not self.u or not self.v:
            raise ValueError("Vertex names cannot be empty.")
        if self.u == self.v:
            raise ValueError("Self-loops are not valid MST candidates.")
        if not math.isfinite(self.weight):
            raise ValueError("Edge weight must be finite.")


class DisjointSet:
    """Union-Find with path compression and union by rank."""

    def __init__(self, vertices: Iterable[str]):
        self.parent = {v: v for v in vertices}
        self.rank = {v: 0 for v in vertices}
        self.components = len(self.parent)

    def find(self, vertex: str) -> str:
        if vertex not in self.parent:
            raise KeyError(f"Unknown vertex: {vertex}")

        if self.parent[vertex] != vertex:
            self.parent[vertex] = self.find(self.parent[vertex])

        return self.parent[vertex]

    def union(self, a: str, b: str) -> bool:
        root_a = self.find(a)
        root_b = self.find(b)

        if root_a == root_b:
            return False

        if self.rank[root_a] < self.rank[root_b]:
            root_a, root_b = root_b, root_a

        self.parent[root_b] = root_a

        if self.rank[root_a] == self.rank[root_b]:
            self.rank[root_a] += 1

        self.components -= 1
        return True


class WeightedGraph:
    """Undirected weighted graph supporting Kruskal and Prim."""

    def __init__(self):
        self.vertices: set[str] = set()
        self.edges: list[Edge] = []
        self.adjacency: dict[str, list[tuple[str, float]]] = {}

    def add_vertex(self, vertex: str) -> None:
        if not isinstance(vertex, str) or not vertex.strip():
            raise ValueError("Vertex must be a non-empty string.")

        self.vertices.add(vertex)
        self.adjacency.setdefault(vertex, [])

    def add_edge(self, u: str, v: str, weight: float) -> None:
        if not math.isfinite(weight):
            raise ValueError("Weight must be finite.")

        self.add_vertex(u)
        self.add_vertex(v)

        edge = Edge(u, v, float(weight))
        self.edges.append(edge)

        self.adjacency[u].append((v, edge.weight))
        self.adjacency[v].append((u, edge.weight))

    def validate_connectivity(self) -> bool:
        if not self.vertices:
            return True

        visited = set()
        stack = [next(iter(self.vertices))]

        while stack:
            current = stack.pop()

            if current in visited:
                continue

            visited.add(current)

            for neighbor, _ in self.adjacency[current]:
                if neighbor not in visited:
                    stack.append(neighbor)

        return len(visited) == len(self.vertices)

    def kruskal(self) -> dict:
        """Return an MST using globally sorted edges."""

        if not self.vertices:
            return {
                "algorithm": "Kruskal",
                "edges": [],
                "total_weight": 0,
                "connected": True
            }

        dsu = DisjointSet(self.vertices)
        selected = []
        total_weight = 0.0

        for edge in sorted(
            self.edges,
            key=lambda e: (e.weight, e.u, e.v)
        ):
            if dsu.union(edge.u, edge.v):
                selected.append(edge)
                total_weight += edge.weight

                if len(selected) == len(self.vertices) - 1:
                    break

        connected = len(selected) == len(self.vertices) - 1

        return {
            "algorithm": "Kruskal",
            "edges": [asdict(edge) for edge in selected],
            "total_weight": total_weight,
            "connected": connected,
            "components": dsu.components
        }

    def prim(self, start: str | None = None) -> dict:
        """Return an MST using a priority queue."""

        if not self.vertices:
            return {
                "algorithm": "Prim",
                "edges": [],
                "total_weight": 0,
                "connected": True
            }

        if start is None:
            start = min(self.vertices)

        if start not in self.vertices:
            raise ValueError(f"Unknown starting vertex: {start}")

        visited = {start}
        selected = []
        total_weight = 0.0

        heap = []

        for neighbor, weight in self.adjacency[start]:
            heapq.heappush(
                heap,
                (weight, start, neighbor)
            )

        while heap and len(visited) < len(self.vertices):
            weight, u, v = heapq.heappop(heap)

            if v in visited:
                continue

            visited.add(v)
            selected.append(Edge(u, v, weight))
            total_weight += weight

            for neighbor, next_weight in self.adjacency[v]:
                if neighbor not in visited:
                    heapq.heappush(
                        heap,
                        (next_weight, v, neighbor)
                    )

        connected = len(visited) == len(self.vertices)

        return {
            "algorithm": "Prim",
            "edges": [asdict(edge) for edge in selected],
            "total_weight": total_weight,
            "connected": connected,
            "visited_vertices": sorted(visited)
        }

    def cut_crossing_edges(
        self,
        cut_a: set[str],
        cut_b: set[str]
    ) -> list[Edge]:
        """Find edges crossing a specified vertex cut."""

        if cut_a & cut_b:
            raise ValueError("Cut partitions must be disjoint.")

        if cut_a | cut_b != self.vertices:
            raise ValueError("Cut must partition all graph vertices.")

        return [
            edge for edge in self.edges
            if (
                edge.u in cut_a and edge.v in cut_b
            ) or (
                edge.u in cut_b and edge.v in cut_a
            )
        ]

    def save_result(
        self,
        result: dict,
        filename: str = "mst_result.json"
    ) -> None:
        """Write results atomically to prevent partial output."""

        destination = Path(filename)
        temporary = destination.with_suffix(
            destination.suffix + ".tmp"
        )

        try:
            temporary.write_text(
                json.dumps(result, indent=4),
                encoding="utf-8"
            )
            temporary.replace(destination)
        except OSError:
            temporary.unlink(missing_ok=True)
            raise


def build_network() -> WeightedGraph:
    """
    Model a communication network connecting six data centers.
    Edge weights represent estimated installation costs.
    """

    graph = WeightedGraph()

    connections = [
        ("A", "B", 4),
        ("A", "C", 3),
        ("B", "C", 1),
        ("B", "D", 2),
        ("C", "D", 4),
        ("C", "E", 5),
        ("D", "E", 2),
        ("D", "F", 3),
        ("E", "F", 1),
        ("B", "F", 7)
    ]

    for u, v, weight in connections:
        graph.add_edge(u, v, weight)

    return graph


def verify_mst(
    graph: WeightedGraph,
    result: dict
) -> None:
    """Check spanning-tree structural properties."""

    if not result["connected"]:
        raise ValueError("Graph does not have a spanning tree.")

    selected = result["edges"]

    if len(selected) != len(graph.vertices) - 1:
        raise AssertionError("MST must contain V-1 edges.")

    dsu = DisjointSet(graph.vertices)

    for edge in selected:
        if not dsu.union(edge["u"], edge["v"]):
            raise AssertionError("Selected edges contain a cycle.")

    if dsu.components != 1:
        raise AssertionError("Selected edges are not connected.")


def main() -> None:
    graph = build_network()

    print("MINIMUM SPANNING TREE")
    print("=" * 50)
    print(f"Vertices: {sorted(graph.vertices)}")
    print(f"Edges: {len(graph.edges)}")
    print(f"Connected: {graph.validate_connectivity()}")

    kruskal_result = graph.kruskal()
    prim_result = graph.prim(start="A")

    verify_mst(graph, kruskal_result)
    verify_mst(graph, prim_result)

    print("\nKRUSKAL ALGORITHM")

    for edge in kruskal_result["edges"]:
        print(
            f'{edge["u"]} -- {edge["v"]}: '
            f'{edge["weight"]}'
        )

    print(
        f'Total cost: {kruskal_result["total_weight"]}'
    )

    print("\nPRIM ALGORITHM")

    for edge in prim_result["edges"]:
        print(
            f'{edge["u"]} -- {edge["v"]}: '
            f'{edge["weight"]}'
        )

    print(f'Total cost: {prim_result["total_weight"]}')

    if not math.isclose(
        kruskal_result["total_weight"],
        prim_result["total_weight"]
    ):
        raise AssertionError("MST algorithms disagree.")

    print("\nCUT PROPERTY")

    crossing = graph.cut_crossing_edges(
        {"A", "B", "C"},
        {"D", "E", "F"}
    )

    minimum = min(crossing, key=lambda edge: edge.weight)

    for edge in crossing:
        print(f"{edge.u} -- {edge.v}: {edge.weight}")

    print(
        f"Minimum crossing edge: "
        f"{minimum.u} -- {minimum.v} "
        f"({minimum.weight})"
    )

    graph.save_result(kruskal_result)
    print("\nResult saved to mst_result.json")

    # Disconnected graph demonstrates failure handling.
    disconnected = WeightedGraph()
    disconnected.add_edge("X", "Y", 5)
    disconnected.add_vertex("Z")

    disconnected_result = disconnected.kruskal()

    assert not disconnected_result["connected"]
    print("\nDisconnected graph correctly detected.")

    # Empty graph and isolated vertex are valid edge cases.
    empty = WeightedGraph()
    assert empty.kruskal()["connected"]

    isolated = WeightedGraph()
    isolated.add_vertex("P")
    assert isolated.kruskal()["connected"]

    print("All structural assertions passed.")


if __name__ == "__main__":
    main()
