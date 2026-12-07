#include <algorithm>
#include <cassert>
#include <iostream>
#include <map>
#include <set>
#include <stdexcept>
#include <string>
#include <tuple>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

/*
 * Scheduling and Interval Problems
 *
 * C++17 repository of scheduling algorithms:
 * 1. Interval merging.
 * 2. Minimum resource allocation.
 * 3. Greedy interval selection.
 * 4. Weighted job scheduling.
 * 5. Meeting booking and cancellation.
 *
 * Intervals are half-open: [start, end).
 */

class SchedulingException : public runtime_error {
public:
    explicit SchedulingException(const string& message)
        : runtime_error(message) {}
};

struct Interval {
    int start;
    int end;

    Interval(int s, int e) : start(s), end(e) {
        if (s >= e) {
            throw SchedulingException(
                "Interval start must be less than end."
            );
        }
    }

    int duration() const {
        return end - start;
    }

    bool overlaps(const Interval& other) const {
        return start < other.end && other.start < end;
    }

    bool operator==(const Interval& other) const {
        return start == other.start && end == other.end;
    }
};

struct Job {
    string id;
    Interval interval;
    long long profit;

    Job(string identifier, int start, int end, long long value)
        : id(move(identifier)),
          interval(start, end),
          profit(value) {
        if (id.empty()) {
            throw SchedulingException("Job ID cannot be empty.");
        }

        if (profit < 0) {
            throw SchedulingException("Profit cannot be negative.");
        }
    }
};

struct JobResult {
    long long maximumProfit;
    vector<Job> selected;
};

vector<Interval> mergeIntervals(
    vector<Interval> intervals,
    bool mergeAdjacent = false
) {
    sort(
        intervals.begin(),
        intervals.end(),
        [](const Interval& a, const Interval& b) {
            return tie(a.start, a.end) <
                   tie(b.start, b.end);
        }
    );

    vector<Interval> result;

    for (const auto& current : intervals) {
        if (result.empty()) {
            result.push_back(current);
            continue;
        }

        Interval& previous = result.back();

        bool connected = mergeAdjacent
            ? current.start <= previous.end
            : current.start < previous.end;

        if (connected) {
            previous.end = max(previous.end, current.end);
        } else {
            result.push_back(current);
        }
    }

    return result;
}

int minimumPlatforms(const vector<Interval>& intervals) {
    // pair(timestamp, delta); departures are processed first.
    vector<pair<int, int>> events;

    for (const auto& interval : intervals) {
        events.emplace_back(interval.start, 1);
        events.emplace_back(interval.end, -1);
    }

    sort(
        events.begin(),
        events.end(),
        [](const auto& a, const auto& b) {
            return tie(a.first, a.second) <
                   tie(b.first, b.second);
        }
    );

    int active = 0;
    int maximum = 0;

    for (const auto& event : events) {
        active += event.second;
        maximum = max(maximum, active);
    }

    return maximum;
}

vector<Interval> selectMaximumIntervals(
    vector<Interval> intervals
) {
    sort(
        intervals.begin(),
        intervals.end(),
        [](const Interval& a, const Interval& b) {
            return tie(a.end, a.start) <
                   tie(b.end, b.start);
        }
    );

    vector<Interval> selected;
    int lastEnd = 0;
    bool first = true;

    for (const auto& interval : intervals) {
        if (first || interval.start >= lastEnd) {
            selected.push_back(interval);
            lastEnd = interval.end;
            first = false;
        }
    }

    return selected;
}

