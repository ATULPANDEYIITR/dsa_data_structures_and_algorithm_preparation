import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.IOException;
import java.math.BigInteger;
import java.util.StringTokenizer;

/**
 * 2D Dynamic Programming Toolkit.
 *
 * Operations:
 * UNIQUE_PATHS
 * MIN_PATH_COST
 * MAX_COLLECTION
 *
 * Movement: Right and Down.
 */
public class Main {

    private static final int MAX_CELLS = 1_000_000;

    private static void validateGrid(long[][] grid) {
        if (grid == null || grid.length == 0) {
            throw new IllegalArgumentException(
                "Grid must contain at least one row."
            );
        }

        if (grid[0] == null || grid[0].length == 0) {
            throw new IllegalArgumentException(
                "Grid must contain at least one column."
            );
        }

        int rows = grid.length;
        int cols = grid[0].length;

        if ((long) rows * cols > MAX_CELLS) {
            throw new IllegalArgumentException(
                "Grid exceeds maximum supported size."
            );
        }

        for (long[] row : grid) {
            if (row == null || row.length != cols) {
                throw new IllegalArgumentException(
                    "Grid must be rectangular."
                );
            }
        }
    }

    private static long checkedAdd(long a, long b) {
        return Math.addExact(a, b);
    }

    public static BigInteger uniquePaths(long[][] grid) {
        validateGrid(grid);

        int rows = grid.length;
        int cols = grid[0].length;

        for (long[] row : grid) {
            for (long value : row) {
                if (value != 0 && value != 1) {
                    throw new IllegalArgumentException(
                        "Unique paths accepts only 0 and 1."
                    );
                }
            }
        }

        BigInteger[] dp = new BigInteger[cols];

        for (int c = 0; c < cols; c++) {
            dp[c] = BigInteger.ZERO;
        }

        dp[0] = BigInteger.ONE;

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] == 1) {
                    dp[c] = BigInteger.ZERO;
                } else if (c > 0) {
                    dp[c] = dp[c].add(dp[c - 1]);
                }
            }
        }

        return dp[cols - 1];
    }

    public static long minimumPathCost(long[][] grid) {
        validateGrid(grid);

        int rows = grid.length;
        int cols = grid[0].length;

        long[] dp = new long[cols];

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                long value = grid[r][c];

                if (r == 0 && c == 0) {
                    dp[c] = value;
                } else if (r == 0) {
                    dp[c] = checkedAdd(dp[c - 1], value);
                } else if (c == 0) {
                    dp[c] = checkedAdd(dp[c], value);
                } else {
                    dp[c] = checkedAdd(
                        Math.min(dp[c], dp[c - 1]),
                        value
                    );
                }
            }
        }

        return dp[cols - 1];
    }

    public static long maximumCollection(long[][] grid) {
        validateGrid(grid);

        int rows = grid.length;
        int cols = grid[0].length;

        long[] dp = new long[cols];

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                long value = grid[r][c];

                if (r == 0 && c == 0) {
                    dp[c] = value;
                } else if (r == 0) {
                    dp[c] = checkedAdd(dp[c - 1], value);
                } else if (c == 0) {
                    dp[c] = checkedAdd(dp[c], value);
                } else {
                    dp[c] = checkedAdd(
                        Math.max(dp[c], dp[c - 1]),
                        value
                    );
                }
            }
        }

        return dp[cols - 1];
    }

    public static String solve(String mode, long[][] grid) {
        switch (mode) {
            case "UNIQUE_PATHS":
                return uniquePaths(grid).toString();

            case "MIN_PATH_COST":
                return Long.toString(minimumPathCost(grid));

            case "MAX_COLLECTION":
                return Long.toString(maximumCollection(grid));

            default:
                throw new IllegalArgumentException(
                    "Unsupported operation: " + mode
                );
        }
    }

    public static void main(String[] args) {
        try {
            BufferedReader reader = new BufferedReader(
                new InputStreamReader(System.in)
            );

            StringBuilder input = new StringBuilder();
            String line;

            while ((line = reader.readLine()) != null) {
                input.append(line).append(' ');
            }

            StringTokenizer tokenizer = new StringTokenizer(
                input.toString()
            );

            if (tokenizer.countTokens() < 3) {
                throw new IllegalArgumentException(
                    "Expected: MODE ROWS COLS followed by grid values."
                );
            }

            String mode = tokenizer.nextToken().toUpperCase();

            int rows = Integer.parseInt(tokenizer.nextToken());
            int cols = Integer.parseInt(tokenizer.nextToken());

            if (rows <= 0 || cols <= 0 ||
                (long) rows * cols > MAX_CELLS) {
                throw new IllegalArgumentException(
                    "Invalid grid dimensions."
                );
            }

            if (tokenizer.countTokens() != rows * cols) {
                throw new IllegalArgumentException(
                    "Incorrect number of grid values."
                );
            }

            long[][] grid = new long[rows][cols];

            for (int r = 0; r < rows; r++) {
                for (int c = 0; c < cols; c++) {
                    grid[r][c] = Long.parseLong(
                        tokenizer.nextToken()
                    );
                }
            }

            System.out.println(solve(mode, grid));

        } catch (IOException | NumberFormatException |
                 ArithmeticException | IllegalArgumentException error) {
            System.err.println("Error: " + error.getMessage());
            System.exit(1);
        }
    }
}
