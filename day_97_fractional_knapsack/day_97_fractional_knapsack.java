import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.Objects;

/*
 * Fractional Knapsack and 0/1 Knapsack
 *
 * Enterprise inventory allocation model.
 *
 * Domain components:
 * - InventoryItem
 * - AllocationPolicy
 * - AllocationRequest
 * - AllocationResult
 * - AllocationService
 * - AllocationAudit
 *
 * Java 17.
 */

public class Main {

    private static final double EPSILON = 1e-9;

    enum Algorithm {
        FRACTIONAL,
        ZERO_ONE
    }

    enum AllocationStatus {
        COMPLETED,
        REJECTED
    }

    record InventoryItem(
        String id,
        String name,
        double value,
        int weight
    ) {
        InventoryItem {
            if (id == null || id.isBlank()) {
                throw new IllegalArgumentException(
                    "Item ID is required."
                );
            }

            if (name == null || name.isBlank()) {
                throw new IllegalArgumentException(
                    "Item name is required."
                );
            }

            if (
                !Double.isFinite(value) ||
                value <= 0 ||
                weight <= 0
            ) {
                throw new IllegalArgumentException(
                    "Value and weight must be positive."
                );
            }
        }

        double ratio() {
            return value / weight;
        }
    }

    record AllocationRequest(
        String requestId,
        int capacity,
        Algorithm algorithm,
        List<InventoryItem> inventory
    ) {
        AllocationRequest {
            if (
                requestId == null ||
                requestId.isBlank()
            ) {
                throw new IllegalArgumentException(
                    "Request ID is required."
                );
            }

            if (capacity < 0) {
                throw new IllegalArgumentException(
                    "Capacity cannot be negative."
                );
            }

            Objects.requireNonNull(
                algorithm,
                "Algorithm is required."
            );

            Objects.requireNonNull(
                inventory,
                "Inventory is required."
            );

            inventory = List.copyOf(inventory);

            if (inventory.isEmpty()) {
                throw new IllegalArgumentException(
                    "Inventory cannot be empty."
                );
            }

            Set<String> identifiers = new HashSet<>();

            for (InventoryItem item : inventory) {
                if (item == null) {
                    throw new IllegalArgumentException(
                        "Inventory cannot contain null items."
                    );
                }

                if (!identifiers.add(item.id())) {
                    throw new IllegalArgumentException(
                        "Duplicate item ID: " + item.id()
                    );
                }
            }
        }
    }

    record AllocationLine(
        String itemId,
        String itemName,
        double originalWeight,
        double allocatedWeight,
        double fraction,
        double allocatedValue,
        double valueToWeightRatio
    ) {}

    record AllocationResult(
        String requestId,
        Algorithm algorithm,
        AllocationStatus status,
        int capacity,
        double usedWeight,
        double totalValue,
        double remainingCapacity,
        List<AllocationLine> lines
    ) {
        AllocationResult {
            lines = List.copyOf(lines);
        }
    }

    interface AllocationPolicy {
        AllocationResult evaluate(AllocationRequest request);
    }

    static class FractionalPolicy implements AllocationPolicy {

        @Override
        public AllocationResult evaluate(
            AllocationRequest request
        ) {
            List<InventoryItem> ordered =
                new ArrayList<>(request.inventory());

            ordered.sort(
                Comparator
                    .comparingDouble(
                        InventoryItem::ratio
                    )
                    .reversed()
                    .thenComparing(InventoryItem::id)
            );

            double remaining = request.capacity();
            double totalWeight = 0;
            double totalValue = 0;

            List<AllocationLine> lines = new ArrayList<>();

            for (InventoryItem item : ordered) {
                if (remaining <= EPSILON) {
                    break;
                }

                double allocatedWeight = Math.min(
                    item.weight(),
                    remaining
                );

                double fraction =
                    allocatedWeight / item.weight();

                double allocatedValue =
                    item.value() * fraction;

                lines.add(
                    new AllocationLine(
                        item.id(),
                        item.name(),
                        item.weight(),
                        allocatedWeight,
                        fraction,
                        allocatedValue,
                        item.ratio()
                    )
                );

                totalWeight += allocatedWeight;
                totalValue += allocatedValue;
                remaining -= allocatedWeight;
            }

            return new AllocationResult(
                request.requestId(),
                Algorithm.FRACTIONAL,
                AllocationStatus.COMPLETED,
                request.capacity(),
                totalWeight,
                totalValue,
                Math.max(0, remaining),
                lines
            );
        }
    }

