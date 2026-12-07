"use strict";

/*
 * Scheduling and Interval Problems
 *
 * Node.js implementation emphasizing:
 * - Event-driven booking operations
 * - Promise-based batch scheduling
 * - Map-based reservation storage
 * - Set-based participant validation
 * - Sweep-line resource allocation
 * - Dynamic programming for profitable jobs
 *
 * All intervals use [start, end) semantics.
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");
const path = require("node:path");
const crypto = require("node:crypto");

class SchedulingError extends Error {}
class ValidationError extends SchedulingError {}
class ConflictError extends SchedulingError {}

const Status = Object.freeze({
    CONFIRMED: "CONFIRMED",
    CANCELLED: "CANCELLED",
    REJECTED: "REJECTED"
});

function validateInterval(interval) {
    if (
        !interval ||
        !Number.isSafeInteger(interval.start) ||
        !Number.isSafeInteger(interval.end)
    ) {
        throw new ValidationError(
            "Interval boundaries must be safe integers."
        );
    }

    if (interval.start >= interval.end) {
        throw new ValidationError(
            "Start must be earlier than end."
        );
    }

    return Object.freeze({
        start: interval.start,
        end: interval.end
    });
}

function overlaps(a, b) {
    return a.start < b.end && b.start < a.end;
}

function mergeIntervals(intervals, mergeAdjacent = false) {
    const sorted = intervals
        .map(validateInterval)
        .sort((a, b) => a.start - b.start || a.end - b.end);

    const merged = [];

    for (const current of sorted) {
        const previous = merged.at(-1);

        if (!previous) {
            merged.push({ ...current });
            continue;
        }

        const connected = mergeAdjacent
            ? current.start <= previous.end
            : current.start < previous.end;

        if (connected) {
            previous.end = Math.max(previous.end, current.end);
        } else {
            merged.push({ ...current });
        }
    }

    return merged.map(Object.freeze);
}

function minimumPlatforms(intervals) {
    const events = [];

    for (const interval of intervals) {
        const item = validateInterval(interval);
        events.push({ time: item.start, delta: 1 });
        events.push({ time: item.end, delta: -1 });
    }

    // Departure events precede arrival events at equal timestamps.
    events.sort(
        (a, b) => a.time - b.time || a.delta - b.delta
    );

    let active = 0;
    let maximum = 0;

    for (const event of events) {
        active += event.delta;
        maximum = Math.max(maximum, active);
    }

    return maximum;
}

function selectIntervals(intervals) {
    const ordered = intervals
        .map(validateInterval)
        .sort((a, b) => a.end - b.end || a.start - b.start);

    const selected = [];
    let lastEnd = -Infinity;

    for (const interval of ordered) {
        if (interval.start >= lastEnd) {
            selected.push(interval);
            lastEnd = interval.end;
        }
    }

    return selected;
}

function weightedJobScheduling(jobs) {
    const ids = new Set();

    const ordered = jobs.map(job => {
        if (
            typeof job.id !== "string" ||
            !job.id.trim() ||
            !Number.isSafeInteger(job.profit) ||
            job.profit < 0
        ) {
            throw new ValidationError("Invalid job record.");
        }

        const interval = validateInterval(job);

        if (ids.has(job.id)) {
            throw new ValidationError("Duplicate job ID.");
        }

        ids.add(job.id);

        return Object.freeze({
            id: job.id,
            start: interval.start,
            end: interval.end,
            profit: job.profit
        });
    }).sort((a, b) => a.end - b.end);

    const ends = ordered.map(job => job.end);
    const n = ordered.length;
    const dp = Array(n + 1).fill(0);
    const previous = Array(n).fill(-1);
    const selected = Array(n).fill(false);

    // Binary search for the last compatible job.
    function findPrevious(start, before) {
        let low = 0;
        let high = before;

        while (low < high) {
            const mid = Math.floor((low + high) / 2);

            if (ends[mid] <= start) {
                low = mid + 1;
            } else {
                high = mid;
            }
        }

        return low - 1;
    }

    for (let i = 0; i < n; i++) {
        const p = findPrevious(ordered[i].start, i);
        previous[i] = p;

        const include =
            ordered[i].profit + dp[p + 1];

        const exclude = dp[i];

        if (include > exclude) {
            dp[i + 1] = include;
            selected[i] = true;
        } else {
            dp[i + 1] = exclude;
        }
    }

    const result = [];
    let index = n - 1;

    while (index >= 0) {
        if (selected[index]) {
            result.push(ordered[index]);
            index = previous[index];
        } else {
            index--;
        }
    }

    result.reverse();

    return Object.freeze({
        totalProfit: dp[n],
        jobs: Object.freeze(result)
    });
}

class MeetingScheduler extends EventEmitter {
    #meetings = new Map();
    #revision = 0;

    get revision() {
        return this.#revision;
    }

    list() {
        return [...this.#meetings.values()]
            .sort(
                (a, b) =>
                    a.start - b.start ||
                    a.id.localeCompare(b.id)
            );
    }

    book(data) {
        if (
            typeof data.title !== "string" ||
            !data.title.trim()
        ) {
            throw new ValidationError("Meeting title is required.");
        }

        const interval = validateInterval(data);

        if (!Array.isArray(data.participants)) {
            throw new ValidationError(
                "Participants must be an array."
            );
        }

        const participants = new Set(
            data.participants.map(value => {
                if (
                    typeof value !== "string" ||
                    !value.trim()
                ) {
                    throw new ValidationError(
                        "Participant names must be non-empty."
                    );
                }

                return value.trim();
            })
        );

        if (participants.size === 0) {
            throw new ValidationError(
                "At least one participant is required."
            );
        }

        const id = data.id || crypto.randomUUID();

        if (this.#meetings.has(id)) {
            throw new ValidationError(
                "Meeting ID already exists."
            );
        }

        for (const existing of this.#meetings.values()) {
            if (
                existing.status === Status.CONFIRMED &&
                overlaps(interval, existing)
            ) {
                throw new ConflictError(
                    `Conflicts with meeting ${existing.id}.`
                );
            }
        }

        const meeting = Object.freeze({
            id,
            title: data.title.trim(),
            start: interval.start,
            end: interval.end,
            participants: Object.freeze([...participants]),
            status: Status.CONFIRMED,
            createdAt: new Date().toISOString()
        });

        this.#meetings.set(id, meeting);
        this.#revision++;

        this.emit("meeting:booked", meeting);

        return meeting;
    }

    cancel(id) {
        const meeting = this.#meetings.get(id);

        if (!meeting || meeting.status === Status.CANCELLED) {
            return false;
        }

        const cancelled = Object.freeze({
            ...meeting,
            status: Status.CANCELLED
        });

        this.#meetings.set(id, cancelled);
        this.#revision++;

        this.emit("meeting:cancelled", cancelled);

        return true;
    }

    availableSlots(workingHours, duration) {
        const hours = validateInterval(workingHours);

        if (!Number.isSafeInteger(duration) || duration <= 0) {
            throw new ValidationError(
                "Duration must be a positive integer."
            );
        }

        const busy = mergeIntervals(
            this.list()
                .filter(
                    meeting =>
                        meeting.status === Status.CONFIRMED &&
                        overlaps(hours, meeting)
                )
                .map(meeting => ({
                    start: Math.max(hours.start, meeting.start),
                    end: Math.min(hours.end, meeting.end)
                }))
        );

        const slots = [];
        let cursor = hours.start;

        for (const interval of busy) {
            if (interval.start - cursor >= duration) {
                slots.push({
                    start: cursor,
                    end: interval.start
                });
            }

            cursor = Math.max(cursor, interval.end);
        }

        if (hours.end - cursor >= duration) {
            slots.push({
                start: cursor,
                end: hours.end
            });
        }

        return slots;
    }

    async bookBatch(requests) {
        /*
         * Validate all requests against a temporary scheduler first.
         * This prevents partial commits caused by invalid batch entries.
         */
        const temporary = new MeetingScheduler();

        for (const meeting of this.list()) {
            if (meeting.status === Status.CONFIRMED) {
                temporary.book(meeting);
            }
        }

        const prepared = requests.map(request =>
            temporary.book(request)
        );

        // Commit only after every request has passed validation.
        for (const meeting of prepared) {
            this.#meetings.set(meeting.id, meeting);
            this.#revision++;
        }

        for (const meeting of prepared) {
            this.emit("meeting:booked", meeting);
        }

        return prepared;
    }

    async save(filePath) {
        const destination = path.resolve(filePath);
        const temporary = `${destination}.tmp`;

        try {
            await fs.writeFile(
                temporary,
                JSON.stringify(this.list(), null, 2),
                { encoding: "utf8", mode: 0o600 }
            );

            await fs.rename(temporary, destination);
        } catch (error) {
            await fs.rm(temporary, { force: true });
            throw error;
        }
    }
}

