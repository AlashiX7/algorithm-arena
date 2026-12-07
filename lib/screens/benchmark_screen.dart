import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../benchmarking/models/collision_benchmark_result.dart';
import '../widgets/common/arena_components.dart';
import '../providers/benchmark_provider.dart';

class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key});
  @override State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}
class _BenchmarkScreenState extends State<BenchmarkScreen> {
  BenchmarkScenario _chartScenario = BenchmarkScenario.medium;
  static const _sizes = [10, 25, 50, 100, 250, 500];
  @override
  Widget build(BuildContext context) {
    final p = context.watch<BenchmarkProvider>();
    final chartScenario = p.results.any((result) => result.scenario == _chartScenario) || p.results.isEmpty ? _chartScenario : p.results.first.scenario;
    final paired = _paired(p.results, chartScenario);
    return ArenaPage(title: 'Benchmark Lab', subtitle: 'Repeatable collision workloads measured independently from vehicle movement and rendering.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Experiment setup', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .2)), const SizedBox(height: 12),
        const Text('Vehicle counts', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 7),
        Wrap(spacing: 7, runSpacing: 7, children: _sizes.map((size) => FilterChip(label: Text('$size'), selected: p.counts.contains(size), onSelected: p.running ? null : (selected) { final values = [...p.counts]; selected ? values.add(size) : values.remove(size); p.configureCounts(values); })).toList()),
        const SizedBox(height: 12),
        const Text('Spatial distribution', style: TextStyle(fontWeight: FontWeight.w600)), const SizedBox(height: 7),
        Wrap(spacing: 7, children: BenchmarkScenario.values.map((scenario) => FilterChip(label: Text(_scenarioName(scenario)), selected: p.scenarios.contains(scenario), onSelected: p.running ? null : (selected) { final values = [...p.scenarios]; selected ? values.add(scenario) : values.remove(scenario); p.configureScenarios(values); })).toList()),
        const SizedBox(height: 11),
        Row(children: [const Expanded(child: Text('Spatial grid cell size')), Text('${p.cellSize.round()} px', style: const TextStyle(color: arenaBlue, fontSize: 12))]),
        Slider(value: p.cellSize, min: 24, max: 160, divisions: 34, onChanged: p.running ? null : p.setCellSize),
        const SizedBox(height: 13),
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ElevatedButton.icon(onPressed: p.running || p.counts.isEmpty || p.scenarios.isEmpty ? null : p.run, icon: p.running ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.play_arrow), label: Text(p.running ? 'Benchmarking…' : 'Run benchmark')),
          if (p.results.isNotEmpty) OutlinedButton.icon(onPressed: () async { await Clipboard.setData(ClipboardData(text: p.toCsv())); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Benchmark CSV copied to clipboard.'))); }, icon: const Icon(Icons.content_copy), label: const Text('Copy CSV')),
          if (p.running) SizedBox(width: 230, child: LinearProgressIndicator(value: p.progress, minHeight: 5)),
          if (p.running) Text('${(p.progress * 100).round()}%', style: const TextStyle(color: arenaMuted)),
        ]),
        if (p.error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Benchmark stopped: ${p.error}', style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 10),
        const Text('Each algorithm receives the same immutable AABB set for a scenario and size. One warm-up is excluded; reported time is the mean of five runs. Data generation and rendering are excluded.', style: TextStyle(color: arenaMuted, fontSize: 12, height: 1.5)),
      ])),
      if (p.results.isEmpty && !p.running) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: Column(children: [Icon(Icons.query_stats, size: 34, color: arenaMuted), SizedBox(height: 10), Text('Choose input sizes and scenarios, then run an experiment.', style: TextStyle(color: arenaMuted))]))),
      if (p.results.isNotEmpty) ...[
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _SummaryCard(title: 'Measurements', value: '${p.results.length}', detail: 'Algorithm × scenario × size'),
          _SummaryCard(title: 'Largest workload', value: '${p.counts.isEmpty ? 0 : p.counts.reduce((a, b) => a > b ? a : b)}', detail: 'vehicles per dataset'),
          _SummaryCard(title: 'Scenarios', value: '${p.scenarios.length}', detail: 'sparse / medium / dense'),
        ]),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, c) => Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: c.maxWidth > 820 ? (c.maxWidth - 14) / 2 : c.maxWidth, child: _BenchmarkChart(title: 'Average execution time (µs)', scenario: chartScenario, results: p.results, value: (r) => r.averageMicros)),
          SizedBox(width: c.maxWidth > 820 ? (c.maxWidth - 14) / 2 : c.maxWidth, child: _BenchmarkChart(title: 'Candidate pairs', scenario: chartScenario, results: p.results, value: (r) => r.candidates.toDouble())),
        ])),
        const SizedBox(height: 15),
        ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Expanded(child: Text('Results', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))), DropdownButton<BenchmarkScenario>(value: chartScenario, items: BenchmarkScenario.values.map((s) => DropdownMenuItem(value: s, child: Text(_scenarioName(s)))).toList(), onChanged: (v) => setState(() => _chartScenario = v ?? _chartScenario))]),
          const SizedBox(height: 7),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(columns: const [DataColumn(label: Text('Scenario')), DataColumn(label: Text('Vehicles')), DataColumn(label: Text('Algorithm')), DataColumn(label: Text('Avg µs')), DataColumn(label: Text('Candidates')), DataColumn(label: Text('AABB tests')), DataColumn(label: Text('Collisions')), DataColumn(label: Text('Cells'))], rows: p.results.map((r) => DataRow(cells: [DataCell(Text(_scenarioName(r.scenario))), DataCell(Text('${r.vehicleCount}')), DataCell(Text(r.algorithm)), DataCell(Text(r.averageMicros.toStringAsFixed(2))), DataCell(Text('${r.candidates}')), DataCell(Text('${r.aabbTests}')), DataCell(Text('${r.collisions}')), DataCell(Text('${r.occupiedCells}'))])).toList())),
        ])),
        const SizedBox(height: 12),
        ArenaCard(child: Text(_interpretation(p.results, paired, chartScenario), style: const TextStyle(color: arenaMuted, height: 1.55))),
      ],
    ]));
  }
}

