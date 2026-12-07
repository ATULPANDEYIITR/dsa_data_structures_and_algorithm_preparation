import java.util.*;
import java.util.stream.Collectors;

/*
 * Scheduling and Interval Problems
 *
 * Enterprise scheduling model.
 *
 * Features:
 * - Immutable interval and job records.
 * - Service-layer booking validation.
 * - Greedy interval selection.
 * - Sweep-line platform calculation.
 * - Weighted job scheduling.
 * - Meeting lifecycle and cancellation.
 * - Resource-specific scheduling.
 * - Explicit scheduling exceptions.
 *
 * Runtime: Java 17.
 * Intervals follow [start, end) semantics.
 */

public class SchedulingEngine {

    enum MeetingStatus {
        CONFIRMED,
        CANCELLED
    }

    enum BookingDecision {
        ACCEPTED,
        REJECTED
    }

    static class SchedulingException extends RuntimeException {
        SchedulingException(String message) {
            super(message);
        }
    }

    static class ConflictException extends SchedulingException {
        ConflictException(String message) {
            super(message);
        }
    }

    record Interval(int start, int end) {

        Interval {
            if (start >= end) {
                throw new SchedulingException(
                    "Start must be less than end."
                );
            }
        }

        int duration() {
            return end - start;
        }

        boolean overlaps(Interval other) {
            return start < other.end &&
                   other.start < end;
        }
    }

    record Job(
        String id,
        Interval interval,
        long profit
    ) {
        Job {
            if (id == null || id.isBlank()) {
                throw new SchedulingException(
                    "Job ID is required."
                );
            }

            Objects.requireNonNull(interval);

            if (profit < 0) {
                throw new SchedulingException(
                    "Profit cannot be negative."
                );
            }
        }
    }

    record JobSchedule(
        long totalProfit,
        List<Job> selectedJobs
    ) {
        JobSchedule {
            selectedJobs = List.copyOf(selectedJobs);
        }
    }

    record Meeting(
        String id,
        String title,
        Interval interval,
        Set<String> participants,
        String resourceId,
        MeetingStatus status
    ) {
        Meeting {
            if (id == null || id.isBlank()) {
                throw new SchedulingException(
                    "Meeting ID is required."
                );
            }

            if (title == null || title.isBlank()) {
                throw new SchedulingException(
                    "Meeting title is required."
                );
            }

            Objects.requireNonNull(interval);
            Objects.requireNonNull(status);

            if (resourceId == null || resourceId.isBlank()) {
                throw new SchedulingException(
                    "Resource ID is required."
                );
            }

            if (participants == null || participants.isEmpty()) {
                throw new SchedulingException(
                    "At least one participant is required."
                );
            }

            participants = participants.stream()
                .map(String::trim)
                .peek(name -> {
                    if (name.isEmpty()) {
                        throw new SchedulingException(
                            "Participant cannot be empty."
                        );
                    }
                })
                .collect(Collectors.toUnmodifiableSet());
        }

        Meeting withStatus(MeetingStatus newStatus) {
            return new Meeting(
                id,
                title,
                interval,
                participants,
                resourceId,
                newStatus
            );
        }
    }

    interface IntervalPolicy {
        boolean isValid(Interval interval);
    }

    static final class StandardIntervalPolicy
            implements IntervalPolicy {

        @Override
        public boolean isValid(Interval interval) {
            return interval != null &&
                   interval.start() < interval.end();
        }
    }

    static List<Interval> mergeIntervals(
        Collection<Interval> intervals,
        boolean mergeAdjacent
    ) {
        List<Interval> ordered = new ArrayList<>(intervals);

        ordered.sort(
            Comparator.comparingInt(Interval::start)
                .thenComparingInt(Interval::end)
        );

        List<Interval> merged = new ArrayList<>();

        for (Interval current : ordered) {
            if (merged.isEmpty()) {
                merged.add(current);
                continue;
            }

            Interval previous =
                merged.get(merged.size() - 1);

            boolean connected = mergeAdjacent
                ? current.start() <= previous.end()
                : current.start() < previous.end();

            if (connected) {
                merged.set(
                    merged.size() - 1,
                    new Interval(
                        previous.start(),
                        Math.max(
                            previous.end(),
                            current.end()
                        )
                    )
                );
            } else {
                merged.add(current);
            }
        }

        return List.copyOf(merged);
    }

    static int minimumPlatforms(
        Collection<Interval> intervals
    ) {
        record Event(int time, int delta) {}

        List<Event> events = new ArrayList<>();

        for (Interval interval : intervals) {
            events.add(new Event(interval.start(), 1));
            events.add(new Event(interval.end(), -1));
        }

        events.sort(
            Comparator.comparingInt(Event::time)
                .thenComparingInt(Event::delta)
        );

        int active = 0;
        int maximum = 0;

        for (Event event : events) {
            active += event.delta();
            maximum = Math.max(maximum, active);
        }

        return maximum;
    }

