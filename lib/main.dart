import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/benchmark_provider.dart';
import 'providers/collision_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/search_provider.dart';
import 'providers/simulation_provider.dart';
import 'providers/sorting_provider.dart';
import 'providers/visualization_provider.dart';
import 'providers/road_rush_game_provider.dart';
import 'providers/road_rush_visualization_provider.dart';
import 'screens/about_screen.dart';
import 'screens/benchmark_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/documentation_screen.dart';
import 'screens/road_rush_screen.dart';
import 'screens/visualizer_screen.dart';
import 'widgets/common/arena_components.dart';

void main() => runApp(const AlgorithmArenaApp());

class AlgorithmArenaApp extends StatelessWidget {
  const AlgorithmArenaApp({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ChangeNotifierProvider(create: (_) => SimulationProvider()),
      ChangeNotifierProvider(create: (_) => CollisionProvider()),
      ChangeNotifierProvider(create: (_) => RoadRushGameProvider()),
      ChangeNotifierProvider(create: (_) => RoadRushVisualizationProvider()),
      ChangeNotifierProvider(create: (_) => BenchmarkProvider()),
      ChangeNotifierProvider(create: (_) => SearchProvider()),
      ChangeNotifierProvider(create: (_) => SortingProvider()),
      ChangeNotifierProvider(create: (_) => VisualizationProvider()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Algorithm Arena',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: arenaBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: arenaPurple, brightness: Brightness.dark, surface: arenaSurface),
        cardColor: arenaSurface,
        dividerColor: Colors.white12,
        textTheme: ThemeData.dark().textTheme.apply(bodyColor: const Color(0xffeef2fb), displayColor: Colors.white),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: arenaBackground, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none)),
        elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: arenaPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: const Color(0xffdbe4f8), side: const BorderSide(color: Colors.white24), padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
        chipTheme: ThemeData.dark().chipTheme.copyWith(backgroundColor: arenaSurface, selectedColor: arenaPurple.withValues(alpha: .35)),
      ),
      home: const ArenaShell(),
    ),
  );
}

class ArenaShell extends StatelessWidget {
  const ArenaShell({super.key});
  static const _sections = [
    ('Dashboard', Icons.dashboard_outlined),
    ('Road Rush', Icons.directions_car_filled_outlined),
    ('Benchmark Lab', Icons.query_stats),
    ('Visualizer', Icons.account_tree_outlined),
    ('Documentation', Icons.menu_book_outlined),
    ('About', Icons.info_outline),
  ];
  @override
  Widget build(BuildContext context) {
    final section = context.watch<NavigationProvider>().section;
    final wide = MediaQuery.sizeOf(context).width >= 920;
    final pages = const [DashboardScreen(), RoadRushScreen(), BenchmarkScreen(), VisualizerScreen(), DocumentationScreen(), AboutScreen()];
    return Scaffold(
      body: SafeArea(child: Row(children: [
        if (wide) _Sidebar(sections: _sections, selected: section),
        Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: KeyedSubtree(key: ValueKey(section), child: pages[section]))),
      ])),
      bottomNavigationBar: wide ? null : NavigationBar(
        backgroundColor: arenaSurface,
        selectedIndex: section,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        onDestinationSelected: context.read<NavigationProvider>().select,
        destinations: _sections.map((s) => NavigationDestination(icon: Tooltip(message: s.$1, child: Icon(s.$2)), label: switch (s.$1) { 'Benchmark Lab' => 'Bench', 'Documentation' => 'Docs', _ => s.$1 })).toList(),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.sections, required this.selected});
  final List<(String, IconData)> sections;
  final int selected;
  @override
  Widget build(BuildContext context) => Container(
    width: 236,
    decoration: const BoxDecoration(color: Color(0xff0c1220), border: Border(right: BorderSide(color: Colors.white10))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(padding: EdgeInsets.fromLTRB(23, 28, 18, 25), child: Row(children: [
        Icon(Icons.bolt_rounded, color: arenaBlue, size: 25), SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('ALGORITHM', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(letterSpacing: 1.1, fontSize: 11, color: arenaMuted)), Text('ARENA', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19, letterSpacing: 1.5))])),
      ])),
      const Padding(padding: EdgeInsets.fromLTRB(22, 0, 12, 9), child: Text('WORKSPACE', style: TextStyle(color: arenaMuted, fontWeight: FontWeight.w600, letterSpacing: 1.1, fontSize: 10))),
      ...List.generate(sections.length, (i) {
        final active = selected == i;
        return Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2), child: Material(
          color: active ? arenaPurple.withValues(alpha: .16) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => context.read<NavigationProvider>().select(i),
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11), decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: active ? Border.all(color: arenaPurple.withValues(alpha: .32)) : null), child: Row(children: [Icon(sections[i].$2, size: 19, color: active ? arenaBlue : arenaMuted), const SizedBox(width: 11), Expanded(child: Text(sections[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: active ? Colors.white : const Color(0xffb9c4d9), fontWeight: active ? FontWeight.w600 : FontWeight.normal)))])),
          ),
        ));
      }),
      const Spacer(),
      const Padding(padding: EdgeInsets.all(18), child: Text('INTERACTIVE ALGORITHM SIMULATION & PERFORMANCE ANALYSIS', style: TextStyle(color: arenaMuted, fontSize: 9, letterSpacing: .5, height: 1.6))),
    ]),
  );
}