JobResult weightedJobScheduling(vector<Job> jobs) {
    sort(
        jobs.begin(),
        jobs.end(),
        [](const Job& a, const Job& b) {
            return tie(a.interval.end, a.interval.start) <
                   tie(b.interval.end, b.interval.start);
        }
    );

    set<string> identifiers;

    for (const auto& job : jobs) {
        if (!identifiers.insert(job.id).second) {
            throw SchedulingException("Duplicate job ID.");
        }
    }

    int n = static_cast<int>(jobs.size());

    vector<int> ends(n);

    for (int i = 0; i < n; ++i) {
        ends[i] = jobs[i].interval.end;
    }

    vector<long long> dp(n + 1, 0);
    vector<int> previous(n, -1);
    vector<bool> take(n, false);

    for (int i = 0; i < n; ++i) {
        // Find last job ending no later than current start.
        auto it = upper_bound(
            ends.begin(),
            ends.begin() + i,
            jobs[i].interval.start
        );

        int p = static_cast<int>(
            distance(ends.begin(), it)
        ) - 1;

        previous[i] = p;

        long long include =
            jobs[i].profit + dp[p + 1];

        long long exclude = dp[i];

        if (include > exclude) {
            dp[i + 1] = include;
            take[i] = true;
        } else {
            dp[i + 1] = exclude;
        }
    }

    vector<Job> selected;
    int index = n - 1;

    while (index >= 0) {
        if (take[index]) {
            selected.push_back(jobs[index]);
            index = previous[index];
        } else {
            --index;
        }
    }

    reverse(selected.begin(), selected.end());

    return {dp[n], selected};
}

enum class MeetingStatus {
    CONFIRMED,
    CANCELLED
};

string statusName(MeetingStatus status) {
    return status == MeetingStatus::CONFIRMED
        ? "CONFIRMED"
        : "CANCELLED";
}

struct Meeting {
    string id;
    string title;
    Interval interval;
    set<string> participants;
    MeetingStatus status;

    Meeting(
        string identifier,
        string meetingTitle,
        int start,
        int end,
        set<string> attendees
    )
        : id(move(identifier)),
          title(move(meetingTitle)),
          interval(start, end),
          participants(move(attendees)),
          status(MeetingStatus::CONFIRMED) {

        if (id.empty() || title.empty()) {
            throw SchedulingException(
                "Meeting ID and title are required."
            );
        }

        if (participants.empty()) {
            throw SchedulingException(
                "A meeting requires participants."
            );
        }

        if (participants.count("") != 0) {
            throw SchedulingException(
                "Participant names cannot be empty."
            );
        }
    }
};

class MeetingScheduler {
private:
    unordered_map<string, Meeting> meetings;

public:
    void book(const Meeting& meeting) {
        if (meetings.count(meeting.id)) {
            throw SchedulingException(
                "Meeting ID already exists."
            );
        }

        for (const auto& entry : meetings) {
            const Meeting& existing = entry.second;

            if (
                existing.status == MeetingStatus::CONFIRMED &&
                meeting.interval.overlaps(existing.interval)
            ) {
                throw SchedulingException(
                    "Meeting overlaps with " + existing.id
                );
            }
        }

        meetings.emplace(meeting.id, meeting);
    }

    bool cancel(const string& meetingId) {
        auto it = meetings.find(meetingId);

        if (it == meetings.end()) {
            return false;
        }

        if (it->second.status == MeetingStatus::CANCELLED) {
            return false;
        }

        it->second.status = MeetingStatus::CANCELLED;
        return true;
    }

    vector<Interval> availableSlots(
        const Interval& workingHours,
        int duration
    ) const {
        if (duration <= 0) {
            throw SchedulingException(
                "Requested duration must be positive."
            );
        }

        vector<Interval> busy;

        for (const auto& entry : meetings) {
            const Meeting& meeting = entry.second;

            if (
                meeting.status != MeetingStatus::CONFIRMED ||
                !meeting.interval.overlaps(workingHours)
            ) {
                continue;
            }

            busy.emplace_back(
                max(meeting.interval.start, workingHours.start),
                min(meeting.interval.end, workingHours.end)
            );
        }

        busy = mergeIntervals(move(busy));

        vector<Interval> available;
        int cursor = workingHours.start;

        for (const auto& interval : busy) {
            if (interval.start - cursor >= duration) {
                available.emplace_back(cursor, interval.start);
            }

            cursor = max(cursor, interval.end);
        }

        if (workingHours.end - cursor >= duration) {
            available.emplace_back(cursor, workingHours.end);
        }

        return available;
    }

    vector<Meeting> list() const {
        vector<Meeting> result;

        for (const auto& entry : meetings) {
            result.push_back(entry.second);
        }

        sort(
            result.begin(),
            result.end(),
            [](const Meeting& a, const Meeting& b) {
                return tie(a.interval.start, a.id) <
                       tie(b.interval.start, b.id);
            }
        );

        return result;
    }
};

