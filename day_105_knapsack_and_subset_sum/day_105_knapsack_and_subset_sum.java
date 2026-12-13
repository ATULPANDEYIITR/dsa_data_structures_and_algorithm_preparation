import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Knapsack and Subset Sum Toolkit.
 *
 * Java 17 implementation of:
 * 1. 0/1 Knapsack
 * 2. Subset Sum
 * 3. Equal Partition
 * 4. Minimum Subset Sum Difference
 * 5. Target Sum
 */
public class KnapsackSubsetSum {

    private static final int MAX_DP_CAPACITY = 10_000_000;

    private static void validateNumbers(int[] numbers) {
        if (numbers == null) {
            throw new IllegalArgumentException(
                "Input array cannot be null."
            );
        }

        for (int number : numbers) {
            if (number < 0) {
                throw new IllegalArgumentException(
                    "Numbers must be non-negative."
                );
            }
        }
    }

    private static void validateCapacity(int capacity) {
        if (capacity < 0 || capacity > MAX_DP_CAPACITY) {
            throw new IllegalArgumentException(
                "Capacity must be between 0 and " +
                MAX_DP_CAPACITY + "."
            );
        }
    }

    private static long checkedSum(int[] numbers) {
        long total = 0;

        for (int number : numbers) {
            total = Math.addExact(total, number);
        }

        return total;
    }

    static class KnapsackResult {
        final long maximumValue;
        final List<Integer> selectedIndices;
        final long totalWeight;

        KnapsackResult(
            long maximumValue,
            List<Integer> selectedIndices,
            long totalWeight
        ) {
            this.maximumValue = maximumValue;
            this.selectedIndices = selectedIndices;
            this.totalWeight = totalWeight;
        }

        @Override
        public String toString() {
            return "maximumValue=" + maximumValue +
                ", selectedIndices=" + selectedIndices +
                ", totalWeight=" + totalWeight;
        }
    }

    public static KnapsackResult knapsack01(
        int[] weights,
        long[] values,
        int capacity
    ) {
        validateNumbers(weights);
        validateCapacity(capacity);

        if (values == null || weights.length != values.length) {
            throw new IllegalArgumentException(
                "Weights and values must have equal lengths."
            );
        }

        for (long value : values) {
            if (value < 0) {
                throw new IllegalArgumentException(
                    "Values must be non-negative."
                );
            }
        }

        int n = weights.length;

        long[] dp = new long[capacity + 1];
        boolean[][] selected =
            new boolean[n][capacity + 1];

        for (int i = 0; i < n; i++) {
            int weight = weights[i];

            for (int c = capacity; c >= weight; c--) {
                long candidate = Math.addExact(
                    dp[c - weight], values[i]
                );

                if (candidate > dp[c]) {
                    dp[c] = candidate;
                    selected[i][c] = true;
                }
            }
        }

        List<Integer> indices = new ArrayList<>();
        int remaining = capacity;
        long totalWeight = 0;

        for (int i = n - 1; i >= 0; i--) {
            if (selected[i][remaining]) {
                indices.add(i);
                remaining -= weights[i];
                totalWeight += weights[i];
            }
        }

        Collections.reverse(indices);

        return new KnapsackResult(
            dp[capacity],
            indices,
            totalWeight
        );
    }

    static class SubsetResult {
        final boolean exists;
        final List<Integer> selectedIndices;

        SubsetResult(
            boolean exists,
            List<Integer> selectedIndices
        ) {
            this.exists = exists;
            this.selectedIndices = selectedIndices;
        }

        @Override
        public String toString() {
            return "exists=" + exists +
                ", selectedIndices=" + selectedIndices;
        }
    }

    public static SubsetResult subsetSum(
        int[] numbers,
        int target
    ) {
        validateNumbers(numbers);
        validateCapacity(target);

        if (target > checkedSum(numbers)) {
            return new SubsetResult(false, List.of());
        }

        boolean[] reachable = new boolean[target + 1];
        int[] parentSum = new int[target + 1];
        int[] parentIndex = new int[target + 1];

        java.util.Arrays.fill(parentSum, -1);
        java.util.Arrays.fill(parentIndex, -1);

        reachable[0] = true;

        for (int i = 0; i < numbers.length; i++) {
            int number = numbers[i];

            for (int current = target;
                 current >= number;
                 current--) {

                if (!reachable[current] &&
                    reachable[current - number]) {

                    reachable[current] = true;
                    parentSum[current] = current - number;
                    parentIndex[current] = i;
                }
            }
        }

        if (!reachable[target]) {
            return new SubsetResult(false, List.of());
        }

        List<Integer> indices = new ArrayList<>();
        int current = target;

        while (current > 0) {
            int index = parentIndex[current];

            if (index < 0) {
                throw new IllegalStateException(
                    "Subset reconstruction failed."
                );
            }

            indices.add(index);
            current = parentSum[current];
        }

        Collections.reverse(indices);

        return new SubsetResult(true, indices);
    }

