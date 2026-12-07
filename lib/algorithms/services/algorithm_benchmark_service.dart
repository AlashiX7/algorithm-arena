import '../models/benchmark_result.dart';
import '../searching/linear_search.dart';
import '../searching/binary_search.dart';
import '../sorting/merge_sort.dart';

class AlgorithmBenchmarkService {
  const AlgorithmBenchmarkService();
  List<BenchmarkResult> run({required List<int> sizes, int repetitions = 5}) {
    final results = <BenchmarkResult>[];
    for (final size in sizes) {
      final base = List<int>.generate(
        size,
        (i) => (i * 37 + 11) % (size * 3 + 1),
      );
      final sorted = List<int>.generate(size, (i) => i);
      for (final scenario in ['Best', 'Average', 'Worst']) {
        final linearTarget = size == 0
            ? -1
            : scenario == 'Best'
            ? sorted.first
            : scenario == 'Worst'
            ? -1
            : sorted[size ~/ 2];
        final binaryTarget = size == 0
            ? -1
            : scenario == 'Best'
            ? sorted[size ~/ 2]
            : scenario == 'Worst'
            ? -1
            : sorted[size ~/ 3];
        final sortInput = scenario == 'Best'
            ? sorted
            : scenario == 'Worst'
            ? List<int>.generate(size, (i) => size - i)
            : base;
        _measure(
          results,
          'Linear Search',
          size,
          scenario,
          repetitions,
          () => const LinearSearch().run(sorted, linearTarget).comparisons,
        );
        _measure(
          results,
          'Binary Search',
          size,
          scenario,
          repetitions,
          () => const BinarySearch().run(sorted, binaryTarget).comparisons,
        );
        _measure(
          results,
          'Merge Sort',
          size,
          scenario,
          repetitions,
          () => const MergeSort().run(sortInput).comparisons,
        );
      }
    }
    return List.unmodifiable(results);
  }

  void _measure(
    List<BenchmarkResult> output,
    String name,
    int size,
    String scenario,
    int repetitions,
    int Function() run,
  ) {
    var comparisons = 0;
    final watch = Stopwatch()..start();
    for (var i = 0; i < repetitions; i++) {
      comparisons = run();
    }
    watch.stop();
    output.add(
      BenchmarkResult(
        algorithm: name,
        inputSize: size,
        scenario: scenario,
        comparisons: comparisons,
        elapsedMicros: watch.elapsedMicroseconds ~/ repetitions,
      ),
    );
  }
}
