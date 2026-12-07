import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/algorithms/searching/linear_search.dart';
import 'package:algorithm_visualizer/algorithms/searching/binary_search.dart';
import 'package:algorithm_visualizer/algorithms/sorting/merge_sort.dart';
import 'package:algorithm_visualizer/algorithms/sorting/simple_sorts.dart';
import 'package:algorithm_visualizer/algorithms/services/algorithm_benchmark_service.dart';

void main() {
  group('Linear search', () {
    const search = LinearSearch();
    test(
      'empty, singleton, missing target, duplicates and negative values',
      () {
        expect(search.run([], 4).value, -1);
        expect(search.run([4], 4).value, 0);
        expect(search.run([4], 5).value, -1);
        expect(search.run([-4, 0, 8], -4).value, 0);
        expect(search.run([-4, 0, 8], 8).value, 2);
        expect(search.run([2, 7, 7, 9], 7).value, 1);
        expect(search.run([3, 7, -2], -2).comparisons, 3);
      },
    );
  });
  group('Binary search', () {
    const search = BinarySearch();
    test('empty, singleton, edges, missing, duplicates and negatives', () {
      expect(search.run([], 1).value, -1);
      expect(search.run([4], 4).value, 0);
      expect(search.run([1, 3, 5, 7], 1).value, 0);
      expect(search.run([1, 3, 5, 7], 7).value, 3);
      expect(search.run([1, 3, 5, 7], 6).value, -1);
      expect([1, 2, 3].contains(search.run([1, 2, 2, 2, 4], 2).value), isTrue);
      expect(search.run([-9, -1, 2], -9).value, 0);
    });
    test('rejects unsorted data and counts comparisons deterministically', () {
      expect(() => search.run([1, 4, 2], 2), throwsArgumentError);
      expect(search.run([1, 3, 5, 7, 9], 9).comparisons, 3);
    });
  });
  group('Merge sort', () {
    const sort = MergeSort();
    test(
      'handles empty, singleton, sorted, reverse, duplicates and negatives',
      () {
        expect(sort.run([]).value, isEmpty);
        expect(sort.run([2]).value, [2]);
        expect(sort.run([1, 2, 3]).value, [1, 2, 3]);
        expect(sort.run([4, 3, 2, 1]).value, [1, 2, 3, 4]);
        expect(sort.run([3, -1, 3, 0]).value, [-1, 0, 3, 3]);
      },
    );
    test(
      'preserves the original input and records deterministic comparisons',
      () {
        final input = [5, 1, 4, 2];
        final result = sort.run(input);
        expect(input, [5, 1, 4, 2]);
        expect(result.value, [1, 2, 4, 5]);
        expect(result.metadata['merges'], greaterThan(0));
        expect(result.comparisons, 5);
      },
    );
  });
  group('Simple sorts', () {
    const algorithms = SimpleSorts();
    for (final algorithm in [SortingAlgorithm.bubble, SortingAlgorithm.selection, SortingAlgorithm.insertion]) {
      test('${algorithm.label} sorts a copy with duplicates and negatives', () {
        final input = [4, -2, 4, 0, 1];
        final result = algorithms.run(input, algorithm);
        expect(result.value, [-2, 0, 1, 4, 4]);
        expect(input, [4, -2, 4, 0, 1]);
        expect(result.comparisons, greaterThan(0));
      });
      test('${algorithm.label} handles empty and singleton data', () {
        expect(algorithms.run([], algorithm).value, isEmpty);
        expect(algorithms.run([9], algorithm).value, [9]);
      });
    }
  });
  test('benchmark service produces actual structured scenario records', () {
    final values = const AlgorithmBenchmarkService().run(
      sizes: [8],
      repetitions: 2,
    );
    expect(values, hasLength(9));
    expect(values.map((r) => r.algorithm).toSet(), {
      'Linear Search',
      'Binary Search',
      'Merge Sort',
    });
    expect(values.map((r) => r.scenario).toSet(), {'Best', 'Average', 'Worst'});
    expect(
      values.every((r) => r.inputSize == 8 && r.elapsedMicros >= 0),
      isTrue,
    );
  });
}
