import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../algorithms/collision/aabb.dart';
import '../../algorithms/collision/collision_engine.dart';
import '../../algorithms/collision/collision_result.dart';
import '../../providers/road_rush_visualization_provider.dart';
import '../../simulation/engine/road_rush_game_engine.dart';
import '../../simulation/models/road_rush_visualization.dart';

/// Colors shared by the overlays and the legend in the Algorithm Lab sidebar.
abstract final class OverlayColors {
  static const playerBox = Color(0xff3b9cff);
  static const trafficBox = Color(0xff3ddc84);
  static const candidateLine = Color(0xb3ffd23f);
  static const collision = Color(0xffff3b4d);
  static const collisionFill = Color(0x55ff3b4d);
  static const gridLine = Color(0x558f6bff);
  static const gridSolid = Color(0xff8f6bff); // legend / checkbox swatch for the translucent grid line
  static const queriedFill = Color(0x3329d3ff);
  static const queriedEdge = Color(0xff29d3ff);
  static const occupiedFill = Color(0x40ff9f1c);
  static const occupiedEdge = Color(0xb3ff9f1c);
  static const detectionZone = Color(0xe65eead4);
}

/// How many primitives each overlay drew in the latest frame. Written during
/// painting and read by tests and diagnostics; it holds counters only.
class DebugFrameStats {
  int boundingBoxes = 0, candidateLines = 0, gridLines = 0, occupiedCells = 0, queriedCells = 0, collisionHighlights = 0, detectionZones = 0;
  int get total => boundingBoxes + candidateLines + gridLines + occupiedCells + queriedCells + collisionHighlights + detectionZones;
  void clear() {
    boundingBoxes = 0; candidateLines = 0; gridLines = 0; occupiedCells = 0; queriedCells = 0; collisionHighlights = 0; detectionZones = 0;
  }
}

/// Draws the Algorithm Lab overlays from data the collision system has already
/// produced. It never runs candidate generation or AABB tests itself, and it
/// holds no state that can change a collision outcome.
///
/// Drawing is split in two so that the grid and cell highlights sit beneath the
/// cars while boxes, pair lines, and collision highlights sit on top.
class RoadRushDebugRenderer {
  final DebugFrameStats lastFrame = DebugFrameStats();
  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Set<int> _participants = <int>{}; // reused every frame