void runTests() {
    auto merged = mergeIntervals({
        Interval(1, 4),
        Interval(3, 7),
        Interval(8, 10)
    });

    assert(merged.size() == 2);
    assert(merged[0] == Interval(1, 7));

    assert(
        minimumPlatforms({
            Interval(900, 940),
            Interval(910, 950),
            Interval(940, 1000)
        }) == 2
    );

    assert(
        minimumPlatforms({
            Interval(10, 20),
            Interval(20, 30)
        }) == 1
    );

    auto selected = selectMaximumIntervals({
        Interval(1, 3),
        Interval(2, 5),
        Interval(3, 6),
        Interval(6, 8)
    });

    assert(selected.size() == 3);

    auto result = weightedJobScheduling({
        Job("A", 1, 3, 50),
        Job("B", 2, 5, 100),
        Job("C", 4, 6, 70),
        Job("D", 6, 8, 60)
    });

    assert(result.maximumProfit == 180);

    MeetingScheduler scheduler;

    scheduler.book(
        Meeting(
            "M1",
            "Planning",
            540,
            600,
            {"Alice", "Bob"}
        )
    );

    bool conflictDetected = false;

    try {
        scheduler.book(
            Meeting(
                "M2",
                "Conflicting meeting",
                570,
                630,
                {"Charlie"}
            )
        );
    } catch (const SchedulingException&) {
        conflictDetected = true;
    }

    assert(conflictDetected);
    assert(scheduler.cancel("M1"));
    assert(!scheduler.cancel("M1"));

    cout << "All C++17 tests passed.\n";
}

void demonstrate() {
    cout << "\nSCHEDULING AND INTERVAL ENGINE\n";
    cout << "================================\n";

    cout << "\n1. Interval merging\n";

    for (const auto& interval : mergeIntervals({
        Interval(1, 5),
        Interval(3, 7),
        Interval(8, 10)
    })) {
        cout << "[" << interval.start
             << ", " << interval.end << ")\n";
    }

    cout << "\n2. Minimum platforms\n";

    cout << minimumPlatforms({
        Interval(900, 940),
        Interval(910, 950),
        Interval(940, 1000),
        Interval(1100, 1200)
    }) << " platforms required\n";

    cout << "\n3. Greedy interval selection\n";

    for (const auto& interval : selectMaximumIntervals({
        Interval(1, 4),
        Interval(3, 5),
        Interval(5, 7),
        Interval(6, 9)
    })) {
        cout << "[" << interval.start
             << ", " << interval.end << ")\n";
    }

    cout << "\n4. Weighted job scheduling\n";

    JobResult result = weightedJobScheduling({
        Job("J1", 1, 3, 50),
        Job("J2", 2, 5, 100),
        Job("J3", 4, 6, 70),
        Job("J4", 6, 8, 60)
    });

    for (const auto& job : result.selected) {
        cout << job.id << ": profit=" << job.profit
             << ", interval=["
             << job.interval.start << ", "
             << job.interval.end << ")\n";
    }

    cout << "Maximum profit: "
         << result.maximumProfit << '\n';

    cout << "\n5. Meeting scheduling\n";

    MeetingScheduler scheduler;

    scheduler.book(
        Meeting(
            "M101",
            "Project Review",
            540,
            600,
            {"Alice", "Bob"}
        )
    );

    scheduler.book(
        Meeting(
            "M102",
            "Technical Review",
            630,
            690,
            {"Alice", "Charlie"}
        )
    );

    for (const auto& slot :
         scheduler.availableSlots(Interval(540, 1020), 60)) {
        cout << "Available: ["
             << slot.start << ", "
             << slot.end << ")\n";
    }
}

int main(int argc, char* argv[]) {
    try {
        bool testMode = false;

        for (int i = 1; i < argc; ++i) {
            if (string(argv[i]) == "--test") {
                testMode = true;
            }
        }

        if (testMode) {
            runTests();
        } else {
            demonstrate();
        }

        return 0;

    } catch (const exception& error) {
        cerr << "Scheduling error: "
             << error.what() << '\n';

        return 1;
    }
}
