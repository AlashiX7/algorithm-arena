import 'algorithm_step.dart';

class AlgorithmResult<T> {
  const AlgorithmResult({
    required this.value,
    required this.comparisons,
    required this.durationMicros,
    this.steps = const [],
    this.metadata = const {},
  });
  final T value;
  final int comparisons;
  final int durationMicros;
  final List<AlgorithmStep> steps;
  final Map<String, Object> metadata;
}
