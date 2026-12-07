import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../algorithms/collision/collision_engine.dart';
import '../../algorithms/collision/collision_statistics.dart';
import '../../providers/collision_provider.dart';
import '../../providers/road_rush_game_provider.dart';
import '../../providers/road_rush_visualization_provider.dart';
import '../../simulation/models/road_rush_game_state.dart';
import '../../simulation/models/road_rush_visualization.dart';
import '../common/arena_components.dart';
import 'road_rush_debug_renderer.dart' show OverlayColors;

/// Compact control sidebar for Road Rush: algorithm choice, overlay checkboxes,
/// game controls, live statistics, and a color legend.
///
/// The panel only presents state and forwards user intent through callbacks; the
/// screen owns the game loop and applies the changes.
class RoadRushLabPanel extends StatelessWidget {
  const RoadRushLabPanel({
    super.key,
    required this.open,
    required this.railWhenClosed,
    required this.onToggleOpen,
    required this.onStartResume,
    required this.onPause,
    required this.onRestart,
    required this.onAlgorithmChanged,
    required this.onCellSizeChanged,
    required this.onOptionChanged,
    required this.onInteracted,
  });

  /// Width the parent should give the panel in each state.
  static const double openWidth = 268, railWidth = 52;

  final bool open;

  /// When closed, show a slim vertical rail (side layout) instead of a full-width bar (stacked layout).
  final bool railWhenClosed;
  final VoidCallback onToggleOpen, onStartResume, onPause, onRestart, onInteracted;
  final ValueChanged<CollisionAlgorithm> onAlgorithmChanged;
  final ValueChanged<double> onCellSizeChanged;
  final void Function(VisualizationOption option, bool enabled) onOptionChanged;