    static class ZeroOnePolicy implements AllocationPolicy {

        @Override
        public AllocationResult evaluate(
            AllocationRequest request
        ) {
            List<InventoryItem> items = request.inventory();

            int n = items.size();
            int capacity = request.capacity();

            if (capacity > 100000) {
                throw new IllegalArgumentException(
                    "Capacity exceeds configured DP limit."
                );
            }

            double[][] dp =
                new double[n + 1][capacity + 1];

            for (int i = 1; i <= n; i++) {
                InventoryItem item = items.get(i - 1);

                for (int c = 0; c <= capacity; c++) {
                    dp[i][c] = dp[i - 1][c];

                    if (item.weight() <= c) {
                        double candidate =
                            dp[i - 1][c - item.weight()]
                            + item.value();

                        dp[i][c] = Math.max(
                            dp[i][c],
                            candidate
                        );
                    }
                }
            }

            int remaining = capacity;
            List<AllocationLine> lines = new ArrayList<>();

            for (int i = n; i > 0; i--) {
                if (
                    dp[i][remaining] >
                    dp[i - 1][remaining] + EPSILON
                ) {
                    InventoryItem item = items.get(i - 1);

                    lines.add(
                        new AllocationLine(
                            item.id(),
                            item.name(),
                            item.weight(),
                            item.weight(),
                            1.0,
                            item.value(),
                            item.ratio()
                        )
                    );

                    remaining -= item.weight();
                }
            }

            java.util.Collections.reverse(lines);

            double totalWeight = lines.stream()
                .mapToDouble(AllocationLine::allocatedWeight)
                .sum();

            double totalValue = lines.stream()
                .mapToDouble(AllocationLine::allocatedValue)
                .sum();

            return new AllocationResult(
                request.requestId(),
                Algorithm.ZERO_ONE,
                AllocationStatus.COMPLETED,
                capacity,
                totalWeight,
                totalValue,
                remaining,
                lines
            );
        }
    }

    static class AllocationAudit {

        private final List<String> events =
            new ArrayList<>();

        void record(String event) {
            events.add(event);
        }

        List<String> events() {
            return List.copyOf(events);
        }
    }

    static class AllocationService {

        private final AllocationPolicy fractionalPolicy;
        private final AllocationPolicy zeroOnePolicy;
        private final AllocationAudit audit;

        AllocationService(AllocationAudit audit) {
            this.audit = Objects.requireNonNull(audit);

            this.fractionalPolicy = new FractionalPolicy();
            this.zeroOnePolicy = new ZeroOnePolicy();
        }

        AllocationResult execute(
            AllocationRequest request
        ) {
            audit.record(
                "STARTED:" + request.requestId()
            );

            try {
                AllocationPolicy policy =
                    switch (request.algorithm()) {
                        case FRACTIONAL -> fractionalPolicy;
                        case ZERO_ONE -> zeroOnePolicy;
                    };

                AllocationResult result =
                    policy.evaluate(request);

                if (
                    result.usedWeight() >
                    result.capacity() + EPSILON
                ) {
                    throw new IllegalStateException(
                        "Capacity constraint violated."
                    );
                }

                audit.record(
                    "COMPLETED:" + request.requestId()
                );

                return result;

            } catch (RuntimeException exception) {
                audit.record(
                    "FAILED:" + request.requestId()
                );

                throw exception;
            }
        }

