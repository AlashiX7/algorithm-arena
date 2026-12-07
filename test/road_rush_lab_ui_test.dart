import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_engine.dart';
import 'package:algorithm_visualizer/main.dart';
import 'package:algorithm_visualizer/providers/collision_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_game_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_visualization_provider.dart';
import 'package:algorithm_visualizer/screens/road_rush_screen.dart';
import 'package:algorithm_visualizer/simulation/models/road_rush_visualization.dart';
import 'package:algorithm_visualizer/widgets/road_rush/road_rush_debug_renderer.dart';
import 'package:algorithm_visualizer/widgets/road_rush/road_rush_game_painter.dart';
import 'package:algorithm_visualizer/widgets/road_rush/road_rush_lab_panel.dart';

void _configureTestView(WidgetTester tester, Size size) {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _openRoadRush(WidgetTester tester, {bool narrow = false}) async {
  await tester.pumpWidget(const AlgorithmArenaApp());
  await tester.tap(narrow ? find.byIcon(Icons.directions_car_filled_outlined) : find.text('Road Rush').last);
  await tester.pumpAndSettle();
}

T _read<T>(WidgetTester tester) => Provider.of<T>(tester.element(find.byType(RoadRushScreen)), listen: false);

RoadRushGamePainter _painter(WidgetTester tester) =>
    tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<RoadRushGamePainter>().first;

DebugFrameStats _drawn(WidgetTester tester) => _painter(tester).debugRenderer.lastFrame;

Finder _checkbox(VisualizationOption option) => find.byKey(ValueKey('viz-checkbox-${option.name}'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Places the player in lane 2 and a traffic car on top of it, then runs the
/// real collision provider on the resulting vehicles (without ticking the game).
Future<void> _overlapPlayer(WidgetTester tester) async {
  final game = _read<RoadRushGameProvider>(tester);
  final engine = game.engine;
  engine.start();
  engine.movePlayerBy(engine.roadLeft + engine.laneWidth * 2.5 - engine.playerCenterX);
  engine.addTrafficForScenario(lane: 2, y: engine.playerY);
  engine.pause();
  _read<CollisionProvider>(tester).update(engine.collisionVehicles);
  await tester.pump();
}

void main() {
  group('Algorithm Lab sidebar', () {
    testWidgets('shows every section, all eight checkboxes, and the six statistics', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      for (final text in ['ALGORITHM LAB', 'VISUALIZATION OPTIONS', 'GAME CONTROLS', 'LIVE STATISTICS', 'LEGEND']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(Checkbox), findsNWidgets(8));
      for (final label in ['Active Vehicles', 'Candidate Pairs', 'AABB Checks', 'Actual Collisions', 'Active Grid Cells', 'Algorithm Execution Time']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final label in ['Start / Resume', 'Pause', 'Restart Game']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('checkbox values mirror provider state and each tap flips only its own option', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      final viz = _read<RoadRushVisualizationProvider>(tester);
      for (final option in VisualizationOption.values) {
        expect(tester.widget<Checkbox>(_checkbox(option)).value, viz.isEnabled(option), reason: '$option initial');
      }
      for (final option in VisualizationOption.values) {
        final before = {for (final o in VisualizationOption.values) o: viz.isEnabled(o)};
        await _tap(tester, _checkbox(option));
        for (final o in VisualizationOption.values) {
          expect(viz.isEnabled(o), o == option ? !before[o]! : before[o], reason: 'after tapping $option, $o');
          expect(tester.widget<Checkbox>(_checkbox(o)).value, viz.isEnabled(o));
        }
      }
    });

    testWidgets('Show Algorithm Statistics hides and restores the live statistics panel', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      expect(find.text('AABB Checks'), findsOneWidget);
      await _tap(tester, _checkbox(VisualizationOption.statistics));
      expect(find.text('AABB Checks'), findsNothing);
      expect(find.text('LIVE STATISTICS'), findsNothing);
      await _tap(tester, _checkbox(VisualizationOption.statistics));
      expect(find.text('AABB Checks'), findsOneWidget);
    });
  });

  group('overlays draw real data and respond to checkboxes immediately', () {
    testWidgets('Show Bounding Boxes draws one box per AABB given to the algorithm', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      final game = _read<RoadRushGameProvider>(tester);
      game.engine.addTrafficForScenario(lane: 0, y: 100);
      game.engine.addTrafficForScenario(lane: 3, y: 100);
      final collision = _read<CollisionProvider>(tester);
      collision.update(game.engine.collisionVehicles);
      await tester.pump();
      final drawn = _drawn(tester);
      expect(drawn.boundingBoxes, 3);
      expect(drawn.boundingBoxes, collision.lastBounds.length);
      await _tap(tester, _checkbox(VisualizationOption.boundingBoxes));
      expect(drawn.boundingBoxes, 0);
      await _tap(tester, _checkbox(VisualizationOption.boundingBoxes));
      expect(drawn.boundingBoxes, 3);
    });

    testWidgets('Show Candidate Pair Lines draws exactly the pairs the selected algorithm generated', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      final game = _read<RoadRushGameProvider>(tester);
      final collision = _read<CollisionProvider>(tester);
      game.engine.addTrafficForScenario(lane: 0, y: 100);
      game.engine.addTrafficForScenario(lane: 3, y: 100);
      final vehicles = game.engine.collisionVehicles;
      collision.update(vehicles);
      await tester.pump();
      expect(_drawn(tester).candidateLines, 0); // off by default
      await _tap(tester, _checkbox(VisualizationOption.candidatePairLines));
      expect(_drawn(tester).candidateLines, collision.selectedResult!.candidateCount);
      collision.switchAlgorithm(CollisionAlgorithm.bruteForce, vehicles);
      await tester.pump();
      expect(collision.selectedResult!.candidateCount, 3);
      expect(_drawn(tester).candidateLines, 3);
      await _tap(tester, _checkbox(VisualizationOption.candidatePairLines));
      expect(_drawn(tester).candidateLines, 0);
    });

    testWidgets('grid overlays reflect the real grid and are inactive under Brute Force', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      final game = _read<RoadRushGameProvider>(tester);
      final collision = _read<CollisionProvider>(tester);
      game.engine.addTrafficForScenario(lane: 2, y: game.engine.playerY - 40);
      final vehicles = game.engine.collisionVehicles;
      collision.update(vehicles);
      for (final option in [VisualizationOption.spatialGrid, VisualizationOption.occupiedCells, VisualizationOption.queriedCells, VisualizationOption.detectionZones]) {
        await _tap(tester, _checkbox(option));
      }
      final result = collision.selectedResult!;
      final drawn = _drawn(tester);
      expect(result.cellSize, collision.cellSize);
      expect(drawn.gridLines, greaterThan(0));
      expect(drawn.occupiedCells, result.occupiedCellCount);
      expect(drawn.queriedCells, result.queriedCellCount);
      expect(drawn.detectionZones, result.footprints.length);

      collision.switchAlgorithm(CollisionAlgorithm.bruteForce, vehicles);
      await tester.pump();
      expect(drawn.total, drawn.boundingBoxes + drawn.collisionHighlights + drawn.candidateLines);
      expect(drawn.gridLines + drawn.occupiedCells + drawn.queriedCells + drawn.detectionZones, 0);
      for (final option in [VisualizationOption.spatialGrid, VisualizationOption.occupiedCells, VisualizationOption.queriedCells, VisualizationOption.detectionZones]) {
        final box = tester.widget<Checkbox>(_checkbox(option));
        expect(box.onChanged, isNull, reason: '$option should be inactive');
        expect(box.value, isTrue, reason: 'checked state is preserved');
      }
    });

    testWidgets('Show Collision Highlights reflects confirmed collisions only and does not affect them', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      await _overlapPlayer(tester);
      final collision = _read<CollisionProvider>(tester);
      final drawn = _drawn(tester);
      expect(collision.selectedResult!.collisionCount, 1);
      expect(drawn.collisionHighlights, 2); // the two vehicles in the confirmed pair
      await _tap(tester, _checkbox(VisualizationOption.collisionHighlights));
      expect(drawn.collisionHighlights, 0);
      expect(drawn.boundingBoxes, 2);
      expect(collision.selectedResult!.collisionCount, 1); // detection is unaffected
      await _tap(tester, _checkbox(VisualizationOption.collisionHighlights));
      expect(drawn.collisionHighlights, 2);
    });
  });

  group('gameplay with visualization on and off', () {
    testWidgets('a crash still ends the run with every overlay disabled', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      _read<RoadRushVisualizationProvider>(tester).disableAll();
      await tester.pump();
      await tester.tap(find.text('Start / Resume'));
      await tester.pump(const Duration(milliseconds: 50));
      final engine = _read<RoadRushGameProvider>(tester).engine;
      engine.movePlayerBy(engine.roadLeft + engine.laneWidth * 2.5 - engine.playerCenterX);
      engine.addTrafficForScenario(lane: 2, y: engine.playerY);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('RACE OVER'), findsOneWidget);
      expect(_drawn(tester).total, 0);
    });

    testWidgets('the crash frame keeps its collision highlight visible and Restart clears it', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      await tester.tap(find.text('Start / Resume'));
      await tester.pump(const Duration(milliseconds: 50));
      final engine = _read<RoadRushGameProvider>(tester).engine;
      engine.movePlayerBy(engine.roadLeft + engine.laneWidth * 2.5 - engine.playerCenterX);
      engine.addTrafficForScenario(lane: 2, y: engine.playerY);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('RACE OVER'), findsOneWidget);
      expect(_drawn(tester).collisionHighlights, 2);
      await tester.tap(find.text('Restart Game'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('RACE OVER'), findsNothing);
      expect(_drawn(tester).collisionHighlights, 0);
      expect(_read<CollisionProvider>(tester).statistics.value.collisionEvents, 0);
    });

    testWidgets('switching algorithm from the dropdown mid-run keeps the run going', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      await tester.tap(find.text('Start / Resume'));
      await tester.pump(const Duration(milliseconds: 100));
      final game = _read<RoadRushGameProvider>(tester);
      final distanceBefore = game.distanceMeters;
      await tester.tap(find.byType(DropdownButtonFormField<CollisionAlgorithm>));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Brute Force').last);
      await tester.pump(const Duration(milliseconds: 300));
      expect(_read<CollisionProvider>(tester).algorithm, CollisionAlgorithm.bruteForce);
      expect(game.phase.name, 'playing');
      expect(game.distanceMeters, greaterThanOrEqualTo(distanceBefore));
      expect(find.text('n/a'), findsOneWidget); // no grid cells under Brute Force
    });

    testWidgets('steering keys still work after clicking a sidebar checkbox', (tester) async {
      _configureTestView(tester, const Size(1400, 1400));
      await _openRoadRush(tester);
      await tester.tap(find.text('Start / Resume'));
      await tester.pump(const Duration(milliseconds: 50));
      await _tap(tester, _checkbox(VisualizationOption.candidatePairLines));
      await tester.pump(const Duration(milliseconds: 50));
      final engine = _read<RoadRushGameProvider>(tester).engine;
      final startX = engine.playerX;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
      expect(engine.playerX, lessThan(startX));
    });
  });

  group('responsive layout', () {
    testWidgets('wide layout puts the lab left of the game at its compact width', (tester) async {
      _configureTestView(tester, const Size(1400, 1000));
      await _openRoadRush(tester);
      final lab = find.byType(RoadRushLabPanel);
      expect(tester.getSize(lab).width, RoadRushLabPanel.openWidth);
      expect(tester.getTopLeft(lab).dx, lessThan(tester.getTopLeft(find.text('SCORE')).dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('narrow layout stacks the lab below the game without overflow', (tester) async {
      for (final width in [360.0, 420.0, 600.0]) {
        _configureTestView(tester, Size(width, 900));
        await _openRoadRush(tester, narrow: true);
        expect(tester.getTopLeft(find.byType(RoadRushLabPanel)).dy, greaterThan(tester.getTopLeft(find.text('SCORE')).dy), reason: 'width $width');
        expect(tester.takeException(), isNull, reason: 'width $width');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('the lab collapses to a rail and reopens', (tester) async {
      _configureTestView(tester, const Size(1400, 1000));
      await _openRoadRush(tester);
      expect(find.byType(Checkbox), findsNWidgets(8));
      await tester.tap(find.byTooltip('Hide Algorithm Lab'));
      await tester.pump();
      expect(find.byType(Checkbox), findsNothing);
      expect(tester.getSize(find.byType(RoadRushLabPanel)).width, RoadRushLabPanel.railWidth);
      await tester.tap(find.byTooltip('Show Algorithm Lab'));
      await tester.pump();
      expect(find.byType(Checkbox), findsNWidgets(8));
      expect(tester.takeException(), isNull);
    });
  });
}
