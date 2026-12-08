
# Huffman Coding and Greedy Algorithm Assessment

## 1. Problem Definition

Huffman coding is a lossless compression algorithm that assigns variable-length binary codewords to symbols according to their occurrence frequencies.

Frequently occurring symbols receive shorter codewords, while less frequent symbols receive longer codewords.

The objective is to minimize the total number of encoded bits while maintaining an unambiguous decoding process.

Given an alphabet containing symbols \(s_1, s_2, \ldots, s_n\), let:

- \(f_i\) represent the frequency of symbol \(s_i\).
- \(l_i\) represent the length of its binary codeword.
- \(C\) represent the total weighted encoding cost.

The optimization objective is:

\[
C = \sum_{i=1}^{n} f_i l_i
\]

Huffman coding finds an optimal binary prefix code for the supplied frequencies.

## 2. Huffman Tree

A Huffman tree is a binary tree representing the relationship between symbols and their binary codewords.

Its structure contains:

| Component | Function |
|---|---|
| Leaf node | Represents an original symbol |
| Internal node | Represents a merged group of symbols |
| Node frequency | Sum of the frequencies below that node |
| Left edge | Represents binary digit 0 |
| Right edge | Represents binary digit 1 |
| Root | Represents the complete alphabet |

A symbol's codeword is obtained by following the path from the root to its leaf.

For example:

- Left traversal contributes `0`.
- Right traversal contributes `1`.
- The complete path becomes the symbol's codeword.

The tree is constructed from frequencies, not from the alphabetical order or original positions of the symbols.

## 3. Frequency-Based Merging

The central operation is repeatedly combining the two least-frequent available nodes.

Consider the following frequency distribution:

| Symbol | Frequency |
|---|---:|
| a | 45 |
| b | 13 |
| c | 12 |
| d | 16 |
| e | 9 |
| f | 5 |

The greedy construction proceeds as follows:

| Step | First minimum | Second minimum | New node |
|---|---:|---:|---:|
| 1 | 5 | 9 | 14 |
| 2 | 12 | 13 | 25 |
| 3 | 14 | 16 | 30 |
| 4 | 25 | 30 | 55 |
| 5 | 45 | 55 | 100 |

The final node becomes the root.

Each original symbol appears exactly once as a leaf.

The example produces a total weighted path length of:

\[
C = 224
\]

The average code length is:

\[
L = \frac{224}{100}=2.24
\]

The exact binary codeword assignment can vary when equal-frequency nodes are encountered. Different valid Huffman trees can have the same optimal weighted cost.

The implementations use deterministic tie-breaking based on symbol ordering.

## 4. Priority Queue

A priority queue efficiently identifies the two nodes with the smallest frequencies.

It is the main data structure used during Huffman tree construction.

The priority queue maintains an ordering based on:

1. Node frequency.
2. Minimum symbol in the subtree.
3. A deterministic node identifier where required.

The algorithm performs two removal operations and one insertion operation per merge.

For an alphabet containing \(n\) symbols, there are exactly:

\[
n-1
\]

merge operations.

With a binary min-heap:

| Operation | Time complexity |
|---|---|
| Insert | \(O(\log n)\) |
| Remove minimum | \(O(\log n)\) |
| Inspect minimum | \(O(1)\) |
| Complete Huffman construction | \(O(n\log n)\) |
| Generate codewords | \(O(n)\) |

The implementation uses a priority queue rather than repeatedly sorting the complete collection.

This reduces the construction cost for larger alphabets.

## 5. Greedy Algorithm

A greedy algorithm makes a locally optimal choice at each step.

For Huffman coding, the choice is to merge the two least-frequent available nodes.

The process does not enumerate every possible binary tree.

Instead, it constructs an optimal solution through a sequence of locally optimal decisions.

### 5.1 Greedy choice property

The two least-frequent symbols can be placed as sibling leaves at the greatest depth in some optimal Huffman tree.

Combining these symbols into one temporary symbol reduces the problem to a smaller instance.

The reduced problem can then be solved recursively.

### 5.2 Optimal substructure

The optimal solution to the original problem contains an optimal solution to the reduced problem created by merging the two minimum-frequency nodes.

This property allows the algorithm to construct an optimal tree incrementally.

### 5.3 Greedy construction

The algorithm follows this process:

1. Create one leaf node for each symbol.
2. Insert all leaf nodes into a min-priority queue.
3. Remove the two nodes with minimum frequencies.
4. Create a parent node whose frequency equals their sum.
5. Attach the removed nodes as children.
6. Insert the parent node into the queue.
7. Repeat until one node remains.
8. Traverse the tree to generate binary codewords.

