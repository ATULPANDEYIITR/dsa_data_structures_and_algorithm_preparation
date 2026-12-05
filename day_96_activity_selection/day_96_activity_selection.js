"use strict";

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");

class Activity {
    constructor(id, name, start, end) {
        if (typeof id !== "string" || id.trim().length === 0) {
            throw new TypeError("Activity ID must be a non-empty string.");
        }

        if (typeof name !== "string" || name.trim().length === 0) {
            throw new TypeError("Activity name must be a non-empty string.");
        }

        if (
            typeof start !== "number" ||
            typeof end !== "number" ||
            !Number.isFinite(start) ||
            !Number.isFinite(end)
        ) {
            throw new TypeError("Start and end must be finite numbers.");
        }

        if (start >= end) {
            throw new RangeError("Start must be earlier than end.");
        }

        this.id = id;
        this.name = name;
        this.start = start;
        this.end = end;

        Object.freeze(this);
    }
}

class ActivitySelectionError extends Error {
    constructor(message) {
        super(message);
        this.name = "ActivitySelectionError";
    }
}

class ActivityScheduler extends EventEmitter {
    #activities = new Map();
    #lastResult = Object.freeze([]);

    constructor() {
        super();
        this.setMaxListeners(20);
    }

    addActivity(activity) {
        if (!(activity instanceof Activity)) {
            throw new TypeError("Expected an Activity instance.");
        }

        if (this.#activities.has(activity.id)) {
            throw new ActivitySelectionError(
                `Duplicate activity ID: ${activity.id}`
            );
        }

        this.#activities.set(activity.id, activity);

        this.emit("activityAdded", {
            id: activity.id,
            name: activity.name
        });
    }

    removeActivity(id) {
        if (!this.#activities.has(id)) {
            return false;
        }

        this.#activities.delete(id);

        this.emit("activityRemoved", { id });

        return true;
    }

    getActivities() {
        return Object.freeze([...this.#activities.values()]);
    }

    getLastResult() {
        return this.#lastResult;
    }

    evaluate() {
        const activities = [...this.#activities.values()];

        // Stable, deterministic ordering by finish time.
        activities.sort((a, b) => {
            if (a.end !== b.end) {
                return a.end - b.end;
            }

            if (a.start !== b.start) {
                return a.start - b.start;
            }

            return a.id.localeCompare(b.id);
        });

        const selected = [];
        let lastFinish = -Infinity;

        for (const activity of activities) {
            if (activity.start >= lastFinish) {
                selected.push(activity);
                lastFinish = activity.end;

                this.emit("activitySelected", {
                    id: activity.id,
                    start: activity.start,
                    end: activity.end
                });
            } else {
                this.emit("activityRejected", {
                    id: activity.id,
                    reason: "Overlaps a previously selected activity"
                });
            }
        }

        this.#lastResult = Object.freeze([...selected]);

        const result = Object.freeze({
            selected: this.#lastResult,
            totalActivities: activities.length,
            selectedCount: selected.length,
            totalDuration: selected.reduce(
                (sum, activity) => sum + activity.end - activity.start,
                0
            )
        });

        this.emit("scheduleCompleted", result);

        return result;
    }

    // Promise-based interface for integration with asynchronous services.
    async evaluateAsync() {
        return Promise.resolve().then(() => this.evaluate());
    }

    static fromRecords(records) {
        if (!Array.isArray(records)) {
            throw new TypeError("Input must be an array.");
        }

        const scheduler = new ActivityScheduler();

        for (const record of records) {
            if (
                record === null ||
                typeof record !== "object" ||
                Array.isArray(record)
            ) {
                throw new TypeError("Each record must be an object.");
            }

            scheduler.addActivity(
                new Activity(
                    record.id,
                    record.name,
                    record.start,
                    record.end
                )
            );
        }

        return scheduler;
    }

    static async fromFile(filePath) {
        const contents = await fs.readFile(filePath, "utf8");

        let records;

        try {
            records = JSON.parse(contents);
        } catch (error) {
            throw new ActivitySelectionError(
                `Invalid JSON input: ${error.message}`
            );
        }

        return ActivityScheduler.fromRecords(records);
    }
}

function verifySchedule(selected) {
    const ordered = [...selected].sort(
        (a, b) => a.start - b.start || a.end - b.end
    );

    for (let i = 1; i < ordered.length; i++) {
        if (ordered[i].start < ordered[i - 1].end) {
            return false;
        }
    }

    return true;
}

async function main() {
    const scheduler = new ActivityScheduler();

    // Event-driven monitoring of the scheduling process.
    scheduler.on("activitySelected", activity => {
        console.log(`SELECTED: ${activity.id}`);
    });

    scheduler.on("activityRejected", activity => {
        console.log(`REJECTED: ${activity.id} (${activity.reason})`);
    });

    scheduler.on("scheduleCompleted", result => {
        console.log("\nScheduling completed.");
        console.log(`Input activities: ${result.totalActivities}`);
        console.log(`Selected activities: ${result.selectedCount}`);
        console.log(`Total duration: ${result.totalDuration}`);
    });

    const activities = [
        new Activity("A1", "Lecture", 1, 4),
        new Activity("A2", "Meeting", 3, 5),
        new Activity("A3", "Workshop", 0, 6),
        new Activity("A4", "Interview", 5, 7),
        new Activity("A5", "Training", 8, 9),
        new Activity("A6", "Conference", 5, 9),
        new Activity("A7", "Presentation", 6, 10),
        new Activity("A8", "Discussion", 8, 11),
        new Activity("A9", "Seminar", 2, 14),
        new Activity("A10", "Review", 12, 16)
    ];

    for (const activity of activities) {
        scheduler.addActivity(activity);
    }

    const result = await scheduler.evaluateAsync();

    if (!verifySchedule(result.selected)) {
        throw new ActivitySelectionError(
            "The resulting schedule contains overlapping activities."
        );
    }

    console.log("\nFINAL SCHEDULE");

    result.selected.forEach((activity, index) => {
        console.log(
            `${index + 1}. ${activity.name}: ` +
            `[${activity.start}, ${activity.end})`
        );
    });

    // Boundary-condition tests.
    const touching = ActivityScheduler.fromRecords([
        { id: "T1", name: "First", start: 1, end: 2 },
        { id: "T2", name: "Second", start: 2, end: 3 },
        { id: "T3", name: "Third", start: 3, end: 4 }
    ]);

    const touchingResult = touching.evaluate();

    console.assert(touchingResult.selectedCount === 3);

    const empty = new ActivityScheduler().evaluate();

    console.assert(empty.selectedCount === 0);

    console.assert(scheduler.removeActivity("A9") === true);
    console.assert(scheduler.removeActivity("UNKNOWN") === false);

    try {
        new Activity("INVALID", "Invalid", 5, 5);
        throw new Error("Invalid interval was accepted.");
    } catch (error) {
        if (!(error instanceof RangeError)) {
            throw error;
        }
    }

    console.log("\nAll JavaScript validation checks passed.");
    console.log("Sorting complexity: O(n log n)");
    console.log("Selection complexity: O(n)");
}

main().catch(error => {
    console.error(`Scheduling failure: ${error.message}`);
    process.exitCode = 1;
});
