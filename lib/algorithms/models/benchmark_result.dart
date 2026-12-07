class BenchmarkResult {
  const BenchmarkResult({
    required this.algorithm,
    required this.inputSize,
    required this.elapsedMicros,
    required this.comparisons,
    required this.scenario,
  });
  final String algorithm, scenario;
  final int inputSize, elapsedMicros, comparisons;
}