String _scenarioName(BenchmarkScenario scenario) => switch (scenario) { BenchmarkScenario.sparse => 'Sparse', BenchmarkScenario.medium => 'Medium', BenchmarkScenario.dense => 'Dense' };
({int brute, int grid}) _paired(List<CollisionBenchmarkResult> results, BenchmarkScenario scenario) {
  final b = results.where((r) => r.scenario == scenario && r.algorithm == 'Brute Force').fold<int>(0, (n, r) => n + r.aabbTests);
  final g = results.where((r) => r.scenario == scenario && r.algorithm == 'Spatial Grid').fold<int>(0, (n, r) => n + r.aabbTests);
  return (brute: b, grid: g);
}
String _interpretation(List<CollisionBenchmarkResult> results, ({int brute, int grid}) pair, BenchmarkScenario scenario) {
  if (results.isEmpty) return 'No measurements are available yet.';
  if (!results.any((result) => result.scenario == scenario)) return 'No ${_scenarioName(scenario).toLowerCase()} measurements are present in this run. Choose a scenario that was included to inspect its charts.';
  final difference = pair.brute - pair.grid;
  final resultText = difference == 0 ? 'Both methods generated the same total candidate count in this selected distribution.' : 'Spatial Grid generated $difference fewer candidates in total than Brute Force for this selected distribution.';
  return 'The chart shows the selected distribution and reports values from this run. $resultText Timing and candidate counts depend on density, cell size, runtime, and hardware; neither algorithm is always faster. Candidate pairs are broad-phase possibilities, while confirmed collisions are the exact AABB intersections.';
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.value, required this.detail}); final String title, value, detail;
  @override Widget build(BuildContext context) => SizedBox(width: 190, child: ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: arenaMuted, fontSize: 11)), const SizedBox(height: 8), Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), Text(detail, style: const TextStyle(color: arenaMuted, fontSize: 10))])));
}

class _BenchmarkChart extends StatelessWidget {
  const _BenchmarkChart({required this.title, required this.scenario, required this.results, required this.value});
  final String title; final BenchmarkScenario scenario; final List<CollisionBenchmarkResult> results; final double Function(CollisionBenchmarkResult) value;
  static const colors = [arenaBlue, arenaPurple];
  @override Widget build(BuildContext context) {
    final subset = results.where((r) => r.scenario == scenario).toList();
    final algorithms = ['Brute Force', 'Spatial Grid'];
    final bars = algorithms.asMap().entries.map((entry) {
      final sorted = subset.where((r) => r.algorithm == entry.value).toList()..sort((a, b) => a.vehicleCount.compareTo(b.vehicleCount));
      return LineChartBarData(spots: sorted.map((r) => FlSpot(r.vehicleCount.toDouble(), value(r))).toList(), color: colors[entry.key], barWidth: 2.5, isCurved: false, dotData: const FlDotData(show: true));
    }).toList();
    final maxX = subset.isEmpty ? 1.0 : subset.map((r) => r.vehicleCount.toDouble()).reduce((a, b) => a > b ? a : b);
    final values = subset.map(value).toList(); final maxY = values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b) * 1.15;
    return ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8), Row(children: [for (var i = 0; i < algorithms.length; i++) ...[if (i > 0) const SizedBox(width: 14), Icon(Icons.circle, size: 9, color: colors[i]), const SizedBox(width: 5), Text(algorithms[i], style: const TextStyle(fontSize: 10, color: arenaMuted))]]), const SizedBox(height: 12), SizedBox(height: 205, child: LineChart(LineChartData(minX: 0, maxX: maxX, minY: 0, maxY: maxY == 0 ? 1 : maxY, gridData: const FlGridData(show: true), borderData: FlBorderData(show: false), titlesData: const FlTitlesData(topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24)), leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42))), lineBarsData: bars)))]));
  }
}
