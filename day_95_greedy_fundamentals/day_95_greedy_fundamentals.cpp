#include <algorithm>
#include <cassert>
#include <cmath>
#include <iostream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <string>
#include <tuple>
#include <vector>

using namespace std;

enum class Decision {
    Selected,
    Rejected
};

struct Activity {
    string id;
    int start;
    int finish;
    int value;
};

struct ActivityDecision {
    Activity activity;
    Decision decision;
    string reason;
};

struct ScheduleResult {
    vector<Activity> selected;
    vector<ActivityDecision> decisions;
};

class GreedyError : public runtime_error {
public:
    explicit GreedyError(const string& message)
        : runtime_error(message) {}
};

class GovernanceEngine {
private:
    static void validate(const vector<Activity>& activities) {
        for (size_t i = 0; i < activities.size(); ++i) {
            const auto& activity = activities[i];

            if (activity.id.empty() ||
                activity.start < 0 ||
                activity.finish <= activity.start ||
                activity.value < 0) {
                throw GreedyError("Invalid activity data.");
            }

            for (size_t j = i + 1; j < activities.size(); ++j) {
                if (activity.id == activities[j].id) {
                    throw GreedyError("Duplicate activity ID.");
                }
            }
        }
    }

public:
    /*
     * Earliest-finish-time greedy algorithm.
     *
     * The earliest finishing compatible activity leaves
     * the maximum remaining time for subsequent activities.
     *
     * Time complexity: O(n log n).
     * Space complexity: O(n).
     */
    ScheduleResult schedule(
        const vector<Activity>& activities
    ) const {
        validate(activities);

        vector<Activity> ordered = activities;

        sort(
            ordered.begin(),
            ordered.end(),
            [](const Activity& a, const Activity& b) {
                return tie(a.finish, a.start, a.id) <
                       tie(b.finish, b.start, b.id);
            }
        );

        ScheduleResult result;
        int lastFinish = -1;

        for (const auto& activity : ordered) {
            if (activity.start >= lastFinish) {
                result.selected.push_back(activity);
                result.decisions.push_back({
                    activity,
                    Decision::Selected,
                    "Earliest-finish feasible choice."
                });

                lastFinish = activity.finish;
            } else {
                result.decisions.push_back({
                    activity,
                    Decision::Rejected,
                    "Conflicts with selected schedule."
                });
            }
        }

        return result;
    }

    /*
     * Weighted interval scheduling.
     *
     * Unlike ordinary interval scheduling, maximizing
     * total value requires dynamic programming.
     *
     * p[i] identifies the last compatible earlier activity.
     *
     * Time complexity: O(n log n).
     * Space complexity: O(n).
     */
    ScheduleResult optimalWeightedSchedule(
        const vector<Activity>& activities
    ) const {
        validate(activities);

        vector<Activity> ordered = activities;

        sort(
            ordered.begin(),
            ordered.end(),
            [](const Activity& a, const Activity& b) {
                return tie(a.finish, a.start, a.id) <
                       tie(b.finish, b.start, b.id);
            }
        );

        const int n = static_cast<int>(ordered.size());

        vector<int> finishes;
        for (const auto& activity : ordered) {
            finishes.push_back(activity.finish);
        }

        vector<int> previous(n, -1);

        for (int i = 0; i < n; ++i) {
            auto it = upper_bound(
                finishes.begin(),
                finishes.begin() + i,
                ordered[i].start
            );

            previous[i] = static_cast<int>(
                distance(finishes.begin(), it)
            ) - 1;
        }

        vector<long long> dp(n + 1, 0);
        vector<bool> take(n, false);

        for (int i = 1; i <= n; ++i) {
            long long include =
                ordered[i - 1].value +
                dp[previous[i - 1] + 1];

            long long exclude = dp[i - 1];

            dp[i] = max(include, exclude);
            take[i - 1] = include > exclude;
        }

        // Reconstruct the selected optimal schedule.
        vector<Activity> chosen;
        int i = n;

        while (i > 0) {
            int index = i - 1;

            long long include =
                ordered[index].value +
                dp[previous[index] + 1];

            if (include > dp[i - 1]) {
                chosen.push_back(ordered[index]);
                i = previous[index] + 1;
            } else {
                --i;
            }
        }

        reverse(chosen.begin(), chosen.end());

        ScheduleResult result;
        result.selected = chosen;

        for (const auto& activity : ordered) {
            bool found = any_of(
                chosen.begin(),
                chosen.end(),
                [&](const Activity& selected) {
                    return selected.id == activity.id;
                }
            );

            result.decisions.push_back({
                activity,
                found ? Decision::Selected : Decision::Rejected,
                found ? "Included in optimal weighted schedule."
                      : "Excluded by global value optimization."
            });
        }

        return result;
    }

