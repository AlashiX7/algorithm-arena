import 'package:flutter/material.dart';
import '../../providers/collision_provider.dart';
import '../../providers/road_rush_visualization_provider.dart';
import '../../simulation/engine/road_rush_game_engine.dart';
import '../../simulation/models/road_rush_game_state.dart';
import '../../simulation/models/vehicle.dart';
import 'road_rush_debug_renderer.dart';

/// Paints the road, traffic, coins, and (via [RoadRushDebugRenderer]) the
/// Algorithm Lab overlays.
///
/// The painter is created once and reads the engine and collision provider at
/// paint time. It repaints when [repaint] fires, so frames and checkbox
/// changes redraw the canvas without rebuilding any widgets.
class RoadRushGamePainter extends CustomPainter {
  RoadRushGamePainter({required this.engine, required this.collision, required this.visualization, RoadRushDebugRenderer? debugRenderer, super.repaint})
      : debugRenderer = debugRenderer ?? RoadRushDebugRenderer();

  final RoadRushGameEngine engine;
  final CollisionProvider collision;
  final RoadRushVisualizationProvider visualization;
  final RoadRushDebugRenderer debugRenderer;

  static const _trafficColors = [Color(0xffef6876), Color(0xffffa64d), Color(0xff61c893), Color(0xffad82ff), Color(0xffe1d9c8), Color(0xff72a9f5), Color(0xfff07bc3), Color(0xffe7cb5c)];

