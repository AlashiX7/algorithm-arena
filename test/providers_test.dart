import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/benchmarking/models/collision_benchmark_result.dart';
import 'package:algorithm_visualizer/providers/benchmark_provider.dart';
import 'package:algorithm_visualizer/providers/navigation_provider.dart';
import 'package:algorithm_visualizer/providers/search_provider.dart';
import 'package:algorithm_visualizer/providers/sorting_provider.dart';
import 'package:algorithm_visualizer/algorithms/sorting/simple_sorts.dart';

void main() {
  test('navigation provider changes section only when selection changes', () {
    final provider = NavigationProvider();
    var notifications = 0;
    provider.addListener(() => notifications++);
    provider.select(2);
    provider.select(2);
    expect(provider.section, 2);
    expect(notifications, 1);
    provider.dispose();
  });

  test('search provider reports invalid Binary Search data and steps valid input', () {
    final provider = SearchProvider();
    provider.configure(values: [1, 8, 3], searchTarget: 8, selected: 'Binary Search');
    provider.run();
    expect(provider.error, contains('ascending sorted'));
    expect(provider.result, isNull);
    provider.configure(values: [1, 3, 5, 8], searchTarget: 8);
    provider.run();
    expect(provider.result?.value, 3);
    provider.next();
    expect(provider.currentStep, 0);
    provider.dispose();
  });

  test('sorting provider dispatches selected algorithm and preserves input', () {
    final provider = SortingProvider();
    provider.configure([5, 1, 3]);
    provider.selectAlgorithm(SortingAlgorithm.bubble);
    provider.run();
    expect(provider.result?.value, [1, 3, 5]);
    expect(provider.input, [5, 1, 3]);
    provider.next();
    expect(provider.currentStep, 0);
    provider.dispose();
  });

  test('benchmark provider exposes measured paired results and CSV', () async {
    final provider = BenchmarkProvider();
    provider.configureCounts([6]);
    provider.configureScenarios([BenchmarkScenario.sparse]);
    await provider.run();
    expect(provider.running, isFalse);
    expect(provider.progress, 1);
    expect(provider.results.map((r) => r.algorithm).toSet(), {'Brute Force', 'Spatial Grid'});
    expect(provider.results[0].collisions, provider.results[1].collisions);
    expect(provider.toCsv(), contains('average_time_us'));
    provider.dispose();
  });
}
