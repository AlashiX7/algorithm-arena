import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../algorithms/sorting/simple_sorts.dart';
import '../widgets/common/arena_components.dart';
import '../providers/search_provider.dart';
import '../providers/sorting_provider.dart';
import '../providers/visualization_provider.dart';

class VisualizerScreen extends StatefulWidget {
  const VisualizerScreen({super.key});
  @override State<VisualizerScreen> createState() => _VisualizerScreenState();
}
class _VisualizerScreenState extends State<VisualizerScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  @override void initState() { super.initState(); _tabs = TabController(length: 2, vsync: this); }
  @override void dispose() { _tabs.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => ArenaPage(title: 'Algorithm Visualizer', subtitle: 'Step through searching and sorting with visible operations and complexity notes.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    TabBar(controller: _tabs, isScrollable: true, tabAlignment: TabAlignment.start, tabs: const [Tab(text: 'Searching'), Tab(text: 'Sorting')]),
    const SizedBox(height: 14),
    SizedBox(height: 770, child: TabBarView(controller: _tabs, children: const [_SearchVisualizer(), _SortVisualizer()])),
  ]));
}

List<int>? _parseIntegers(String text) {
  try { if (text.trim().isEmpty) return <int>[]; return text.split(RegExp(r'[,\s]+')).where((part) => part.isNotEmpty).map(int.parse).toList(); } catch (_) { return null; }
}
String _listText(List<int> values) => values.join(', ');

class _SearchVisualizer extends StatefulWidget { const _SearchVisualizer(); @override State<_SearchVisualizer> createState() => _SearchVisualizerState(); }
class _SearchVisualizerState extends State<_SearchVisualizer> {
  late final TextEditingController _array, _target;
  String? _validationError;
  @override void initState() { super.initState(); final p = context.read<SearchProvider>(); _array = TextEditingController(text: _listText(p.input)); _target = TextEditingController(text: '${p.target}'); }
  @override void dispose() { _array.dispose(); _target.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final p = context.watch<SearchProvider>(); final step = p.step;
    return SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 12, runSpacing: 10, children: [
          DropdownButton<String>(value: p.algorithm, items: const [DropdownMenuItem(value: 'Linear Search', child: Text('Linear Search')), DropdownMenuItem(value: 'Binary Search', child: Text('Binary Search'))], onChanged: (value) => p.configure(selected: value)),
          SizedBox(width: 350, child: TextField(controller: _array, decoration: const InputDecoration(labelText: 'Integer array', hintText: '2, 4, 7, 11'))),
          SizedBox(width: 110, child: TextField(controller: _target, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target'))),
          ElevatedButton.icon(onPressed: _run, icon: const Icon(Icons.play_arrow), label: const Text('Prepare steps')),
        ]),
        if (p.algorithm == 'Binary Search') const Padding(padding: EdgeInsets.only(top: 8), child: Text('Input must be ascending. Unsorted input is rejected and is never silently rearranged.', style: TextStyle(color: arenaMuted, fontSize: 12))),
        if (p.error != null) Padding(padding: const EdgeInsets.only(top: 9), child: Text(p.error!, style: const TextStyle(color: Colors.redAccent))),
        if (_validationError != null) Padding(padding: const EdgeInsets.only(top: 9), child: Text(_validationError!, style: const TextStyle(color: Colors.redAccent))),
      ])),
      const SizedBox(height: 13),
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const SectionLabel('Array values and indices'), const SizedBox(height: 12), SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (var i = 0; i < p.input.length; i++) Container(margin: const EdgeInsets.only(right: 7), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), decoration: BoxDecoration(color: step?.activeIndices.contains(i) == true ? arenaPurple.withValues(alpha: .32) : arenaBackground, borderRadius: BorderRadius.circular(8), border: Border.all(color: step?.activeIndices.contains(i) == true ? arenaPurple : Colors.white10)), child: Column(children: [Text('${p.input[i]}', style: const TextStyle(fontWeight: FontWeight.bold)), Text('$i', style: const TextStyle(fontSize: 9, color: arenaMuted))]))]))])),
      const SizedBox(height: 13),
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          ElevatedButton.icon(onPressed: p.result == null ? null : p.next, icon: const Icon(Icons.skip_next), label: const Text('Next step')),
          OutlinedButton.icon(onPressed: p.playing ? p.pause : p.result == null ? null : () => p.play(context.read<VisualizationProvider>().speed), icon: Icon(p.playing ? Icons.pause : Icons.play_arrow), label: Text(p.playing ? 'Pause' : 'Play')),
          OutlinedButton.icon(onPressed: p.reset, icon: const Icon(Icons.restart_alt), label: const Text('Reset')),
          _SpeedControl(),
        ]),
        const SizedBox(height: 12),
        Text(step?.explanation ?? (p.result == null ? 'Prepare steps to begin.' : 'Search complete.'), style: const TextStyle(height: 1.5)),
        const SizedBox(height: 8),
        if (step != null && (step.low != null || step.high != null)) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Current range: ${step.low ?? '—'} … ${step.high ?? '—'}${step.mid == null ? '' : '   ·   middle ${step.mid}'}', style: const TextStyle(color: arenaMuted, fontSize: 11))),
        Text('Step ${p.currentStep < 0 ? 0 : p.currentStep + 1} / ${p.result?.steps.length ?? 0}    ·    Comparisons ${p.result?.comparisons ?? 0}    ·    ${p.result == null || p.result!.value < 0 ? 'Not found' : 'Found at index ${p.result!.value}'}', style: const TextStyle(color: arenaBlue, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6), Text(p.algorithm == 'Linear Search' ? 'Time: best O(1), average/worst O(n) · Space: O(1)' : 'Time: best O(1), average/worst O(log n) · Space: O(1)', style: const TextStyle(color: arenaMuted, fontSize: 11)),
      ])),
    ]));
  }
  void _run() { final values = _parseIntegers(_array.text); final target = int.tryParse(_target.text); if (values == null || target == null) { setState(() => _validationError = 'Enter a valid integer array and target value.'); return; } setState(() => _validationError = null); final p = context.read<SearchProvider>(); p.configure(values: values, searchTarget: target); p.run(); }
}

