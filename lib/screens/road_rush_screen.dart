import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../algorithms/collision/collision_engine.dart';
import '../providers/collision_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/road_rush_game_provider.dart';
import '../providers/road_rush_visualization_provider.dart';
import '../simulation/models/road_rush_game_state.dart';
import '../simulation/models/road_rush_visualization.dart';
import '../widgets/common/arena_components.dart';
import '../widgets/road_rush/road_rush_game_painter.dart';
import '../widgets/road_rush/road_rush_lab_panel.dart';

class RoadRushScreen extends StatefulWidget {
  const RoadRushScreen({super.key});
  @override State<RoadRushScreen> createState() => _RoadRushScreenState();
}

class _RoadRushScreenState extends State<RoadRushScreen> with SingleTickerProviderStateMixin {
  /// Content width at which the lab sits beside the game instead of below it.
  static const _sideBySideBreakpoint = 680.0;
  static const _maxGameWidth = 460.0;

  late final Ticker _ticker;
  late final RoadRushGameProvider _game;
  late final CollisionProvider _collision;
  late final RoadRushVisualizationProvider _visualization;
  late final RoadRushGamePainter _painter;
  final FocusNode _keyboardFocus = FocusNode(debugLabel: 'Road Rush keyboard controls');
  Duration _lastTick = Duration.zero;
  Size? _lastWorldSize;
  bool _leftHeld = false, _rightHeld = false;
  bool _labOpen = true;

