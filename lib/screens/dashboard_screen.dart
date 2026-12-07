import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../benchmarking/models/collision_benchmark_result.dart';
import '../providers/benchmark_provider.dart';
import '../providers/collision_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/road_rush_game_provider.dart';
import '../widgets/common/arena_components.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lastBenchmark = context.select<BenchmarkProvider, CollisionBenchmarkResult?>(
      (provider) => provider.results.isEmpty ? null : provider.results.last,
    );
    final collisionCount = context.select<CollisionProvider, int>(
      (provider) => provider.selectedResult?.collisionCount ?? 0,
    );
    final vehicleCount = context.select<RoadRushGameProvider, int>(
      (provider) => provider.activeVehicleCount,
    );

    return ArenaPage(
      title: 'Dashboard',
      subtitle: 'Explore algorithm behavior through simulation, visualization, and measured experiments.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Hero(
          onLaunch: () => context.read<NavigationProvider>().select(1),
          onBench: () => context.read<NavigationProvider>().select(2),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(builder: (context, constraints) => Wrap(spacing: 12, runSpacing: 12, children: [
          _FeatureCard(
            width: constraints.maxWidth < 300 ? constraints.maxWidth : 272,
            icon: Icons.directions_car_filled_outlined,
            title: 'Road Rush',
            text: 'Watch traffic move and inspect collision candidates in real time.',
            action: 'Launch simulation',
            onTap: () => context.read<NavigationProvider>().select(1),
          ),
          _FeatureCard(
            width: constraints.maxWidth < 300 ? constraints.maxWidth : 272,
            icon: Icons.query_stats,
            title: 'Benchmark Lab',
            text: 'Compare both collision algorithms on reproducible scenarios.',
            action: 'Run benchmark',
            onTap: () => context.read<NavigationProvider>().select(2),
          ),
          _FeatureCard(
            width: constraints.maxWidth < 300 ? constraints.maxWidth : 272,
            icon: Icons.account_tree_outlined,
            title: 'Algorithm Visualizer',
            text: 'Step through searching and sorting with clear operation counts.',
            action: 'Open visualizer',
            onTap: () => context.read<NavigationProvider>().select(3),
          ),
        ])),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (context, constraints) {
          final cardWidth = constraints.maxWidth > 780
              ? (constraints.maxWidth - 14) / 2
              : constraints.maxWidth;
          return Wrap(spacing: 14, runSpacing: 14, children: [
            SizedBox(
              width: cardWidth,
              child: const ArenaCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionLabel('The central question'),
                  SizedBox(height: 11),
                  Text('How can we find likely collisions without checking every pair?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  SizedBox(height: 9),
                  Text('Road Rush puts a quadratic all-pairs scan beside a spatial partition. Both use the same bounding-box test, so the experiment isolates candidate generation.', style: TextStyle(color: arenaMuted, height: 1.55)),
                  SizedBox(height: 15),
                  Wrap(spacing: 8, children: [Chip(label: Text('Brute Force · O(n²) candidates')), Chip(label: Text('Spatial Grid · distribution dependent'))]),
                ]),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: ArenaCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SectionLabel('Current session'),
                  const SizedBox(height: 12),
                  LayoutBuilder(builder: (context, constraints) {
                    final metrics = [
                      _Metric('Vehicles configured', '$vehicleCount', Icons.directions_car_outlined),
                      _Metric('Latest visible collisions', '$collisionCount', Icons.warning_amber_rounded),
                    ];
                    return constraints.maxWidth < 440
                        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [metrics[0], const SizedBox(height: 12), metrics[1]])
                        : Row(children: [Expanded(child: metrics[0]), const SizedBox(width: 8), Expanded(child: metrics[1])]);
                  }),
                  const Divider(height: 26),
                  if (lastBenchmark == null)
                    const Text('No benchmark has been run this session.', style: TextStyle(color: arenaMuted))
                  else
                    Text(
                      'Latest measurement: ${lastBenchmark.scenario.name} · ${lastBenchmark.vehicleCount} vehicles · ${lastBenchmark.algorithm} · ${lastBenchmark.averageMicros.toStringAsFixed(2)} µs',
                      style: const TextStyle(color: arenaMuted, height: 1.5),
                    ),
                ]),
              ),
            ),
          ]);
        }),
        const SizedBox(height: 20),
        const SectionLabel('Algorithms available'),
        const SizedBox(height: 11),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          Chip(label: Text('Brute Force Collision')),
          Chip(label: Text('Spatial Grid')),
          Chip(label: Text('Linear Search')),
          Chip(label: Text('Binary Search')),
          Chip(label: Text('Bubble Sort')),
          Chip(label: Text('Selection Sort')),
          Chip(label: Text('Insertion Sort')),
          Chip(label: Text('Merge Sort')),
        ]),
        const SizedBox(height: 12),
        const Text(
          'Collision counts shown here come from the active session. The algorithm labels describe implementation behavior, not a promise about which method wins for every workload.',
          style: TextStyle(color: arenaMuted, fontSize: 12, height: 1.5),
        ),
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onLaunch, required this.onBench});
  final VoidCallback onLaunch;
  final VoidCallback onBench;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(26),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff211b3e), Color(0xff122b42), Color(0xff111a2a)],
      ),
    ),
    child: LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth > 680;
      return Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          wide
              ? Expanded(child: _HeroCopy(onLaunch: onLaunch, onBench: onBench))
              : _HeroCopy(onLaunch: onLaunch, onBench: onBench),
          SizedBox(width: wide ? 25 : 0, height: wide ? 0 : 24),
          SizedBox(
            width: wide ? 270 : double.infinity,
            height: 160,
            child: CustomPaint(painter: _RoadPreviewPainter()),
          ),
        ],
      );
    }),
  );
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({required this.onLaunch, required this.onBench});
  final VoidCallback onLaunch;
  final VoidCallback onBench;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('ALGORITHM ARENA', style: TextStyle(color: arenaBlue, letterSpacing: 2, fontWeight: FontWeight.w700, fontSize: 11)),
      const SizedBox(height: 13),
      const Text('Make algorithm\nbehavior visible.', style: TextStyle(fontSize: 34, height: 1.07, fontWeight: FontWeight.w800, letterSpacing: -.6)),
      const SizedBox(height: 11),
      const Text('Interactive algorithm simulation & performance analysis', style: TextStyle(color: Color(0xffc3cce0))),
      const SizedBox(height: 21),
      Wrap(spacing: 10, runSpacing: 9, children: [
        ElevatedButton.icon(onPressed: onLaunch, icon: const Icon(Icons.play_arrow_rounded), label: const Text('Launch Road Rush')),
        OutlinedButton.icon(onPressed: onBench, icon: const Icon(Icons.show_chart), label: const Text('Benchmark Lab')),
      ]),
    ],
  );
}

