
import java.util.*;
import java.util.function.Consumer;

public class HuffmanEnterprise {

    enum AssessmentStatus {
        OPTIMAL,
        VALID_BUT_NOT_OPTIMAL,
        INVALID
    }

    enum MergeStatus {
        INITIALIZED,
        BUILDING,
        COMPLETED,
        FAILED
    }

    static class HuffmanException extends RuntimeException {
        HuffmanException(String message) {
            super(message);
        }
    }

    record Frequency(String symbol, long value) {
        Frequency {
            if (symbol == null ||
                symbol.codePointCount(0, symbol.length()) != 1) {
                throw new IllegalArgumentException(
                    "Symbol must contain exactly one Unicode code point."
                );
            }

            if (value <= 0) {
                throw new IllegalArgumentException(
                    "Frequency must be positive."
                );
            }
        }
    }

    record MergeEvent(
        long firstFrequency,
        long secondFrequency,
        long mergedFrequency
    ) {}

    record CodeAssessment(
        AssessmentStatus status,
        long candidateCost,
        long optimalCost,
        String explanation
    ) {}

    static final class TreeNode {
        final long frequency;
        final String symbol;
        final String minimumSymbol;
        final TreeNode left;
        final TreeNode right;

        TreeNode(long frequency, String symbol) {
            this.frequency = frequency;
            this.symbol = symbol;
            this.minimumSymbol = symbol;
            this.left = null;
            this.right = null;
        }

        TreeNode(TreeNode left, TreeNode right) {
            this.frequency = Math.addExact(
                left.frequency,
                right.frequency
            );

            this.left = left;
            this.right = right;
            this.symbol = null;

            this.minimumSymbol = left.minimumSymbol.compareTo(
                right.minimumSymbol
            ) <= 0
                ? left.minimumSymbol
                : right.minimumSymbol;
        }

        boolean isLeaf() {
            return left == null && right == null;
        }
    }

    static final class TreeComparator
        implements Comparator<TreeNode> {

        @Override
        public int compare(TreeNode a, TreeNode b) {
            int frequencyComparison = Long.compare(
                a.frequency,
                b.frequency
            );

            if (frequencyComparison != 0) {
                return frequencyComparison;
            }

            return a.minimumSymbol.compareTo(b.minimumSymbol);
        }
    }

    interface MergeListener {
        void onMerge(MergeEvent event);
    }

    static final class HuffmanService {
        private TreeNode root;

        private Map<String, Long> frequencies = Map.of();
        private Map<String, String> codes = Map.of();

        private List<MergeEvent> mergeHistory = List.of();

        private MergeStatus status = MergeStatus.INITIALIZED;

        private final List<MergeListener> listeners =
            new ArrayList<>();

        void addListener(MergeListener listener) {
            listeners.add(Objects.requireNonNull(listener));
        }

        void build(List<Frequency> input) {
            if (input == null || input.isEmpty()) {
                throw new IllegalArgumentException(
                    "Frequency collection cannot be empty."
                );
            }

            status = MergeStatus.BUILDING;

            try {
                Map<String, Long> frequencyMap =
                    new TreeMap<>();

                for (Frequency item : input) {
                    if (frequencyMap.putIfAbsent(
                        item.symbol(),
                        item.value()
                    ) != null) {
                        throw new IllegalArgumentException(
                            "Duplicate symbol: " + item.symbol()
                        );
                    }
                }

                PriorityQueue<TreeNode> queue =
                    new PriorityQueue<>(new TreeComparator());

                frequencyMap.forEach((symbol, frequency) ->
                    queue.add(new TreeNode(frequency, symbol))
                );

                List<MergeEvent> newHistory =
                    new ArrayList<>();

                while (queue.size() > 1) {
                    TreeNode first = queue.remove();
                    TreeNode second = queue.remove();

                    TreeNode parent = new TreeNode(
                        first,
                        second
                    );

                    MergeEvent event = new MergeEvent(
                        first.frequency,
                        second.frequency,
                        parent.frequency
                    );

                    newHistory.add(event);

                    for (MergeListener listener : listeners) {
                        listener.onMerge(event);
                    }

                    queue.add(parent);
                }

                TreeNode newRoot = queue.remove();

                Map<String, String> newCodes =
                    new TreeMap<>();

                generateCodes(
                    newRoot,
                    "",
                    newCodes
                );

                // Replace the active model after successful construction.
                this.root = newRoot;
                this.frequencies = Map.copyOf(frequencyMap);
                this.codes = Map.copyOf(newCodes);
                this.mergeHistory = List.copyOf(newHistory);

                status = MergeStatus.COMPLETED;

            } catch (RuntimeException exception) {
                status = MergeStatus.FAILED;
                throw exception;
            }
        }

