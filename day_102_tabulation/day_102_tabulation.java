import java.util.*;
import java.util.function.Function;

/**
 * Bottom-Up Dynamic Programming: 1D Practice Lab
 *
 * Java 17
 *
 * Recursive -> Memoized -> Tabulated -> Space Optimized
 *
 * Problems:
 * Fibonacci, Climbing Stairs, Minimum Cost Climbing Stairs,
 * House Robber and Coin Change.
 */
public class Tabulation {

    enum Operation {
        SUM, MIN, MAX
    }

    record Dependency(int previous, long increment) {}

    record Choice(List<Dependency> dependencies) {
        Choice {
            dependencies = List.copyOf(dependencies);

            if (dependencies.isEmpty()) {
                throw new IllegalArgumentException(
                    "A recurrence choice cannot be empty."
                );
            }
        }
    }

    @FunctionalInterface
    interface Recurrence {
        List<Choice> choices(int state);
    }

    static class DPException extends RuntimeException {
        DPException(String message) {
            super(message);
        }
    }

    static class DPProblem {
        private final String name;
        private final int size;
        private final Map<Integer, Long> baseCases;
        private final Operation operation;
        private final Recurrence recurrence;

        DPProblem(
            String name,
            int size,
            Map<Integer, Long> baseCases,
            Operation operation,
            Recurrence recurrence
        ) {
            this.name = Objects.requireNonNull(name);
            this.size = size;
            this.baseCases = Map.copyOf(baseCases);
            this.operation = Objects.requireNonNull(operation);
            this.recurrence = Objects.requireNonNull(recurrence);

            validate();
        }

        private void validate() {
            if (size < 0) {
                throw new DPException("Problem size cannot be negative.");
            }

            if (baseCases.isEmpty()) {
                throw new DPException("At least one base case is required.");
            }

            for (int index : baseCases.keySet()) {
                if (index < 0 || index > size) {
                    throw new DPException("Invalid base-case index.");
                }
            }

            for (int i = 0; i <= size; i++) {
                if (baseCases.containsKey(i)) continue;

                for (Choice choice : recurrence.choices(i)) {
                    for (Dependency dependency : choice.dependencies()) {
                        if (dependency.previous() < 0 ||
                            dependency.previous() >= i) {
                            throw new DPException(
                                "Dependencies must reference earlier states."
                            );
                        }
                    }
                }
            }
        }

        private void validateTarget(int target) {
            if (target < 0 || target > size) {
                throw new DPException("Target outside DP table.");
            }
        }

        private long evaluate(int index, Function<Integer, Long> lookup) {
            List<Long> candidates = new ArrayList<>();

            for (Choice choice : recurrence.choices(index)) {
                long candidate = 0;

                for (Dependency dependency : choice.dependencies()) {
                    candidate = Math.addExact(
                        candidate,
                        Math.addExact(
                            lookup.apply(dependency.previous()),
                            dependency.increment()
                        )
                    );
                }

                candidates.add(candidate);
            }

            if (candidates.isEmpty()) {
                return Long.MAX_VALUE / 4;
            }

            return switch (operation) {
                case SUM -> candidates.stream()
                    .mapToLong(Long::longValue)
                    .reduce(0, Math::addExact);

                case MIN -> candidates.stream()
                    .mapToLong(Long::longValue)
                    .min()
                    .orElseThrow();

                case MAX -> candidates.stream()
                    .mapToLong(Long::longValue)
                    .max()
                    .orElseThrow();
            };
        }

        long recursive(int target) {
            validateTarget(target);

            return recursiveSolve(target);
        }

        private long recursiveSolve(int index) {
            if (baseCases.containsKey(index)) {
                return baseCases.get(index);
            }

            return evaluate(index, this::recursiveSolve);
        }

        long memoized(int target) {
            validateTarget(target);

            Map<Integer, Long> cache = new HashMap<>();
            return memoSolve(target, cache);
        }

