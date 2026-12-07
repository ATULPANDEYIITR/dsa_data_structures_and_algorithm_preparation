#!/usr/bin/env python3
"""
Scheduling and Interval Problems
=================================

Algorithms implemented:
1. Job scheduling with maximum profit (weighted interval scheduling).
2. Minimum platforms using a sweep-line algorithm.
3. Interval merging.
4. Maximum interval selection using a greedy algorithm.
5. Meeting scheduling with conflict detection and available-slot discovery.

All intervals use half-open semantics: [start, end).
Therefore, one meeting may start exactly when another meeting ends.
"""

from __future__ import annotations

import argparse
import bisect
import json
import logging
from dataclasses import asdict, dataclass
from enum import Enum
from pathlib import Path
from typing import Iterable, Optional


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("scheduler")


class SchedulingError(Exception):
    """Base exception for scheduling operations."""


class ValidationError(SchedulingError):
    """Raised when scheduling input is invalid."""


class ConflictError(SchedulingError):
    """Raised when a requested booking conflicts with an existing booking."""


class JobStatus(str, Enum):
    SCHEDULED = "scheduled"
    REJECTED = "rejected"


@dataclass(frozen=True, order=True)
class Interval:
    start: int
    end: int

    def __post_init__(self):
        if not isinstance(self.start, int) or isinstance(self.start, bool):
            raise ValidationError("Start must be an integer.")
        if not isinstance(self.end, int) or isinstance(self.end, bool):
            raise ValidationError("End must be an integer.")
        if self.start >= self.end:
            raise ValidationError("Interval start must be before end.")

    @property
    def duration(self) -> int:
        return self.end - self.start

    def overlaps(self, other: Interval) -> bool:
        return self.start < other.end and other.start < self.end


@dataclass(frozen=True)
class Job:
    job_id: str
    start: int
    end: int
    profit: int

    def __post_init__(self):
        if not self.job_id.strip():
            raise ValidationError("Job ID cannot be empty.")
        if self.start >= self.end:
            raise ValidationError("Job start must precede job end.")
        if self.profit < 0:
            raise ValidationError("Profit cannot be negative.")


@dataclass(frozen=True)
class Meeting:
    meeting_id: str
    title: str
    interval: Interval
    participants: tuple[str, ...]


@dataclass
class SchedulingResult:
    selected_jobs: list[Job]
    total_profit: int


def merge_intervals(
    intervals: Iterable[Interval],
    merge_adjacent: bool = False
) -> list[Interval]:
    """
    Merge overlapping intervals.

    Time complexity: O(n log n).
    Space complexity: O(n).
    """
    ordered = sorted(intervals)

    if not ordered:
        return []

    merged = [ordered[0]]

    for current in ordered[1:]:
        previous = merged[-1]

        connected = (
            current.start <= previous.end
            if merge_adjacent
            else current.start < previous.end
        )

        if connected:
            merged[-1] = Interval(
                previous.start,
                max(previous.end, current.end)
            )
        else:
            merged.append(current)

    return merged


def minimum_platforms(intervals: Iterable[Interval]) -> int:
    """
    Calculate the minimum number of platforms required.

    Departure events are processed before arrival events at the same
    timestamp because intervals are half-open.
    """
    events = []

    for interval in intervals:
        events.append((interval.start, 1))
        events.append((interval.end, -1))

    events.sort(key=lambda event: (event[0], event[1]))

    current = 0
    maximum = 0

    for _, change in events:
        current += change
        maximum = max(maximum, current)

    return maximum


def select_maximum_intervals(
    intervals: Iterable[Interval]
) -> list[Interval]:
    """
    Select the maximum number of non-overlapping intervals.

    Greedy strategy: always select the interval ending earliest.
    Time complexity: O(n log n).
    """
    ordered = sorted(intervals, key=lambda x: (x.end, x.start))
    selected = []
    last_end: Optional[int] = None

    for interval in ordered:
        if last_end is None or interval.start >= last_end:
            selected.append(interval)
            last_end = interval.end

    return selected


