import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeMap;
import java.util.stream.Collectors;

/*
 * Enterprise resource-allocation model.
 *
 * A project portfolio has a limited budget and a set of
 * mutually exclusive projects.
 *
 * A greedy value-to-cost strategy is evaluated against
 * an exact dynamic programming solution.
 */

public class GreedyFundamentals {

    enum ProjectStatus {
        AVAILABLE,
        SELECTED,
        REJECTED
    }

    enum Strategy {
        VALUE_PER_COST,
        ABSOLUTE_VALUE
    }

    record Project(
        String id,
        String department,
        int cost,
        int value,
        String exclusionGroup
    ) {
        Project {
            if (id == null || id.isBlank()) {
                throw new DomainException("Project ID is required.");
            }

            if (department == null || department.isBlank()) {
                throw new DomainException("Department is required.");
            }

            if (cost <= 0 || value < 0) {
                throw new DomainException("Invalid project economics.");
            }

            if (exclusionGroup == null || exclusionGroup.isBlank()) {
                throw new DomainException("Exclusion group is required.");
            }
        }

        double efficiency() {
            return (double) value / cost;
        }
    }

    record Decision(
        Project project,
        ProjectStatus status,
        String reason
    ) {}

    record AllocationResult(
        List<Project> selected,
        List<Decision> decisions,
        int totalCost,
        int totalValue
    ) {
        AllocationResult {
            selected = List.copyOf(selected);
            decisions = List.copyOf(decisions);
        }
    }

    static class DomainException extends RuntimeException {
        DomainException(String message) {
            super(message);
        }
    }

    interface AllocationPolicy {
        boolean canSelect(
            Project candidate,
            List<Project> selected,
            int remainingBudget
        );
    }

    /*
     * Projects in the same exclusion group cannot both
     * be funded. The rule models mutually exclusive
     * procurement or deployment alternatives.
     */
    static final class EnterprisePolicy implements AllocationPolicy {

        @Override
        public boolean canSelect(
            Project candidate,
            List<Project> selected,
            int remainingBudget
        ) {
            if (candidate.cost() > remainingBudget) {
                return false;
            }

            return selected.stream().noneMatch(
                project -> project.exclusionGroup().equals(
                    candidate.exclusionGroup()
                )
            );
        }
    }

    static final class AllocationService {

        private final AllocationPolicy policy;

        AllocationService(AllocationPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        private static void validatePortfolio(
            List<Project> projects,
            int budget
        ) {
            if (budget < 0) {
                throw new DomainException("Budget cannot be negative.");
            }

            Set<String> identifiers = new HashSet<>();

            for (Project project : projects) {
                Objects.requireNonNull(project);

                if (!identifiers.add(project.id())) {
                    throw new DomainException(
                        "Duplicate project ID: " + project.id()
                    );
                }
            }
        }

        /*
         * The greedy algorithm makes the best currently
         * available local choice according to the policy.
         *
         * It does not claim global optimality when
         * exclusion constraints exist.
         */
        AllocationResult allocate(
            List<Project> projects,
            int budget,
            Strategy strategy
        ) {
            validatePortfolio(projects, budget);
            Objects.requireNonNull(strategy);

            Comparator<Project> comparator;

            if (strategy == Strategy.VALUE_PER_COST) {
                comparator = Comparator
                    .comparingDouble(Project::efficiency)
                    .reversed()
                    .thenComparing(Comparator.comparingInt(
                        Project::value
                    ).reversed())
                    .thenComparing(Project::id);
            } else {
                comparator = Comparator
                    .comparingInt(Project::value)
                    .reversed()
                    .thenComparing(Project::id);
            }

            List<Project> ordered = projects.stream()
                .sorted(comparator)
                .toList();

            List<Project> selected = new ArrayList<>();
            List<Decision> decisions = new ArrayList<>();

            int remaining = budget;
            int totalCost = 0;
            int totalValue = 0;

            for (Project candidate : ordered) {
                if (policy.canSelect(candidate, selected, remaining)) {
                    selected.add(candidate);

                    remaining -= candidate.cost();
                    totalCost += candidate.cost();
                    totalValue += candidate.value();

                    decisions.add(new Decision(
                        candidate,
                        ProjectStatus.SELECTED,
                        "Feasible under the allocation policy."
                    ));
                } else {
                    decisions.add(new Decision(
                        candidate,
                        ProjectStatus.REJECTED,
                        rejectionReason(candidate, selected, remaining)
                    ));
                }
            }

            return new AllocationResult(
                selected,
                decisions,
                totalCost,
                totalValue
            );
        }

        private String rejectionReason(
            Project candidate,
            List<Project> selected,
            int remaining
        ) {
            if (candidate.cost() > remaining) {
                return "Insufficient remaining budget.";
            }

            return "Conflicts with an already selected project.";
        }

        /*
         * Exact dynamic programming for the special case
         * without exclusion-group conflicts.
         *
         * dp[i][b] = maximum value using the first i
         * projects with budget b.
         *
         * Time: O(n * budget).
         * Space: O(n * budget).
         */
        AllocationResult exactKnapsack(
            List<Project> projects,
            int budget
        ) {
            validatePortfolio(projects, budget);

            List<Project> ordered = List.copyOf(projects);

            int n = ordered.size();

            int[][] dp = new int[n + 1][budget + 1];
            boolean[][] take = new boolean[n + 1][budget + 1];

            for (int i = 1; i <= n; i++) {
                Project project = ordered.get(i - 1);

                for (int b = 0; b <= budget; b++) {
                    int exclude = dp[i - 1][b];
                    int include = Integer.MIN_VALUE;

                    if (project.cost() <= b) {
                        include = project.value()
                            + dp[i - 1][b - project.cost()];
                    }

                    if (include > exclude) {
                        dp[i][b] = include;
                        take[i][b] = true;
                    } else {
                        dp[i][b] = exclude;
                    }
                }
            }

            List<Project> selected = new ArrayList<>();
            int remaining = budget;

            for (int i = n; i > 0; i--) {
                if (take[i][remaining]) {
                    Project project = ordered.get(i - 1);
                    selected.add(project);
                    remaining -= project.cost();
                }
            }

            java.util.Collections.reverse(selected);

            int totalCost = selected.stream()
                .mapToInt(Project::cost)
                .sum();

            int totalValue = selected.stream()
                .mapToInt(Project::value)
                .sum();

            Set<String> selectedIds = selected.stream()
                .map(Project::id)
                .collect(Collectors.toSet());

            List<Decision> decisions = ordered.stream()
                .map(project -> new Decision(
                    project,
                    selectedIds.contains(project.id())
                        ? ProjectStatus.SELECTED
                        : ProjectStatus.REJECTED,
                    selectedIds.contains(project.id())
                        ? "Included in optimal allocation."
                        : "Excluded by global optimization."
                ))
                .toList();

            return new AllocationResult(
                selected,
                decisions,
                totalCost,
                totalValue
            );
        }
    }

