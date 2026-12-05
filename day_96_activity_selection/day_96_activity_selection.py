from __future__ import annotations

import argparse
import json
import math
import sys
import unittest
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Iterable


@dataclass(frozen=True, slots=True)
class Activity:
    """Represents an activity occupying the half-open interval [start, end)."""

    activity_id: str
    start: float
    end: float
    name: str

    def __post_init__(self) -> None:
        if not isinstance(self.activity_id, str) or not self.activity_id.strip():
            raise ValueError("Activity ID must be a non-empty string.")

        if not isinstance(self.name, str) or not self.name.strip():
            raise ValueError("Activity name must be a non-empty string.")

        if isinstance(self.start, bool) or isinstance(self.end, bool):
            raise ValueError("Start and end times must be numeric.")

        if not isinstance(self.start, (int, float)):
            raise ValueError("Start time must be numeric.")

        if not isinstance(self.end, (int, float)):
            raise ValueError("End time must be numeric.")

        if not math.isfinite(self.start) or not math.isfinite(self.end):
            raise ValueError("Activity times must be finite.")

        if self.start >= self.end:
            raise ValueError("Activity start must be earlier than its end.")


class ActivitySelectionError(Exception):
    """Raised when activity-selection input is invalid."""


class ActivitySelector:
    """
    Greedy activity-selection algorithm.

    Strategy:
        1. Sort activities by finishing time.
        2. Break ties using starting time and activity ID.
        3. Select the first activity.
        4. Select another activity if its start is at least
           the finishing time of the previously selected activity.

    Touching intervals are compatible.
    """

    @staticmethod
    def validate(activities: Iterable[Activity]) -> list[Activity]:
        items = list(activities)

        if not items:
            return []

        identifiers = [activity.activity_id for activity in items]

        if len(identifiers) != len(set(identifiers)):
            raise ActivitySelectionError("Activity IDs must be unique.")

        return items

    @classmethod
    def select(
        cls,
        activities: Iterable[Activity]
    ) -> list[Activity]:

        items = cls.validate(activities)

        # Sorting costs O(n log n).
        ordered = sorted(
            items,
            key=lambda activity: (
                activity.end,
                activity.start,
                activity.activity_id
            )
        )

        selected: list[Activity] = []
        last_finish = -math.inf

        # The selection pass costs O(n).
        for activity in ordered:
            if activity.start >= last_finish:
                selected.append(activity)
                last_finish = activity.end

        return selected

    @staticmethod
    def total_duration(activities: Iterable[Activity]) -> float:
        return sum(
            activity.end - activity.start
            for activity in activities
        )

    @staticmethod
    def is_compatible(activities: Iterable[Activity]) -> bool:
        ordered = sorted(
            activities,
            key=lambda activity: (
                activity.start,
                activity.end,
                activity.activity_id
            )
        )

        return all(
            ordered[i].start >= ordered[i - 1].end
            for i in range(1, len(ordered))
        )


def load_activities(file_path: str) -> list[Activity]:
    """Load activities from a JSON file."""

    path = Path(file_path)

    try:
        with path.open("r", encoding="utf-8") as file:
            records = json.load(file)
    except FileNotFoundError as exc:
        raise ActivitySelectionError(
            f"Input file not found: {path}"
        ) from exc
    except json.JSONDecodeError as exc:
        raise ActivitySelectionError(
            f"Invalid JSON: {exc}"
        ) from exc

    if not isinstance(records, list):
        raise ActivitySelectionError(
            "JSON input must contain a list of activities."
        )

    try:
        return [
            Activity(
                activity_id=str(record["activity_id"]),
                start=record["start"],
                end=record["end"],
                name=record["name"]
            )
            for record in records
        ]
    except (KeyError, TypeError, ValueError) as exc:
        raise ActivitySelectionError(
            f"Invalid activity record: {exc}"
        ) from exc


def print_schedule(
    activities: list[Activity],
    selected: list[Activity]
) -> None:

    selected_ids = {
        activity.activity_id
        for activity in selected
    }

    print("\nACTIVITY SCHEDULE")
    print("=" * 76)
    print(
        f"{'ID':<10}"
        f"{'Activity':<25}"
        f"{'Start':>10}"
        f"{'Finish':>10}"
        f"{'Status':>15}"
    )
    print("-" * 76)

    for activity in sorted(
        activities,
        key=lambda item: (item.end, item.start, item.activity_id)
    ):
        status = (
            "SELECTED"
            if activity.activity_id in selected_ids
            else "NOT SELECTED"
        )

        print(
            f"{activity.activity_id:<10}"
            f"{activity.name:<25}"
            f"{activity.start:>10.2f}"
            f"{activity.end:>10.2f}"
            f"{status:>15}"
        )

    print("-" * 76)
    print(f"Total activities: {len(activities)}")
    print(f"Selected activities: {len(selected)}")
    print(
        f"Total occupied duration: "
        f"{ActivitySelector.total_duration(selected):.2f}"
    )


