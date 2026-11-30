#!/usr/bin/env python3
"""
Prim's Algorithm: Minimum Spanning Tree (MST)

Features:
- Weighted undirected graph representation
- Prim's algorithm using a priority queue (min-heap)
- Minimum Spanning Tree construction
- Total MST cost calculation
- Disconnected graph detection
- Input validation and deterministic edge selection
- Complexity: O((V + E) log V)
"""

from dataclasses import dataclass
from heapq import heappop, heappush
from typing import Dict, List, Tuple, Hashable, Optional


Vertex = Hashable


@dataclass(frozen=True)
class Edge:
    source: Vertex
    destination: Vertex
    weight: float


@dataclass
class MSTResult:
    edges: List[Edge]
    total_cost: float
    vertices: int

    def display(self) -> None:
        print("\nMinimum Spanning Tree")
        print("-" * 45)

        for index, edge in enumerate(self.edges, start=1):
            print(
                f"{index}. {edge.source} -- "
                f"{edge.destination} : {edge.weight}"
            )

        print("-" * 45)
        print(f"Vertices       : {self.vertices}")
        print(f"Selected edges : {len(self.edges)}")
        print(f"Total MST cost : {self.total_cost}")


class WeightedGraph:
    """Undirected weighted graph using adjacency lists."""

    def __init__(self):
        self.adjacency: Dict[Vertex, List[Tuple[Vertex, float]]] = {}

    def add_vertex(self, vertex: Vertex) -> None:
        if vertex is None:
            raise ValueError("Vertex cannot be None.")

        try:
            hash(vertex)
        except TypeError as exc:
            raise ValueError("Vertex must be hashable.") from exc

        self.adjacency.setdefault(vertex, [])

    def add_edge(
        self,
        source: Vertex,
        destination: Vertex,
        weight: float
    ) -> None:
        if source == destination:
            raise ValueError("Self-loops are not allowed.")

        if isinstance(weight, bool) or not isinstance(weight, (int, float)):
            raise ValueError("Edge weight must be numeric.")

        if weight != weight or weight in (float("inf"), float("-inf")):
            raise ValueError("Edge weight must be finite.")

        self.add_vertex(source)
        self.add_vertex(destination)

        # Store the edge in both directions.
        self.adjacency[source].append((destination, float(weight)))
        self.adjacency[destination].append((source, float(weight)))

    def vertices(self):
        return list(self.adjacency.keys())

    def prim(self, start: Optional[Vertex] = None) -> MSTResult:
        """
        Construct an MST using a priority queue.

        Each heap entry contains:
        (weight, source, destination)

        A sequence number avoids requiring vertices to be comparable.
        """

        if not self.adjacency:
            return MSTResult([], 0.0, 0)

        vertices = self.vertices()

        if start is None:
            start = vertices[0]

        if start not in self.adjacency:
            raise ValueError(f"Starting vertex {start!r} does not exist.")

        visited = {start}
        priority_queue = []
        sequence = 0

        mst_edges = []
        total_cost = 0.0

        def add_candidates(vertex):
            nonlocal sequence

            for neighbor, weight in self.adjacency[vertex]:
                if neighbor not in visited:
                    heappush(
                        priority_queue,
                        (weight, sequence, vertex, neighbor)
                    )
                    sequence += 1

        add_candidates(start)

        while priority_queue and len(visited) < len(vertices):
            weight, _, source, destination = heappop(priority_queue)

            # Ignore stale entries whose destination is already visited.
            if destination in visited:
                continue

            visited.add(destination)

            mst_edges.append(
                Edge(source, destination, weight)
            )

            total_cost += weight

            add_candidates(destination)

        # An MST of a connected graph contains exactly V - 1 edges.
        if len(mst_edges) != len(vertices) - 1:
            unreachable = set(vertices) - visited
            raise ValueError(
                f"Graph is disconnected. Unreachable vertices: "
                f"{unreachable}"
            )

        return MSTResult(
            edges=mst_edges,
            total_cost=total_cost,
            vertices=len(vertices)
        )


def demonstrate_prim():
    graph = WeightedGraph()

    edges = [
        ("A", "B", 2),
        ("A", "C", 3),
        ("B", "C", 1),
        ("B", "D", 4),
        ("C", "D", 5),
        ("C", "E", 6),
        ("D", "E", 2),
        ("D", "F", 3),
        ("E", "F", 1),
    ]

    for source, destination, weight in edges:
        graph.add_edge(source, destination, weight)

    print("PRIM'S MINIMUM SPANNING TREE")
    print("=" * 45)

    result = graph.prim(start="A")
    result.display()

    # Verify the expected number of MST edges.
    assert len(result.edges) == len(graph.vertices()) - 1

    # Verify the expected minimum total cost.
    assert result.total_cost == 9.0

    print("\nAll verification checks passed.")

    # Demonstrate disconnected graph detection.
    disconnected = WeightedGraph()
    disconnected.add_edge("X", "Y", 5)
    disconnected.add_edge("P", "Q", 7)

    print("\nDisconnected graph test:")

    try:
        disconnected.prim("X")
    except ValueError as error:
        print(f"Expected error: {error}")


if __name__ == "__main__":
    demonstrate_prim()