  @override
  Widget build(BuildContext context) {
    // Selectors keep this widget from rebuilding on every game frame.
    final algorithm = context.select<CollisionProvider, CollisionAlgorithm>((c) => c.algorithm);
    final cellSize = context.select<CollisionProvider, double>((c) => c.cellSize);
    final phase = context.select<RoadRushGameProvider, RoadRushPhase>((g) => g.phase);
    final options = context.watch<RoadRushVisualizationProvider>();
    final collision = context.read<CollisionProvider>();

    if (!open) return railWhenClosed ? _Rail(onTap: onToggleOpen) : _CollapsedBar(onTap: onToggleOpen);

    final gridActive = algorithm == CollisionAlgorithm.spatialGrid;
    return ArenaCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Material(
        type: MaterialType.transparency,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.tune_rounded, size: 16, color: arenaBlue),
            const SizedBox(width: 8),
            const Expanded(child: Text('ALGORITHM LAB', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3))),
            IconButton(
              tooltip: 'Hide Algorithm Lab',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              iconSize: 18,
              onPressed: onToggleOpen,
              icon: Icon(railWhenClosed ? Icons.chevron_left_rounded : Icons.expand_less_rounded),
            ),
          ]),
          const _Separator(),
          const SectionLabel('Algorithm'),
          const SizedBox(height: 8),
          DropdownButtonFormField<CollisionAlgorithm>(
            isExpanded: true,
            initialValue: gridActive ? CollisionAlgorithm.spatialGrid : CollisionAlgorithm.bruteForce,
            decoration: const InputDecoration(isDense: true, labelText: 'Collision Algorithm', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
            items: const [
              DropdownMenuItem(value: CollisionAlgorithm.bruteForce, child: Text('Brute Force', maxLines: 1, overflow: TextOverflow.ellipsis)),
              DropdownMenuItem(value: CollisionAlgorithm.spatialGrid, child: Text('Spatial Grid', maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (value) { if (value != null) onAlgorithmChanged(value); },
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('Grid cell size', style: TextStyle(color: gridActive ? arenaMuted : Colors.white30, fontSize: 11))),
            Text('${cellSize.round()} px', style: TextStyle(color: gridActive ? arenaBlue : Colors.white30, fontSize: 11)),
          ]),
          SizedBox(height: 26, child: SliderTheme(
            data: SliderTheme.of(context).copyWith(trackHeight: 2, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6), overlayShape: const RoundSliderOverlayShape(overlayRadius: 12)),
            child: Slider(
              value: cellSize, min: 24, max: 160, divisions: 34,
              activeColor: arenaBlue,
              onChanged: gridActive ? onCellSizeChanged : null,
              onChangeEnd: (_) => onInteracted(),
            ),
          )),
          const Text('Pairs are rebuilt every frame and both algorithms share one AABB test, so switching mid-run keeps the game state and collision outcomes unchanged.', style: TextStyle(color: arenaMuted, fontSize: 10, height: 1.4)),
          const _Separator(),
          const SectionLabel('Visualization options'),
          const SizedBox(height: 4),
          for (final option in VisualizationOption.values)
            _OptionRow(
              option: option,
              checked: options.isEnabled(option),
              available: options.isAvailable(option, algorithm),
              onChanged: (value) => onOptionChanged(option, value),
            ),
          if (!gridActive)
            const Padding(padding: EdgeInsets.only(top: 4), child: Text('Dimmed options need the Spatial Grid; their checkbox state is kept.', style: TextStyle(color: arenaMuted, fontSize: 10, height: 1.4))),
          const _Separator(),
          const SectionLabel('Game controls'),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: phase == RoadRushPhase.ready || phase == RoadRushPhase.paused ? onStartResume : null,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text('Start / Resume', maxLines: 1, overflow: TextOverflow.ellipsis),
            style: FilledButton.styleFrom(backgroundColor: arenaBlue, foregroundColor: const Color(0xff04121a), minimumSize: const Size(0, 34), padding: const EdgeInsets.symmetric(horizontal: 10), textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
          )),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: phase == RoadRushPhase.playing ? onPause : null,
              icon: const Icon(Icons.pause_rounded, size: 16),
              label: const Text('Pause', maxLines: 1, overflow: TextOverflow.ellipsis),
              style: _outlined,
            )),
            const SizedBox(width: 6),
            Expanded(child: OutlinedButton.icon(
              onPressed: onRestart,
              icon: const Icon(Icons.replay_rounded, size: 16),
              label: const Text('Restart Game', maxLines: 1, overflow: TextOverflow.ellipsis),
              style: _outlined,
            )),
          ]),
          if (options.isEnabled(VisualizationOption.statistics)) ...[
            const _Separator(),
            const SectionLabel('Live statistics'),
            const SizedBox(height: 6),
            ValueListenableBuilder<CollisionStatsSnapshot>(
              valueListenable: collision.statistics,
              builder: (context, s, _) => _Statistics(snapshot: s, gridActive: gridActive),
            ),
          ],
          const _Separator(),
          const SectionLabel('Legend'),
          const SizedBox(height: 6),
          const Wrap(spacing: 12, runSpacing: 5, children: [
            _LegendItem('Player AABB', OverlayColors.playerBox),
            _LegendItem('Traffic AABB', OverlayColors.trafficBox),
            _LegendItem('Candidate pair', OverlayColors.candidateLine),
            _LegendItem('Actual collision', OverlayColors.collision),
            _LegendItem('Grid line', OverlayColors.gridSolid),
            _LegendItem('Queried cell', OverlayColors.queriedEdge),
            _LegendItem('Occupied cell', OverlayColors.occupiedEdge),
            _LegendItem('Detection zone', OverlayColors.detectionZone),
          ]),
        ]),
      ),
    );
  }

  static final ButtonStyle _outlined = OutlinedButton.styleFrom(
    minimumSize: const Size(0, 34),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    textStyle: const TextStyle(fontSize: 11.5),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

class _Separator extends StatelessWidget {
  const _Separator();
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.symmetric(vertical: 11), child: Divider(height: 1, thickness: 1, color: Colors.white10));
}

