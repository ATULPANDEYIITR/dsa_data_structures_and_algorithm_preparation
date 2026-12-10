import java.util.*;
import java.util.function.LongSupplier;

/**
 * Memoization and dynamic programming.
 *
 * Java 17
 *
 * Implements:
 * - Fibonacci
 * - Climbing stairs
 * - Arbitrary stair transitions
 * - Grid path counting
 * - Memoization cache management
 * - Bottom-up dynamic programming
 * - Validation and automated testing
 */

public class Memoization {

    // =================================================
    // 1. Domain validation
    // =================================================

    static void validateNonNegative(int n, String name) {
        if (n < 0) {
            throw new IllegalArgumentException(
                name + " cannot be negative"
            );
        }
    }

    // =================================================
    // 2. Cache statistics
    // =================================================

    record CacheStatistics(
        long hits,
        long misses,
        int entries
    ) {}

    // =================================================
    // 3. Generic memoization service
    // =================================================

    static final class MemoizationCache<K, V> {

        private final Map<K, V> values = new HashMap<>();
        private long hits;
        private long misses;

        public synchronized Optional<V> get(K key) {
            if (values.containsKey(key)) {
                hits++;
                return Optional.of(values.get(key));
            }

            misses++;
            return Optional.empty();
        }

        public synchronized void put(K key, V value) {
            values.put(key, value);
        }

        public synchronized CacheStatistics statistics() {
            return new CacheStatistics(
                hits,
                misses,
                values.size()
            );
        }

        public synchronized void clear() {
            values.clear();
            hits = 0;
            misses = 0;
        }
    }

    // =================================================
    // 4. Fibonacci domain service
    // =================================================

    static final class FibonacciService {

        private final MemoizationCache<Integer, Long> cache =
            new MemoizationCache<>();

        public long calculate(int n) {
            validateNonNegative(n, "Fibonacci input");

            Optional<Long> cached = cache.get(n);

            if (cached.isPresent()) {
                return cached.get();
            }

            long result;

            if (n <= 1) {
                result = n;
            } else {
                // Exact arithmetic prevents silent overflow.
                result = Math.addExact(
                    calculate(n - 1),
                    calculate(n - 2)
                );
            }

            cache.put(n, result);

            return result;
        }

        public long calculateBottomUp(int n) {
            validateNonNegative(n, "Fibonacci input");

            long previous = 0;
            long current = 1;

            for (int i = 0; i < n; i++) {
                long next = Math.addExact(previous, current);
                previous = current;
                current = next;
            }

            return previous;
        }

        public CacheStatistics statistics() {
            return cache.statistics();
        }
    }

    // =================================================
    // 5. Climbing stairs domain service
    // =================================================

    static final class ClimbingStairsService {

        private final Map<Integer, Long> memo = new HashMap<>();

        public long calculate(int n) {
            validateNonNegative(n, "Stair count");

            if (n <= 1) {
                return 1;
            }

            if (memo.containsKey(n)) {
                return memo.get(n);
            }

            long result = Math.addExact(
                calculate(n - 1),
                calculate(n - 2)
            );

            memo.put(n, result);

            return result;
        }

        public long calculateBottomUp(int n) {
            validateNonNegative(n, "Stair count");

            long previous = 1;
            long current = 1;

            for (int i = 2; i <= n; i++) {
                long next = Math.addExact(previous, current);
                previous = current;
                current = next;
            }

            return current;
        }
    }

    // =================================================
    // 6. Configurable stair transition policy
    // =================================================

    interface TransitionPolicy {
        List<Integer> allowedMoves();
    }

    record StandardTransitionPolicy(
        List<Integer> allowedMoves
    ) implements TransitionPolicy {

        public StandardTransitionPolicy {
            Objects.requireNonNull(allowedMoves);

            if (allowedMoves.isEmpty()) {
                throw new IllegalArgumentException(
                    "At least one move is required"
                );
            }

            List<Integer> copy = new ArrayList<>(allowedMoves);

            if (copy.stream().anyMatch(step -> step == null || step <= 0)) {
                throw new IllegalArgumentException(
                    "Moves must be positive integers"
                );
            }

            if (new HashSet<>(copy).size() != copy.size()) {
                throw new IllegalArgumentException(
                    "Duplicate moves are not allowed"
                );
            }

            copy.sort(Integer::compareTo);
            allowedMoves = List.copyOf(copy);
        }
    }

    static final class ConfigurableStairService {

        private final TransitionPolicy policy;
        private final Map<Integer, Long> memo = new HashMap<>();

        ConfigurableStairService(TransitionPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
            memo.put(0, 1L);
        }

        public long calculate(int remaining) {
            validateNonNegative(remaining, "Remaining stairs");

            if (memo.containsKey(remaining)) {
                return memo.get(remaining);
            }

            long total = 0;

            for (int move : policy.allowedMoves()) {
                if (move > remaining) {
                    break;
                }

                total = Math.addExact(
                    total,
                    calculate(remaining - move)
                );
            }

            memo.put(remaining, total);

            return total;
        }
    }

    // =================================================
    // 7. Grid domain types
    // =================================================

    record Cell(int row, int column) {}

    // =================================================
    // 8. Grid path service
    // =================================================

    static final class GridPathService {

        private final int rows;
        private final int columns;

        private final Set<Cell> blocked;
        private final Map<Cell, Long> memo = new HashMap<>();