  /// Grid, cell highlights, and detection zones. Resets the frame counters.
  void paintUnderlay(Canvas canvas, Size size, {required RoadRushVisualizationProvider options, required CollisionAlgorithm algorithm, required CollisionResult? result}) {
    lastFrame.clear();
    if (result == null || !result.usesGrid) return; // all of these are Spatial Grid data
    final cell = result.cellSize!;

    if (options.isVisible(VisualizationOption.occupiedCells, algorithm)) {
      _fill.color = OverlayColors.occupiedFill;
      _stroke..color = OverlayColors.occupiedEdge..strokeWidth = 1;
      for (final c in result.cells.keys) {
        final rect = Rect.fromLTWH(c.column * cell, c.row * cell, cell, cell);
        canvas.drawRect(rect, _fill);
        canvas.drawRect(rect.deflate(.5), _stroke);
        lastFrame.occupiedCells++;
      }
    }
    if (options.isVisible(VisualizationOption.queriedCells, algorithm)) {
      _fill.color = OverlayColors.queriedFill;
      _stroke..color = OverlayColors.queriedEdge..strokeWidth = 2;
      for (final c in result.queriedCells) {
        final rect = Rect.fromLTWH(c.column * cell, c.row * cell, cell, cell);
        canvas.drawRect(rect, _fill);
        canvas.drawRect(rect.deflate(1), _stroke);
        lastFrame.queriedCells++;
      }
    }
    if (options.isVisible(VisualizationOption.spatialGrid, algorithm)) {
      _stroke..color = OverlayColors.gridLine..strokeWidth = .8;
      // Same coordinate system as the engine: world origin is the top-left of
      // the game view, and cell (c, r) spans [c*cell, (c+1)*cell) x [r*cell, (r+1)*cell).
      for (var x = 0.0; x <= size.width; x += cell) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), _stroke);
        lastFrame.gridLines++;
      }
      for (var y = 0.0; y <= size.height; y += cell) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), _stroke);
        lastFrame.gridLines++;
      }
    }
    if (options.isVisible(VisualizationOption.detectionZones, algorithm)) {
      // The zone of a vehicle is the block of cells the algorithm registered it
      // in, i.e. the only region where it can be paired with another vehicle.
      _stroke..color = OverlayColors.detectionZone..strokeWidth = 1.2;
      for (final footprint in result.footprints.values) {
        final rect = Rect.fromLTWH(footprint.minColumn * cell, footprint.minRow * cell, footprint.columnCount * cell, footprint.rowCount * cell);
        _dashedRect(canvas, rect.deflate(1.5), _stroke);
        lastFrame.detectionZones++;
      }
    }
  }

  /// Candidate lines, exact AABBs, and collision highlights. [bounds] must be
  /// the same map that was passed to the algorithm that produced [result].
  void paintOverlay(Canvas canvas, {required RoadRushVisualizationProvider options, required CollisionAlgorithm algorithm, required CollisionResult? result, required Map<int, Aabb> bounds}) {
    if (result == null) return;
    final showLines = options.isVisible(VisualizationOption.candidatePairLines, algorithm);
    final showBoxes = options.isVisible(VisualizationOption.boundingBoxes, algorithm);
    final showHits = options.isVisible(VisualizationOption.collisionHighlights, algorithm);

    if (showLines) {
      _stroke..color = OverlayColors.candidateLine..strokeWidth = 1;
      for (final pair in result.candidates) {
        final a = bounds[pair.lowId], b = bounds[pair.highId];
        if (a == null || b == null) continue;
        canvas.drawLine(Offset(a.centerX, a.centerY), Offset(b.centerX, b.centerY), _stroke);
        lastFrame.candidateLines++;
      }
    }

    _participants.clear();
    if (showBoxes || showHits) {
      for (final pair in result.confirmed) {
        _participants..add(pair.lowId)..add(pair.highId);
      }
    }

    if (showBoxes) {
      for (final entry in bounds.entries) {
        final box = entry.value;
        final hit = _participants.contains(entry.key);
        _stroke
          ..color = hit ? OverlayColors.collision : entry.key == RoadRushGameEngine.playerId ? OverlayColors.playerBox : OverlayColors.trafficBox
          ..strokeWidth = hit ? 2 : 1.4;
        canvas.drawRect(Rect.fromLTWH(box.left, box.top, box.width, box.height), _stroke);
        lastFrame.boundingBoxes++;
      }
    }

    if (showHits && result.confirmed.isNotEmpty) {
      _stroke..color = OverlayColors.collision..strokeWidth = 2.5;
      for (final pair in result.confirmed) {
        final a = bounds[pair.lowId], b = bounds[pair.highId];
        if (a != null && b != null) canvas.drawLine(Offset(a.centerX, a.centerY), Offset(b.centerX, b.centerY), _stroke);
      }
      _fill.color = OverlayColors.collisionFill;
      for (final id in _participants) {
        final box = bounds[id];
        if (box == null) continue;
        final rect = Rect.fromLTWH(box.left, box.top, box.width, box.height).inflate(3);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), _fill);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), _stroke);
        lastFrame.collisionHighlights++;
      }
    }
  }

  static const _dash = 5.0, _gap = 4.0;
  void _dashedRect(Canvas canvas, Rect r, Paint paint) {
    for (var x = r.left; x < r.right; x += _dash + _gap) {
      final end = math.min(x + _dash, r.right);
      canvas.drawLine(Offset(x, r.top), Offset(end, r.top), paint);
      canvas.drawLine(Offset(x, r.bottom), Offset(end, r.bottom), paint);
    }
    for (var y = r.top; y < r.bottom; y += _dash + _gap) {
      final end = math.min(y + _dash, r.bottom);
      canvas.drawLine(Offset(r.left, y), Offset(r.left, end), paint);
      canvas.drawLine(Offset(r.right, y), Offset(r.right, end), paint);
    }
  }
}
