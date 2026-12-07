import 'package:flutter/foundation.dart';
import '../algorithms/models/algorithm_result.dart';
import '../algorithms/models/algorithm_step.dart';
import '../algorithms/sorting/merge_sort.dart';
import '../algorithms/sorting/simple_sorts.dart';

class SortingProvider extends ChangeNotifier {
  List<int> input = [8, 3, 12, 5, 1, 10, 6];
  AlgorithmResult<List<int>>? result;
  List<AlgorithmStep> _steps = const [];
  int currentStep = -1;
  bool playing = false;
  SortingAlgorithm algorithm = SortingAlgorithm.merge;
  bool get complete => _steps.isNotEmpty && currentStep >= _steps.length - 1;
  AlgorithmStep? get step => currentStep >= 0 && currentStep < _steps.length ? _steps[currentStep] : null;
  List<int> get displayed => step?.values ?? input;

  void configure(List<int> values) { input = List.of(values); reset(); }
  void selectAlgorithm(SortingAlgorithm value) { if (algorithm == value) return; algorithm = value; reset(); }
  void run() {
    result = algorithm == SortingAlgorithm.merge ? const MergeSort().run(input) : const SimpleSorts().run(input, algorithm);
    _steps = result!.steps; currentStep = -1; playing = false; notifyListeners();
  }
  void next() { if (currentStep + 1 < _steps.length) { currentStep++; notifyListeners(); } }
  Future<void> play(double speed) async {
    if (playing || complete || _steps.isEmpty) return;
    playing = true; notifyListeners();
    while (playing && !complete) {
      await Future<void>.delayed(Duration(milliseconds: (650 / speed).round()));
      if (!playing || complete) break;
      next();
    }
    playing = false; notifyListeners();
  }
  void pause() { if (!playing) return; playing = false; notifyListeners(); }
  void reset() { playing = false; result = null; _steps = const []; currentStep = -1; notifyListeners(); }
}
