import 'package:flutter/material.dart';
import '../widgets/common/arena_components.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => ArenaPage(title: 'About Algorithm Arena', subtitle: 'An interactive university project for algorithm simulation and performance analysis.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.bolt, color: arenaBlue, size: 30), const SizedBox(height: 14), const Text('A practical lab for algorithm thinking', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), const SizedBox(height: 8), const Text('Algorithm Arena helps students observe the gap between generating possible work and confirming exact results. Road Rush makes broad-phase collision detection visible, while the benchmark lab measures the tradeoffs on reproducible inputs.', style: TextStyle(color: arenaMuted, height: 1.6))])),
    const SizedBox(height: 14),
    LayoutBuilder(builder: (context, c) => Wrap(spacing: 12, runSpacing: 12, children: [
      _InfoCard(width: c.maxWidth > 680 ? (c.maxWidth - 24) / 3 : c.maxWidth, title: 'Built with', icon: Icons.code, lines: const ['Flutter and Dart', 'Provider state management', 'CustomPainter simulation', 'fl_chart visual analysis']),
      _InfoCard(width: c.maxWidth > 680 ? (c.maxWidth - 24) / 3 : c.maxWidth, title: 'Design principles', icon: Icons.rule, lines: const ['Algorithm logic independent of widgets', 'Same inputs for algorithm comparisons', 'Measured data instead of fabricated values', 'Readable steps for student explanation']),
      _InfoCard(width: c.maxWidth > 680 ? (c.maxWidth - 24) / 3 : c.maxWidth, title: 'Current scope', icon: Icons.adjust, lines: const ['Axis-aligned vehicle boxes', 'Uniform spatial grid broad phase', 'Searching and four sorting visualizers', 'Local in-memory experiments']),
    ])),
  ]));
}
class _InfoCard extends StatelessWidget { const _InfoCard({required this.width, required this.title, required this.icon, required this.lines}); final double width; final String title; final IconData icon; final List<String> lines; @override Widget build(BuildContext context) => SizedBox(width: width, child: ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Icon(icon, color: arenaBlue, size: 19), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w700))]), const SizedBox(height: 10), for (final line in lines) Padding(padding: const EdgeInsets.only(top: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('•  ', style: TextStyle(color: arenaBlue)), Expanded(child: Text(line, style: const TextStyle(color: arenaMuted, height: 1.4)))]))]))); }