def run_tests() -> None:
    """Verify algorithm correctness and important boundary conditions."""

    activities = [
        Activity("A1", 1, 4, "Activity A"),
        Activity("A2", 3, 5, "Activity B"),
        Activity("A3", 0, 6, "Activity C"),
        Activity("A4", 5, 7, "Activity D"),
        Activity("A5", 8, 9, "Activity E"),
        Activity("A6", 5, 9, "Activity F"),
        Activity("A7", 6, 10, "Activity G"),
        Activity("A8", 8, 11, "Activity H"),
        Activity("A9", 2, 14, "Activity I"),
        Activity("A10", 12, 16, "Activity J"),
    ]

    selected = ActivitySelector.select(activities)

    assert ActivitySelector.is_compatible(selected)
    assert len(selected) == 4
    assert [a.activity_id for a in selected] == [
        "A1", "A4", "A5", "A10"
    ]

    # Empty input.
    assert ActivitySelector.select([]) == []

    # A single activity.
    single = Activity("S1", 2, 3, "Single")
    assert ActivitySelector.select([single]) == [single]

    # Activities that touch at their boundaries are compatible.
    touching = [
        Activity("T1", 1, 2, "First"),
        Activity("T2", 2, 3, "Second"),
        Activity("T3", 3, 4, "Third"),
    ]

    assert len(ActivitySelector.select(touching)) == 3

    # Unsorted input.
    unsorted = [
        Activity("U3", 4, 5, "Third"),
        Activity("U1", 0, 2, "First"),
        Activity("U2", 2, 4, "Second"),
    ]

    assert len(ActivitySelector.select(unsorted)) == 3

    # Duplicate identifiers must be rejected.
    try:
        ActivitySelector.select([
            Activity("D1", 1, 2, "First"),
            Activity("D1", 3, 4, "Second"),
        ])
        raise AssertionError("Duplicate IDs were not rejected.")
    except ActivitySelectionError:
        pass

    # Invalid intervals must be rejected.
    try:
        Activity("INVALID", 5, 5, "Invalid")
        raise AssertionError("Invalid interval was not rejected.")
    except ValueError:
        pass

    # Non-finite values must be rejected.
    try:
        Activity("NAN", float("nan"), 5, "Invalid")
        raise AssertionError("NaN was not rejected.")
    except ValueError:
        pass

    print("All activity-selection tests passed.")


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Greedy Activity Selection using finishing times."
    )

    parser.add_argument(
        "--input",
        type=str,
        help="Optional JSON file containing activity records."
    )

    parser.add_argument(
        "--test",
        action="store_true",
        help="Run validation tests."
    )

    args = parser.parse_args()

    if args.test:
        run_tests()
        return

    if args.input:
        activities = load_activities(args.input)
    else:
        activities = [
            Activity("A1", 1, 4, "Lecture"),
            Activity("A2", 3, 5, "Meeting"),
            Activity("A3", 0, 6, "Workshop"),
            Activity("A4", 5, 7, "Interview"),
            Activity("A5", 8, 9, "Training"),
            Activity("A6", 5, 9, "Conference"),
            Activity("A7", 6, 10, "Presentation"),
            Activity("A8", 8, 11, "Discussion"),
            Activity("A9", 2, 14, "Seminar"),
            Activity("A10", 12, 16, "Review"),
        ]

    selected = ActivitySelector.select(activities)

    print_schedule(activities, selected)

    print("\nSELECTED ACTIVITY ORDER")
    for index, activity in enumerate(selected, start=1):
        print(
            f"{index}. {activity.name}: "
            f"[{activity.start}, {activity.end})"
        )

    print("\nTime complexity: O(n log n)")
    print("Auxiliary space complexity: O(n)")


if __name__ == "__main__":
    try:
        main()
    except ActivitySelectionError as error:
        print(f"Input error: {error}", file=sys.stderr)
        sys.exit(1)
