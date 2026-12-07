import '../models/algorithm_result.dart';
import '../models/algorithm_step.dart';

class MergeSort {
  const MergeSort();
  AlgorithmResult<List<int>> run(List<int> input) {
    final watch = Stopwatch()..start();
    final steps = <AlgorithmStep>[];
    var comparisons = 0, merges = 0;
    List<int> sort(List<int> values) {
      if (values.length < 2) return List.of(values);
      final middle = values.length ~/ 2;
      steps.add(
        AlgorithmStep(
          operation: 'Split',
          values: List.unmodifiable(values),
          explanation:
              'Split ${values.length} values into groups of $middle and ${values.length - middle}.',
        ),
      );
      final left = sort(values.sublist(0, middle));
      final right = sort(values.sublist(middle));
      final merged = <int>[];
      var i = 0, j = 0;
      while (i < left.length && j < right.length) {
        comparisons++;
        if (left[i] <= right[j]) {
          merged.add(left[i++]);
        } else {
          merged.add(right[j++]);
        }
      }
      while (i < left.length) {
        merged.add(left[i++]);
      }
      while (j < right.length) {
        merged.add(right[j++]);
      }
      merges++;
      steps.add(
        AlgorithmStep(
          operation: 'Merge',
          values: List.unmodifiable(merged),
          explanation: 'Merge the sorted groups into [${merged.join(', ')}].',
        ),
      );
      return merged;
    }

    final sorted = sort(input);
    watch.stop();
    return AlgorithmResult(
      value: List.unmodifiable(sorted),
      comparisons: comparisons,
      durationMicros: watch.elapsedMicroseconds,
      steps: List.unmodifiable(steps),
      metadata: {'merges': merges},
    );
  }
}