async function demonstrate() {
    const scheduler = new MeetingScheduler();

    scheduler.on("meeting:booked", meeting => {
        console.log(
            `[EVENT] Booked ${meeting.id}: ` +
            `${meeting.title}`
        );
    });

    scheduler.on("meeting:cancelled", meeting => {
        console.log(`[EVENT] Cancelled ${meeting.id}`);
    });

    console.log("\n1. Interval merging");

    console.log(
        mergeIntervals([
            { start: 1, end: 4 },
            { start: 3, end: 8 },
            { start: 10, end: 12 }
        ])
    );

    console.log("\n2. Minimum platforms");

    console.log(
        minimumPlatforms([
            { start: 900, end: 940 },
            { start: 910, end: 950 },
            { start: 940, end: 1000 }
        ])
    );

    console.log("\n3. Interval selection");

    console.log(
        selectIntervals([
            { start: 1, end: 4 },
            { start: 3, end: 5 },
            { start: 5, end: 7 },
            { start: 6, end: 9 }
        ])
    );

    console.log("\n4. Weighted job scheduling");

    const result = weightedJobScheduling([
        { id: "J1", start: 1, end: 3, profit: 50 },
        { id: "J2", start: 2, end: 5, profit: 100 },
        { id: "J3", start: 4, end: 6, profit: 70 },
        { id: "J4", start: 6, end: 8, profit: 60 }
    ]);

    console.log(result);

    console.log("\n5. Meeting scheduling");

    await scheduler.bookBatch([
        {
            id: "M1",
            title: "Project Review",
            start: 540,
            end: 600,
            participants: ["Alice", "Bob"]
        },
        {
            id: "M2",
            title: "Architecture Review",
            start: 630,
            end: 690,
            participants: ["Alice", "Charlie"]
        }
    ]);

    console.log(
        "Available slots:",
        scheduler.availableSlots(
            { start: 540, end: 1020 },
            60
        )
    );

    scheduler.cancel("M1");

    console.log(
        "Confirmed meetings:",
        scheduler.list().filter(
            meeting => meeting.status === Status.CONFIRMED
        )
    );
}

