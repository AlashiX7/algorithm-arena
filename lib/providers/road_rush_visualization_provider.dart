import 'package:flutter/foundation.dart';
import '../algorithms/collision/collision_engine.dart';
import '../simulation/models/road_rush_visualization.dart';

/// Holds the Algorithm Lab checkbox state. The painter listens to it directly,
/// so toggling an option repaints the game immediately, even while paused.
/// Changing it never touches the game engine or collision results.
class RoadRushVisualizationProvider extends ChangeNotifier {
  RoadRushVisualizationProvider({Iterable<VisualizationOption>? enabled}) : _settings = RoadRushVisualizationSettings(enabled: enabled);

  final RoadRushVisualizationSettings _settings;

  bool isEnabled(VisualizationOption option) => _settings.isEnabled(option);
  bool isAvailable(VisualizationOption option, CollisionAlgorithm algorithm) => _settings.isAvailable(option, algorithm);
  bool isVisible(VisualizationOption option, CollisionAlgorithm algorithm) => _settings.isVisible(option, algorithm);

  void setEnabled(VisualizationOption option, bool value) {
    if (_settings.set(option, value)) notifyListeners();
  }

  void toggle(VisualizationOption option) => setEnabled(option, !isEnabled(option));

  /// Turns every overlay off (statistics included); used to verify that
  /// gameplay is unaffected by visualization.
  void disableAll() {
    var changed = false;
    for (final option in VisualizationOption.values) {
      changed = _settings.set(option, false) || changed;
    }
    if (changed) notifyListeners();
  }
}
