import java.math.BigInteger;
import java.util.Scanner;

public class Main {

    private static void validateNonNegative(int n, String name) {
        if (n < 0) {
            throw new IllegalArgumentException(
                name + " cannot be negative."
            );
        }
    }

    public static BigInteger fibonacci(int n) {
        validateNonNegative(n, "n");

        BigInteger previous = BigInteger.ZERO;
        BigInteger current = BigInteger.ONE;

        for (int i = 0; i < n; i++) {
            BigInteger next = previous.add(current);
            previous = current;
            current = next;
        }

        return previous;
    }

    public static BigInteger climbingStairs(int n) {
        validateNonNegative(n, "n");

        if (n <= 1) {
            return BigInteger.ONE;
        }

        BigInteger previous = BigInteger.ONE;
        BigInteger current = BigInteger.ONE;

        for (int i = 2; i <= n; i++) {
            BigInteger next = previous.add(current);
            previous = current;
            current = next;
        }

        return current;
    }

    public static BigInteger maximumNonAdjacentSum(long[] numbers) {
        if (numbers == null) {
            throw new IllegalArgumentException(
                "Input array cannot be null."
            );
        }

        BigInteger previousTwo = BigInteger.ZERO;
        BigInteger previousOne = BigInteger.ZERO;

        for (long value : numbers) {
            BigInteger current = previousTwo.add(
                BigInteger.valueOf(value)
            );

            if (current.compareTo(previousOne) < 0) {
                current = previousOne;
            }

            previousTwo = previousOne;
            previousOne = current;
        }

        return previousOne;
    }

    public static BigInteger houseRobber(long[] houses) {
        if (houses == null) {
            throw new IllegalArgumentException(
                "House array cannot be null."
            );
        }

        for (long amount : houses) {
            if (amount < 0) {
                throw new IllegalArgumentException(
                    "House values cannot be negative."
                );
            }
        }

        return maximumNonAdjacentSum(houses);
    }

    private static void runTests() {
        BigInteger[] fibonacciExpected = {
            BigInteger.ZERO,
            BigInteger.ONE,
            BigInteger.ONE,
            BigInteger.valueOf(2),
            BigInteger.valueOf(3),
            BigInteger.valueOf(5),
            BigInteger.valueOf(8),
            BigInteger.valueOf(13)
        };

        for (int i = 0; i < fibonacciExpected.length; i++) {
            if (!fibonacci(i).equals(fibonacciExpected[i])) {
                throw new AssertionError("Fibonacci test failed.");
            }
        }

        BigInteger[] stairsExpected = {
            BigInteger.ONE,
            BigInteger.ONE,
            BigInteger.valueOf(2),
            BigInteger.valueOf(3),
            BigInteger.valueOf(5),
            BigInteger.valueOf(8)
        };

        for (int i = 0; i < stairsExpected.length; i++) {
            if (!climbingStairs(i).equals(stairsExpected[i])) {
                throw new AssertionError(
                    "Climbing stairs test failed."
                );
            }
        }

        if (!maximumNonAdjacentSum(
            new long[]{2, 7, 9, 3, 1}
        ).equals(BigInteger.valueOf(12))) {
            throw new AssertionError("Maximum sum test failed.");
        }

        if (!maximumNonAdjacentSum(
            new long[]{-5, -2, -8}
        ).equals(BigInteger.ZERO)) {
            throw new AssertionError("Negative values test failed.");
        }

        if (!houseRobber(
            new long[]{1, 2, 3, 1}
        ).equals(BigInteger.valueOf(4))) {
            throw new AssertionError("House robber test failed.");
        }

        if (!maximumNonAdjacentSum(
            new long[]{}
        ).equals(BigInteger.ZERO)) {
            throw new AssertionError("Empty array test failed.");
        }

        System.out.println("All tests passed.");
    }

    public static void main(String[] args) {
        runTests();

        try (Scanner scanner = new Scanner(System.in)) {
            System.out.println("\n1D Dynamic Programming");
            System.out.println("1. Fibonacci");
            System.out.println("2. Climbing Stairs");
            System.out.println("3. House Robber");
            System.out.println("4. Maximum Non-Adjacent Sum");
            System.out.print("Select problem (1-4): ");

            if (!scanner.hasNextInt()) {
                throw new IllegalArgumentException(
                    "Invalid menu selection."
                );
            }

            int choice = scanner.nextInt();

            if (choice == 1 || choice == 2) {
                System.out.print("Enter n: ");

                if (!scanner.hasNextInt()) {
                    throw new IllegalArgumentException(
                        "Invalid integer input."
                    );
                }

                int n = scanner.nextInt();

                BigInteger result = choice == 1
                    ? fibonacci(n)
                    : climbingStairs(n);

                System.out.println("Result: " + result);

            } else if (choice == 3 || choice == 4) {
                System.out.print("Enter array size: ");

                if (!scanner.hasNextInt()) {
                    throw new IllegalArgumentException(
                        "Invalid array size."
                    );
                }

                int size = scanner.nextInt();

                if (size < 0 || size > 1_000_000) {
                    throw new IllegalArgumentException(
                        "Array size must be between 0 and 1000000."
                    );
                }

                long[] numbers = new long[size];

                System.out.println(
                    "Enter " + size + " integer values:"
                );

                for (int i = 0; i < size; i++) {
                    if (!scanner.hasNextLong()) {
                        throw new IllegalArgumentException(
                            "Invalid array element."
                        );
                    }

                    numbers[i] = scanner.nextLong();
                }

                BigInteger result = choice == 3
                    ? houseRobber(numbers)
                    : maximumNonAdjacentSum(numbers);

                System.out.println("Result: " + result);

            } else {
                System.out.println("Invalid selection.");
            }

        } catch (IllegalArgumentException error) {
            System.err.println("Input error: " + error.getMessage());
            System.exit(1);
        }
    }
}
