import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_engine.dart';
import 'package:algorithm_visualizer/main.dart';
import 'package:algorithm_visualizer/providers/collision_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_game_provider.dart';
import 'package:algorithm_visualizer/screens/road_rush_screen.dart';

void _configureTestView(WidgetTester tester, Size size) {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets('application navigates to Road Rush and supports play, pause, crash, and restart', (tester) async {
    _configureTestView(tester, const Size(1000, 900));
    await tester.pumpWidget(const AlgorithmArenaApp());
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Make algorithm'), findsNothing);
    expect(find.text('Make algorithm\nbehavior visible.'), findsOneWidget);
    await tester.tap(find.text('Road Rush').last);
    await tester.pumpAndSettle();
    expect(find.text('ROAD RUSH'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('SCORE'), findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('SCORE'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_left_rounded));
    await tester.pump(const Duration(milliseconds: 35));
    final game = Provider.of<RoadRushGameProvider>(tester.element(find.byType(RoadRushScreen)), listen: false);
    final engine = game.engine;
    engine.movePlayerBy(engine.roadLeft + engine.laneWidth * 2.5 - engine.playerCenterX);
    engine.addTrafficForScenario(lane: 2, y: engine.playerY);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('RACE OVER'), findsOneWidget);
    expect(find.textContaining('Distance'), findsOneWidget);
    await tester.tap(find.text('Restart'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('RACE OVER'), findsNothing);
    expect(find.text('SCORE'), findsOneWidget);
    final algorithmDropdown =
        find.byType(DropdownButtonFormField<CollisionAlgorithm>);
    await tester.ensureVisible(algorithmDropdown);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(algorithmDropdown);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Brute Force').last);
    await tester.pump();
    final collision = Provider.of<CollisionProvider>(tester.element(find.byType(RoadRushScreen)), listen: false);
    expect(collision.algorithm, CollisionAlgorithm.bruteForce);
    expect(find.text('AABB Checks'), findsOneWidget);
  });

  testWidgets('documentation and benchmark sections open from navigation', (tester) async {
    _configureTestView(tester, const Size(1100, 900));
    await tester.pumpWidget(const AlgorithmArenaApp());
    await tester.tap(find.text('Documentation').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Collision detection fundamentals', skipOffstage: false), findsOneWidget);
    await tester.tap(find.text('Benchmark Lab').first);
    await tester.pumpAndSettle();
    expect(find.text('Experiment setup'), findsOneWidget);
    expect(find.text('Run benchmark'), findsOneWidget);
  });

  testWidgets('visualizer selection validates the Binary Search ordering requirement', (tester) async {
    _configureTestView(tester, const Size(1000, 900));
    await tester.pumpWidget(const AlgorithmArenaApp());
    await tester.tap(find.text('Visualizer').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Binary Search').last);
    await tester.pump();
    await tester.tap(find.text('Prepare steps'));
    await tester.pump();
    expect(find.textContaining('requires ascending sorted input'), findsOneWidget);
  });
}
