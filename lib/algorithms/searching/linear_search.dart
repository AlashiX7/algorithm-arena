import '../models/algorithm_result.dart';
import '../models/algorithm_step.dart';

class LinearSearch {
  const LinearSearch();
  AlgorithmResult<int> run(List<int> input, int target) {
    final watch = Stopwatch()..start();
    final steps = <AlgorithmStep>[];
    var comparisons = 0, found = -1;
    for (var i = 0; i < input.length; i++) {
      comparisons++;
      final match = input[i] == target;
      steps.add(
        AlgorithmStep(
          operation: 'Compare',
          activeIndices: [i],
          values: [input[i]],
          explanation:
              'Compare index $i (${input[i]}) with target $target${match ? ': match.' : ': not a match.'}',
        ),
      );
      if (match) {
        found = i;
        break;
      }
    }
    if (input.isEmpty) {
      steps.add(
        const AlgorithmStep(
          operation: 'Complete',
          explanation: 'The array is empty, so the target cannot be present.',
        ),
      );
    } else if (found < 0) {
      steps.add(
        AlgorithmStep(
          operation: 'Complete',
          explanation:
              'All ${input.length} values were checked. Target $target was not found.',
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
