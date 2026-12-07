import 'dart:math';
import '../../algorithms/collision/aabb.dart';
import '../models/collision_benchmark_result.dart';

class VehicleDatasetGenerator {
  const VehicleDatasetGenerator();
  Map<int, Aabb> generate({required int count, required BenchmarkScenario scenario, int seed = 7341}) {
    final random = Random(seed + count * 17 + scenario.index * 101);
    final extent = switch (scenario) { BenchmarkScenario.sparse => 1800.0, BenchmarkScenario.medium => 720.0, BenchmarkScenario.dense => 240.0 };
    return Map.unmodifiable({for (var id = 0; id < count; id++) id: Aabb(left: random.nextDouble() * extent, top: random.nextDouble() * extent, width: 20 + random.nextDouble() * 12, height: 30 + random.nextDouble() * 12)});
  }
}