class _SortVisualizer extends StatefulWidget { const _SortVisualizer(); @override State<_SortVisualizer> createState() => _SortVisualizerState(); }
class _SortVisualizerState extends State<_SortVisualizer> {
  late final TextEditingController _array;
  @override void initState() { super.initState(); _array = TextEditingController(text: _listText(context.read<SortingProvider>().input)); }
  @override void dispose() { _array.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final p = context.watch<SortingProvider>(); final values = p.displayed;
    return SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ArenaCard(child: Wrap(spacing: 11, runSpacing: 9, crossAxisAlignment: WrapCrossAlignment.center, children: [
        DropdownButton<SortingAlgorithm>(value: p.algorithm, items: SortingAlgorithm.values.map((a) => DropdownMenuItem(value: a, child: Text(a.label))).toList(), onChanged: (value) { if (value != null) p.selectAlgorithm(value); }),
        SizedBox(width: 350, child: TextField(controller: _array, decoration: const InputDecoration(labelText: 'Integer array', hintText: '9, 3, 7, 1'))),
        OutlinedButton.icon(onPressed: () { final list = _parseIntegers(_array.text); if (list == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter valid integers separated by commas or spaces.'))); return; } p.configure(list); }, icon: const Icon(Icons.check), label: const Text('Set array')),
        OutlinedButton.icon(onPressed: () { final list = List.generate(10, (i) => ((i * 31 + 17) % 53)); p.configure(list); _array.text = _listText(list); }, icon: const Icon(Icons.shuffle), label: const Text('Generate')),
        ElevatedButton.icon(onPressed: p.run, icon: const Icon(Icons.play_arrow), label: const Text('Prepare sort')),
      ])),
      const SizedBox(height: 13),
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.step?.operation ?? 'Array preview', style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 12), _Bars(values: values, active: p.step?.activeIndices.toSet() ?? const {})])),
      const SizedBox(height: 13),
      ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          ElevatedButton.icon(onPressed: p.result == null ? null : p.next, icon: const Icon(Icons.skip_next), label: const Text('Next step')),
          OutlinedButton.icon(onPressed: p.playing ? p.pause : p.result == null ? null : () => p.play(context.read<VisualizationProvider>().speed), icon: Icon(p.playing ? Icons.pause : Icons.play_arrow), label: Text(p.playing ? 'Pause' : 'Play')),
          OutlinedButton.icon(onPressed: p.reset, icon: const Icon(Icons.restart_alt), label: const Text('Reset')),
          _SpeedControl(),
        ]),
        const SizedBox(height: 12), Text(p.step?.explanation ?? 'Prepare the algorithm to begin the visualization.', style: const TextStyle(height: 1.45)),
        const SizedBox(height: 8), Text('Step ${p.currentStep < 0 ? 0 : p.currentStep + 1} / ${p.result?.steps.length ?? 0}   ·   Comparisons ${p.result?.comparisons ?? 0}', style: const TextStyle(color: arenaBlue, fontWeight: FontWeight.w600)),
        if (p.result != null) Padding(padding: const EdgeInsets.only(top: 7), child: Text('Sorted: ${p.result!.value.join(', ')}', style: const TextStyle(color: arenaMuted))),
      ])),
    ]));
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.active}); final List<int> values; final Set<int> active;
  @override Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox(height: 180, child: Center(child: Text('Empty array', style: TextStyle(color: arenaMuted))));
    final maxAbs = values.map((v) => v.abs()).fold<int>(1, (a, b) => a > b ? a : b);
    return SizedBox(height: 190, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (var i = 0; i < values.length; i++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [Text('${values[i]}', style: const TextStyle(fontSize: 9, color: arenaMuted)), const SizedBox(height: 3), AnimatedContainer(duration: const Duration(milliseconds: 180), height: (26 + values[i].abs() / maxAbs * 125).toDouble(), decoration: BoxDecoration(color: active.contains(i) ? arenaPurple : arenaBlue.withValues(alpha: .75), borderRadius: const BorderRadius.vertical(top: Radius.circular(4)))), Text('$i', style: const TextStyle(fontSize: 8, color: arenaMuted))])))]));
  }
}

class _SpeedControl extends StatelessWidget {
  @override Widget build(BuildContext context) => SizedBox(width: 175, child: Consumer<VisualizationProvider>(builder: (_, p, _) => Row(children: [const Icon(Icons.speed, size: 16, color: arenaMuted), Expanded(child: Slider(value: p.speed, min: .5, max: 2.5, divisions: 4, onChanged: p.setSpeed))])));
}
