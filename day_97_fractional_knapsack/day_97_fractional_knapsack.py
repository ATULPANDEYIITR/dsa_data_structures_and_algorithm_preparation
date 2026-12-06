#!/usr/bin/env python3
"""
Fractional Knapsack and 0/1 Knapsack

Demonstrates:
- Value-to-weight ratio
- Greedy ordering
- Fractional item selection
- Capacity management
- Fractional knapsack optimization
- 0/1 knapsack dynamic programming
- Comparison of both algorithms
- Input validation and JSON reporting

Python 3.10+
"""

from dataclasses import dataclass, asdict
from typing import List, Dict, Any
from enum import Enum
import json
import math
from pathlib import Path


class KnapsackError(Exception):
    """Base exception for knapsack operations."""


class ValidationError(KnapsackError):
    """Raised when input data is invalid."""


class KnapsackMode(Enum):
    FRACTIONAL = "fractional"
    ZERO_ONE = "0/1"


@dataclass(frozen=True)
class Item:
    item_id: str
    name: str
    value: float
    weight: float

    def __post_init__(self):
        if not self.item_id.strip():
            raise ValidationError("Item ID cannot be empty.")
        if not self.name.strip():
            raise ValidationError("Item name cannot be empty.")
        if not math.isfinite(self.value) or self.value <= 0:
            raise ValidationError("Item value must be finite and positive.")
        if not math.isfinite(self.weight) or self.weight <= 0:
            raise ValidationError("Item weight must be finite and positive.")

    @property
    def ratio(self) -> float:
        return self.value / self.weight


@dataclass
class Selection:
    item_id: str
    name: str
    original_weight: float
    selected_weight: float
    fraction: float
    value: float
    ratio: float


@dataclass
class KnapsackResult:
    mode: str
    capacity: float
    total_weight: float
    total_value: float
    remaining_capacity: float
    selections: List[Selection]
    algorithm: str

    def to_dict(self) -> Dict[str, Any]:
        return {
            "mode": self.mode,
            "algorithm": self.algorithm,
            "capacity": round(self.capacity, 6),
            "total_weight": round(self.total_weight, 6),
            "total_value": round(self.total_value, 6),
            "remaining_capacity": round(self.remaining_capacity, 6),
            "selections": [
                asdict(selection) for selection in self.selections
            ],
        }


def validate_items(items: List[Item]) -> None:
    if not items:
        raise ValidationError("At least one item is required.")

    identifiers = [item.item_id for item in items]

    if len(identifiers) != len(set(identifiers)):
        raise ValidationError("Item IDs must be unique.")

    if not all(isinstance(item, Item) for item in items):
        raise ValidationError("Every entry must be an Item.")


def validate_capacity(capacity: float) -> None:
    if (
        isinstance(capacity, bool)
        or not isinstance(capacity, (int, float))
        or not math.isfinite(capacity)
        or capacity <= 0
    ):
        raise ValidationError("Capacity must be a finite positive number.")


def fractional_knapsack(
    items: List[Item],
    capacity: float
) -> KnapsackResult:
    """
    Greedy algorithm.

    Sort items by descending value-to-weight ratio.
    Take complete items when possible.
    Take a fraction of the next item when necessary.

    Time complexity: O(n log n).
    Space complexity: O(n).
    """

    validate_items(items)
    validate_capacity(capacity)

    ordered = sorted(
        items,
        key=lambda item: (-item.ratio, item.item_id)
    )

    remaining = float(capacity)
    total_weight = 0.0
    total_value = 0.0
    selections = []

    for item in ordered:
        if remaining <= 1e-12:
            break

        selected_weight = min(item.weight, remaining)

        fraction = selected_weight / item.weight
        selected_value = item.value * fraction

        selections.append(
            Selection(
                item_id=item.item_id,
                name=item.name,
                original_weight=item.weight,
                selected_weight=selected_weight,
                fraction=fraction,
                value=selected_value,
                ratio=item.ratio,
            )
        )

        total_weight += selected_weight
        total_value += selected_value
        remaining -= selected_weight

    return KnapsackResult(
        mode=KnapsackMode.FRACTIONAL.value,
        capacity=float(capacity),
        total_weight=total_weight,
        total_value=total_value,
        remaining_capacity=max(0.0, remaining),
        selections=selections,
        algorithm="Greedy ratio ordering",
    )


def zero_one_knapsack(
    items: List[Item],
    capacity: int
) -> KnapsackResult:
    """
    Dynamic programming solution for 0/1 knapsack.

    Each item is either selected completely or rejected.

    Weights must be positive integers.
    Capacity must be a non-negative integer.

    Time complexity: O(n * capacity).
    Space complexity: O(n * capacity).
    """

    validate_items(items)

    if isinstance(capacity, bool) or not isinstance(capacity, int):
        raise ValidationError("0/1 capacity must be an integer.")

    if capacity < 0:
        raise ValidationError("Capacity cannot be negative.")

    if any(not item.weight.is_integer() for item in items):
        raise ValidationError(
            "0/1 dynamic programming requires integer item weights."
        )

    weights = [int(item.weight) for item in items]
    n = len(items)

    dp = [[0.0] * (capacity + 1) for _ in range(n + 1)]

    for i in range(1, n + 1):
        weight = weights[i - 1]
        value = items[i - 1].value

        for current_capacity in range(capacity + 1):
            dp[i][current_capacity] = dp[i - 1][current_capacity]

            if weight <= current_capacity:
                candidate = (
                    dp[i - 1][current_capacity - weight] + value
                )

                dp[i][current_capacity] = max(
                    dp[i][current_capacity],
                    candidate
                )

    selected_indices = []
    current_capacity = capacity

    for i in range(n, 0, -1):
        if not math.isclose(
            dp[i][current_capacity],
            dp[i - 1][current_capacity],
            rel_tol=1e-12,
            abs_tol=1e-12,
        ):
            selected_indices.append(i - 1)
            current_capacity -= weights[i - 1]

    selected_indices.reverse()

    selections = []
    total_weight = 0
    total_value = 0.0

    for index in selected_indices:
        item = items[index]

        selections.append(
            Selection(
                item_id=item.item_id,
                name=item.name,
                original_weight=item.weight,
                selected_weight=item.weight,
                fraction=1.0,
                value=item.value,
                ratio=item.ratio,
            )
        )

        total_weight += weights[index]
        total_value += item.value

    return KnapsackResult(
        mode=KnapsackMode.ZERO_ONE.value,
        capacity=float(capacity),
        total_weight=float(total_weight),
        total_value=total_value,
        remaining_capacity=float(capacity - total_weight),
        selections=selections,
        algorithm="Dynamic programming",
    )