        GridPathService(
            int rows,
            int columns,
            Set<Cell> blocked
        ) {

            if (rows <= 0 || columns <= 0) {
                throw new IllegalArgumentException(
                    "Grid dimensions must be positive"
                );
            }

            this.rows = rows;
            this.columns = columns;

            this.blocked = Set.copyOf(blocked);

            for (Cell cell : this.blocked) {
                if (
                    cell.row() < 0 ||
                    cell.row() >= rows ||
                    cell.column() < 0 ||
                    cell.column() >= columns
                ) {
                    throw new IllegalArgumentException(
                        "Blocked cell outside grid"
                    );
                }
            }
        }

        public long calculate() {
            return solve(0, 0);
        }

        private long solve(int row, int column) {
            if (row >= rows || column >= columns) {
                return 0;
            }

            Cell current = new Cell(row, column);

            if (blocked.contains(current)) {
                return 0;
            }

            if (
                row == rows - 1 &&
                column == columns - 1
            ) {
                return 1;
            }

            if (memo.containsKey(current)) {
                return memo.get(current);
            }

            long fromBelow = solve(row + 1, column);
            long fromRight = solve(row, column + 1);

            long result = Math.addExact(fromBelow, fromRight);

            memo.put(current, result);

            return result;
        }

        public long calculateBottomUp() {
            long[] dp = new long[columns];

            for (int row = 0; row < rows; row++) {
                for (int column = 0; column < columns; column++) {

                    Cell cell = new Cell(row, column);

                    if (blocked.contains(cell)) {
                        dp[column] = 0;
                        continue;
                    }

                    if (row == 0 && column == 0) {
                        dp[column] = 1;
                        continue;
                    }

                    long fromLeft =
                        column > 0 ? dp[column - 1] : 0;

                    dp[column] = Math.addExact(
                        dp[column],
                        fromLeft
                    );
                }
            }

            return dp[columns - 1];
        }

        public int cachedStates() {
            return memo.size();
        }
    }

    // =================================================
    // 9. Performance measurement
    // =================================================

    static void benchmark(
        String label,
        LongSupplier operation
    ) {

        long start = System.nanoTime();

        long result = operation.getAsLong();

        long elapsed = System.nanoTime() - start;

        System.out.printf(
            "%-30s Result=%-15d Time=%.4f ms%n",
            label,
            result,
            elapsed / 1_000_000.0
        );
    }

    // =================================================
    // 10. Automated tests
    // =================================================

    static void runTests() {

        FibonacciService fibonacci = new FibonacciService();

        if (fibonacci.calculate(10) != 55) {
            throw new AssertionError("Fibonacci test failed");
        }

        if (fibonacci.calculateBottomUp(20) != 6765) {
            throw new AssertionError("Fibonacci tabulation failed");
        }

        ClimbingStairsService stairs =
            new ClimbingStairsService();

        if (stairs.calculate(5) != 8) {
            throw new AssertionError("Climbing stairs test failed");
        }

        StandardTransitionPolicy policy =
            new StandardTransitionPolicy(List.of(1, 2, 3));

        ConfigurableStairService configurable =
            new ConfigurableStairService(policy);

        if (configurable.calculate(5) != 13) {
            throw new AssertionError("Configurable stairs test failed");
        }

        GridPathService grid = new GridPathService(
            3,
            3,
            Set.of()
        );

        if (grid.calculate() != 6) {
            throw new AssertionError("Grid path test failed");
        }

        GridPathService blockedGrid = new GridPathService(
            3,
            3,
            Set.of(new Cell(1, 1))
        );

        if (blockedGrid.calculate() != 2) {
            throw new AssertionError("Blocked grid test failed");
        }

        boolean rejected = false;

        try {
            fibonacci.calculate(-1);
        } catch (IllegalArgumentException exception) {
            rejected = true;
        }

        if (!rejected) {
            throw new AssertionError("Negative input was accepted");
        }

        System.out.println("All tests passed.");
    }

    // =================================================
    // 11. Application entry point
    // =================================================

    public static void main(String[] args) {

        System.out.println("========== FIBONACCI ==========");

        FibonacciService fibonacci = new FibonacciService();

        benchmark("Memoized Fibonacci", () ->
            fibonacci.calculate(40)
        );

        benchmark("Bottom-up Fibonacci", () ->
            fibonacci.calculateBottomUp(40)
        );

        System.out.println("Cache statistics: " + fibonacci.statistics());

        System.out.println("\n========== CLIMBING STAIRS ==========");

        ClimbingStairsService stairs =
            new ClimbingStairsService();

        benchmark("Memoized stairs", () ->
            stairs.calculate(40)
        );

        benchmark("Bottom-up stairs", () ->
            stairs.calculateBottomUp(40)
        );

        ConfigurableStairService general =
            new ConfigurableStairService(
                new StandardTransitionPolicy(List.of(1, 2, 3))
            );

        benchmark("Three-step combinations", () ->
            general.calculate(20)
        );

        System.out.println("\n========== GRID PATHS ==========");

        GridPathService grid = new GridPathService(
            8,
            8,
            Set.of(
                new Cell(2, 3),
                new Cell(3, 3),
                new Cell(5, 4)
            )
        );

        benchmark("Memoized grid paths", grid::calculate);
        benchmark("Bottom-up grid paths", grid::calculateBottomUp);

        System.out.println("Cached states: " + grid.cachedStates());

        System.out.println("\n========== TESTS ==========");

        runTests();
    }
}