        private long memoSolve(int index, Map<Integer, Long> cache) {
            if (cache.containsKey(index)) {
                return cache.get(index);
            }

            if (baseCases.containsKey(index)) {
                return baseCases.get(index);
            }

            long value = evaluate(
                index,
                previous -> memoSolve(previous, cache)
            );

            cache.put(index, value);
            return value;
        }

        List<Long> tabulated() {
            List<Long> dp = new ArrayList<>(
                Collections.nCopies(size + 1, Long.MAX_VALUE / 4)
            );

            for (Map.Entry<Integer, Long> entry : baseCases.entrySet()) {
                dp.set(entry.getKey(), entry.getValue());
            }

            for (int i = 0; i <= size; i++) {
                if (baseCases.containsKey(i)) continue;

                dp.set(i, evaluate(i, dp::get));
            }

            return List.copyOf(dp);
        }

        String name() {
            return name;
        }

        int size() {
            return size;
        }
    }

    static DPProblem fibonacci(int n) {
        Map<Integer, Long> bases = new HashMap<>();
        bases.put(0, 0L);

        if (n >= 1) bases.put(1, 1L);

        return new DPProblem(
            "Fibonacci",
            n,
            bases,
            Operation.SUM,
            i -> List.of(
                new Choice(List.of(
                    new Dependency(i - 1, 0),
                    new Dependency(i - 2, 0)
                ))
            )
        );
    }

    static DPProblem climbingStairs(int n) {
        Map<Integer, Long> bases = new HashMap<>();
        bases.put(0, 1L);

        if (n >= 1) bases.put(1, 1L);

        return new DPProblem(
            "Climbing Stairs",
            n,
            bases,
            Operation.SUM,
            i -> List.of(
                new Choice(List.of(
                    new Dependency(i - 1, 0),
                    new Dependency(i - 2, 0)
                ))
            )
        );
    }

    static DPProblem minCostStairs(List<Integer> costs) {
        validateNonNegative(costs, "Costs");

        int n = costs.size();

        return new DPProblem(
            "Minimum Cost Climbing Stairs",
            n,
            Map.of(0, 0L, 1, 0L),
            Operation.MIN,
            i -> List.of(
                new Choice(List.of(
                    new Dependency(i - 1, costs.get(i - 1))
                )),
                new Choice(List.of(
                    new Dependency(i - 2, costs.get(i - 2))
                ))
            )
        );
    }

    static DPProblem houseRobber(List<Integer> houses) {
        validateNonNegative(houses, "House values");

        int n = houses.size();
        Map<Integer, Long> bases = new HashMap<>();
        bases.put(0, 0L);

        if (n > 0) bases.put(1, (long) houses.get(0));

        return new DPProblem(
            "House Robber",
            n,
            bases,
            Operation.MAX,
            i -> List.of(
                new Choice(List.of(
                    new Dependency(i - 1, 0)
                )),
                new Choice(List.of(
                    new Dependency(i - 2, houses.get(i - 1))
                ))
            )
        );
    }

    static DPProblem coinChange(List<Integer> coins, int amount) {
        if (amount < 0) {
            throw new DPException("Amount cannot be negative.");
        }

        validateNonNegative(coins, "Coin denominations");

        if (coins.stream().anyMatch(c -> c == 0)) {
            throw new DPException("Coin denominations must be positive.");
        }

        if (coins.isEmpty() && amount > 0) {
            throw new DPException("At least one coin is required.");
        }

        List<Integer> denominations = coins.stream()
            .distinct()
            .sorted()
            .toList();

        return new DPProblem(
            "Coin Change",
            amount,
            Map.of(0, 0L),
            Operation.MIN,
            i -> denominations.stream()
                .filter(coin -> coin <= i)
                .map(coin -> new Choice(List.of(
                    new Dependency(i - coin, 1)
                )))
                .toList()
        );
    }

    static void validateNonNegative(List<Integer> values, String name) {
        Objects.requireNonNull(values, name);

        if (values.stream().anyMatch(
            value -> value == null || value < 0
        )) {
            throw new DPException(
                name + " must contain non-negative integers."
            );
        }
    }