The final tree represents an optimal prefix code.

## 6. Prefix-Free Coding

A prefix-free code ensures that no complete codeword is the prefix of another codeword.

For example:

| Symbol | Codeword |
|---|---|
| A | 0 |
| B | 10 |
| C | 110 |
| D | 111 |

This is a valid prefix-free code.

An invalid arrangement would be:

| Symbol | Codeword |
|---|---|
| A | 0 |
| B | 01 |
| C | 10 |

The codeword `0` is a prefix of `01`.

This creates ambiguity during decoding.

A prefix-free binary code is uniquely decodable without requiring separators between consecutive codewords.

## 7. Encoding and Decoding

### Encoding

Encoding replaces each input symbol with its corresponding binary codeword.

For example, if:

- A = `0`
- B = `10`
- C = `110`

The message `ABC` becomes:

`010110`

The Python and Java implementations support Unicode symbols. The C++ implementation demonstrates single-byte character symbols, and the PostgreSQL model uses single-character database symbols.

### Decoding

Decoding traverses the Huffman tree using individual binary digits.

- `0` selects the left child.
- `1` selects the right child.
- Reaching a leaf identifies a complete symbol.
- Traversal restarts at the root.

The decoder rejects invalid paths and incomplete final codewords.

### Single-symbol alphabet

A special case occurs when the alphabet contains only one symbol.

The root itself is a leaf, so the ordinary tree traversal does not produce a nonempty codeword.

The implementations assign `0` to this symbol.

This is an explicit encoding convention. A production binary file format must also specify the original symbol count or equivalent framing information to distinguish meaningful bits from padding.

## 8. Entropy and Compression Efficiency

Information entropy measures the theoretical uncertainty of a source.

For symbol probabilities \(p_i\):

\[
H(X)=-\sum_{i=1}^{n}p_i\log_2(p_i)
\]

Average Huffman code length is:

\[
L=\sum_{i=1}^{n}p_i l_i
\]

For an optimal binary Huffman code:

\[
H(X)\leq L < H(X)+1
\]

The strict upper inequality applies to the ordinary nontrivial binary Huffman construction.

Entropy provides a lower bound on the average number of bits required by an ideal lossless representation of the source under the assumed probability distribution.

Huffman coding does not always achieve entropy exactly because its codewords have integer lengths.

### Weighted path length

The weighted path length is:

\[
WPL=\sum_{i=1}^{n}f_i l_i
\]

This is the primary metric for evaluating Huffman optimality.

For the example frequency distribution:

- Total frequency: 100
- Weighted path length: 224
- Average code length: 2.24 bits per symbol

The scripts calculate entropy, average code length, and weighted cost.

The fixed-width comparison in the Python implementation uses the minimum number of bits needed to represent the alphabet. Actual file compression also depends on headers, tree storage, padding, and framing overhead.

## 9. Greedy Assessment

A greedy assessment determines whether a candidate solution is valid and whether it achieves the optimal weighted cost.

The assessment has three possible states.

| State | Meaning |
|---|---|
| OPTIMAL | Valid prefix code with minimum weighted cost |
| VALID_BUT_NOT_OPTIMAL | Valid prefix code with a greater weighted cost |
| INVALID | Incorrect alphabet, malformed codewords, or prefix violation |

The assessment process checks:

- Whether every source symbol has a codeword.
- Whether the candidate contains exactly the required alphabet.
- Whether every codeword is binary.
- Whether codewords are unique.
- Whether the prefix-free property holds.
- Whether the weighted cost equals the Huffman minimum.

A candidate is optimal when:

\[
C_{\text{candidate}}=C_{\text{Huffman}}
\]

A valid candidate with a higher weighted cost is not optimal.

The optimality test is performed against a Huffman solution constructed from the same frequencies.

## 10. Implementation Architecture

### Python

The Python implementation emphasizes algorithm simulation, domain modeling, and automated verification.

| Component | Responsibility |
|---|---|
| `HuffmanNode` | Represents tree nodes |
| `MergeStep` | Records frequency merging |
| `HuffmanCoder` | Builds trees and codewords |
| `HuffmanResult` | Provides encoding, decoding, and metrics |
| `GreedyAssessment` | Validates and evaluates candidate codes |
| `HuffmanTests` | Tests correctness and edge cases |

Python's `heapq` provides the min-priority queue.

Dataclasses represent structured domain objects.

The standard `unittest` module validates round-trip encoding, single-symbol behavior, invalid inputs, and optimality.

### JavaScript

