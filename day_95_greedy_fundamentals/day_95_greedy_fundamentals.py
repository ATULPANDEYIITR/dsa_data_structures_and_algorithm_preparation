from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from itertools import combinations
from typing import Iterable


class GreedyError(ValueError):
    """Raised when a greedy problem contains invalid input."""


class SelectionStatus(Enum):
    SELECTED = "selected"
    REJECTED = "rejected"


@dataclass(frozen=True)
class Activity:
    activity_id: str
    start: int
    finish: int

    def __post_init__(self):
        if not self.activity_id.strip():
            raise GreedyError("Activity ID cannot be empty.")
        if self.start < 0 or self.finish <= self.start:
            raise GreedyError("Activity must have a valid positive duration.")


@dataclass(frozen=True)
class Selection:
    activity: Activity
    status: SelectionStatus
    reason: str


@dataclass(frozen=True)
class Item:
    name: str
    weight: float
    value: float

    def __post_init__(self):
        if not self.name.strip():
            raise GreedyError("Item name cannot be empty.")
        if self.weight <= 0 or self.value < 0:
            raise GreedyError("Weight must be positive and value nonnegative.")


def validate_activities(
    activities: Iterable[Activity],
) -> list[Activity]:
    items = list(activities)

    if len(items) != len({item.activity_id for item in items}):
        raise GreedyError("Activity IDs must be unique.")

    return items


def activity_selection(
    activities: Iterable[Activity],
) -> tuple[list[Activity], list[Selection]]:
    """
    Select the maximum number of mutually compatible activities.

    Greedy choice:
        Select the activity with the earliest finishing time.

    Feasibility:
        The next activity must start at or after the previous finish.

    Complexity:
        O(n log n) time for sorting and O(n) for selection.
    """
    items = validate_activities(activities)

    ordered = sorted(
        items,
        key=lambda item: (item.finish, item.start, item.activity_id),
    )

    selected: list[Activity] = []
    decisions: list[Selection] = []
    last_finish = -1

    for activity in ordered:
        if activity.start >= last_finish:
            selected.append(activity)
            last_finish = activity.finish
            decisions.append(
                Selection(
                    activity,
                    SelectionStatus.SELECTED,
                    "Compatible with the selected schedule.",
                )
            )
        else:
            decisions.append(
                Selection(
                    activity,
                    SelectionStatus.REJECTED,
                    "Overlaps an already selected activity.",
                )
            )

    return selected, decisions


def fractional_knapsack(
    items: Iterable[Item],
    capacity: float,
) -> tuple[float, list[tuple[str, float, float]]]:
    """
    Maximize value when fractions of items are permitted.

    Greedy choice:
        Select the highest value-to-weight ratio first.

    Returns:
        Total value and (item name, selected weight, selected value).
    """
    if capacity < 0:
        raise GreedyError("Capacity cannot be negative.")

    inventory = list(items)

    if len(inventory) != len({item.name for item in inventory}):
        raise GreedyError("Item names must be unique.")

    ordered = sorted(
        inventory,
        key=lambda item: (
            -(item.value / item.weight),
            item.name,
        ),
    )

    remaining = capacity
    total_value = 0.0
    selections = []

    for item in ordered:
        if remaining <= 0:
            break

        taken_weight = min(item.weight, remaining)
        fraction = taken_weight / item.weight
        taken_value = item.value * fraction

        if taken_weight > 0:
            selections.append(
                (item.name, taken_weight, taken_value)
            )

        remaining -= taken_weight
        total_value += taken_value

    return total_value, selections


def coin_change_greedy(
    denominations: Iterable[int],
    amount: int,
) -> dict[int, int] | None:
    """
    Greedy coin change.

    Returns None when the greedy choices cannot represent
    the remaining amount.

    This function does not guarantee minimum coin count
    for arbitrary denomination systems.
    """
    coins = list(denominations)

    if amount < 0:
        raise GreedyError("Amount cannot be negative.")

    if not coins or any(
        not isinstance(coin, int) or isinstance(coin, bool) or coin <= 0
        for coin in coins
    ):
        raise GreedyError("Denominations must be positive integers.")

    if len(coins) != len(set(coins)):
        raise GreedyError("Denominations must be unique.")

    result = {}
    remaining = amount

    for coin in sorted(coins, reverse=True):
        count, remaining = divmod(remaining, coin)

        if count:
            result[coin] = count

    return result if remaining == 0 else None


def coin_change_optimal(
    denominations: Iterable[int],
    amount: int,
) -> tuple[int, list[int]] | None:
    """
    Dynamic programming benchmark for arbitrary coin systems.

    dp[x] stores the minimum number of coins needed for x.

    Complexity:
        O(amount * number_of_denominations) time.
        O(amount) auxiliary space.
    """
    coins = list(denominations)

    if amount < 0:
        raise GreedyError("Amount cannot be negative.")

    if not coins or any(
        not isinstance(coin, int) or isinstance(coin, bool) or coin <= 0
        for coin in coins
    ):
        raise GreedyError("Invalid coin denominations.")

    if len(coins) != len(set(coins)):
        raise GreedyError("Denominations must be unique.")

    infinity = amount + 1
    dp = [infinity] * (amount + 1)
    previous = [-1] * (amount + 1)
    dp[0] = 0

    for current in range(1, amount + 1):
        for coin in coins:
            if coin <= current and dp[current - coin] + 1 < dp[current]:
                dp[current] = dp[current - coin] + 1
                previous[current] = coin

    if dp[amount] == infinity:
        return None

    chosen = []
    current = amount

    while current > 0:
        coin = previous[current]
        if coin == -1:
            raise RuntimeError("Invalid dynamic programming state.")

        chosen.append(coin)
        current -= coin

    return dp[amount], chosen


