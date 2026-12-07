import '../../algorithms/collision/brute_force.dart';
import '../../algorithms/collision/collision_pair.dart';
import '../../algorithms/collision/collision_result.dart';
import '../../algorithms/collision/spatial_grid.dart';
import '../generators/vehicle_dataset_generator.dart';
import '../models/collision_benchmark_result.dart';

class CollisionBenchmarkService {
  const CollisionBenchmarkService({this.repetitions = 5, this.cellSize = 64})
      : assert(repetitions > 0), assert(cellSize > 0);
  final int repetitions;
  final double cellSize;
  List<CollisionBenchmarkResult> run({required List<int> vehicleCounts, required List<BenchmarkScenario> scenarios}) {
    final output = <CollisionBenchmarkResult>[];
    const generator = VehicleDatasetGenerator();
    for (final scenario in scenarios) {
      for (final count in vehicleCounts) {
        final sameInput = generator.generate(count: count, scenario: scenario);
        final brute = _measure(() => const BruteForceCollision().run(sameInput));
        final grid = _measure(() => const SpatialGridCollision().run(sameInput, cellSize: cellSize));
        if (!_same(brute.result.confirmed, grid.result.confirmed)) throw StateError('Collision algorithms disagreed for $scenario/$count.');
        output.add(_result(scenario, count, 'Brute Force', brute));
        output.add(_result(scenario, count, 'Spatial Grid', grid));
      }
    }
    return List.unmodifiable(output);
  }

  ({double micros, CollisionResult result}) _measure(CollisionResult Function() operation) {
    // Warm up the code path, then average the algorithm's own timer over the
    // repetitions. That timer covers candidate generation plus the AABB tests
    // and excludes data generation, result wrapping, painting, and animation,
    // so it measures the same interval as the live Road Rush statistics.
    var last = operation();
    var totalMicros = 0.0;
    for (var i = 0; i < repetitions; i++) {
      last = operation();
      totalMicros += last.elapsedMicrosExact;
    }
    return (micros: totalMicros / repetitions, result: last);
  }
  CollisionBenchmarkResult _result(BenchmarkScenario scenario, int count, String algorithm, ({double micros, CollisionResult result}) sample) => CollisionBenchmarkResult(
    scenario: scenario, vehicleCount: count, algorithm: algorithm,
    averageMicros: sample.micros, candidates: sample.result.candidateCount, aabbTests: sample.result.aabbTests, collisions: sample.result.collisionCount, occupiedCells: sample.result.occupiedCellCount);

  bool _same(Set<CollisionPair> a, Set<CollisionPair> b) => a.length == b.length && a.containsAll(b);
}
