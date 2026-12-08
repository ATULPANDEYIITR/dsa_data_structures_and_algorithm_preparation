
from __future__ import annotations

import heapq
import json
import math
import unittest
from collections import Counter
from dataclasses import dataclass, field
from enum import Enum
from typing import Optional


class HuffmanError(Exception):
    """Base exception for Huffman coding operations."""


class InvalidInputError(HuffmanError):
    pass


class InvalidCodeError(HuffmanError):
    pass


@dataclass
class HuffmanNode:
    frequency: int
    symbol: Optional[str] = None
    left: Optional["HuffmanNode"] = None
    right: Optional["HuffmanNode"] = None
    minimum_symbol: str = ""

    @property
    def is_leaf(self) -> bool:
        return self.left is None and self.right is None


@dataclass
class MergeStep:
    first_frequency: int
    second_frequency: int
    merged_frequency: int
    first_symbols: tuple[str, ...]
    second_symbols: tuple[str, ...]


class AssessmentResult(Enum):
    OPTIMAL = "optimal"
    VALID_BUT_NOT_OPTIMAL = "valid_but_not_optimal"
    INVALID = "invalid"


@dataclass
class HuffmanResult:
    frequencies: dict[str, int]
    codes: dict[str, str]
    merge_history: list[MergeStep]
    weighted_path_length: int
    total_frequency: int
    average_code_length: float
    entropy: float
    compression_ratio: float
    root: Optional[HuffmanNode] = field(repr=False)

    def encode(self, text: str) -> str:
        output = []

        for character in text:
            if character not in self.codes:
                raise InvalidInputError(
                    f"Unknown symbol: {character!r}"
                )
            output.append(self.codes[character])

        return "".join(output)

    def decode(self, bitstream: str) -> str:
        if not bitstream and self.total_frequency:
            return ""

        if any(bit not in "01" for bit in bitstream):
            raise InvalidCodeError("Bitstream must contain only 0 and 1.")

        if self.root is None:
            if bitstream:
                raise InvalidCodeError("Cannot decode nonempty input.")
            return ""

        # A one-symbol alphabet requires a dedicated convention.
        if self.root.is_leaf:
            if any(bit != "0" for bit in bitstream):
                raise InvalidCodeError("Invalid single-symbol encoding.")
            return self.root.symbol * len(bitstream)

        output = []
        node = self.root

        for bit in bitstream:
            node = node.left if bit == "0" else node.right

            if node is None:
                raise InvalidCodeError("Invalid Huffman path.")

            if node.is_leaf:
                output.append(node.symbol)
                node = self.root

        if node is not self.root:
            raise InvalidCodeError("Incomplete final Huffman code.")

        return "".join(output)


