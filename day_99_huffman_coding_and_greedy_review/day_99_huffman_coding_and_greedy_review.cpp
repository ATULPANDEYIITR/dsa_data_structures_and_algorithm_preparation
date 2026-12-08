
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <limits>
#include <map>
#include <memory>
#include <queue>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

using namespace std;

class HuffmanException : public runtime_error {
public:
    explicit HuffmanException(const string& message)
        : runtime_error(message) {}
};

struct Node {
    uint64_t frequency;
    string minimumSymbol;
    string symbol;
    bool leaf;

    shared_ptr<Node> left;
    shared_ptr<Node> right;

    Node(uint64_t f, string s)
        : frequency(f),
          minimumSymbol(s),
          symbol(move(s)),
          leaf(true) {}

    Node(
        shared_ptr<Node> a,
        shared_ptr<Node> b
    )
        : frequency(a->frequency + b->frequency),
          minimumSymbol(min(a->minimumSymbol, b->minimumSymbol)),
          leaf(false),
          left(move(a)),
          right(move(b)) {}
};

struct Compare {
    bool operator()(
        const shared_ptr<Node>& a,
        const shared_ptr<Node>& b
    ) const {
        if (a->frequency != b->frequency) {
            return a->frequency > b->frequency;
        }

        return a->minimumSymbol > b->minimumSymbol;
    }
};

struct MergeRecord {
    uint64_t first;
    uint64_t second;
    uint64_t merged;
};

struct Assessment {
    bool valid;
    bool optimal;
    uint64_t candidateCost;
    uint64_t optimalCost;
    string reason;
};

class HuffmanEngine {
private:
    shared_ptr<Node> root;
    map<string, uint64_t> frequencies;
    map<string, string> codes;
    vector<MergeRecord> merges;

    void generateCodes(
        const shared_ptr<Node>& node,
        const string& prefix
    ) {
        if (node->leaf) {
            codes[node->symbol] = prefix.empty() ? "0" : prefix;
            return;
        }

        generateCodes(node->left, prefix + "0");
        generateCodes(node->right, prefix + "1");
    }

    static void validate(
        const map<string, uint64_t>& input
    ) {
        if (input.empty()) {
            throw HuffmanException("Empty alphabet.");
        }

        uint64_t total = 0;

        for (const auto& [symbol, frequency] : input) {
            if (symbol.empty()) {
                throw HuffmanException("Empty symbol.");
            }

            if (frequency == 0) {
                throw HuffmanException("Frequency must be positive.");
            }

            if (
                frequency >
                numeric_limits<uint64_t>::max() - total
            ) {
                throw HuffmanException("Frequency overflow.");
            }

            total += frequency;
        }
    }

public:
    void build(
        const map<string, uint64_t>& input
    ) {
        validate(input);

        priority_queue<
            shared_ptr<Node>,
            vector<shared_ptr<Node>>,
            Compare
        > queue;

        vector<MergeRecord> newMerges;

        for (const auto& [symbol, frequency] : input) {
            queue.push(make_shared<Node>(frequency, symbol));
        }

        while (queue.size() > 1) {
            auto first = queue.top();
            queue.pop();

            auto second = queue.top();
            queue.pop();

            if (
                first->frequency >
                numeric_limits<uint64_t>::max() - second->frequency
            ) {
                throw HuffmanException("Merge frequency overflow.");
            }

            auto parent = make_shared<Node>(first, second);

            newMerges.push_back({
                first->frequency,
                second->frequency,
                parent->frequency
            });

            queue.push(parent);
        }

        auto newRoot = queue.top();

        // Commit only after the tree has been built successfully.
        root = newRoot;
        frequencies = input;
        merges = move(newMerges);

        map<string, string> newCodes;

        codes.clear();
        generateCodes(root, "");

        if (codes.empty()) {
            throw HuffmanException("Code generation failed.");
        }
    }

    string encode(const string& message) const {
        if (!root) {
            throw HuffmanException("Tree not initialized.");
        }

        string result;

        for (char character : message) {
            string symbol(1, character);

            auto it = codes.find(symbol);

            if (it == codes.end()) {
                throw HuffmanException("Unknown input symbol.");
            }

            result += it->second;
        }

        return result;
    }

    string decode(const string& bits) const {
        if (!root) {
            throw HuffmanException("Tree not initialized.");
        }

        for (char bit : bits) {
            if (bit != '0' && bit != '1') {
                throw HuffmanException("Invalid binary input.");
            }
        }

        if (root->leaf) {
            if (bits.find('1') != string::npos) {
                throw HuffmanException("Invalid single-symbol code.");
            }

            return string(bits.size(), root->symbol[0]);
        }

        string result;
        auto current = root;

        for (char bit : bits) {
            current = bit == '0'
                ? current->left
                : current->right;

            if (!current) {
                throw HuffmanException("Invalid tree path.");
            }

            if (current->leaf) {
                result += current->symbol;
                current = root;
            }
        }

        if (current != root) {
            throw HuffmanException("Incomplete codeword.");
        }

        return result;
    }

    uint64_t weightedCost() const {
        uint64_t cost = 0;

        for (const auto& [symbol, frequency] : frequencies) {
            const uint64_t length = codes.at(symbol).size();

            if (
                length != 0 &&
                frequency >
                (numeric_limits<uint64_t>::max() - cost) / length
            ) {
                throw HuffmanException("Weighted cost overflow.");
            }

            cost += frequency * length;
        }

        return cost;
    }

