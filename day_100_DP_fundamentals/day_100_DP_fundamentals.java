import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/*
 * Dynamic Programming Fundamentals
 *
 * Java 17 enterprise-oriented implementation.
 *
 * Concepts:
 * - Recursive problem decomposition
 * - Memoization
 * - Tabulation
 * - State transitions
 * - Optimal substructure
 * - Minimum-cost path
 * - Longest common subsequence
 * - Input validation
 * - Immutable result objects
 *
 * Compile: javac DPFundamentals.java
 * Run: java DPFundamentals
 */

public class DPFundamentals {

    static class DPException extends RuntimeException {
        DPException(String message) {
            super(message);
        }
    }

    record ComputationResult(
        long value,
        int statesEvaluated,
        String strategy
    ) {}

    record Job(
        int id,
        long start,
        long finish,
        long profit
    ) {
        Job {
            if (id < 0 || start < 0 ||
                finish <= start || profit < 0) {
                throw new DPException("Invalid job data");
            }
        }
    }

    record ScheduleResult(
        long maximumProfit,
        List<Integer> selectedJobIds
    ) {
        ScheduleResult {
            selectedJobIds = List.copyOf(selectedJobIds);
        }
    }

    record LCSResult(
        int length,
        String subsequence
    ) {}

    interface DPStrategy {
        ComputationResult execute(int input);
    }

    static void validateNonNegative(int value, String name) {
        if (value < 0) {
            throw new DPException(
                name + " cannot be negative"
            );
        }
    }

    static long safeAdd(long a, long b) {
        return Math.addExact(a, b);
    }

    static long recursiveFibonacci(int n) {
        validateNonNegative(n, "n");

        if (n > 35) {
            throw new DPException(
                "Naive recursion limited to n <= 35"
            );
        }

        if (n <= 1) return n;

        return safeAdd(
            recursiveFibonacci(n - 1),
            recursiveFibonacci(n - 2)
        );
    }

    static class MemoizationStrategy implements DPStrategy {

        private final Map<Integer, Long> cache = new HashMap<>();

        MemoizationStrategy() {
            cache.put(0, 0L);
            cache.put(1, 1L);
        }

        private long solve(int n) {
            Long existing = cache.get(n);

            if (existing != null) {
                return existing;
            }

            long value = safeAdd(
                solve(n - 1),
                solve(n - 2)
            );

            cache.put(n, value);

            return value;
        }

        @Override
        public ComputationResult execute(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new DPException(
                    "Result exceeds signed long range"
                );
            }

            long value = solve(n);

