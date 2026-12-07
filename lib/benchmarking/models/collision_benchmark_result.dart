enum BenchmarkScenario { sparse, medium, dense }
class CollisionBenchmarkResult {
  const CollisionBenchmarkResult({required this.scenario, required this.vehicleCount, required this.algorithm, required this.averageMicros, required this.candidates, required this.aabbTests, required this.collisions, required this.occupiedCells});
  final BenchmarkScenario scenario;
  final int vehicleCount;
  final String algorithm;
  final double averageMicros;
  final int candidates, aabbTests, collisions, occupiedCells;
}
