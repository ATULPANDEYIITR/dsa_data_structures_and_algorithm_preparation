import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Scanner;

public class SequenceDP {

    static class DPResult {
        final int length;
        final List<Long> sequence;

        DPResult(int length, List<Long> sequence) {
            this.length = length;
            this.sequence = sequence;
        }
    }

    static List<Long> parseSequence(String line) {
        List<Long> result = new ArrayList<>();

        if (line.trim().isEmpty()) {
            return result;
        }

        String[] tokens = line.trim().split("\\s+");

        if (tokens.length > 5000) {
            throw new IllegalArgumentException(
                "Sequence length must not exceed 5000."
            );
        }

        for (String token : tokens) {
            try {
                result.add(Long.parseLong(token));
            } catch (NumberFormatException error) {
                throw new IllegalArgumentException(
                    "Invalid integer: " + token
                );
            }
        }

        return result;
    }

    static DPResult longestCommonSubsequence(
        List<Long> first,
        List<Long> second
    ) {
        int m = first.size();
        int n = second.size();

        int[][] dp = new int[m + 1][n + 1];

        for (int i = 1; i <= m; i++) {
            for (int j = 1; j <= n; j++) {
                if (first.get(i - 1).equals(second.get(j - 1))) {
                    dp[i][j] = dp[i - 1][j - 1] + 1;
                } else {
                    dp[i][j] = Math.max(
                        dp[i - 1][j],
                        dp[i][j - 1]
                    );
                }
            }
        }

        List<Long> result = new ArrayList<>();

        int i = m;
        int j = n;

        while (i > 0 && j > 0) {
            if (first.get(i - 1).equals(second.get(j - 1))) {
                result.add(first.get(i - 1));
                i--;
                j--;
            } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                i--;
            } else {
                j--;
            }
        }

        java.util.Collections.reverse(result);

        return new DPResult(dp[m][n], result);
    }

    static DPResult longestIncreasingSubsequence(
        List<Long> sequence
    ) {
        int n = sequence.size();

        if (n == 0) {
            return new DPResult(0, new ArrayList<>());
        }

        long[] tails = new long[n];
        int[] tailIndices = new int[n];
        int[] previous = new int[n];

        Arrays.fill(previous, -1);

        int length = 0;

        for (int i = 0; i < n; i++) {
            long value = sequence.get(i);

            int left = 0;
            int right = length;

            // Binary search for the first tail >= value.
            while (left < right) {
                int mid = left + (right - left) / 2;

                if (tails[mid] < value) {
                    left = mid + 1;
                } else {
                    right = mid;
                }
            }

            int position = left;

            if (position > 0) {
                previous[i] = tailIndices[position - 1];
            }

            tails[position] = value;
            tailIndices[position] = i;

            if (position == length) {
                length++;
            }
        }

        List<Long> result = new ArrayList<>();

        int index = tailIndices[length - 1];

        while (index != -1) {
            result.add(sequence.get(index));
            index = previous[index];
        }

        java.util.Collections.reverse(result);

        return new DPResult(length, result);
    }

    static void printResult(String title, DPResult result) {
        System.out.println("\n" + title);
        System.out.println("Length: " + result.length);
        System.out.println("Sequence: " + result.sequence);
    }

    public static void main(String[] args) {
        try (Scanner scanner = new Scanner(System.in)) {
            System.out.println("Enter the first sequence:");

            if (!scanner.hasNextLine()) {
                throw new IllegalArgumentException(
                    "Missing first sequence."
                );
            }

            List<Long> first = parseSequence(scanner.nextLine());

            System.out.println("Enter the second sequence:");

            if (!scanner.hasNextLine()) {
                throw new IllegalArgumentException(
                    "Missing second sequence."
                );
            }

            List<Long> second = parseSequence(scanner.nextLine());

            DPResult lcs = longestCommonSubsequence(
                first,
                second
            );

            DPResult lis = longestIncreasingSubsequence(first);

            printResult("Longest Common Subsequence", lcs);
            printResult("Longest Increasing Subsequence", lis);

        } catch (IllegalArgumentException error) {
            System.err.println("Input error: " + error.getMessage());
            System.exit(1);
        }
    }
}
