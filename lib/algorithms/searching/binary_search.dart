import '../models/algorithm_result.dart';
import '../models/algorithm_step.dart';

class BinarySearch {
  const BinarySearch();
  AlgorithmResult<int> run(List<int> input, int target) {
    for (var i = 1; i < input.length; i++) {
      if (input[i] < input[i - 1]) {
        throw ArgumentError('Binary search requires ascending sorted input.');
      }
    }
    final watch = Stopwatch()..start();
    final steps = <AlgorithmStep>[];
    var low = 0, high = input.length - 1, comparisons = 0, found = -1;
    while (low <= high) {
      final mid = low + (high - low) ~/ 2;
      comparisons++;
      final value = input[mid];
      if (value == target) {
        steps.add(
          AlgorithmStep(
            operation: 'Found',
            low: low,
            high: high,
            mid: mid,
            activeIndices: [mid],
            values: [value],
            explanation: 'Index $mid is $value, which matches target $target.',
          ),
        );
        found = mid;
        break;
      }
      final lower = value < target;
      steps.add(
        AlgorithmStep(
          operation: 'Compare',
          low: low,
          high: high,
          mid: mid,
          activeIndices: [mid],
          values: [value],
          explanation:
              'Compare middle index $mid ($value) with $target. Discard the ${lower ? 'left' : 'right'} half.',
        ),
      );
      if (lower) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    if (found < 0) {
      steps.add(
        AlgorithmStep(
          operation: 'Complete',
          low: low,
          high: high,
          explanation:
              'The search range is empty. Target $target was not found.',
        ),
      );
    }
    watch.stop();
    return AlgorithmResult(
      value: found,
      comparisons: comparisons,
      durationMicros: watch.elapsedMicroseconds,
      steps: List.unmodifiable(steps),
    );
  }
}