The JavaScript implementation emphasizes event-driven processing and explicit heap management.

| Component | Responsibility |
|---|---|
| `MinPriorityQueue` | Implements a binary min-heap |
| `HuffmanEngine` | Manages tree construction and encoding |
| `GreedyPolicy` | Evaluates candidate prefix codes |
| `EventEmitter` | Publishes model-construction events |

The event-driven architecture allows other components to observe completed model construction.

The implementation uses `Map` for symbol-frequency and codeword relationships.

It checks JavaScript safe-integer limits to prevent incorrect frequency arithmetic.

The model is replaced only after successful tree construction.

### C++17

The C++ implementation emphasizes efficient memory management, strong data structures, and overflow protection.

| Component | Responsibility |
|---|---|
| `Node` | Represents Huffman tree nodes |
| `Compare` | Defines min-priority ordering |
| `HuffmanEngine` | Builds and manages the coding model |
| `Assessment` | Stores greedy evaluation results |
| `runTests` | Validates algorithm behavior |

The standard library `priority_queue` is configured with a custom comparator.

`shared_ptr` manages dynamically allocated tree nodes.

`uint64_t` provides a defined frequency range, while explicit checks prevent arithmetic overflow.

The implementation uses ordered maps for deterministic reporting.

### Java 17

The Java implementation emphasizes enterprise domain modeling and controlled state transitions.

| Component | Responsibility |
|---|---|
| `Frequency` | Validates source frequency records |
| `TreeNode` | Models immutable tree nodes |
| `MergeEvent` | Records merge operations |
| `HuffmanService` | Manages the coding lifecycle |
| `MergeListener` | Supports event notifications |
| `CodeAssessment` | Represents validation results |

Java records represent immutable data structures.

The `PriorityQueue` manages frequency ordering.

The service exposes explicit lifecycle states:

`INITIALIZED → BUILDING → COMPLETED`

A failed construction enters the `FAILED` state.

The implementation uses `Math.addExact` and `Math.multiplyExact` for overflow detection.

### PostgreSQL

The PostgreSQL implementation represents the algorithm through relational structures.

| Database object | Responsibility |
|---|---|
| `coding_models` | Stores coding model metadata |
| `symbols` | Stores symbol frequencies |
| `tree_nodes` | Stores leaf and internal nodes |
| `merge_operations` | Records merging decisions |
| `codewords` | Stores generated binary codewords |
| `assessments` | Stores evaluation results |
| `v_frequency_report` | Reports source probabilities |
| `v_huffman_code_report` | Reports generated codewords |
| `v_merge_report` | Reports merge integrity |

The `build_huffman_tree` procedure implements repeated minimum-frequency selection.

A recursive CTE traverses the completed tree to produce codewords.

Database constraints enforce positive frequencies, valid binary codewords, unique symbol assignments, and merge-frequency consistency.

The transaction boundary ensures that failed construction does not publish a partially built model.

## 11. Database Workflow

The relational workflow is:

`Coding Model`
→ `Symbols`
→ `Leaf Nodes`
→ `Priority Selection`
→ `Merge Operations`
→ `Internal Nodes`
→ `Root`
→ `Codewords`
→ `Validation`
→ `Performance Assessment`

The tree is represented using self-referencing node relationships.

A leaf references a source symbol.

An internal node references two child nodes.

The merge history preserves the sequence of greedy decisions.

The codeword table stores the final binary representation independently of the tree traversal.

This separation supports auditing and performance reporting.

## 12. Edge Cases and Failure Handling

| Condition | Expected behavior |
|---|---|
| Empty frequency collection | Reject construction |
| Zero frequency | Reject input |
| Negative frequency | Reject input |
| Duplicate symbols | Reject input |
| Missing codeword | Reject candidate |
| Duplicate codewords | Reject candidate |
| Prefix violation | Reject candidate |
| Unknown encoding symbol | Reject encoding |
| Invalid binary character | Reject decoding |
| Incomplete final codeword | Reject decoding |
| Single-symbol alphabet | Assign codeword `0` |
| Equal frequencies | Apply deterministic tie-breaking |
| Arithmetic overflow | Reject unsafe computation |
| Empty encoded message | Decode as an empty message |

For very large datasets, the main practical constraints are memory consumption, tree size, input representation, and integer range.

The implementations do not claim to provide a complete interoperable compressed-file format.

A production format must define:

- Symbol encoding.
- Frequency or tree metadata.
- Bit ordering.
- Padding rules.
- Original message length.
- Versioning.
- Integrity verification.

## 13. Security and Reliability Considerations

Huffman coding is a compression technique, not an encryption technique.