def weighted_job_scheduling(jobs: Iterable[Job]) -> SchedulingResult:
    """
    Maximize total job profit without overlapping jobs.

    Uses dynamic programming and binary search.

    Recurrence:
        dp[i] = max(
            profit[i] + dp[last compatible job],
            dp[i - 1]
        )

    Time complexity: O(n log n).
    """
    ordered = sorted(jobs, key=lambda job: (job.end, job.start))

    if len({job.job_id for job in ordered}) != len(ordered):
        raise ValidationError("Job IDs must be unique.")

    ends = [job.end for job in ordered]
    n = len(ordered)

    dp = [0] * (n + 1)
    take = [False] * n
    previous = [-1] * n

    for i, job in enumerate(ordered):
        compatible_index = bisect.bisect_right(
            ends, job.start, 0, i
        ) - 1

        previous[i] = compatible_index

        include = job.profit + dp[compatible_index + 1]
        exclude = dp[i]

        if include > exclude:
            dp[i + 1] = include
            take[i] = True
        else:
            dp[i + 1] = exclude

    selected = []
    index = n - 1

    while index >= 0:
        if take[index]:
            selected.append(ordered[index])
            index = previous[index]
        else:
            index -= 1

    selected.reverse()

    return SchedulingResult(
        selected_jobs=selected,
        total_profit=dp[n]
    )


class MeetingScheduler:
    """
    In-memory meeting scheduler.

    The class protects against duplicate IDs and overlapping bookings.
    A production deployment should use database transactions or
    exclusion constraints for concurrent booking requests.
    """

    def __init__(self):
        self._meetings: dict[str, Meeting] = {}

    @property
    def meetings(self) -> tuple[Meeting, ...]:
        return tuple(
            sorted(
                self._meetings.values(),
                key=lambda meeting: (
                    meeting.interval.start,
                    meeting.meeting_id
                )
            )
        )

    def book(self, meeting: Meeting) -> None:
        if meeting.meeting_id in self._meetings:
            raise ValidationError("Meeting ID already exists.")

        if not meeting.title.strip():
            raise ValidationError("Meeting title cannot be empty.")

        if not meeting.participants:
            raise ValidationError("At least one participant is required.")

        for existing in self._meetings.values():
            if meeting.interval.overlaps(existing.interval):
                raise ConflictError(
                    f"Meeting conflicts with {existing.meeting_id}."
                )

        self._meetings[meeting.meeting_id] = meeting

    def cancel(self, meeting_id: str) -> bool:
        return self._meetings.pop(meeting_id, None) is not None

    def available_slots(
        self,
        working_hours: Interval,
        duration: int
    ) -> list[Interval]:
        if duration <= 0:
            raise ValidationError("Duration must be positive.")

        busy = [
            meeting.interval
            for meeting in self._meetings.values()
            if meeting.interval.overlaps(working_hours)
        ]

        merged = merge_intervals(busy)
        free_slots = []
        cursor = working_hours.start

        for interval in merged:
            start = max(interval.start, working_hours.start)
            end = min(interval.end, working_hours.end)

            if cursor < start and start - cursor >= duration:
                free_slots.append(Interval(cursor, start))

            cursor = max(cursor, end)

        if working_hours.end - cursor >= duration:
            free_slots.append(
                Interval(cursor, working_hours.end)
            )

        return free_slots

    def find_slots(
        self,
        working_hours: Interval,
        duration: int
    ) -> list[Interval]:
        """Return available intervals large enough for the requested duration."""
        return [
            slot
            for slot in self.available_slots(working_hours, duration)
            if slot.duration >= duration
        ]

    def save_json(self, file_path: Path) -> None:
        """Persist bookings using an atomic file replacement."""
        payload = [
            {
                "meeting_id": meeting.meeting_id,
                "title": meeting.title,
                "start": meeting.interval.start,
                "end": meeting.interval.end,
                "participants": list(meeting.participants)
            }
            for meeting in self.meetings
        ]

        temporary = file_path.with_suffix(file_path.suffix + ".tmp")

        try:
            temporary.write_text(
                json.dumps(payload, indent=2),
                encoding="utf-8"
            )
            temporary.replace(file_path)
        except OSError:
            temporary.unlink(missing_ok=True)
            raise

    def load_json(self, file_path: Path) -> None:
        """
        Load bookings transactionally.

        Existing bookings remain unchanged if the file contains
        malformed records or conflicting meetings.
        """
        payload = json.loads(file_path.read_text(encoding="utf-8"))

        if not isinstance(payload, list):
            raise ValidationError("Expected a JSON list.")

        replacement = MeetingScheduler()

        for item in payload:
            meeting = Meeting(
                meeting_id=item["meeting_id"],
                title=item["title"],
                interval=Interval(item["start"], item["end"]),
                participants=tuple(item["participants"])
            )
            replacement.book(meeting)

        self._meetings = replacement._meetings.copy()