class HuffmanCoder:
    """
    Deterministic Huffman implementation.

    Heap entries use frequency and minimum symbol as tie-breakers.
    This provides reproducible results for equal-frequency symbols.
    """

    @staticmethod
    def _validate_frequencies(
        frequencies: dict[str, int]
    ) -> None:
        if not isinstance(frequencies, dict):
            raise InvalidInputError("Frequencies must be a dictionary.")

        if not frequencies:
            raise InvalidInputError("At least one symbol is required.")

        for symbol, frequency in frequencies.items():
            if not isinstance(symbol, str) or len(symbol) != 1:
                raise InvalidInputError(
                    "Every symbol must be one Unicode character."
                )

            if isinstance(frequency, bool) or not isinstance(frequency, int):
                raise InvalidInputError("Frequency must be an integer.")

            if frequency <= 0:
                raise InvalidInputError("Frequency must be positive.")

    @staticmethod
    def calculate_entropy(
        frequencies: dict[str, int]
    ) -> float:
        total = sum(frequencies.values())

        return -sum(
            (frequency / total) * math.log2(frequency / total)
            for frequency in frequencies.values()
        )

    @staticmethod
    def calculate_weighted_path_length(
        frequencies: dict[str, int],
        codes: dict[str, str]
    ) -> int:
        return sum(
            frequencies[symbol] * len(code)
            for symbol, code in codes.items()
        )

    def build(
        self,
        frequencies: dict[str, int]
    ) -> HuffmanResult:
        self._validate_frequencies(frequencies)

        heap = []
        merge_history = []

        for symbol, frequency in sorted(frequencies.items()):
            node = HuffmanNode(
                frequency=frequency,
                symbol=symbol,
                minimum_symbol=symbol
            )

            heapq.heappush(
                heap,
                (frequency, symbol, node)
            )

        # Repeatedly merge the two least-frequent subtrees.
        while len(heap) > 1:
            first_frequency, _, first = heapq.heappop(heap)
            second_frequency, _, second = heapq.heappop(heap)

            merged_frequency = first_frequency + second_frequency

            parent = HuffmanNode(
                frequency=merged_frequency,
                left=first,
                right=second,
                minimum_symbol=min(
                    first.minimum_symbol,
                    second.minimum_symbol
                )
            )

            merge_history.append(
                MergeStep(
                    first_frequency,
                    second_frequency,
                    merged_frequency,
                    tuple(self._symbols(first)),
                    tuple(self._symbols(second))
                )
            )

            heapq.heappush(
                heap,
                (
                    merged_frequency,
                    parent.minimum_symbol,
                    parent
                )
            )

        root = heap[0][2]
        codes = {}

        def generate_codes(
            node: HuffmanNode,
            prefix: str
        ) -> None:
            if node.is_leaf:
                codes[node.symbol] = prefix or "0"
                return

            generate_codes(node.left, prefix + "0")
            generate_codes(node.right, prefix + "1")

        generate_codes(root, "")

        total = sum(frequencies.values())

        weighted_length = self.calculate_weighted_path_length(
            frequencies,
            codes
        )

        entropy = self.calculate_entropy(frequencies)

        average_length = weighted_length / total

        # Fixed-width comparison uses the minimum bits required
        # to represent the original alphabet.
        fixed_width = max(
            1,
            math.ceil(math.log2(len(frequencies)))
        )

        compression_ratio = (
            (total * fixed_width) / weighted_length
            if weighted_length
            else 1.0
        )

        return HuffmanResult(
            frequencies=dict(frequencies),
            codes=codes,
            merge_history=merge_history,
            weighted_path_length=weighted_length,
            total_frequency=total,
            average_code_length=average_length,
            entropy=entropy,
            compression_ratio=compression_ratio,
            root=root
        )

    @staticmethod
    def _symbols(node: HuffmanNode) -> list[str]:
        if node.is_leaf:
            return [node.symbol]

        return (
            HuffmanCoder._symbols(node.left)
            + HuffmanCoder._symbols(node.right)
        )


class GreedyAssessment:
    """
    Evaluates prefix-free binary code assignments.

    A valid prefix code is optimal for the supplied frequencies
    when its weighted path length equals the Huffman optimum.
    """

    @staticmethod
    def is_prefix_free(codes: dict[str, str]) -> bool:
        values = list(codes.values())

        if len(set(values)) != len(values):
            return False

        if any(
            not code or any(bit not in "01" for bit in code)
            for code in values
        ):
            return False

        for index, code in enumerate(values):
            for other_index, other in enumerate(values):
                if index != other_index and other.startswith(code):
                    return False

        return True

    @staticmethod
    def weighted_cost(
        frequencies: dict[str, int],
        codes: dict[str, str]
    ) -> int:
        return sum(
            frequencies[symbol] * len(codes[symbol])
            for symbol in frequencies
        )

    def assess(
        self,
        frequencies: dict[str, int],
        candidate_codes: dict[str, str]
    ) -> tuple[AssessmentResult, str, Optional[int]]:
        try:
            HuffmanCoder._validate_frequencies(frequencies)

            if set(candidate_codes) != set(frequencies):
                return (
                    AssessmentResult.INVALID,
                    "Code alphabet does not match frequency alphabet.",
                    None
                )

            if not self.is_prefix_free(candidate_codes):
                return (
                    AssessmentResult.INVALID,
                    "Codes are not a valid prefix-free binary code.",
                    None
                )

            candidate_cost = self.weighted_cost(
                frequencies,
                candidate_codes
            )

            optimal_cost = HuffmanCoder().build(
                frequencies
            ).weighted_path_length

            if candidate_cost == optimal_cost:
                return (
                    AssessmentResult.OPTIMAL,
                    "Candidate achieves the Huffman minimum cost.",
                    candidate_cost
                )

            return (
                AssessmentResult.VALID_BUT_NOT_OPTIMAL,
                f"Candidate cost {candidate_cost}; "
                f"optimal cost {optimal_cost}.",
                candidate_cost
            )

        except (HuffmanError, TypeError, ValueError) as error:
            return (
                AssessmentResult.INVALID,
                str(error),
                None
            )