class _RoadPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()..color = const Color(0xff202b39);
    final line = Paint()..color = Colors.white.withValues(alpha: .35)..strokeWidth = 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(size.width * .15, 0, size.width * .7, size.height), const Radius.circular(12)),
      road,
    );
    for (var i = 1; i < 4; i++) {
      final x = (size.width * (.15 + .7 * i / 4)).toDouble();
      for (var y = 10.0; y < size.height; y += 27) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 13), line);
      }
    }
    for (var i = 0; i < 4; i++) {
      final rect = Rect.fromLTWH((size.width * (.23 + i * .15)).toDouble(), 25.0 + (i % 2) * 54.0, 17, 30);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()..color = [arenaBlue, arenaPurple, Colors.orangeAccent, const Color(0xff5acb98)][i],
      );
    }
    canvas.drawLine(Offset(size.width * .29, 40), Offset(size.width * .66, 95), Paint()..color = Colors.amber.withValues(alpha: .6)..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.width, required this.icon, required this.title, required this.text, required this.action, required this.onTap});
  final double width;
  final IconData icon;
  final String title, text, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: ArenaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: arenaBlue, size: 22),
        const SizedBox(height: 13),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(color: arenaMuted, height: 1.45)),
        const SizedBox(height: 14),
        Row(children: [Expanded(child: Text(action, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: arenaBlue, fontWeight: FontWeight.w600))), const SizedBox(width: 5), const Icon(Icons.arrow_forward, size: 15, color: arenaBlue)]),
      ])),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon);
  final String label, value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: arenaBlue, size: 18),
    const SizedBox(width: 9),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      Text(label, softWrap: true, style: const TextStyle(color: arenaMuted, fontSize: 11)),
    ])),
  ]);
}
