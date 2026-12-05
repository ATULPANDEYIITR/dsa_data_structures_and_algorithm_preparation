import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.function.Consumer;
import java.util.stream.Collectors;

public class ActivitySelectionApp {

    public enum Decision {
        SELECTED,
        REJECTED
    }

    public enum ScheduleStatus {
        CREATED,
        VALIDATED,
        COMPLETED,
        FAILED
    }

    public record Activity(
        String id,
        String name,
        double start,
        double finish
    ) {
        public Activity {
            if (id == null || id.isBlank()) {
                throw new IllegalArgumentException(
                    "Activity ID cannot be empty."
                );
            }

            if (name == null || name.isBlank()) {
                throw new IllegalArgumentException(
                    "Activity name cannot be empty."
                );
            }

            if (!Double.isFinite(start) ||
                !Double.isFinite(finish)) {
                throw new IllegalArgumentException(
                    "Activity times must be finite."
                );
            }

            if (start >= finish) {
                throw new IllegalArgumentException(
                    "Start must be earlier than finish."
                );
            }
        }

        public double duration() {
            return finish - start;
        }
    }

    public record ActivityDecision(
        Activity activity,
        Decision decision,
        String reason
    ) {}

    public record ScheduleResult(
        List<Activity> selected,
        List<ActivityDecision> decisions,
        double totalDuration,
        ScheduleStatus status
    ) {
        public ScheduleResult {
            selected = List.copyOf(selected);
            decisions = List.copyOf(decisions);
            Objects.requireNonNull(status);
        }

        public long selectedCount() {
            return selected.size();
        }
    }

    public static class SchedulingException
        extends RuntimeException {

        public SchedulingException(String message) {
            super(message);
        }
    }

    public interface ActivitySelectionStrategy {
        ScheduleResult select(List<Activity> activities);
    }

    public static class ActivityValidator {

        public static List<Activity> validate(
            List<Activity> activities
        ) {
            if (activities == null) {
                throw new SchedulingException(
                    "Activity collection cannot be null."
                );
            }

            Set<String> identifiers = new HashSet<>();

            for (Activity activity : activities) {
                if (activity == null) {
                    throw new SchedulingException(
                        "Activity collection contains null."
                    );
                }

                if (!identifiers.add(activity.id())) {
                    throw new SchedulingException(
                        "Duplicate activity ID: " + activity.id()
                    );
                }
            }

            return List.copyOf(activities);
        }
    }

    public static class GreedyActivitySelection
        implements ActivitySelectionStrategy {

        private static final Comparator<Activity> FINISH_ORDER =
            Comparator.comparingDouble(Activity::finish)
                .thenComparingDouble(Activity::start)
                .thenComparing(Activity::id);

        @Override
        public ScheduleResult select(
            List<Activity> input
        ) {
            List<Activity> activities =
                ActivityValidator.validate(input);

            List<Activity> ordered = activities.stream()
                .sorted(FINISH_ORDER)
                .collect(Collectors.toCollection(ArrayList::new));

            List<Activity> selected = new ArrayList<>();
            List<ActivityDecision> decisions = new ArrayList<>();

            double lastFinish =
                Double.NEGATIVE_INFINITY;

            double totalDuration = 0.0;

            for (Activity activity : ordered) {

                if (activity.start() >= lastFinish) {
                    selected.add(activity);

                    decisions.add(
                        new ActivityDecision(
                            activity,
                            Decision.SELECTED,
                            "Compatible with previously selected activities"
                        )
                    );

                    totalDuration += activity.duration();
                    lastFinish = activity.finish();

                } else {
                    decisions.add(
                        new ActivityDecision(
                            activity,
                            Decision.REJECTED,
                            "Overlaps a previously selected activity"
                        )
                    );
                }
            }

            return new ScheduleResult(
                selected,
                decisions,
                totalDuration,
                ScheduleStatus.COMPLETED
            );
        }
    }

    public static class SchedulingService {

        private final ActivitySelectionStrategy strategy;

        private final List<Consumer<ScheduleResult>> listeners =
            new ArrayList<>();

        private ScheduleStatus status =
            ScheduleStatus.CREATED;

        public SchedulingService(
            ActivitySelectionStrategy strategy
        ) {
            this.strategy = Objects.requireNonNull(strategy);
        }

        public void addListener(
            Consumer<ScheduleResult> listener
        ) {
            listeners.add(Objects.requireNonNull(listener));
        }

        public ScheduleStatus getStatus() {
            return status;
        }

        public ScheduleResult execute(
            List<Activity> activities
        ) {
            if (status == ScheduleStatus.VALIDATED) {
                throw new SchedulingException(
                    "A scheduling operation is already running."
                );
            }

            status = ScheduleStatus.VALIDATED;

            try {
                List<Activity> validated =
                    ActivityValidator.validate(activities);

                ScheduleResult result =
                    strategy.select(validated);

                verifyResult(result);

                status = ScheduleStatus.COMPLETED;

                ScheduleResult completed =
                    new ScheduleResult(
                        result.selected(),
                        result.decisions(),
                        result.totalDuration(),
                        status
                    );

                // Listeners observe a completed, immutable result.
                for (Consumer<ScheduleResult> listener : listeners) {
                    try {
                        listener.accept(completed);
                    } catch (RuntimeException listenerError) {
                        System.err.println(
                            "Listener failure: "
                            + listenerError.getMessage()
                        );
                    }
                }

                return completed;

            } catch (RuntimeException error) {
                status = ScheduleStatus.FAILED;
                throw error;
            }
        }