def print_result(result: KnapsackResult) -> None:
    print(f"\n{'=' * 65}")
    print(f"MODE: {result.mode}")
    print(f"ALGORITHM: {result.algorithm}")
    print(f"{'=' * 65}")

    print(
        f"{'Item':<18}"
        f"{'Weight':>10}"
        f"{'Fraction':>12}"
        f"{'Value':>12}"
        f"{'Ratio':>10}"
    )

    for selection in result.selections:
        print(
            f"{selection.name:<18}"
            f"{selection.selected_weight:>10.2f}"
            f"{selection.fraction:>12.2%}"
            f"{selection.value:>12.2f}"
            f"{selection.ratio:>10.2f}"
        )

    print("-" * 65)
    print(f"Capacity:           {result.capacity:.2f}")
    print(f"Used weight:        {result.total_weight:.2f}")
    print(f"Remaining capacity: {result.remaining_capacity:.2f}")
    print(f"Maximum value:      {result.total_value:.2f}")


def compare_algorithms(
    items: List[Item],
    capacity: int
) -> Dict[str, Any]:
    fractional = fractional_knapsack(items, capacity)
    zero_one = zero_one_knapsack(items, capacity)

    difference = fractional.total_value - zero_one.total_value

    return {
        "fractional_value": fractional.total_value,
        "zero_one_value": zero_one.total_value,
        "fractional_advantage": difference,
        "fractional_is_at_least_as_good": (
            fractional.total_value + 1e-9 >= zero_one.total_value
        ),
    }


def save_report(
    fractional: KnapsackResult,
    zero_one: KnapsackResult,
    filename: str = "knapsack_report.json",
) -> None:
    """Write results using UTF-8 and atomic replacement."""

    destination = Path(filename)
    temporary = destination.with_suffix(destination.suffix + ".tmp")

    report = {
        "fractional": fractional.to_dict(),
        "zero_one": zero_one.to_dict(),
        "comparison": {
            "value_difference": round(
                fractional.total_value - zero_one.total_value, 6
            )
        },
    }

    try:
        temporary.write_text(
            json.dumps(report, indent=4),
            encoding="utf-8",
        )
        temporary.replace(destination)
    except OSError:
        temporary.unlink(missing_ok=True)
        raise


def run_tests() -> None:
    items = [
        Item("I1", "Gold", 60, 10),
        Item("I2", "Silver", 100, 20),
        Item("I3", "Diamond", 120, 30),
    ]

    fractional = fractional_knapsack(items, 50)
    zero_one = zero_one_knapsack(items, 50)

    assert math.isclose(fractional.total_value, 240.0)
    assert math.isclose(zero_one.total_value, 220.0)

    assert math.isclose(fractional.total_weight, 50.0)
    assert math.isclose(zero_one.total_weight, 50.0)

    assert math.isclose(
        fractional.selections[-1].fraction, 2 / 3
    )

    assert fractional.total_value >= zero_one.total_value

    empty_rejected = False

    try:
        fractional_knapsack([], 10)
    except ValidationError:
        empty_rejected = True

    assert empty_rejected

    invalid_capacity_rejected = False

    try:
        fractional_knapsack(items, float("inf"))
    except ValidationError:
        invalid_capacity_rejected = True

    assert invalid_capacity_rejected

    duplicate_rejected = False

    try:
        fractional_knapsack(
            [items[0], items[0]],
            10
        )
    except ValidationError:
        duplicate_rejected = True

    assert duplicate_rejected

    print("All tests passed.")


def main() -> None:
    items = [
        Item("I1", "Gold", 60, 10),
        Item("I2", "Silver", 100, 20),
        Item("I3", "Diamond", 120, 30),
        Item("I4", "Platinum", 80, 40),
        Item("I5", "Copper", 30, 5),
    ]

    capacity = 50

    print("FRACTIONAL KNAPSACK AND 0/1 KNAPSACK")
    print("Available capacity:", capacity)

    fractional = fractional_knapsack(items, capacity)
    zero_one = zero_one_knapsack(items, capacity)

    print_result(fractional)
    print_result(zero_one)

    comparison = compare_algorithms(items, capacity)

    print("\nALGORITHM COMPARISON")
    print(json.dumps(comparison, indent=4))

    save_report(fractional, zero_one)

    print("\nReport saved to knapsack_report.json")

    run_tests()


if __name__ == "__main__":
    main()
