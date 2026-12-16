#include <algorithm>
#include <iostream>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

using Sequence = vector<long long>;

struct DPResult {
    int length;
    Sequence sequence;
};

Sequence parseSequence(const string& line) {
    Sequence result;
    istringstream stream(line);
    string token;

    while (stream >> token) {
        size_t position = 0;
        long long value;

        try {
            value = stoll(token, &position);
        } catch (const exception&) {
            throw invalid_argument("Invalid integer: " + token);
        }

        if (position != token.size()) {
            throw invalid_argument("Invalid integer: " + token);
        }

        result.push_back(value);

        if (result.size() > 5000) {
            throw invalid_argument("Sequence length exceeds 5000.");
        }
    }

    return result;
}

DPResult longestCommonSubsequence(
    const Sequence& first,
    const Sequence& second
) {
    int m = static_cast<int>(first.size());
    int n = static_cast<int>(second.size());

    vector<vector<int>> dp(
        m + 1,
        vector<int>(n + 1, 0)
    );

    for (int i = 1; i <= m; ++i) {
        for (int j = 1; j <= n; ++j) {
            if (first[i - 1] == second[j - 1]) {
                dp[i][j] = dp[i - 1][j - 1] + 1;
            } else {
                dp[i][j] = max(
                    dp[i - 1][j],
                    dp[i][j - 1]
                );
            }
        }
    }

    Sequence result;

    int i = m;
    int j = n;

    while (i > 0 && j > 0) {
        if (first[i - 1] == second[j - 1]) {
            result.push_back(first[i - 1]);
            --i;
            --j;
        } else if (dp[i - 1][j] >= dp[i][j - 1]) {
            --i;
        } else {
            --j;
        }
    }

    reverse(result.begin(), result.end());

    return {dp[m][n], result};
}

DPResult longestIncreasingSubsequence(const Sequence& sequence) {
    int n = static_cast<int>(sequence.size());

    if (n == 0) {
        return {0, {}};
    }

    Sequence tails;
    vector<int> tailIndices;
    vector<int> previous(n, -1);

    for (int i = 0; i < n; ++i) {
        auto iterator = lower_bound(
            tails.begin(),
            tails.end(),
            sequence[i]
        );

        int position = static_cast<int>(
            iterator - tails.begin()
        );

        if (position > 0) {
            previous[i] = tailIndices[position - 1];
        }

        if (position == static_cast<int>(tails.size())) {
            tails.push_back(sequence[i]);
            tailIndices.push_back(i);
        } else {
            tails[position] = sequence[i];
            tailIndices[position] = i;
        }
    }

    Sequence result;

    int index = tailIndices.back();

    while (index != -1) {
        result.push_back(sequence[index]);
        index = previous[index];
    }

    reverse(result.begin(), result.end());

    return {
        static_cast<int>(tails.size()),
        result
    };
}

void printResult(const string& title, const DPResult& result) {
    cout << "\n" << title << "\n";
    cout << "Length: " << result.length << "\n";

    cout << "Sequence: ";

    for (long long value : result.sequence) {
        cout << value << " ";
    }

    cout << "\n";
}

int main() {
    try {
        string firstLine;
        string secondLine;

        cout << "Enter the first sequence:\n";

        if (!getline(cin, firstLine)) {
            throw invalid_argument("Missing first sequence.");
        }

        cout << "Enter the second sequence:\n";

        if (!getline(cin, secondLine)) {
            throw invalid_argument("Missing second sequence.");
        }

        Sequence first = parseSequence(firstLine);
        Sequence second = parseSequence(secondLine);

        DPResult lcs = longestCommonSubsequence(
            first,
            second
        );

        DPResult lis = longestIncreasingSubsequence(first);

        printResult("Longest Common Subsequence", lcs);
        printResult("Longest Increasing Subsequence", lis);

    } catch (const exception& error) {
        cerr << "Error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