    static long fibonacciOptimized(int n) {
        if (n < 0) throw new DPException("Negative index.");

        long previous = 0;
        long current = 1;

        for (int i = 0; i < n; i++) {
            long next = Math.addExact(previous, current);
            previous = current;
            current = next;
        }

        return previous;
    }

    static long stairsOptimized(int n) {
        if (n < 0) throw new DPException("Negative stair count.");

        long previous = 1;
        long current = 1;

        for (int i = 0; i < n; i++) {
            long next = Math.addExact(previous, current);
            previous = current;
            current = next;
        }

        return previous;
    }

    static void report(DPProblem problem) {
        long startMemo = System.nanoTime();
        long memoResult = problem.memoized(problem.size());
        long memoEnd = System.nanoTime();

        long startTable = System.nanoTime();
        List<Long> table = problem.tabulated();
        long tableEnd = System.nanoTime();

        long result = table.get(problem.size());

        if (memoResult != result) {
            throw new DPException(
                "Memoization and tabulation results differ."
            );
        }

        System.out.println("\n" + problem.name());
        System.out.println("-".repeat(48));
        System.out.println("Target: " + problem.size());
        System.out.println("Memoized: " + memoResult);
        System.out.println("Tabulated: " + result);
        System.out.printf(
            "Memoized time: %.6f ms%n",
            (memoEnd - startMemo) / 1_000_000.0
        );
        System.out.printf(
            "Tabulation time: %.6f ms%n",
            (tableEnd - startTable) / 1_000_000.0
        );
        System.out.println("DP table: " + table);
        System.out.println(
            "Reachable: " + (result < Long.MAX_VALUE / 4)
        );
    }

    static void runTests() {
        if (fibonacciOptimized(10) != 55) {
            throw new AssertionError("Fibonacci test failed.");
        }

        if (stairsOptimized(5) != 8) {
            throw new AssertionError("Stairs test failed.");
        }

        if (minCostStairs(List.of(10, 15, 20))
            .tabulated().get(3) != 15) {
            throw new AssertionError("Minimum cost test failed.");
        }

        if (houseRobber(List.of(2, 7, 9, 3, 1))
            .tabulated().get(5) != 12) {
            throw new AssertionError("House robber test failed.");
        }

        if (coinChange(List.of(1, 2, 5), 11)
            .tabulated().get(11) != 3) {
            throw new AssertionError("Coin change test failed.");
        }

        if (coinChange(List.of(2, 4), 7)
            .tabulated().get(7) != Long.MAX_VALUE / 4) {
            throw new AssertionError("Unreachable state test failed.");
        }

        if (houseRobber(List.of()).tabulated().get(0) != 0) {
            throw new AssertionError("Empty input test failed.");
        }

        try {
            coinChange(List.of(0, 2), 5);
            throw new AssertionError("Invalid coin was accepted.");
        } catch (DPException expected) {
            // Expected validation failure.
        }

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        try {
            runTests();

            System.out.println("\nBOTTOM-UP DYNAMIC PROGRAMMING");
            System.out.println("Recursive -> Memoized -> Tabulated");

            List<DPProblem> problems = List.of(
                fibonacci(10),
                climbingStairs(8),
                minCostStairs(List.of(10, 15, 20)),
                houseRobber(List.of(2, 7, 9, 3, 1)),
                coinChange(List.of(1, 2, 5), 11),
                coinChange(List.of(2, 4), 7),
                houseRobber(List.of())
            );

            for (DPProblem problem : problems) {
                report(problem);
            }

            System.out.println(
                "\nSpace-optimized Fibonacci: "
                + fibonacciOptimized(10)
            );

            System.out.println(
                "Space-optimized stairs: "
                + stairsOptimized(8)
            );

        } catch (ArithmeticException error) {
            System.err.println(
                "Arithmetic overflow: " + error.getMessage()
            );
            System.exit(1);
        } catch (RuntimeException error) {
            System.err.println(
                error.getClass().getSimpleName()
                + ": " + error.getMessage()
            );
            System.exit(1);
        }
    }
}
