import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/benchmarking/generators/vehicle_dataset_generator.dart';
import 'package:algorithm_visualizer/benchmarking/models/collision_benchmark_result.dart';
import 'package:algorithm_visualizer/benchmarking/services/collision_benchmark_service.dart';

void main() {
  test('dataset generation is reproducible for each scenario and count', () {
    const generator = VehicleDatasetGenerator();
    final first = generator.generate(count: 30, scenario: BenchmarkScenario.medium);
    final second = generator.generate(count: 30, scenario: BenchmarkScenario.medium);
    expect(first.keys, second.keys);
    for (final id in first.keys) {
      expect(first[id]!.left, second[id]!.left);
      expect(first[id]!.top, second[id]!.top);
      expect(first[id]!.width, second[id]!.width);
      expect(first[id]!.height, second[id]!.height);
    }
  });
  test('benchmark returns paired measurements over identical input', () {
    final results = const CollisionBenchmarkService(repetitions: 2).run(vehicleCounts: [8], scenarios: [BenchmarkScenario.sparse, BenchmarkScenario.dense]);
    expect(results, hasLength(4));
    for (final scenario in [BenchmarkScenario.sparse, BenchmarkScenario.dense]) {
      final pair = results.where((result) => result.scenario == scenario).toList();
      expect(pair.map((result) => result.algorithm).toSet(), {'Brute Force', 'Spatial Grid'});
      expect(pair[0].collisions, pair[1].collisions);
      expect(pair.every((result) => result.vehicleCount == 8 && result.averageMicros >= 0 && result.aabbTests == result.candidates), isTrue);
    }
  });
}
