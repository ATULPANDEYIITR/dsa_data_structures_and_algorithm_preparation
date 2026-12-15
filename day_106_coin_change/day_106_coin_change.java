import java.util.Arrays;
import java.util.HashSet;
import java.util.Scanner;
import java.util.Set;

public class Main {

    private static final int MAX_TARGET = 1_000_000;

    private static void validateInput(int[] coins, int target) {
        if (target < 0 || target > MAX_TARGET) {
            throw new IllegalArgumentException(
                "Target must be between 0 and 1000000."
            );
        }

        if (coins == null || coins.length == 0) {
            throw new IllegalArgumentException(
                "At least one denomination is required."
            );
        }

        Set<Integer> seen = new HashSet<>();

        for (int coin : coins) {
            if (coin <= 0) {
                throw new IllegalArgumentException(
                    "Coin denominations must be positive."
                );
            }

            if (!seen.add(coin)) {
                throw new IllegalArgumentException(
                    "Duplicate denominations are not allowed."
                );
            }
        }
    }

    private static int minimumCoins(int[] coins, int target) {
        int[] dp = new int[target + 1];
        Arrays.fill(dp, target + 1);

        dp[0] = 0;

        for (int amount = 1; amount <= target; amount++) {
            for (int coin : coins) {
                if (coin <= amount) {
                    dp[amount] = Math.min(
                        dp[amount],
                        dp[amount - coin] + 1
                    );
                }
            }
        }

        return dp[target] == target + 1 ? -1 : dp[target];
    }

    private static long countCombinations(int[] coins, int target) {
        long[] dp = new long[target + 1];
        dp[0] = 1;

        int[] sortedCoins = coins.clone();
        Arrays.sort(sortedCoins);

        for (int coin : sortedCoins) {
            for (int amount = coin; amount <= target; amount++) {
                dp[amount] = Math.addExact(
                    dp[amount],
                    dp[amount - coin]
                );
            }
        }

        return dp[target];
    }

    private static long countPermutations(int[] coins, int target) {
        long[] dp = new long[target + 1];
        dp[0] = 1;

        for (int amount = 1; amount <= target; amount++) {
            for (int coin : coins) {
                if (coin <= amount) {
                    dp[amount] = Math.addExact(
                        dp[amount],
                        dp[amount - coin]
                    );
                }
            }
        }

        return dp[target];
    }

    public static void main(String[] args) {
        try (Scanner scanner = new Scanner(System.in)) {

            if (!scanner.hasNextInt()) {
                throw new IllegalArgumentException("Missing denomination count.");
            }

            int n = scanner.nextInt();

            if (!scanner.hasNextInt()) {
                throw new IllegalArgumentException("Missing target.");
            }

            int target = scanner.nextInt();

            if (n <= 0 || n > 100000) {
                throw new IllegalArgumentException("Invalid denomination count.");
            }

            int[] coins = new int[n];

            for (int i = 0; i < n; i++) {
                if (!scanner.hasNextInt()) {
                    throw new IllegalArgumentException(
                        "Missing coin denomination."
                    );
                }

                coins[i] = scanner.nextInt();
            }

            if (scanner.hasNext()) {
                throw new IllegalArgumentException("Unexpected extra input.");
            }

            validateInput(coins, target);

            System.out.println(
                "Minimum coins: " + minimumCoins(coins, target)
            );

            System.out.println(
                "Number of combinations: " +
                countCombinations(coins, target)
            );

            System.out.println(
                "Number of permutations: " +
                countPermutations(coins, target)
            );

        } catch (ArithmeticException error) {
            System.err.println("Count overflow: result exceeds long capacity.");
            System.exit(1);
        } catch (IllegalArgumentException error) {
            System.err.println("Input error: " + error.getMessage());
            System.exit(1);
        }
    }
}
