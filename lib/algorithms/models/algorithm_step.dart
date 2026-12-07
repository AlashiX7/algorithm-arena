class AlgorithmStep {
  const AlgorithmStep({
    required this.operation,
    required this.explanation,
    this.activeIndices = const [],
    this.low,
    this.high,
    this.mid,
    this.values = const [],
  });
  final String operation;
  final String explanation;
  final List<int> activeIndices;
  final int? low, high, mid;
  final List<int> values;
}