    static class PartitionResult {
        final boolean possible;
        final List<Integer> first;
        final List<Integer> second;

        PartitionResult(
            boolean possible,
            List<Integer> first,
            List<Integer> second
        ) {
            this.possible = possible;
            this.first = first;
            this.second = second;
        }

        @Override
        public String toString() {
            return "possible=" + possible +
                ", first=" + first +
                ", second=" + second;
        }
    }

    public static PartitionResult equalPartition(
        int[] numbers
    ) {
        validateNumbers(numbers);

        long total = checkedSum(numbers);

        if (total % 2 != 0) {
            return new PartitionResult(
                false, List.of(), List.of()
            );
        }

        long half = total / 2;

        if (half > MAX_DP_CAPACITY) {
            throw new IllegalArgumentException(
                "Partition target exceeds supported DP capacity."
            );
        }

        SubsetResult result = subsetSum(
            numbers, (int) half
        );

        if (!result.exists) {
            return new PartitionResult(
                false, List.of(), List.of()
            );
        }

        boolean[] chosen = new boolean[numbers.length];

        for (int index : result.selectedIndices) {
            chosen[index] = true;
        }

        List<Integer> first = new ArrayList<>();
        List<Integer> second = new ArrayList<>();

        for (int i = 0; i < numbers.length; i++) {
            if (chosen[i]) {
                first.add(numbers[i]);
            } else {
                second.add(numbers[i]);
            }
        }

        return new PartitionResult(true, first, second);
    }

    public static long minimumSubsetDifference(
        int[] numbers
    ) {
        validateNumbers(numbers);

        long total = checkedSum(numbers);
        long half = total / 2;

        if (half > MAX_DP_CAPACITY) {
            throw new IllegalArgumentException(
                "DP target exceeds supported capacity."
            );
        }

        boolean[] reachable = new boolean[(int) half + 1];
        reachable[0] = true;

        for (int number : numbers) {
            for (int current = (int) half;
                 current >= number;
                 current--) {

                if (reachable[current - number]) {
                    reachable[current] = true;
                }
            }
        }

        for (int current = (int) half;
             current >= 0;
             current--) {

            if (reachable[current]) {
                return total - 2L * current;
            }
        }

        return total;
    }

    public static BigInteger targetSum(
        int[] numbers,
        long target
    ) {
        validateNumbers(numbers);

        long total = checkedSum(numbers);

        if (target < -total || target > total) {
            return BigInteger.ZERO;
        }

        long transformed = total + target;

        if (transformed % 2 != 0) {
            return BigInteger.ZERO;
        }

        long required = transformed / 2;

        if (required > MAX_DP_CAPACITY) {
            throw new IllegalArgumentException(
                "Target DP capacity exceeded."
            );
        }

        BigInteger[] dp = new BigInteger[(int) required + 1];

        java.util.Arrays.fill(dp, BigInteger.ZERO);
        dp[0] = BigInteger.ONE;

        for (int number : numbers) {
            for (int current = (int) required;
                 current >= number;
                 current--) {

                dp[current] = dp[current].add(
                    dp[current - number]
                );
            }
        }

        return dp[(int) required];
    }

    public static void main(String[] args) {
        try {
            System.out.println(
                "KNAPSACK AND SUBSET SUM TOOLKIT"
            );

            System.out.println("\n1. 0/1 Knapsack");

            System.out.println(
                knapsack01(
                    new int[]{1, 3, 4, 5},
                    new long[]{1, 4, 5, 7},
                    7
                )
            );

            System.out.println("\n2. Subset Sum");

            System.out.println(
                subsetSum(
                    new int[]{3, 34, 4, 12, 5, 2},
                    9
                )
            );

            System.out.println("\n3. Equal Partition");

            System.out.println(
                equalPartition(
                    new int[]{1, 5, 11, 5}
                )
            );

            System.out.println(
                "\n4. Minimum Subset Difference"
            );

            System.out.println(
                minimumSubsetDifference(
                    new int[]{1, 6, 11, 5}
                )
            );

            System.out.println("\n5. Target Sum");

            System.out.println(
                targetSum(
                    new int[]{1, 1, 1, 1, 1},
                    3
                )
            );

        } catch (ArithmeticException |
                 IllegalArgumentException |
                 IllegalStateException error) {

            System.err.println(
                "Error: " + error.getMessage()
            );

            System.exit(1);
        }
    }
}