The generated binary codes do not provide confidentiality.

Important production controls include:

- Validate frequency values before construction.
- Restrict input size and alphabet size.
- Check integer overflow.
- Reject malformed codewords.
- Prevent incomplete decoding from being silently accepted.
- Limit recursive traversal depth when supporting untrusted, externally supplied trees.
- Validate tree connectivity and prevent cyclic structures.
- Preserve atomic model publication.
- Protect stored frequency and codeword records against unauthorized modification.
- Apply output-size limits when decoding untrusted compressed input.

An attacker may supply malformed or deliberately oversized encoded input. Input validation and resource limits are necessary to prevent excessive memory consumption and denial-of-service conditions.

## 14. Complexity Analysis

Let \(n\) be the number of distinct symbols and \(N\) the number of encoded input symbols.

| Operation | Time complexity |
|---|---|
| Frequency counting | \(O(N)\) |
| Initial heap construction through insertion | \(O(n\log n)\) |
| Huffman merging | \(O(n\log n)\) |
| Tree traversal | \(O(n)\) |
| Encoding | \(O(N+\text{output bits})\) |
| Decoding | \(O(\text{input bits})\) |
| Weighted cost calculation | \(O(n)\) |
| Prefix validation in the implementations | \(O(n^2 \cdot d)\) |

Here, \(d\) is the maximum candidate codeword length.

The tree requires \(O(n)\) nodes.

The generated codeword collection also requires \(O(n)\) entries, excluding the storage required for the codeword strings.

The priority queue is the dominant structure during tree construction.

## 15. Practical Limitations

Huffman coding performs well when symbol frequencies are known or can be estimated.

Its limitations include:

- It does not necessarily achieve the entropy lower bound.
- It requires codebook or tree metadata for decoding.
- Small inputs may become larger after metadata is included.
- A changing frequency distribution may require a new code.
- Standard Huffman codes assign integral bit lengths.
- The ordinary implementation is not adaptive.
- Binary Huffman coding is not necessarily optimal when the target alphabet has more than two branches.
- Independent block compression may introduce repeated metadata overhead.

For a stream with highly changing frequencies, a static tree may become inefficient.

The five implementations focus on static Huffman construction, prefix-code validation, weighted-cost optimization, and reproducible greedy assessment.

## 16. Greedy Assessment Exercises

**Exercise 1: Frequency merging**

Given:

| Symbol | Frequency |
|---|---:|
| A | 40 |
| B | 20 |
| C | 15 |
| D | 10 |
| E | 8 |
| F | 7 |

Determine all merge operations and calculate the final weighted path length.

**Exercise 2: Priority queue**

Explain why extracting the two minimum-frequency nodes is more efficient with a min-heap than repeatedly sorting the complete node collection.

**Exercise 3: Prefix validation**

Evaluate the following codewords:

| Symbol | Codeword |
|---|---|
| A | 0 |
| B | 10 |
| C | 110 |
| D | 111 |

Determine whether the code is prefix-free.

**Exercise 4: Optimality**

Given frequencies:

| Symbol | Frequency |
|---|---:|
| A | 8 |
| B | 4 |
| C | 2 |
| D | 1 |

Evaluate the candidate code:

| Symbol | Codeword |
|---|---|
| A | 00 |
| B | 01 |
| C | 10 |
| D | 11 |

Calculate its weighted cost and compare it with the optimal Huffman cost.

**Exercise 5: Greedy correctness**

Explain the greedy choice property and optimal substructure used in Huffman coding.

**Exercise 6: Complexity**

Derive the \(O(n\log n)\) construction complexity and explain the role of the \(n-1\) merge operations.

**Exercise 7: Edge conditions**

Explain how a single-symbol alphabet is handled and why a compressed stream needs framing information.

**Exercise 8: Information theory**

Compare source entropy and average Huffman code length. Explain why their values are not always equal.

## 17. Learning Outcomes

The implementations demonstrate:

- Binary tree construction.
- Greedy algorithm design.
- Frequency-based optimization.
- Min-priority queue operations.
- Prefix-free encoding.
- Binary encoding and decoding.
- Weighted path-length calculation.
- Shannon entropy calculation.
- Greedy optimality assessment.
- Complexity analysis.
- Domain modeling in multiple programming languages.
- Relational representation of tree structures.
- Validation and failure handling.
- Reproducible algorithm execution.

The central distinction is that Huffman coding does not choose an arbitrary short code for each symbol. It constructs a complete prefix-free binary tree through repeated minimum-frequency merging, producing an optimal weighted code length for the given frequency distribution.