  // Reused paints: nothing in the per-frame path allocates a Paint.
  static final Paint _background = Paint()..color = const Color(0xff10221c);
  static final Paint _roadPaint = Paint()..color = const Color(0xff292f38);
  static final Paint _shoulder = Paint()..color = const Color(0xff59625d)..strokeWidth = 3;
  static final Paint _edge = Paint()..color = const Color(0xffe0bd64)..strokeWidth = 1.5;
  static final Paint _lane = Paint()..color = const Color(0x47ffffff)..strokeWidth = 1.2;
  static final Paint _shadow = Paint()..color = const Color(0x6b000000);
  static final Paint _wheel = Paint()..color = const Color(0xff11151c);
  static final Paint _glass = Paint()..color = const Color(0xff18293b);
  static final Paint _headlight = Paint()..color = const Color(0xfffff1b1);
  static final Paint _glow = Paint()..color = const Color(0x1f35c7f4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
  static final Paint _coinHalo = Paint()..color = const Color(0x33ffcb4d);
  static final Paint _coinBody = Paint()..color = const Color(0xffffca45);
  static final Paint _coinInner = Paint()..color = const Color(0xff8e5a1f);
  static final Paint _coinShine = Paint()..color = const Color(0xffffe8a0);
  final Paint _body = Paint();
  final Paint _roof = Paint();
  final Paint _burst = Paint();

  TextPainter? _label;
  double _labelWidth = -1;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _background);
    final roadWidth = size.width * .82;
    final roadLeft = (size.width - roadWidth) / 2;
    canvas.drawRect(Rect.fromLTWH(roadLeft, 0, roadWidth, size.height), _roadPaint);
    canvas.drawLine(Offset(roadLeft + 3, 0), Offset(roadLeft + 3, size.height), _shoulder);
    canvas.drawLine(Offset(roadLeft + roadWidth - 3, 0), Offset(roadLeft + roadWidth - 3, size.height), _shoulder);
    canvas.drawLine(Offset(roadLeft + 7, 0), Offset(roadLeft + 7, size.height), _edge);
    canvas.drawLine(Offset(roadLeft + roadWidth - 7, 0), Offset(roadLeft + roadWidth - 7, size.height), _edge);
    final roadOffset = engine.roadOffset;
    for (var lane = 1; lane < RoadRushGameEngine.laneCount; lane++) {
      final x = roadLeft + roadWidth * lane / RoadRushGameEngine.laneCount;
      for (var y = roadOffset - 72; y < size.height; y += 72) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 34), _lane);
      }
    }

    final algorithm = collision.algorithm;
    final result = collision.selectedResult;
    debugRenderer.paintUnderlay(canvas, size, options: visualization, algorithm: algorithm, result: result);

    for (final car in engine.traffic) {
      _drawCar(canvas, car, playerCar: false);
    }
    for (final coin in engine.collectibles) {
      _drawCoin(canvas, coin);
    }
    for (final burst in engine.coinBursts) {
      _drawBurst(canvas, burst);
    }
    _drawCar(canvas, engine.player, playerCar: true);

    debugRenderer.paintOverlay(canvas, options: visualization, algorithm: algorithm, result: result, bounds: collision.lastBounds);

    final label = _labelFor(roadWidth - 20);
    label.paint(canvas, Offset(roadLeft + 10, 8));
  }

  TextPainter _labelFor(double maxWidth) {
    if (_label == null || _labelWidth != maxWidth) {
      _label = TextPainter(
        text: const TextSpan(text: 'ROAD RUSH  ·  AABB COLLISION FIELD', style: TextStyle(color: Colors.white38, fontSize: 8, letterSpacing: 1)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      _labelWidth = maxWidth;
    }
    return _label!;
  }

  void _drawCar(Canvas canvas, Vehicle car, {required bool playerCar}) {
    final body = Rect.fromLTWH(car.x, car.y, car.width, car.height);
    final color = playerCar ? const Color(0xff36c9ff) : _trafficColors[(car.colorIndex - 1).abs() % _trafficColors.length];
    canvas.drawRRect(RRect.fromRectAndRadius(body.shift(const Offset(1, 3)), const Radius.circular(7)), _shadow);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left - 2, body.top + 8, 4, 11), const Radius.circular(2)), _wheel);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.right - 2, body.top + 8, 4, 11), const Radius.circular(2)), _wheel);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left - 2, body.bottom - 19, 4, 11), const Radius.circular(2)), _wheel);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.right - 2, body.bottom - 19, 4, 11), const Radius.circular(2)), _wheel);
    _body.color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(7)), _body);
    final glassY = playerCar ? body.top + 8 : body.top + 16;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left + 4, glassY, body.width - 8, body.height * .32), const Radius.circular(4)), _glass);
    final roofY = playerCar ? body.top + body.height * .48 : body.top + body.height * .54;
    _roof.color = color.withValues(alpha: .7);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left + 5, roofY, body.width - 10, body.height * .18), const Radius.circular(3)), _roof);
    final lightY = playerCar ? body.top + 2 : body.bottom - 5;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left + 4, lightY, 5, 3), const Radius.circular(1)), _headlight);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.right - 9, lightY, 5, 3), const Radius.circular(1)), _headlight);
    if (playerCar) {
      canvas.drawRRect(RRect.fromRectAndRadius(body.inflate(4), const Radius.circular(9)), _glow);
    }
  }

  void _drawCoin(Canvas canvas, RoadRushCoin coin) {
    final center = Offset(coin.x + coin.size / 2, coin.y + coin.size / 2);
    canvas.drawCircle(center, coin.size * .62, _coinHalo);
    canvas.drawCircle(center, coin.size * .42, _coinBody);
    canvas.drawCircle(center, coin.size * .25, _coinInner);
    canvas.drawCircle(center, coin.size * .13, _coinShine);
  }

  void _drawBurst(Canvas canvas, CoinBurst burst) {
    final progress = (burst.remaining / .48).clamp(0.0, 1.0).toDouble();
    _burst.color = const Color(0xffffdf73).withValues(alpha: progress);
    canvas.drawCircle(Offset(burst.x, burst.y), 6 + (1 - progress) * 13, _burst);
  }

  /// Everything dynamic is read from the engine and providers at paint time and
  /// reported through [repaint]; only a change of source objects needs a repaint.
  @override
  bool shouldRepaint(covariant RoadRushGamePainter old) =>
      old.engine != engine || old.collision != collision || old.visualization != visualization || old.debugRenderer != debugRenderer;
}