        List<AllocationResult> compare(
            String requestId,
            int capacity,
            List<InventoryItem> inventory
        ) {
            AllocationResult fractional = execute(
                new AllocationRequest(
                    requestId + "-F",
                    capacity,
                    Algorithm.FRACTIONAL,
                    inventory
                )
            );

            AllocationResult zeroOne = execute(
                new AllocationRequest(
                    requestId + "-01",
                    capacity,
                    Algorithm.ZERO_ONE,
                    inventory
                )
            );

            if (
                fractional.totalValue() + EPSILON <
                zeroOne.totalValue()
            ) {
                throw new IllegalStateException(
                    "Fractional optimum must not be lower."
                );
            }

            return List.of(fractional, zeroOne);
        }
    }

    private static void printResult(
        AllocationResult result
    ) {
        System.out.println(
            "\n======================================"
        );

        System.out.println(
            "Request: " + result.requestId()
        );

        System.out.println(
            "Algorithm: " + result.algorithm()
        );

        System.out.printf(
            "%-15s %10s %12s %12s%n",
            "Item",
            "Weight",
            "Fraction",
            "Value"
        );

        for (AllocationLine line : result.lines()) {
            System.out.printf(
                "%-15s %10.2f %11.2f%% %12.2f%n",
                line.itemName(),
                line.allocatedWeight(),
                line.fraction() * 100,
                line.allocatedValue()
            );
        }

        System.out.printf(
            "Used capacity: %.2f / %d%n",
            result.usedWeight(),
            result.capacity()
        );

        System.out.printf(
            "Remaining capacity: %.2f%n",
            result.remainingCapacity()
        );

        System.out.printf(
            "Maximum value: %.2f%n",
            result.totalValue()
        );
    }

    private static void runTests(
        AllocationService service,
        List<InventoryItem> inventory
    ) {
        List<AllocationResult> results =
            service.compare("TEST", 50, inventory);

        AllocationResult fractional = results.get(0);
        AllocationResult zeroOne = results.get(1);

        if (
            Math.abs(fractional.totalValue() - 240) > EPSILON
        ) {
            throw new AssertionError(
                "Fractional test failed."
            );
        }

        if (
            Math.abs(zeroOne.totalValue() - 220) > EPSILON
        ) {
            throw new AssertionError(
                "0/1 test failed."
            );
        }

        if (
            fractional.totalValue() + EPSILON <
            zeroOne.totalValue()
        ) {
            throw new AssertionError(
                "Optimality comparison failed."
            );
        }

        boolean rejected = false;

        try {
            new AllocationRequest(
                "INVALID",
                -1,
                Algorithm.FRACTIONAL,
                inventory
            );
        } catch (IllegalArgumentException exception) {
            rejected = true;
        }

        if (!rejected) {
            throw new AssertionError(
                "Invalid capacity was accepted."
            );
        }

        System.out.println("\nAll tests passed.");
    }

    public static void main(String[] args) {
        try {
            List<InventoryItem> inventory = List.of(
                new InventoryItem("I1", "Gold", 60, 10),
                new InventoryItem("I2", "Silver", 100, 20),
                new InventoryItem("I3", "Diamond", 120, 30),
                new InventoryItem("I4", "Platinum", 80, 40),
                new InventoryItem("I5", "Copper", 30, 5)
            );

            AllocationAudit audit = new AllocationAudit();

            AllocationService service =
                new AllocationService(audit);

            List<AllocationResult> results =
                service.compare(
                    "ENTERPRISE-001",
                    50,
                    inventory
                );

            for (AllocationResult result : results) {
                printResult(result);
            }

            double difference =
                results.get(0).totalValue()
                - results.get(1).totalValue();

            System.out.printf(
                "%nFractional advantage: %.2f%n",
                difference
            );

            runTests(service, inventory);

            System.out.println("\nAUDIT EVENTS");

            audit.events().forEach(
                System.out::println
            );

        } catch (RuntimeException exception) {
            System.err.println(
                "Allocation failure: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