        private void generateCodes(
            TreeNode node,
            String prefix,
            Map<String, String> output
        ) {
            if (node.isLeaf()) {
                output.put(
                    node.symbol,
                    prefix.isEmpty() ? "0" : prefix
                );
                return;
            }

            generateCodes(
                node.left,
                prefix + "0",
                output
            );

            generateCodes(
                node.right,
                prefix + "1",
                output
            );
        }

        String encode(String input) {
            if (root == null) {
                throw new HuffmanException(
                    "Huffman model is not initialized."
                );
            }

            StringBuilder output = new StringBuilder();

            input.codePoints().forEach(codePoint -> {
                String symbol = new String(
                    Character.toChars(codePoint)
                );

                String code = codes.get(symbol);

                if (code == null) {
                    throw new HuffmanException(
                        "Unknown symbol: " + symbol
                    );
                }

                output.append(code);
            });

            return output.toString();
        }

        String decode(String bits) {
            if (root == null) {
                throw new HuffmanException(
                    "Huffman model is not initialized."
                );
            }

            if (!bits.matches("[01]*")) {
                throw new HuffmanException(
                    "Input must contain only binary digits."
                );
            }

            if (root.isLeaf()) {
                if (bits.indexOf('1') >= 0) {
                    throw new HuffmanException(
                        "Invalid single-symbol code."
                    );
                }

                return root.symbol.repeat(bits.length());
            }

            StringBuilder output = new StringBuilder();
            TreeNode current = root;

            for (char bit : bits.toCharArray()) {
                current = bit == '0'
                    ? current.left
                    : current.right;

                if (current == null) {
                    throw new HuffmanException(
                        "Invalid Huffman traversal."
                    );
                }

                if (current.isLeaf()) {
                    output.append(current.symbol);
                    current = root;
                }
            }

            if (current != root) {
                throw new HuffmanException(
                    "Incomplete final codeword."
                );
            }

            return output.toString();
        }

        long weightedCost(Map<String, String> candidate) {
            long cost = 0;

            for (var entry : frequencies.entrySet()) {
                String code = candidate.get(entry.getKey());

                if (code == null) {
                    throw new HuffmanException(
                        "Missing symbol code."
                    );
                }

                cost = Math.addExact(
                    cost,
                    Math.multiplyExact(
                        entry.getValue(),
                        (long) code.length()
                    )
                );
            }

            return cost;
        }

        CodeAssessment assess(Map<String, String> candidate) {
            if (!candidate.keySet().equals(frequencies.keySet())) {
                return new CodeAssessment(
                    AssessmentStatus.INVALID,
                    0,
                    weightedCost(codes),
                    "Alphabet mismatch."
                );
            }

            List<String> values =
                new ArrayList<>(candidate.values());

            if (new HashSet<>(values).size() != values.size()) {
                return new CodeAssessment(
                    AssessmentStatus.INVALID,
                    0,
                    weightedCost(codes),
                    "Duplicate codewords."
                );
            }

            for (String code : values) {
                if (code == null || !code.matches("[01]+")) {
                    return new CodeAssessment(
                        AssessmentStatus.INVALID,
                        0,
                        weightedCost(codes),
                        "Invalid binary codeword."
                    );
                }
            }

            for (int i = 0; i < values.size(); i++) {
                for (int j = 0; j < values.size(); j++) {
                    if (
                        i != j &&
                        values.get(j).startsWith(values.get(i))
                    ) {
                        return new CodeAssessment(
                            AssessmentStatus.INVALID,
                            0,
                            weightedCost(codes),
                            "Prefix violation."
                        );
                    }
                }
            }

            long candidateCost = weightedCost(candidate);
            long optimalCost = weightedCost(codes);

            boolean optimal = candidateCost == optimalCost;

            return new CodeAssessment(
                optimal
                    ? AssessmentStatus.OPTIMAL
                    : AssessmentStatus.VALID_BUT_NOT_OPTIMAL,
                candidateCost,
                optimalCost,
                optimal
                    ? "Candidate achieves minimum weighted cost."
                    : "Candidate is prefix-free but inefficient."
            );
        }

