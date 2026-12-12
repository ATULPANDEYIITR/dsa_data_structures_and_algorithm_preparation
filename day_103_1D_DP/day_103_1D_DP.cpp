#include <algorithm>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

using ll = long long;

void validateNonNegative(int n, const string& name) {
    if (n < 0) {
        throw invalid_argument(name + " cannot be negative.");
    }
}

ll fibonacci(int n) {
    validateNonNegative(n, "n");

    ll previous = 0;
    ll current = 1;

    for (int i = 0; i < n; ++i) {
        if (previous > numeric_limits<ll>::max() - current) {
            throw overflow_error("Fibonacci result exceeds int64 range.");
        }

        ll next = previous + current;
        previous = current;
        current = next;
    }

    return previous;
}

ll climbingStairs(int n) {
    validateNonNegative(n, "n");

    if (n <= 1) return 1;

    ll previous = 1;
    ll current = 1;

    for (int i = 2; i <= n; ++i) {
        if (previous > numeric_limits<ll>::max() - current) {
            throw overflow_error("Climbing stairs result overflow.");
        }

        ll next = previous + current;
        previous = current;
        current = next;
    }

    return current;
}

ll maximumNonAdjacentSum(const vector<ll>& numbers) {
    ll previousTwo = 0;
    ll previousOne = 0;

    for (ll value : numbers) {
        if (value > 0 &&
            previousTwo > numeric_limits<ll>::max() - value) {
            throw overflow_error("Maximum sum exceeds int64 range.");
        }

        ll take = previousTwo + value;
        ll current = max(previousOne, take);

        previousTwo = previousOne;
        previousOne = current;
    }

    return previousOne;
}

ll houseRobber(const vector<ll>& houses) {
    for (ll value : houses) {
        if (value < 0) {
            throw invalid_argument(
                "House values cannot be negative."
            );
        }
    }

    return maximumNonAdjacentSum(houses);
}

void runTests() {
    const vector<ll> fibExpected = {
        0, 1, 1, 2, 3, 5, 8, 13
    };

    for (int i = 0; i < static_cast<int>(fibExpected.size()); ++i) {
        if (fibonacci(i) != fibExpected[i]) {
            throw runtime_error("Fibonacci test failed.");
        }
    }

    const vector<ll> stairsExpected = {
        1, 1, 2, 3, 5, 8
    };

    for (int i = 0; i < static_cast<int>(stairsExpected.size()); ++i) {
        if (climbingStairs(i) != stairsExpected[i]) {
            throw runtime_error("Climbing stairs test failed.");
        }
    }

    if (maximumNonAdjacentSum({2, 7, 9, 3, 1}) != 12)
        throw runtime_error("Maximum sum test failed.");

    if (maximumNonAdjacentSum({-5, -2, -8}) != 0)
        throw runtime_error("Negative values test failed.");

    if (houseRobber({1, 2, 3, 1}) != 4)
        throw runtime_error("House robber test failed.");

    if (maximumNonAdjacentSum({}) != 0)
        throw runtime_error("Empty array test failed.");

    cout << "All tests passed.\n";
}

int main() {
    try {
        runTests();

        cout << "\n1D Dynamic Programming\n";
        cout << "1. Fibonacci\n";
        cout << "2. Climbing Stairs\n";
        cout << "3. House Robber\n";
        cout << "4. Maximum Non-Adjacent Sum\n";

        int choice;

        cout << "Select problem (1-4): ";
        if (!(cin >> choice)) {
            throw invalid_argument("Invalid menu input.");
        }

        if (choice == 1 || choice == 2) {
            int n;

            cout << "Enter n: ";
            if (!(cin >> n)) {
                throw invalid_argument("Invalid integer input.");
            }

            ll result = choice == 1
                ? fibonacci(n)
                : climbingStairs(n);

            cout << "Result: " << result << '\n';

        } else if (choice == 3 || choice == 4) {
            int size;

            cout << "Enter array size: ";
            if (!(cin >> size) || size < 0) {
                throw invalid_argument("Invalid array size.");
            }

            if (size > 1000000) {
                throw invalid_argument("Array size exceeds limit.");
            }

            vector<ll> numbers(size);

            cout << "Enter " << size << " integers:\n";

            for (int i = 0; i < size; ++i) {
                if (!(cin >> numbers[i])) {
                    throw invalid_argument("Invalid array element.");
                }
            }

            ll result = choice == 3
                ? houseRobber(numbers)
                : maximumNonAdjacentSum(numbers);

            cout << "Result: " << result << '\n';

        } else {
            cout << "Invalid selection.\n";
        }

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