def display_interval(interval: Interval) -> str:
    return f"[{interval.start}, {interval.end})"


def run_tests() -> None:
    assert merge_intervals([
        Interval(1, 4),
        Interval(3, 7),
        Interval(8, 10)
    ]) == [Interval(1, 7), Interval(8, 10)]

    assert merge_intervals([
        Interval(1, 3),
        Interval(3, 5)
    ], merge_adjacent=True) == [Interval(1, 5)]

    assert minimum_platforms([
        Interval(900, 940),
        Interval(910, 950),
        Interval(940, 1000)
    ]) == 2

    assert len(select_maximum_intervals([
        Interval(1, 3),
        Interval(2, 5),
        Interval(3, 6),
        Interval(6, 8)
    ])) == 3

    result = weighted_job_scheduling([
        Job("J1", 1, 3, 50),
        Job("J2", 2, 5, 100),
        Job("J3", 4, 6, 70),
        Job("J4", 6, 8, 60)
    ])

    assert result.total_profit == 180
    assert {job.job_id for job in result.selected_jobs} == {
        "J2", "J4"
    }

    scheduler = MeetingScheduler()
    scheduler.book(
        Meeting("M1", "Planning", Interval(9, 10), ("Alice",))
    )

    try:
        scheduler.book(
            Meeting("M2", "Conflict", Interval(9, 11), ("Bob",))
        )
        raise AssertionError("Expected conflict.")
    except ConflictError:
        pass

    assert scheduler.cancel("M1")
    assert not scheduler.cancel("M1")

    logger.info("All tests passed.")


def demonstration() -> None:
    print("\nSCHEDULING AND INTERVAL PROBLEMS")
    print("=" * 48)

    intervals = [
        Interval(1, 5),
        Interval(3, 7),
        Interval(8, 10),
        Interval(9, 12)
    ]

    print("\n1. Interval merging")
    for interval in merge_intervals(intervals):
        print(display_interval(interval))

    print("\n2. Minimum platforms")
    trains = [
        Interval(900, 940),
        Interval(910, 950),
        Interval(940, 1000),
        Interval(1100, 1200)
    ]
    print("Platforms required:", minimum_platforms(trains))

    print("\n3. Maximum interval selection")
    activities = [
        Interval(1, 4),
        Interval(3, 5),
        Interval(0, 6),
        Interval(5, 7),
        Interval(8, 9),
        Interval(5, 9)
    ]

    for activity in select_maximum_intervals(activities):
        print(display_interval(activity))

    print("\n4. Weighted job scheduling")
    jobs = [
        Job("J101", 1, 3, 50),
        Job("J102", 2, 5, 100),
        Job("J103", 4, 6, 70),
        Job("J104", 6, 8, 60),
        Job("J105", 5, 9, 80)
    ]

    result = weighted_job_scheduling(jobs)

    for job in result.selected_jobs:
        print(
            f"{job.job_id}: {job.start}-{job.end}, "
            f"profit={job.profit}"
        )

    print("Maximum profit:", result.total_profit)

    print("\n5. Meeting scheduling")
    scheduler = MeetingScheduler()

    scheduler.book(
        Meeting(
            "M101",
            "Project Review",
            Interval(540, 600),
            ("Alice", "Bob")
        )
    )

    scheduler.book(
        Meeting(
            "M102",
            "Technical Discussion",
            Interval(630, 690),
            ("Alice", "Charlie")
        )
    )

    working_hours = Interval(540, 1020)

    for slot in scheduler.find_slots(working_hours, 60):
        print(
            f"Available: {display_interval(slot)}, "
            f"duration={slot.duration} minutes"
        )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Scheduling and interval algorithm demonstrations."
    )
    parser.add_argument(
        "--test",
        action="store_true",
        help="Run built-in assertions."
    )
    parser.add_argument(
        "--demo",
        action="store_true",
        help="Run scheduling demonstrations."
    )

    args = parser.parse_args()

    try:
        if args.test:
            run_tests()

        if args.demo or not args.test:
            demonstration()

    except (SchedulingError, OSError, ValueError, KeyError) as exc:
        logger.error("Execution failed: %s", exc)
        raise SystemExit(1) from exc


if __name__ == "__main__":
    main()