    /*
     * Exhaustive benchmark for small datasets.
     * Checks whether an ordinary greedy schedule achieves
     * the maximum possible activity count.
     */
    int bruteForceMaximumCount(
        const vector<Activity>& activities
    ) const {
        validate(activities);

        if (activities.size() > 20) {
            throw GreedyError(
                "Exhaustive verification supports at most 20 activities."
            );
        }

        const size_t n = activities.size();
        int best = 0;

        for (unsigned long long mask = 0;
             mask < (1ULL << n);
             ++mask) {
            vector<Activity> subset;

            for (size_t i = 0; i < n; ++i) {
                if (mask & (1ULL << i)) {
                    subset.push_back(activities[i]);
                }
            }

            sort(
                subset.begin(),
                subset.end(),
                [](const Activity& a, const Activity& b) {
                    return a.start < b.start;
                }
            );

            bool feasible = true;

            for (size_t i = 1; i < subset.size(); ++i) {
                if (subset[i].start < subset[i - 1].finish) {
                    feasible = false;
                    break;
                }
            }

            if (feasible) {
                best = max(best, static_cast<int>(subset.size()));
            }
        }

        return best;
    }
};

void printResult(const ScheduleResult& result) {
    cout << "\nSelected activities:\n";

    for (const auto& activity : result.selected) {
        cout << activity.id
             << " [" << activity.start
             << ", " << activity.finish
             << ") value=" << activity.value << '\n';
    }

    cout << "\nDecision audit:\n";

    for (const auto& entry : result.decisions) {
        cout << entry.activity.id << ": "
             << (entry.decision == Decision::Selected
                     ? "SELECTED"
                     : "REJECTED")
             << " | " << entry.reason << '\n';
    }
}

int main() {
    try {
        GovernanceEngine engine;

        vector<Activity> activities = {
            {"A", 1, 4, 5},
            {"B", 3, 5, 6},
            {"C", 0, 6, 15},
            {"D", 5, 7, 5},
            {"E", 8, 9, 4},
            {"F", 5, 9, 8}
        };

        cout << "GREEDY INTERVAL SCHEDULING ENGINE\n";

        auto greedy = engine.schedule(activities);
        printResult(greedy);

        int greedyCount =
            static_cast<int>(greedy.selected.size());

        int optimalCount =
            engine.bruteForceMaximumCount(activities);

        cout << "\nCardinality verification:\n";
        cout << "Greedy count: " << greedyCount << '\n';
        cout << "Optimal count: " << optimalCount << '\n';

        assert(greedyCount == optimalCount);

        /*
         * Counterexample:
         * Greedy maximizes activity count, not total value.
         */
        vector<Activity> weighted = {
            {"A", 0, 3, 5},
            {"B", 3, 6, 5},
            {"C", 0, 6, 15}
        };

        auto weightedGreedy = engine.schedule(weighted);
        auto weightedOptimal =
            engine.optimalWeightedSchedule(weighted);

        auto totalValue = [](const vector<Activity>& selected) {
            long long total = 0;

            for (const auto& activity : selected) {
                total += activity.value;
            }

            return total;
        };

        long long greedyValue =
            totalValue(weightedGreedy.selected);

        long long optimalValue =
            totalValue(weightedOptimal.selected);

        cout << "\nWEIGHTED SCHEDULING COUNTEREXAMPLE\n";
        cout << "Greedy value: " << greedyValue << '\n';
        cout << "Optimal value: " << optimalValue << '\n';

        printResult(weightedOptimal);

        assert(greedyValue == 10);
        assert(optimalValue == 15);

        /*
         * Empty input is a valid empty schedule.
         */
        assert(engine.schedule({}).selected.empty());

        /*
         * Invalid intervals must not enter the scheduling engine.
         */
        bool rejected = false;

        try {
            engine.schedule({
                {"INVALID", 5, 2, 10}
            });
        } catch (const GreedyError&) {
            rejected = true;
        }

        assert(rejected);

        cout << "\nAll C++17 assertions passed.\n";

    } catch (const exception& error) {
        cerr << "Execution error: "
             << error.what() << '\n';

        return 1;
    }

    return 0;
}
