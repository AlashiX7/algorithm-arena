import 'package:flutter/foundation.dart';
import '../benchmarking/models/collision_benchmark_result.dart';
import '../benchmarking/services/collision_benchmark_service.dart';

class BenchmarkProvider extends ChangeNotifier {
  List<int> counts = [10, 25, 50, 100];
  List<BenchmarkScenario> scenarios = BenchmarkScenario.values;
  double cellSize = 64;
  List<CollisionBenchmarkResult> results = const [];
  bool running = false;
  double progress = 0;
  String? error;
  void configureCounts(List<int> value) { counts = [...value]..sort(); results = const []; progress = 0; notifyListeners(); }
  void configureScenarios(List<BenchmarkScenario> value) { scenarios = List.of(value); results = const []; progress = 0; notifyListeners(); }
  void setCellSize(double value) { final next = value.clamp(24, 160).toDouble(); if (next == cellSize) return; cellSize = next; results = const []; progress = 0; notifyListeners(); }
  Future<void> run() async {
    if (running || counts.isEmpty || scenarios.isEmpty) return;
    running = true; progress = 0; results = const []; error = null; notifyListeners();
    final jobs = [
      for (final scenario in scenarios)
        for (final count in counts) (scenario, count),
    ];
    final service = CollisionBenchmarkService(cellSize: cellSize);
    try {
      for (var i = 0; i < jobs.length; i++) {
        final (scenario, count) = jobs[i];
        results = [...results, ...service.run(vehicleCounts: [count], scenarios: [scenario])];
        progress = (i + 1) / jobs.length;
        notifyListeners();
        await Future<void>.delayed(Duration.zero);
      }
    } catch (e) { error = e.toString(); }
    running = false; notifyListeners();
  }
  String toCsv() {
    final out = StringBuffer('scenario,vehicle_count,algorithm,average_time_us,candidate_pairs,aabb_tests,confirmed_collisions,occupied_cells\n');
    for (final r in results) { out.writeln('${r.scenario.name},${r.vehicleCount},${r.algorithm},${r.averageMicros.toStringAsFixed(2)},${r.candidates},${r.aabbTests},${r.collisions},${r.occupiedCells}'); }
    return out.toString();
  }
}
