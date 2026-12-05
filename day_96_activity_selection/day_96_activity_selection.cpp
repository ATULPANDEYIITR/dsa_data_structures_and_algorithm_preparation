#include <algorithm>
#include <cassert>
#include <cmath>
#include <exception>
#include <iomanip>
#include <iostream>
#include <limits>
#include <set>
#include <stdexcept>
#include <string>
#include <unordered_set>
#include <vector>

using namespace std;

enum class ActivityStatus {
    Selected,
    Rejected
};

struct Activity {
    string id;
    string name;
    double start;
    double finish;
};

struct SelectionResult {
    vector<Activity> selected;
    vector<pair<Activity, ActivityStatus>> decisions;
    double totalDuration = 0.0;
};

class ActivitySelectionError : public runtime_error {
public:
    explicit ActivitySelectionError(const string& message)
        : runtime_error(message) {}
};

class ActivityValidator {
public:
    static void validate(const vector<Activity>& activities) {
        unordered_set<string> identifiers;

        for (const auto& activity : activities) {
            if (activity.id.empty()) {
                throw ActivitySelectionError(
                    "Activity ID cannot be empty."
                );
            }

            if (activity.name.empty()) {
                throw ActivitySelectionError(
                    "Activity name cannot be empty."
                );
            }

            if (!isfinite(activity.start) ||
                !isfinite(activity.finish)) {
                throw ActivitySelectionError(
                    "Activity times must be finite."
                );
            }

            if (activity.start >= activity.finish) {
                throw ActivitySelectionError(
                    "Activity start must be earlier than finish."
                );
            }

            if (!identifiers.insert(activity.id).second) {
                throw ActivitySelectionError(
                    "Duplicate activity ID: " + activity.id
                );
            }
        }
    }
};

class ActivitySelectionEngine {
public:
    SelectionResult execute(vector<Activity> activities) const {
        ActivityValidator::validate(activities);

        // Greedy ordering: earliest finishing activity first.
        sort(
            activities.begin(),
            activities.end(),
            [](const Activity& a, const Activity& b) {
                if (a.finish != b.finish) {
                    return a.finish < b.finish;
                }

                if (a.start != b.start) {
                    return a.start < b.start;
                }

                return a.id < b.id;
            }
        );

        SelectionResult result;

        double lastFinish =
            -numeric_limits<double>::infinity();

        for (const auto& activity : activities) {
            if (activity.start >= lastFinish) {
                result.selected.push_back(activity);

                result.decisions.emplace_back(
                    activity,
                    ActivityStatus::Selected
                );

                result.totalDuration +=
                    activity.finish - activity.start;

                lastFinish = activity.finish;
            } else {
                result.decisions.emplace_back(
                    activity,
                    ActivityStatus::Rejected
                );
            }
        }

        return result;
    }

    static bool verify(const vector<Activity>& selected) {
        vector<Activity> ordered = selected;

        sort(
            ordered.begin(),
            ordered.end(),
            [](const Activity& a, const Activity& b) {
                return a.start < b.start;
            }
        );

        for (size_t i = 1; i < ordered.size(); ++i) {
            if (ordered[i].start < ordered[i - 1].finish) {
                return false;
            }
        }

        return true;
    }
};