def display_result(result: HuffmanResult) -> None:
    print("\nHUFFMAN CODING")
    print("=" * 55)

    print("\nSymbol frequencies and codes:")

    for symbol in sorted(result.frequencies):
        print(
            f"{symbol!r:8} "
            f"Frequency={result.frequencies[symbol]:5} "
            f"Code={result.codes[symbol]}"
        )

    print("\nMerge history:")

    for index, step in enumerate(result.merge_history, 1):
        print(
            f"{index}. "
            f"{step.first_frequency} + "
            f"{step.second_frequency} = "
            f"{step.merged_frequency}"
        )

    print("\nPerformance:")
    print("Total frequency:", result.total_frequency)
    print("Weighted path length:", result.weighted_path_length)
    print("Average code length:", round(result.average_code_length, 4))
    print("Entropy:", round(result.entropy, 4))
    print("Compression ratio:", round(result.compression_ratio, 4))


class HuffmanTests(unittest.TestCase):

    def setUp(self):
        self.coder = HuffmanCoder()

    def test_encoding_and_decoding(self):
        result = self.coder.build({
            "a": 45,
            "b": 13,
            "c": 12,
            "d": 16,
            "e": 9,
            "f": 5
        })

        message = "face"
        self.assertEqual(
            result.decode(result.encode(message)),
            message
        )

    def test_single_symbol(self):
        result = self.coder.build({"x": 10})
        self.assertEqual(result.encode("xxx"), "000")
        self.assertEqual(result.decode("000"), "xxx")

    def test_prefix_free(self):
        result = self.coder.build({"a": 5, "b": 3, "c": 2})
        self.assertTrue(
            GreedyAssessment.is_prefix_free(result.codes)
        )

    def test_empty_frequency_rejected(self):
        with self.assertRaises(InvalidInputError):
            self.coder.build({})

    def test_zero_frequency_rejected(self):
        with self.assertRaises(InvalidInputError):
            self.coder.build({"a": 0})

    def test_unknown_symbol_rejected(self):
        result = self.coder.build({"a": 2, "b": 1})

        with self.assertRaises(InvalidInputError):
            result.encode("z")

    def test_incomplete_code_rejected(self):
        result = self.coder.build({"a": 5, "b": 3, "c": 2})

        with self.assertRaises(InvalidCodeError):
            result.decode("1")

    def test_optimal_assessment(self):
        result = self.coder.build({"a": 5, "b": 3, "c": 2})

        status, _, cost = GreedyAssessment().assess(
            result.frequencies,
            result.codes
        )

        self.assertEqual(status, AssessmentResult.OPTIMAL)
        self.assertEqual(cost, result.weighted_path_length)

    def test_nonoptimal_assessment(self):
        frequencies = {"a": 8, "b": 4, "c": 2, "d": 1}

        candidate = {
            "a": "00",
            "b": "01",
            "c": "10",
            "d": "11"
        }

        status, _, _ = GreedyAssessment().assess(
            frequencies,
            candidate
        )

        self.assertEqual(
            status,
            AssessmentResult.VALID_BUT_NOT_OPTIMAL
        )


def main():
    frequencies = Counter("this is an example of a huffman tree")

    coder = HuffmanCoder()
    result = coder.build(dict(frequencies))

    display_result(result)

    message = "huffman coding"

    encoded = result.encode(message)
    decoded = result.decode(encoded)

    print("\nEncoding demonstration:")
    print("Original:", message)
    print("Encoded:", encoded)
    print("Decoded:", decoded)

    print("\nGreedy assessment:")

    assessment = GreedyAssessment()

    status, explanation, cost = assessment.assess(
        result.frequencies,
        result.codes
    )

    print("Status:", status.value)
    print("Explanation:", explanation)
    print("Weighted cost:", cost)

    print("\nUNIT TESTS")
    unittest.main(argv=["huffman"], exit=False)


if __name__ == "__main__":
    main()