        Map<String, String> codes() {
            return codes;
        }

        Map<String, Long> frequencies() {
            return frequencies;
        }

        List<MergeEvent> mergeHistory() {
            return mergeHistory;
        }

        MergeStatus status() {
            return status;
        }

        double entropy() {
            long total = frequencies.values()
                .stream()
                .mapToLong(Long::longValue)
                .sum();

            return frequencies.values()
                .stream()
                .mapToDouble(frequency -> {
                    double p = (double) frequency / total;
                    return -p * Math.log(p) / Math.log(2);
                })
                .sum();
        }

        double averageLength() {
            long total = frequencies.values()
                .stream()
                .mapToLong(Long::longValue)
                .sum();

            return (double) weightedCost(codes) / total;
        }
    }

    static void runTests() {
        HuffmanService service = new HuffmanService();

        service.build(List.of(
            new Frequency("a", 45),
            new Frequency("b", 13),
            new Frequency("c", 12),
            new Frequency("d", 16),
            new Frequency("e", 9),
            new Frequency("f", 5)
        ));

        String message = "face";

        if (!service.decode(service.encode(message)).equals(message)) {
            throw new AssertionError("Round-trip test failed.");
        }

        CodeAssessment result = service.assess(service.codes());

        if (result.status() != AssessmentStatus.OPTIMAL) {
            throw new AssertionError("Optimality test failed.");
        }

        HuffmanService single = new HuffmanService();

        single.build(List.of(new Frequency("x", 10)));

        if (!single.decode(single.encode("xxxx")).equals("xxxx")) {
            throw new AssertionError("Single-symbol test failed.");
        }

        System.out.println("All Java tests passed.");
    }

    public static void main(String[] args) {
        try {
            HuffmanService service = new HuffmanService();

            service.addListener(event ->
                System.out.println(
                    "Merge: " +
                    event.firstFrequency() + " + " +
                    event.secondFrequency() + " = " +
                    event.mergedFrequency()
                )
            );

            service.build(List.of(
                new Frequency("a", 45),
                new Frequency("b", 13),
                new Frequency("c", 12),
                new Frequency("d", 16),
                new Frequency("e", 9),
                new Frequency("f", 5)
            ));

            System.out.println("\nHUFFMAN CODE TABLE");

            service.codes().entrySet().stream()
                .sorted(Map.Entry.comparingByKey())
                .forEach(entry ->
                    System.out.println(
                        entry.getKey() +
                        " | Frequency: " +
                        service.frequencies().get(entry.getKey()) +
                        " | Code: " +
                        entry.getValue()
                    )
                );

            System.out.println("\nWeighted cost: " +
                service.weightedCost(service.codes()));

            System.out.println("Entropy: " + service.entropy());

            System.out.println(
                "Average length: " + service.averageLength()
            );

            String original = "face";
            String encoded = service.encode(original);

            System.out.println("\nOriginal: " + original);
            System.out.println("Encoded: " + encoded);
            System.out.println("Decoded: " + service.decode(encoded));

            System.out.println("\nGREEDY ASSESSMENT");

            System.out.println(
                service.assess(service.codes())
            );

            runTests();

        } catch (RuntimeException exception) {
            System.err.println(
                "Enterprise processing failed: " +
                exception.getMessage()
            );

            System.exit(1);
        }
    }
}