    static List<Interval> selectMaximumIntervals(
        Collection<Interval> intervals
    ) {
        List<Interval> ordered = new ArrayList<>(intervals);

        ordered.sort(
            Comparator.comparingInt(Interval::end)
                .thenComparingInt(Interval::start)
        );

        List<Interval> selected = new ArrayList<>();
        int lastEnd = Integer.MIN_VALUE;

        for (Interval interval : ordered) {
            if (
                selected.isEmpty() ||
                interval.start() >= lastEnd
            ) {
                selected.add(interval);
                lastEnd = interval.end();
            }
        }

        return List.copyOf(selected);
    }

    static JobSchedule weightedJobScheduling(
        Collection<Job> jobs
    ) {
        List<Job> ordered = new ArrayList<>(jobs);

        Set<String> identifiers = new HashSet<>();

        for (Job job : ordered) {
            if (!identifiers.add(job.id())) {
                throw new SchedulingException(
                    "Duplicate job ID: " + job.id()
                );
            }
        }

        ordered.sort(
            Comparator.comparingInt(
                (Job job) -> job.interval().end()
            ).thenComparingInt(
                job -> job.interval().start()
            )
        );

        int n = ordered.size();

        int[] ends = new int[n];

        for (int i = 0; i < n; i++) {
            ends[i] = ordered.get(i).interval().end();
        }

        long[] dp = new long[n + 1];
        int[] previous = new int[n];
        boolean[] take = new boolean[n];

        for (int i = 0; i < n; i++) {
            int start = ordered.get(i).interval().start();

            // Binary search within jobs preceding the current job.
            int position = Arrays.binarySearch(
                ends,
                0,
                i,
                start + 1
            );

            if (position < 0) {
                position = -position - 1;
            }

            int p = position - 1;
            previous[i] = p;

            long include =
                ordered.get(i).profit() + dp[p + 1];

            long exclude = dp[i];

            if (include > exclude) {
                dp[i + 1] = include;
                take[i] = true;
            } else {
                dp[i + 1] = exclude;
            }
        }

        List<Job> selected = new ArrayList<>();
        int index = n - 1;

        while (index >= 0) {
            if (take[index]) {
                selected.add(ordered.get(index));
                index = previous[index];
            } else {
                index--;
            }
        }

        Collections.reverse(selected);

        return new JobSchedule(dp[n], selected);
    }

    static final class MeetingService {

        /*
         * Each resource has an independent schedule.
         * The map permits efficient resource-level retrieval.
         */
        private final Map<String, Map<String, Meeting>>
            resourceSchedules = new HashMap<>();

        private final IntervalPolicy intervalPolicy =
            new StandardIntervalPolicy();

        public synchronized Meeting book(Meeting request) {
            Objects.requireNonNull(request);

            if (!intervalPolicy.isValid(request.interval())) {
                throw new SchedulingException(
                    "Invalid meeting interval."
                );
            }

            Map<String, Meeting> meetings =
                resourceSchedules.computeIfAbsent(
                    request.resourceId(),
                    ignored -> new HashMap<>()
                );

            if (meetings.containsKey(request.id())) {
                throw new SchedulingException(
                    "Duplicate meeting ID."
                );
            }

            for (Meeting existing : meetings.values()) {
                if (
                    existing.status() == MeetingStatus.CONFIRMED &&
                    existing.interval().overlaps(request.interval())
                ) {
                    throw new ConflictException(
                        "Resource conflict with " + existing.id()
                    );
                }
            }

            Meeting confirmed = request.withStatus(
                MeetingStatus.CONFIRMED
            );

            meetings.put(confirmed.id(), confirmed);

            return confirmed;
        }

        public synchronized boolean cancel(
            String resourceId,
            String meetingId
        ) {
            Map<String, Meeting> meetings =
                resourceSchedules.get(resourceId);

            if (meetings == null) {
                return false;
            }

            Meeting existing = meetings.get(meetingId);

            if (
                existing == null ||
                existing.status() == MeetingStatus.CANCELLED
            ) {
                return false;
            }

            meetings.put(
                meetingId,
                existing.withStatus(MeetingStatus.CANCELLED)
            );

            return true;
        }

        public synchronized List<Meeting> list(
            String resourceId
        ) {
            Map<String, Meeting> meetings =
                resourceSchedules.get(resourceId);

            if (meetings == null) {
                return List.of();
            }

            return meetings.values().stream()
                .sorted(
                    Comparator.comparingInt(
                        meeting -> meeting.interval().start()
                    )
                )
                .toList();
        }