            return new ComputationResult(
                value,
                cache.size(),
                "Top-down memoization"
            );
        }
    }

    static class TabulationStrategy implements DPStrategy {

        @Override
        public ComputationResult execute(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new DPException(
                    "Result exceeds signed long range"
                );
            }

            long[] dp = new long[n + 1];

            if (n >= 1) {
                dp[1] = 1;
            }

            for (int i = 2; i <= n; i++) {
                dp[i] = safeAdd(
                    dp[i - 1],
                    dp[i - 2]
                );
            }

            return new ComputationResult(
                dp[n],
                dp.length,
                "Bottom-up tabulation"
            );
        }
    }

    static class MinimumCostPathService {

        long calculate(int[][] costs) {
            if (costs == null || costs.length == 0 ||
                costs[0] == null || costs[0].length == 0) {
                throw new DPException("Invalid cost matrix");
            }

            int rows = costs.length;
            int columns = costs[0].length;

            long[][] dp = new long[rows][columns];

            for (int[] row : costs) {
                if (row == null || row.length != columns) {
                    throw new DPException(
                        "Matrix must be rectangular"
                    );
                }

                for (int cost : row) {
                    if (cost < 0) {
                        throw new DPException(
                            "Negative path costs are not supported"
                        );
                    }
                }
            }

            dp[0][0] = costs[0][0];

            for (int column = 1; column < columns; column++) {
                dp[0][column] = safeAdd(
                    dp[0][column - 1],
                    costs[0][column]
                );
            }

            for (int row = 1; row < rows; row++) {
                dp[row][0] = safeAdd(
                    dp[row - 1][0],
                    costs[row][0]
                );
            }

            for (int row = 1; row < rows; row++) {
                for (int column = 1; column < columns; column++) {
                    dp[row][column] = safeAdd(
                        costs[row][column],
                        Math.min(
                            dp[row - 1][column],
                            dp[row][column - 1]
                        )
                    );
                }
            }

            return dp[rows - 1][columns - 1];
        }
    }

    static class LongestCommonSubsequenceService {

        LCSResult calculate(String first, String second) {
            if (first == null || second == null) {
                throw new DPException(
                    "Strings cannot be null"
                );
            }

            int[] a = first.codePoints().toArray();
            int[] b = second.codePoints().toArray();

            int[][] dp = new int[a.length + 1][b.length + 1];

            for (int i = 1; i <= a.length; i++) {
                for (int j = 1; j <= b.length; j++) {
                    if (a[i - 1] == b[j - 1]) {
                        dp[i][j] = dp[i - 1][j - 1] + 1;
                    } else {
                        dp[i][j] = Math.max(
                            dp[i - 1][j],
                            dp[i][j - 1]
                        );
                    }
                }
            }

            List<Integer> characters = new ArrayList<>();

            int i = a.length;
            int j = b.length;

            while (i > 0 && j > 0) {
                if (a[i - 1] == b[j - 1]) {
                    characters.add(a[i - 1]);
                    i--;
                    j--;
                } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                    i--;
                } else {
                    j--;
                }
            }

            Collections.reverse(characters);

            StringBuilder subsequence = new StringBuilder();

            for (int character : characters) {
                subsequence.appendCodePoint(character);
            }

            return new LCSResult(
                dp[a.length][b.length],
                subsequence.toString()
            );
        }
    }

    static class EnterpriseSchedulingService {

        ScheduleResult optimize(List<Job> input) {
            if (input == null) {
                throw new DPException("Job list cannot be null");
            }

            List<Job> jobs = new ArrayList<>(input);

            jobs.sort(
                Comparator.comparingLong(Job::finish)
                    .thenComparingInt(Job::id)
            );

            int n = jobs.size();
            int[] predecessor = new int[n];
            long[] dp = new long[n + 1];

            // Binary search for the last compatible job.
            for (int i = 0; i < n; i++) {
                int low = 0;
                int high = i - 1;
                int best = -1;

                while (low <= high) {
                    int mid = low + (high - low) / 2;

                    if (jobs.get(mid).finish() <=
                        jobs.get(i).start()) {
                        best = mid;
                        low = mid + 1;
                    } else {
                        high = mid - 1;
                    }
                }

                predecessor[i] = best;
            }

            // Each state represents the first i sorted jobs.
            for (int i = 1; i <= n; i++) {
                Job job = jobs.get(i - 1);

                long excluded = dp[i - 1];

                long included = safeAdd(
                    job.profit(),
                    dp[predecessor[i - 1] + 1]
                );

                dp[i] = Math.max(excluded, included);
            }

            List<Integer> selected = new ArrayList<>();

            int i = n;

            while (i > 0) {
                int index = i - 1;
                Job job = jobs.get(index);

                long included = safeAdd(
                    job.profit(),
                    dp[predecessor[index] + 1]
                );

                if (included > dp[i - 1]) {
                    selected.add(job.id());
                    i = predecessor[index] + 1;
                } else {
                    i--;
                }
            }

            Collections.reverse(selected);

            return new ScheduleResult(
                dp[n],
                selected
            );
        }
    }

    public static void main(String[] args) {
        try {
            System.out.println(
                "DYNAMIC PROGRAMMING FUNDAMENTALS\n"
            );

            System.out.println("1. Recursive Fibonacci");
            System.out.println(recursiveFibonacci(10));

            System.out.println("\n2. Strategy-Based Memoization");

            DPStrategy memoization = new MemoizationStrategy();
            System.out.println(memoization.execute(50));

            System.out.println("\n3. Strategy-Based Tabulation");

            DPStrategy tabulation = new TabulationStrategy();
            System.out.println(tabulation.execute(50));

            System.out.println("\n4. Minimum-Cost Path");

            int[][] costs = {
                {1, 3, 1, 2},
                {1, 5, 1, 1},
                {4, 2, 1, 1}
            };

            MinimumCostPathService pathService =
                new MinimumCostPathService();

            System.out.println(
                "Minimum cost: " +
                pathService.calculate(costs)
            );

            System.out.println("\n5. Longest Common Subsequence");

            LongestCommonSubsequenceService lcsService =
                new LongestCommonSubsequenceService();

            System.out.println(
                lcsService.calculate(
                    "DYNAMICPROGRAMMING",
                    "ALGORITHMICPROGRAM"
                )
            );

            System.out.println("\n6. Enterprise Scheduling");

            List<Job> jobs = Arrays.asList(
                new Job(1, 1, 3, 5),
                new Job(2, 2, 5, 6),
                new Job(3, 4, 6, 5),
                new Job(4, 6, 7, 4),
                new Job(5, 5, 8, 11),
                new Job(6, 7, 9, 2)
            );

            EnterpriseSchedulingService scheduler =
                new EnterpriseSchedulingService();

            ScheduleResult schedule = scheduler.optimize(jobs);

            System.out.println(schedule);

            System.out.println("\n7. Verification");

            if (recursiveFibonacci(10) != 55 ||
                memoization.execute(10).value() != 55 ||
                tabulation.execute(10).value() != 55 ||
                pathService.calculate(costs) != 7 ||
                schedule.maximumProfit() != 17) {
                throw new DPException("Verification failed");
            }

            System.out.println("All tests passed.");

        } catch (DPException | ArithmeticException error) {
            System.err.println(
                "Execution failed: " + error.getMessage()
            );
            System.exit(1);
        }
    }
}