    private static List<Project> standardPortfolio() {
        return List.of(
            new Project(
                "P-101", "Infrastructure", 10, 60, "NETWORK"
            ),
            new Project(
                "P-102", "Security", 20, 100, "ENDPOINT"
            ),
            new Project(
                "P-103", "Operations", 30, 120, "STORAGE"
            ),
            new Project(
                "P-104", "Security", 15, 90, "IDENTITY"
            )
        );
    }

    private static void printResult(
        String label,
        AllocationResult result
    ) {
        System.out.println("\n" + label);

        for (Project project : result.selected()) {
            System.out.printf(
                "%s | %s | cost=%d | value=%d | ratio=%.2f%n",
                project.id(),
                project.department(),
                project.cost(),
                project.value(),
                project.efficiency()
            );
        }

        System.out.println("Total cost: " + result.totalCost());
        System.out.println("Total value: " + result.totalValue());

        System.out.println("Decision audit:");

        for (Decision decision : result.decisions()) {
            System.out.println(
                decision.project().id() + " | "
                + decision.status() + " | "
                + decision.reason()
            );
        }
    }

    public static void main(String[] args) {

        AllocationService service = new AllocationService(
            new EnterprisePolicy()
        );

        List<Project> portfolio = standardPortfolio();

        AllocationResult greedy = service.allocate(
            portfolio,
            50,
            Strategy.VALUE_PER_COST
        );

        printResult("GREEDY ENTERPRISE ALLOCATION", greedy);

        /*
         * A separate counterexample demonstrates that
         * the highest value-to-cost ratio is not always
         * the best global choice for indivisible projects.
         */
        List<Project> counterexample = List.of(
            new Project("A", "Research", 10, 60, "A"),
            new Project("B", "Research", 20, 100, "B"),
            new Project("C", "Research", 30, 120, "C")
        );

        AllocationResult ratioGreedy = service.allocate(
            counterexample,
            50,
            Strategy.VALUE_PER_COST
        );

        AllocationResult exact = service.exactKnapsack(
            counterexample,
            50
        );

        printResult("RATIO-BASED GREEDY", ratioGreedy);
        printResult("EXACT DYNAMIC PROGRAMMING", exact);

        if (ratioGreedy.totalValue() != 160 ||
            exact.totalValue() != 220) {
            throw new AssertionError(
                "Unexpected greedy counterexample results."
            );
        }

        /*
         * Exclusion conflict:
         * Only one project from the NETWORK group can be selected.
         */
        List<Project> conflicts = List.of(
            new Project("N-1", "IT", 5, 50, "NETWORK"),
            new Project("N-2", "IT", 5, 45, "NETWORK"),
            new Project("S-1", "IT", 5, 30, "STORAGE")
        );

        AllocationResult governed = service.allocate(
            conflicts,
            15,
            Strategy.VALUE_PER_COST
        );

        if (governed.selected().stream().filter(
            project -> project.exclusionGroup().equals("NETWORK")
        ).count() > 1) {
            throw new AssertionError(
                "Enterprise exclusion policy violated."
            );
        }

        // Invalid budget must fail before allocation.
        boolean rejected = false;

        try {
            service.allocate(portfolio, -1, Strategy.VALUE_PER_COST);
        } catch (DomainException exception) {
            rejected = true;
        }

        if (!rejected) {
            throw new AssertionError("Negative budget was accepted.");
        }

        System.out.println("\nEnterprise policy checks passed.");
    }
}