Color _swatchFor(VisualizationOption option) => switch (option) {
  VisualizationOption.boundingBoxes => OverlayColors.playerBox,
  VisualizationOption.candidatePairLines => OverlayColors.candidateLine,
  VisualizationOption.spatialGrid => OverlayColors.gridSolid,
  VisualizationOption.occupiedCells => OverlayColors.occupiedEdge,
  VisualizationOption.queriedCells => OverlayColors.queriedEdge,
  VisualizationOption.collisionHighlights => OverlayColors.collision,
  VisualizationOption.detectionZones => OverlayColors.detectionZone,
  VisualizationOption.statistics => arenaBlue,
};

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option, required this.checked, required this.available, required this.onChanged});
  final VisualizationOption option;
  final bool checked, available;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: available ? option.description : '${option.description}\nSpatial Grid only',
    waitDuration: const Duration(milliseconds: 600),
    child: InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: available ? () => onChanged(!checked) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(children: [
          SizedBox(width: 26, height: 26, child: Checkbox(
            key: ValueKey('viz-checkbox-${option.name}'),
            value: checked,
            onChanged: available ? (value) => onChanged(value ?? false) : null,
            activeColor: arenaBlue,
            checkColor: const Color(0xff04121a),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          )),
          const SizedBox(width: 4),
          Container(width: 8, height: 8, decoration: BoxDecoration(color: _swatchFor(option).withValues(alpha: available ? 1.0 : .35), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Expanded(child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: available ? const Color(0xffe3eaf8) : Colors.white38))),
          if (!available) const Icon(Icons.grid_off_rounded, size: 13, color: Colors.white30),
        ]),
      ),
    ),
  );
}

class _Statistics extends StatelessWidget {
  const _Statistics({required this.snapshot, required this.gridActive});
  final CollisionStatsSnapshot snapshot;
  final bool gridActive;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _StatRow('Active Vehicles', '${s.activeVehicles}'),
      _StatRow('Candidate Pairs', '${s.candidatePairs}'),
      _StatRow('AABB Checks', '${s.aabbChecks}'),
      _StatRow('Actual Collisions', '${s.actualCollisions}', note: 'total ${s.collisionEvents}'),
      _StatRow('Active Grid Cells', gridActive ? '${s.occupiedCells}' : 'n/a', note: gridActive ? '${s.queriedCells} shared' : null),
      _StatRow('Algorithm Execution Time', s.framesSampled == 0 ? '—' : '${s.averageMicros.toStringAsFixed(1)} µs'),
      const SizedBox(height: 4),
      Text(
        s.framesSampled == 0 ? 'Start the game to collect measurements.' : 'Time: mean over the last ${s.framesSampled} frames (peak ${s.maxMicros.toStringAsFixed(1)} µs), candidate generation plus AABB checks only.',
        style: const TextStyle(color: arenaMuted, fontSize: 10, height: 1.4),
      ),
    ]);
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value, {this.note});
  final String label, value;
  final String? note;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.5),
    child: Row(children: [
      Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: arenaMuted, fontSize: 11))),
      const SizedBox(width: 6),
      Text(value, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
      if (note != null) Padding(padding: const EdgeInsets.only(left: 5), child: Text('($note)', maxLines: 1, style: const TextStyle(color: arenaMuted, fontSize: 9.5))),
    ]),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 11, height: 11, decoration: BoxDecoration(color: color.withValues(alpha: .28), border: Border.all(color: color, width: 1.4), borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: arenaMuted, fontSize: 10)),
  ]);
}

class _Rail extends StatelessWidget {
  const _Rail({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ArenaCard(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
    child: Material(
      type: MaterialType.transparency,
      child: Align(alignment: Alignment.topCenter, heightFactor: 1, child: IconButton(
        tooltip: 'Show Algorithm Lab',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        onPressed: onTap,
        icon: const Icon(Icons.tune_rounded, color: arenaBlue),
      )),
    ),
  );
}

class _CollapsedBar extends StatelessWidget {
  const _CollapsedBar({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ArenaCard(
    padding: EdgeInsets.zero,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: const Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: Row(children: [
          Icon(Icons.tune_rounded, size: 16, color: arenaBlue),
          SizedBox(width: 8),
          Expanded(child: Text('ALGORITHM LAB', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3))),
          Icon(Icons.expand_more_rounded, color: arenaMuted),
        ])),
      ),
    ),
  );
}