    static bool prefixFree(
        const map<string, string>& candidate
    ) {
        for (const auto& [symbol, code] : candidate) {
            if (code.empty()) return false;

            if (
                !all_of(
                    code.begin(),
                    code.end(),
                    [](char bit) {
                        return bit == '0' || bit == '1';
                    }
                )
            ) return false;
        }

        for (auto first = candidate.begin();
             first != candidate.end();
             ++first) {

            for (auto second = candidate.begin();
                 second != candidate.end();
                 ++second) {

                if (first == second) continue;

                const string& a = first->second;
                const string& b = second->second;

                if (
                    b.size() >= a.size() &&
                    b.compare(0, a.size(), a) == 0
                ) return false;
            }
        }

        return true;
    }

    Assessment assess(
        const map<string, string>& candidate
    ) const {
        if (candidate.size() != frequencies.size()) {
            return {
                false, false, 0, weightedCost(),
                "Alphabet size mismatch."
            };
        }

        for (const auto& [symbol, frequency] : frequencies) {
            if (!candidate.count(symbol)) {
                return {
                    false, false, 0, weightedCost(),
                    "Missing symbol."
                };
            }
        }

        if (!prefixFree(candidate)) {
            return {
                false, false, 0, weightedCost(),
                "Candidate is not prefix-free."
            };
        }

        uint64_t cost = 0;

        for (const auto& [symbol, frequency] : frequencies) {
            uint64_t length = candidate.at(symbol).size();

            if (
                frequency >
                (numeric_limits<uint64_t>::max() - cost) / length
            ) {
                throw HuffmanException("Candidate cost overflow.");
            }

            cost += frequency * length;
        }

        uint64_t optimum = weightedCost();

        return {
            true,
            cost == optimum,
            cost,
            optimum,
            cost == optimum
                ? "Optimal prefix code."
                : "Valid but inefficient prefix code."
        };
    }

    void printReport() const {
        cout << "\nHUFFMAN CODE TABLE\n";

        for (const auto& [symbol, frequency] : frequencies) {
            cout << symbol
                 << " | Frequency: " << frequency
                 << " | Code: " << codes.at(symbol)
                 << '\n';
        }

        cout << "\nMERGE OPERATIONS\n";

        for (size_t i = 0; i < merges.size(); ++i) {
            cout << i + 1 << ". "
                 << merges[i].first << " + "
                 << merges[i].second << " = "
                 << merges[i].merged << '\n';
        }

        uint64_t total = 0;

        for (const auto& [symbol, frequency] : frequencies) {
            total += frequency;
        }

        double average =
            static_cast<double>(weightedCost()) / total;

        double entropy = 0.0;

        for (const auto& [symbol, frequency] : frequencies) {
            double probability =
                static_cast<double>(frequency) / total;

            entropy -= probability * log2(probability);
        }

        cout << "\nWeighted path length: "
             << weightedCost() << '\n';

        cout << "Average code length: "
             << average << '\n';

        cout << "Entropy: " << entropy << '\n';
    }

    const map<string, string>& getCodes() const {
        return codes;
    }

    const map<string, uint64_t>& getFrequencies() const {
        return frequencies;
    }
};

void runTests() {
    HuffmanEngine engine;

    engine.build({
        {"a", 45},
        {"b", 13},
        {"c", 12},
        {"d", 16},
        {"e", 9},
        {"f", 5}
    });

    string message = "face";

    string encoded = engine.encode(message);
    string decoded = engine.decode(encoded);

    if (decoded != message) {
        throw HuffmanException("Round-trip test failed.");
    }

    auto assessment = engine.assess(engine.getCodes());

    if (!assessment.valid || !assessment.optimal) {
        throw HuffmanException("Optimality test failed.");
    }

    auto invalid = engine.getCodes();
    invalid["a"] = "0";
    invalid["b"] = "01";

    auto invalidAssessment = engine.assess(invalid);

    if (invalidAssessment.valid) {
        throw HuffmanException("Prefix validation failed.");
    }

    HuffmanEngine single;
    single.build({{"x", 10}});

    if (single.decode(single.encode("xxxx")) != "xxxx") {
        throw HuffmanException("Single-symbol test failed.");
    }

    cout << "\nAll C++ tests passed.\n";
}

int main() {
    try {
        HuffmanEngine engine;

        engine.build({
            {"a", 45},
            {"b", 13},
            {"c", 12},
            {"d", 16},
            {"e", 9},
            {"f", 5}
        });

        engine.printReport();

        string message = "face";
        string encoded = engine.encode(message);

        cout << "\nOriginal message: " << message << '\n';
        cout << "Encoded message: " << encoded << '\n';
        cout << "Decoded message: "
             << engine.decode(encoded) << '\n';

        auto result = engine.assess(engine.getCodes());

        cout << "\nGREEDY ASSESSMENT\n";
        cout << "Valid: " << boolalpha << result.valid << '\n';
        cout << "Optimal: " << result.optimal << '\n';
        cout << "Candidate cost: " << result.candidateCost << '\n';
        cout << "Optimal cost: " << result.optimalCost << '\n';
        cout << "Result: " << result.reason << '\n';

        runTests();

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << '\n';
        return 1;
    }

    return 0;
}