class ScheduleReporter {
public:
    static void print(const SelectionResult& result) {
        cout << "\nACTIVITY DECISION REPORT\n";
        cout << string(75, '=') << '\n';

        cout << left
             << setw(12) << "ID"
             << setw(22) << "Activity"
             << right
             << setw(10) << "Start"
             << setw(10) << "Finish"
             << setw(16) << "Decision"
             << '\n';

        cout << string(75, '-') << '\n';

        for (const auto& decision : result.decisions) {
            const Activity& activity = decision.first;

            const string status =
                decision.second == ActivityStatus::Selected
                ? "SELECTED"
                : "REJECTED";

            cout << left
                 << setw(12) << activity.id
                 << setw(22) << activity.name
                 << right
                 << fixed << setprecision(2)
                 << setw(10) << activity.start
                 << setw(10) << activity.finish
                 << setw(16) << status
                 << '\n';
        }

        cout << string(75, '-') << '\n';

        cout << "Total activities: "
             << result.decisions.size() << '\n';

        cout << "Selected activities: "
             << result.selected.size() << '\n';

        cout << "Total occupied duration: "
             << result.totalDuration << '\n';

        cout << "\nSELECTED SCHEDULE\n";

        for (size_t i = 0; i < result.selected.size(); ++i) {
            const auto& activity = result.selected[i];

            cout << i + 1 << ". "
                 << activity.name
                 << " [" << activity.start
                 << ", " << activity.finish << ")\n";
        }
    }
};

vector<Activity> sampleActivities() {
    return {
        {"A1", "Lecture", 1, 4},
        {"A2", "Meeting", 3, 5},
        {"A3", "Workshop", 0, 6},
        {"A4", "Interview", 5, 7},
        {"A5", "Training", 8, 9},
        {"A6", "Conference", 5, 9},
        {"A7", "Presentation", 6, 10},
        {"A8", "Discussion", 8, 11},
        {"A9", "Seminar", 2, 14},
        {"A10", "Review", 12, 16}
    };
}

void runTests() {
    ActivitySelectionEngine engine;

    // Main scheduling scenario.
    const auto result = engine.execute(sampleActivities());

    assert(result.selected.size() == 4);
    assert(ActivitySelectionEngine::verify(result.selected));

    assert(result.selected[0].id == "A1");
    assert(result.selected[1].id == "A4");
    assert(result.selected[2].id == "A5");
    assert(result.selected[3].id == "A10");

    // Empty input.
    assert(engine.execute({}).selected.empty());

    // Single activity.
    const auto single = engine.execute({
        {"S1", "Single", 1, 2}
    });

    assert(single.selected.size() == 1);

    // Touching intervals.
    const auto touching = engine.execute({
        {"T1", "First", 1, 2},
        {"T2", "Second", 2, 3},
        {"T3", "Third", 3, 4}
    });

    assert(touching.selected.size() == 3);

    // Overlapping activities cannot both be selected.
    const auto overlapping = engine.execute({
        {"O1", "First", 1, 5},
        {"O2", "Second", 2, 4}
    });

    assert(overlapping.selected.size() == 1);
    assert(overlapping.selected[0].id == "O2");

    // Duplicate IDs.
    bool duplicateRejected = false;

    try {
        engine.execute({
            {"D1", "First", 1, 2},
            {"D1", "Second", 3, 4}
        });
    } catch (const ActivitySelectionError&) {
        duplicateRejected = true;
    }

    assert(duplicateRejected);

    // Invalid intervals.
    bool invalidRejected = false;

    try {
        engine.execute({
            {"I1", "Invalid", 5, 5}
        });
    } catch (const ActivitySelectionError&) {
        invalidRejected = true;
    }

    assert(invalidRejected);

    // Non-finite values.
    bool nanRejected = false;

    try {
        engine.execute({
            {"N1", "Invalid", nan(""), 5}
        });
    } catch (const ActivitySelectionError&) {
        nanRejected = true;
    }

    assert(nanRejected);

    cout << "All C++17 tests passed.\n";
}

int main() {
    try {
        runTests();

        ActivitySelectionEngine engine;

        const SelectionResult result =
            engine.execute(sampleActivities());

        ScheduleReporter::print(result);

        cout << "\nAlgorithm characteristics\n";
        cout << "Sorting: O(n log n)\n";
        cout << "Greedy selection: O(n)\n";
        cout << "Additional storage: O(n)\n";

        return 0;
    } catch (const exception& error) {
        cerr << "Scheduling error: "
             << error.what() << '\n';

        return 1;
    }
}