  @override
  void initState() {
    super.initState();
    _game = context.read<RoadRushGameProvider>();
    _collision = context.read<CollisionProvider>();
    _visualization = context.read<RoadRushVisualizationProvider>();
    // One painter for the lifetime of the screen. It reads engine and collision
    // state when it paints and repaints whenever any of these providers notify
    // (game frames, collision updates, checkbox changes), so no widget tree is
    // rebuilt per frame and overlays change instantly, even while paused.
    _painter = RoadRushGamePainter(
      engine: _game.engine,
      collision: _collision,
      visualization: _visualization,
      repaint: Listenable.merge([_game, _collision, _visualization]),
    );
    _ticker = createTicker(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The side-by-side comparison mode belongs to the dashboard; Road Rush plays one algorithm.
      final vehicles = _game.engine.collisionVehicles;
      if (_collision.algorithm == CollisionAlgorithm.compare) {
        _collision.switchAlgorithm(CollisionAlgorithm.spatialGrid, vehicles);
      } else {
        _collision.update(vehicles);
        _collision.publishStatistics();
      }
      _keyboardFocus.requestFocus();
    });
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _lastTick).inMicroseconds / 1000000).clamp(0.0, .05).toDouble();
    _lastTick = elapsed;
    _game.tick(dt, _collision);
    if (_game.phase != RoadRushPhase.playing && _ticker.isActive) _ticker.stop();
  }

  void _begin() { _game.start(); _startTicker(); _refocus(); }
  void _resume() { _game.resume(); _startTicker(); _refocus(); }
  void _pause() {
    _game.pause();
    if (_ticker.isActive) _ticker.stop();
    _clearSteering();
    _collision.publishStatistics();
  }
  void _restart() {
    _game.restart();
    // Drop the previous run's result so no stale collision highlight or
    // statistic survives into the new run.
    _collision.reset();
    _collision.update(_game.engine.collisionVehicles);
    _collision.publishStatistics();
    _startTicker();
    _refocus();
  }
  void _startOrResume() {
    if (_game.phase == RoadRushPhase.ready) {
      _begin();
    } else if (_game.phase == RoadRushPhase.paused) {
      _resume();
    }
  }
  void _startTicker() { _lastTick = Duration.zero; if (!_ticker.isActive) _ticker.start(); }
  void _clearSteering() { _leftHeld = false; _rightHeld = false; _game.setSteering(left: false, right: false); }
  void _setSteering({bool? left, bool? right}) {
    if (left != null) _leftHeld = left;
    if (right != null) _rightHeld = right;
    _game.setSteering(left: _leftHeld, right: _rightHeld);
  }

  /// Sidebar widgets take keyboard focus when clicked; hand it back to the game
  /// so steering keys keep working after a checkbox or dropdown interaction.
  void _refocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _keyboardFocus.requestFocus(); });
    WidgetsBinding.instance.ensureVisualUpdate(); // a post-frame callback alone does not schedule a frame
  }

  /// Takes effect immediately and without touching game state: candidate
  /// generation is stateless and recomputed every frame, and both algorithms
  /// feed the same AABB test, so confirmed collisions are identical.
  void _changeAlgorithm(CollisionAlgorithm value) {
    _collision.switchAlgorithm(value, _game.engine.collisionVehicles);
    _refocus();
  }

  void _changeCellSize(double value) {
    _collision.setCellSize(value);
    _collision.update(_game.engine.collisionVehicles);
    _collision.publishStatistics();
  }

  void _changeOption(VisualizationOption option, bool enabled) {
    _visualization.setEnabled(option, enabled);
    _refocus();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    // Only act when the game itself holds focus, so arrows and Space still
    // operate a focused slider, checkbox, or button in the lab sidebar.
    if (!node.hasPrimaryFocus) return KeyEventResult.ignored;
    final isDown = event is KeyDownEvent;
    final isUp = event is KeyUpEvent;
    if (!isDown && !isUp) return KeyEventResult.ignored;
    final logicalKey = event.logicalKey;
    if (logicalKey == LogicalKeyboardKey.arrowLeft || logicalKey == LogicalKeyboardKey.keyA) {
      _setSteering(left: isDown);
      return KeyEventResult.handled;
    }
    if (logicalKey == LogicalKeyboardKey.arrowRight || logicalKey == LogicalKeyboardKey.keyD) {
      _setSteering(right: isDown);
      return KeyEventResult.handled;
    }
    if (isDown && logicalKey == LogicalKeyboardKey.space) {
      if (_game.phase == RoadRushPhase.playing) { _pause(); } else if (_game.phase == RoadRushPhase.paused) { _resume(); }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    if (_ticker.isActive) _ticker.stop();
    _clearSteering();
    // The ticker dies with this screen. Leaving the run in Playing would return
    // to a frozen game with no overlay, so park it as Paused (no notification
    // is sent: listeners are mid-teardown).
    _game.engine.pause();
    _ticker.dispose();
    _keyboardFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocus,
      onKeyEvent: _onKeyEvent,
      child: ArenaPage(
        title: 'Road Rush',
        subtitle: 'Drive through traffic, collect coins, and watch the collision algorithm work in real time.',
        child: LayoutBuilder(builder: (context, constraints) {
          final sideBySide = constraints.maxWidth >= _sideBySideBreakpoint;
          final labWidth = _labOpen ? RoadRushLabPanel.openWidth : RoadRushLabPanel.railWidth;
          final available = sideBySide ? constraints.maxWidth - labWidth - 14 : constraints.maxWidth;
          final viewportWidth = math.min(_maxGameWidth, available);
          final viewportHeight = (viewportWidth / .72).clamp(420.0, 620.0).toDouble();
          final gameColumn = SizedBox(
            width: viewportWidth,
            child: Column(children: [
              _Hud(game: _game, onPause: _pause, onResume: _resume),
              const SizedBox(height: 8),
              _gameView(viewportWidth, viewportHeight),
              const SizedBox(height: 9),
              _TouchControls(onLeft: () => _game.moveOneLane(-1), onRight: () => _game.moveOneLane(1), onSteer: _setSteering),
              const SizedBox(height: 5),
              const Text('ARROW KEYS / A D · SWIPE OR HOLD THE TOUCH CONTROLS', textAlign: TextAlign.center, style: TextStyle(color: arenaMuted, fontSize: 9, letterSpacing: .8)),
            ]),
          );
          final lab = RoadRushLabPanel(
            open: _labOpen,
            railWhenClosed: sideBySide,
            onToggleOpen: () => setState(() => _labOpen = !_labOpen),
            onStartResume: _startOrResume,
            onPause: _pause,
            onRestart: _restart,
            onAlgorithmChanged: _changeAlgorithm,
            onCellSizeChanged: _changeCellSize,
            onOptionChanged: _changeOption,
            onInteracted: _refocus,
          );
          return sideBySide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: labWidth, child: lab), const SizedBox(width: 14), Expanded(child: Center(child: gameColumn))])
              : Column(children: [Center(child: gameColumn), const SizedBox(height: 14), lab]);
        }),
      ),
    );
  }

  Widget _gameView(double viewWidth, double viewHeight) => ArenaCard(
    padding: EdgeInsets.zero,
    child: SizedBox(
      width: viewWidth,
      height: viewHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: LayoutBuilder(builder: (context, constraints) {
          final worldSize = Size(constraints.maxWidth, constraints.maxHeight);
          if (_lastWorldSize != worldSize) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _lastWorldSize == worldSize) return;
              _lastWorldSize = worldSize;
              _game.resize(worldSize.width, worldSize.height);
              _collision.update(_game.engine.collisionVehicles);
              _collision.publishStatistics();
            });
          }
          return GestureDetector(
            onHorizontalDragUpdate: (details) => _game.movePlayerBy(details.delta.dx * 1.35),
            child: Stack(fit: StackFit.expand, children: [
              RepaintBoundary(child: CustomPaint(painter: _painter)),
              Positioned.fill(child: _GameOverlay(game: _game, onPlay: _begin, onResume: _resume, onRestart: _restart, onMainMenu: _mainMenu)),
            ]),
          );
        }),
      ),
    ),
  );

  void _mainMenu() {
    _game.mainMenu();
    if (_ticker.isActive) _ticker.stop();
    context.read<NavigationProvider>().select(0);
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.game, required this.onPause, required this.onResume});
  final RoadRushGameProvider game; final VoidCallback onPause, onResume;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: game, builder: (context, _) => Wrap(
    spacing: 7, runSpacing: 6, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
      _HudValue(label: 'SCORE', value: '${game.score}', icon: Icons.stars_rounded, color: const Color(0xffffd66e)),
      _HudValue(label: 'COINS', value: '${game.coins}', icon: Icons.monetization_on_rounded, color: const Color(0xffffc849)),
      _HudValue(label: 'DISTANCE', value: '${game.distanceMeters.toStringAsFixed(0)} m', icon: Icons.route, color: arenaBlue),
      _HudValue(label: 'SPEED', value: '${game.speedKmh.toStringAsFixed(0)} km/h', icon: Icons.speed, color: const Color(0xff81d5ae)),
      IconButton.filledTonal(tooltip: game.phase == RoadRushPhase.paused ? 'Resume' : 'Pause', onPressed: game.phase == RoadRushPhase.playing ? onPause : game.phase == RoadRushPhase.paused ? onResume : null, icon: Icon(game.phase == RoadRushPhase.paused ? Icons.play_arrow : Icons.pause)),
    ],
  ));
}