        public synchronized List<Interval> availableSlots(
            String resourceId,
            Interval workingHours,
            int duration
        ) {
            if (duration <= 0) {
                throw new SchedulingException(
                    "Duration must be positive."
                );
            }

            List<Interval> busy = list(resourceId).stream()
                .filter(
                    meeting ->
                        meeting.status() == MeetingStatus.CONFIRMED &&
                        meeting.interval().overlaps(workingHours)
                )
                .map(
                    meeting -> new Interval(
                        Math.max(
                            workingHours.start(),
                            meeting.interval().start()
                        ),
                        Math.min(
                            workingHours.end(),
                            meeting.interval().end()
                        )
                    )
                )
                .toList();

            List<Interval> merged = mergeIntervals(busy, false);
            List<Interval> free = new ArrayList<>();

            int cursor = workingHours.start();

            for (Interval interval : merged) {
                if (interval.start() - cursor >= duration) {
                    free.add(new Interval(cursor, interval.start()));
                }

                cursor = Math.max(cursor, interval.end());
            }

            if (workingHours.end() - cursor >= duration) {
                free.add(
                    new Interval(cursor, workingHours.end())
                );
            }

            return List.copyOf(free);
        }
    }

    static void runTests() {
        assert mergeIntervals(
            List.of(
                new Interval(1, 4),
                new Interval(3, 7),
                new Interval(8, 10)
            ),
            false
        ).size() == 2;

        assert minimumPlatforms(
            List.of(
                new Interval(10, 20),
                new Interval(20, 30)
            )
        ) == 1;

        assert minimumPlatforms(
            List.of(
                new Interval(10, 30),
                new Interval(15, 25)
            )
        ) == 2;

        assert selectMaximumIntervals(
            List.of(
                new Interval(1, 3),
                new Interval(2, 5),
                new Interval(3, 6),
                new Interval(6, 8)
            )
        ).size() == 3;

        JobSchedule schedule = weightedJobScheduling(
            List.of(
                new Job("A", new Interval(1, 3), 50),
                new Job("B", new Interval(2, 5), 100),
                new Job("C", new Interval(4, 6), 70),
                new Job("D", new Interval(6, 8), 60)
            )
        );

        assert schedule.totalProfit() == 180;

        MeetingService service = new MeetingService();

        service.book(
            new Meeting(
                "M1",
                "Planning",
                new Interval(540, 600),
                Set.of("Alice", "Bob"),
                "ROOM-101",
                MeetingStatus.CONFIRMED
            )
        );

        boolean rejected = false;

        try {
            service.book(
                new Meeting(
                    "M2",
                    "Conflicting meeting",
                    new Interval(570, 630),
                    Set.of("Charlie"),
                    "ROOM-101",
                    MeetingStatus.CONFIRMED
                )
            );
        } catch (ConflictException exception) {
            rejected = true;
        }

        assert rejected;
        assert service.cancel("ROOM-101", "M1");
        assert !service.cancel("ROOM-101", "M1");

        System.out.println("All Java 17 tests passed.");
    }

    static void demonstrate() {
        System.out.println("\nENTERPRISE SCHEDULING ENGINE");
        System.out.println("============================");

        System.out.println("\n1. Interval merging");

        mergeIntervals(
            List.of(
                new Interval(1, 5),
                new Interval(3, 7),
                new Interval(8, 10)
            ),
            false
        ).forEach(System.out::println);

        System.out.println("\n2. Minimum platforms");

        System.out.println(
            minimumPlatforms(
                List.of(
                    new Interval(900, 940),
                    new Interval(910, 950),
                    new Interval(940, 1000)
                )
            )
        );

        System.out.println("\n3. Maximum interval selection");

        selectMaximumIntervals(
            List.of(
                new Interval(1, 4),
                new Interval(3, 5),
                new Interval(5, 7),
                new Interval(6, 9)
            )
        ).forEach(System.out::println);

        System.out.println("\n4. Weighted job scheduling");

        JobSchedule result = weightedJobScheduling(
            List.of(
                new Job("J1", new Interval(1, 3), 50),
                new Job("J2", new Interval(2, 5), 100),
                new Job("J3", new Interval(4, 6), 70),
                new Job("J4", new Interval(6, 8), 60)
            )
        );

        result.selectedJobs().forEach(System.out::println);

        System.out.println(
            "Maximum profit: " + result.totalProfit()
        );

        System.out.println("\n5. Resource meeting scheduling");

        MeetingService service = new MeetingService();

        service.book(
            new Meeting(
                "M101",
                "Project Review",
                new Interval(540, 600),
                Set.of("Alice", "Bob"),
                "ROOM-101",
                MeetingStatus.CONFIRMED
            )
        );

        service.book(
            new Meeting(
                "M102",
                "Technical Review",
                new Interval(630, 690),
                Set.of("Alice", "Charlie"),
                "ROOM-101",
                MeetingStatus.CONFIRMED
            )
        );

        System.out.println(
            service.availableSlots(
                "ROOM-101",
                new Interval(540, 1020),
                60
            )
        );
    }

    public static void main(String[] args) {
        try {
            if (
                Arrays.asList(args).contains("--test")
            ) {
                runTests();
            } else {
                demonstrate();
            }
        } catch (SchedulingException exception) {
            System.err.println(
                "Scheduling failure: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