async function runTests() {
    const assert = require("node:assert/strict");

    assert.equal(
        minimumPlatforms([
            { start: 10, end: 20 },
            { start: 20, end: 30 }
        ]),
        1
    );

    assert.equal(
        minimumPlatforms([
            { start: 10, end: 30 },
            { start: 15, end: 25 }
        ]),
        2
    );

    assert.equal(
        mergeIntervals([
            { start: 1, end: 3 },
            { start: 3, end: 5 }
        ]).length,
        2
    );

    assert.equal(
        selectIntervals([
            { start: 1, end: 3 },
            { start: 2, end: 4 },
            { start: 3, end: 5 }
        ]).length,
        2
    );

    assert.equal(
        weightedJobScheduling([
            { id: "A", start: 1, end: 3, profit: 50 },
            { id: "B", start: 2, end: 5, profit: 100 },
            { id: "C", start: 5, end: 7, profit: 60 }
        ]).totalProfit,
        160
    );

    const scheduler = new MeetingScheduler();

    scheduler.book({
        id: "A",
        title: "Planning",
        start: 10,
        end: 20,
        participants: ["Alice"]
    });

    assert.throws(
        () => scheduler.book({
            id: "B",
            title: "Conflict",
            start: 15,
            end: 25,
            participants: ["Bob"]
        }),
        ConflictError
    );

    assert.equal(scheduler.cancel("A"), true);
    assert.equal(scheduler.cancel("A"), false);

    console.log("All JavaScript tests passed.");
}

async function main() {
    try {
        if (process.argv.includes("--test")) {
            await runTests();
        } else {
            await demonstrate();
        }
    } catch (error) {
        console.error(
            `${error.name}: ${error.message}`
        );
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    Interval: { validateInterval, overlaps },
    mergeIntervals,
    minimumPlatforms,
    selectIntervals,
    weightedJobScheduling,
    MeetingScheduler,
    SchedulingError,
    ValidationError,
    ConflictError
};
