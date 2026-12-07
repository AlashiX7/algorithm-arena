import '../models/algorithm_result.dart';
import '../models/algorithm_step.dart';

enum SortingAlgorithm { bubble, selection, insertion, merge }

extension SortingAlgorithmLabel on SortingAlgorithm {
  String get label => switch (this) {
    SortingAlgorithm.bubble => 'Bubble Sort',
    SortingAlgorithm.selection => 'Selection Sort',
    SortingAlgorithm.insertion => 'Insertion Sort',
    SortingAlgorithm.merge => 'Merge Sort',
  };
}

class SimpleSorts {
  const SimpleSorts();

  AlgorithmResult<List<int>> run(List<int> input, SortingAlgorithm algorithm) => switch (algorithm) {
    SortingAlgorithm.bubble => _bubble(input),
    SortingAlgorithm.selection => _selection(input),
    SortingAlgorithm.insertion => _insertion(input),
    SortingAlgorithm.merge => throw ArgumentError('Merge Sort uses the dedicated MergeSort engine.'),
  };

  AlgorithmResult<List<int>> _bubble(List<int> input) {
    final watch = Stopwatch()..start();
    final values = List<int>.of(input);
    final steps = <AlgorithmStep>[];
    var comparisons = 0;
    for (var end = values.length - 1; end > 0; end--) {
      var swapped = false;
      for (var i = 0; i < end; i++) {
        comparisons++;
        steps.add(AlgorithmStep(operation: 'Compare', activeIndices: [i, i + 1], values: List.unmodifiable(values), explanation: 'Compare ${values[i]} and ${values[i + 1]}.'));
        if (values[i] > values[i + 1]) {
          final temporary = values[i]; values[i] = values[i + 1]; values[i + 1] = temporary;
          swapped = true;
          steps.add(AlgorithmStep(operation: 'Swap', activeIndices: [i, i + 1], values: List.unmodifiable(values), explanation: 'Swap the adjacent values into order.'));
        }
      }
      if (!swapped) break;
    }
    watch.stop();
    return AlgorithmResult(value: List.unmodifiable(values), comparisons: comparisons, durationMicros: watch.elapsedMicroseconds, steps: List.unmodifiable(steps));
  }

  AlgorithmResult<List<int>> _selection(List<int> input) {
    final watch = Stopwatch()..start();
    final values = List<int>.of(input);
    final steps = <AlgorithmStep>[];
    var comparisons = 0;
    for (var start = 0; start < values.length - 1; start++) {
      var minimum = start;
      for (var i = start + 1; i < values.length; i++) {
        comparisons++;
        steps.add(AlgorithmStep(operation: 'Compare', activeIndices: [minimum, i], values: List.unmodifiable(values), explanation: 'Compare candidate minimum ${values[minimum]} with ${values[i]}.'));
        if (values[i] < values[minimum]) minimum = i;
      }
      if (minimum != start) {
        final temporary = values[start]; values[start] = values[minimum]; values[minimum] = temporary;
        steps.add(AlgorithmStep(operation: 'Swap', activeIndices: [start, minimum], values: List.unmodifiable(values), explanation: 'Place the minimum value at position $start.'));
      }
    }
    watch.stop();
    return AlgorithmResult(value: List.unmodifiable(values), comparisons: comparisons, durationMicros: watch.elapsedMicroseconds, steps: List.unmodifiable(steps));
  }

  AlgorithmResult<List<int>> _insertion(List<int> input) {
    final watch = Stopwatch()..start();
    final values = List<int>.of(input);
    final steps = <AlgorithmStep>[];
    var comparisons = 0;
    for (var i = 1; i < values.length; i++) {
      final key = values[i];
      var j = i - 1;
      while (j >= 0) {
        comparisons++;
        steps.add(AlgorithmStep(operation: 'Compare', activeIndices: [j, j + 1], values: List.unmodifiable(values), explanation: 'Compare ${values[j]} with insertion value $key.'));
        if (values[j] <= key) break;
        values[j + 1] = values[j];
        steps.add(AlgorithmStep(operation: 'Shift', activeIndices: [j, j + 1], values: List.unmodifiable(values), explanation: 'Shift ${values[j]} one position right.'));
        j--;
      }
      values[j + 1] = key;
      steps.add(AlgorithmStep(operation: 'Insert', activeIndices: [j + 1], values: List.unmodifiable(values), explanation: 'Insert $key at position ${j + 1}.'));
    }
    watch.stop();
    return AlgorithmResult(value: List.unmodifiable(values), comparisons: comparisons, durationMicros: watch.elapsedMicroseconds, steps: List.unmodifiable(steps));
  }
}