        private void verifyResult(ScheduleResult result) {
            List<Activity> ordered =
                result.selected().stream()
                    .sorted(Comparator.comparingDouble(Activity::start))
                    .toList();

            for (int i = 1; i < ordered.size(); i++) {
                if (
                    ordered.get(i).start()
                    < ordered.get(i - 1).finish()
                ) {
                    throw new SchedulingException(
                        "Selected schedule contains overlapping activities."
                    );
                }
            }

            double calculatedDuration =
                result.selected().stream()
                    .mapToDouble(Activity::duration)
                    .sum();

            if (
                Math.abs(
                    calculatedDuration - result.totalDuration()
                ) > 1e-9
            ) {
                throw new SchedulingException(
                    "Schedule duration validation failed."
                );
            }
        }
    }

    private static List<Activity> createActivities() {
        return List.of(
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
        );
    }

    private static void runTests() {
        GreedyActivitySelection strategy =
            new GreedyActivitySelection();

        ScheduleResult result =
            strategy.select(createActivities());

        if (result.selectedCount() != 4) {
            throw new AssertionError(
                "Unexpected selected activity count."
            );
        }

        List<String> expected = List.of(
            "A1", "A4", "A5", "A10"
        );

        List<String> actual =
            result.selected().stream()
                .map(Activity::id)
                .toList();

        if (!expected.equals(actual)) {
            throw new AssertionError(
                "Unexpected selection order: " + actual
            );
        }

        // Empty collection.
        if (strategy.select(List.of()).selectedCount() != 0) {
            throw new AssertionError("Empty input test failed.");
        }

        // Touching intervals.
        ScheduleResult touching = strategy.select(List.of(
            new Activity("T1", "First", 1, 2),
            new Activity("T2", "Second", 2, 3),
            new Activity("T3", "Third", 3, 4)
        ));

        if (touching.selectedCount() != 3) {
            throw new AssertionError("Boundary test failed.");
        }

        // Duplicate identifiers.
        try {
            strategy.select(List.of(
                new Activity("D1", "First", 1, 2),
                new Activity("D1", "Second", 3, 4)
            ));

            throw new AssertionError(
                "Duplicate identifiers were accepted."
            );

        } catch (SchedulingException expectedException) {
            // Expected validation failure.
        }

        // Invalid intervals.
        try {
            new Activity("I1", "Invalid", 5, 5);

            throw new AssertionError(
                "Invalid interval was accepted."
            );

        } catch (IllegalArgumentException expectedException) {
            // Expected validation failure.
        }

        // Non-finite times.
        try {
            new Activity(
                "N1",
                "Invalid",
                Double.NaN,
                5
            );

            throw new AssertionError(
                "NaN was accepted."
            );

        } catch (IllegalArgumentException expectedException) {
            // Expected validation failure.
        }

        System.out.println("All Java 17 tests passed.");
    }

    private static void printReport(
        ScheduleResult result
    ) {
        System.out.println("\nENTERPRISE ACTIVITY SCHEDULE");
        System.out.println(
            "---------------------------------------------------------------"
        );

        System.out.printf(
            "%-10s %-22s %10s %10s %-12s%n",
            "ID",
            "Activity",
            "Start",
            "Finish",
            "Decision"
        );

        for (ActivityDecision decision : result.decisions()) {
            Activity activity = decision.activity();

            System.out.printf(
                "%-10s %-22s %10.2f %10.2f %-12s%n",
                activity.id(),
                activity.name(),
                activity.start(),
                activity.finish(),
                decision.decision()
            );
        }

        System.out.println(
            "---------------------------------------------------------------"
        );

        System.out.println(
            "Selected activities: " + result.selectedCount()
        );

        System.out.println(
            "Total occupied duration: " + result.totalDuration()
        );

        System.out.println(
            "Workflow status: " + result.status()
        );

        System.out.println("\nFINAL SELECTION");

        for (int i = 0; i < result.selected().size(); i++) {
            Activity activity = result.selected().get(i);

            System.out.printf(
                "%d. %s [%s, %s)%n",
                i + 1,
                activity.name(),
                activity.start(),
                activity.finish()
            );
        }
    }

    public static void main(String[] args) {
        try {
            runTests();

            SchedulingService service =
                new SchedulingService(
                    new GreedyActivitySelection()
                );

            service.addListener(result ->
                System.out.println(
                    "\nSchedule event received: "
                    + result.selectedCount()
                    + " activities selected."
                )
            );

            ScheduleResult result =
                service.execute(createActivities());

            printReport(result);

            System.out.println("\nComplexity");
            System.out.println("Sorting: O(n log n)");
            System.out.println("Selection: O(n)");
            System.out.println("Storage: O(n)");

        } catch (RuntimeException error) {
            System.err.println(
                "Scheduling failed: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