def maximum_compatible_count(
    activities: list[Activity],
) -> int:
    return len(activity_selection(activities)[0])


def verify_exchange_property(
    activities: list[Activity],
) -> bool:
    """
    Exhaustively verify the optimal count for small test instances.

    This is a testing utility, not the production scheduling
    algorithm. It checks every subset.
    """
    items = validate_activities(activities)

    if len(items) > 20:
        raise GreedyError("Exhaustive verification is limited to 20 activities.")

    greedy_count = maximum_compatible_count(items)
    optimal_count = 0

    for size in range(len(items) + 1):
        for subset in combinations(items, size):
            ordered = sorted(subset, key=lambda item: item.start)

            compatible = all(
                ordered[index].finish <= ordered[index + 1].start
                for index in range(len(ordered) - 1)
            )

            if compatible:
                optimal_count = max(optimal_count, size)

    return greedy_count == optimal_count


def weighted_interval_counterexample() -> None:
    """
    Demonstrate why earliest-finish selection is not
    an optimal rule for maximizing total activity value.
    """
    activities = [
        ("A", 0, 3, 5),
        ("B", 3, 6, 5),
        ("C", 0, 6, 15),
    ]

    selected, _ = activity_selection(
        Activity(name, start, finish)
        for name, start, finish, _ in activities
    )

    values = {name: value for name, _, _, value in activities}

    greedy_value = sum(values[item.activity_id] for item in selected)

    optimal_value = 0
    optimal_subset = []

    for size in range(len(activities) + 1):
        for subset in combinations(activities, size):
            ordered = sorted(subset, key=lambda item: item[1])

            if all(
                ordered[i][2] <= ordered[i + 1][1]
                for i in range(len(ordered) - 1)
            ):
                value = sum(item[3] for item in subset)

                if value > optimal_value:
                    optimal_value = value
                    optimal_subset = [item[0] for item in subset]

    print("\nWeighted scheduling counterexample")
    print("Greedy selection:", [item.activity_id for item in selected])
    print("Greedy value:", greedy_value)
    print("Optimal selection:", optimal_subset)
    print("Optimal value:", optimal_value)


def run_tests() -> None:
    activities = [
        Activity("A", 1, 4),
        Activity("B", 3, 5),
        Activity("C", 0, 6),
        Activity("D", 5, 7),
        Activity("E", 8, 9),
        Activity("F", 5, 9),
    ]

    selected, decisions = activity_selection(activities)

    assert [item.activity_id for item in selected] == [
        "A", "D", "E"
    ]

    assert verify_exchange_property(activities)

    # Fractional knapsack.
    inventory = [
        Item("Laptop", 10, 60),
        Item("Server", 20, 100),
        Item("Storage", 30, 120),
    ]

    value, allocation = fractional_knapsack(inventory, 50)
    assert abs(value - 240.0) < 1e-9

    # Greedy succeeds for this canonical denomination system.
    assert coin_change_greedy([1, 5, 10, 25], 63) == {
        25: 2, 10: 1, 1: 3
    }

    # Greedy fails to minimize the number of coins here.
    denominations = [1, 3, 4]
    amount = 6

    greedy_result = coin_change_greedy(denominations, amount)
    optimal_result = coin_change_optimal(denominations, amount)

    assert greedy_result == {4: 1, 1: 2}
    assert optimal_result == (2, [3, 3])

    # An amount may be impossible to represent.
    assert coin_change_greedy([4, 6], 5) is None

    # Empty schedule is feasible.
    assert activity_selection([])[0] == []

    # Zero-capacity knapsack.
    assert fractional_knapsack(inventory, 0) == (0.0, [])

    # Duplicate identifiers are rejected.
    try:
        validate_activities([
            Activity("X", 0, 2),
            Activity("X", 2, 4),
        ])
        raise AssertionError("Duplicate IDs were accepted.")
    except GreedyError:
        pass

    print("All assertions passed.")
    print("\nActivity selection decisions:")

    for decision in decisions:
        print(
            decision.activity.activity_id,
            decision.status.value,
            decision.reason,
        )

    print("\nFractional knapsack")
    print("Total value:", value)

    for name, weight, item_value in allocation:
        print(
            f"{name}: weight={weight:.2f}, "
            f"value={item_value:.2f}"
        )

    print("\nCoin change comparison")
    print("Greedy:", greedy_result)
    print("Optimal:", optimal_result)

    weighted_interval_counterexample()


if __name__ == "__main__":
    run_tests()