class _HudValue extends StatelessWidget {
  const _HudValue({required this.label, required this.value, required this.icon, required this.color});
  final String label, value; final IconData icon; final Color color;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), decoration: BoxDecoration(color: arenaSurface, borderRadius: BorderRadius.circular(9)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 15, color: color), const SizedBox(width: 5), Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text(label, style: const TextStyle(color: arenaMuted, fontSize: 8, letterSpacing: .6)), Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11))])]));
}

class _TouchControls extends StatelessWidget {
  const _TouchControls({required this.onLeft, required this.onRight, required this.onSteer});
  final VoidCallback onLeft, onRight;
  final void Function({bool? left, bool? right}) onSteer;
  Widget _control({required IconData icon, required String label, required bool left, required VoidCallback onTap}) => Semantics(
    button: true, label: label,
    child: GestureDetector(
      onTap: onTap,
      onTapDown: (_) => onSteer(left: left, right: !left),
      onTapUp: (_) => onSteer(left: false, right: false),
      onTapCancel: () => onSteer(left: false, right: false),
      child: Container(height: 49, decoration: BoxDecoration(color: const Color(0xff17243a), borderRadius: BorderRadius.circular(11), border: Border.all(color: Colors.white12)), child: Center(child: Icon(icon, color: arenaBlue, size: 25))),
    ),
  );
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: _control(icon: Icons.arrow_left_rounded, label: 'Steer left', left: true, onTap: onLeft)),
    const SizedBox(width: 10),
    Expanded(child: _control(icon: Icons.arrow_right_rounded, label: 'Steer right', left: false, onTap: onRight)),
  ]);
}

class _GameOverlay extends StatelessWidget {
  const _GameOverlay({required this.game, required this.onPlay, required this.onResume, required this.onRestart, required this.onMainMenu});
  final RoadRushGameProvider game; final VoidCallback onPlay, onResume, onRestart, onMainMenu;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: game, builder: (context, _) {
    final phase = game.phase;
    if (phase == RoadRushPhase.playing) return const SizedBox.shrink();
    final crashed = phase == RoadRushPhase.gameOver;
    return ColoredBox(
      color: Colors.black.withValues(alpha: crashed ? .45 : .7),
      // On game over the card sits high so the colliding vehicles stay visible.
      child: Align(alignment: crashed ? const Alignment(0, -.8) : Alignment.center, child: Padding(padding: const EdgeInsets.all(15), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 330), child: ArenaCard(color: const Color(0xff101a2a), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(phase == RoadRushPhase.gameOver ? Icons.sports_score_rounded : Icons.directions_car_filled_rounded, color: phase == RoadRushPhase.gameOver ? const Color(0xffffbb62) : arenaBlue, size: 35),
        const SizedBox(height: 9),
        Text(phase == RoadRushPhase.ready ? 'ROAD RUSH' : phase == RoadRushPhase.paused ? 'PAUSED' : 'RACE OVER', style: const TextStyle(fontSize: 19, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(phase == RoadRushPhase.ready ? 'Dodge traffic. Grab coins. Beat your best.' : phase == RoadRushPhase.paused ? 'Take a breath, then get back on the road.' : 'Final score  ${game.score}   ·   ${game.coins} coins', textAlign: TextAlign.center, style: const TextStyle(color: arenaMuted, height: 1.45)),
        if (phase == RoadRushPhase.gameOver) Padding(padding: const EdgeInsets.only(top: 7), child: Text('Distance ${game.distanceMeters.toStringAsFixed(1)} m  ·  Best ${game.bestScore}', style: const TextStyle(color: arenaBlue, fontSize: 12))),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: phase == RoadRushPhase.ready ? onPlay : phase == RoadRushPhase.paused ? onResume : onRestart, icon: Icon(phase == RoadRushPhase.ready ? Icons.play_arrow : phase == RoadRushPhase.paused ? Icons.play_arrow : Icons.replay), label: Text(phase == RoadRushPhase.ready ? 'Play' : phase == RoadRushPhase.paused ? 'Resume' : 'Restart'))),
        if (phase == RoadRushPhase.gameOver) Padding(padding: const EdgeInsets.only(top: 7), child: SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: onMainMenu, icon: const Icon(Icons.home_outlined), label: const Text('Main Menu')))),
      ]))))),
    );
  });
}
