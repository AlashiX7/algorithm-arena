import 'package:flutter/foundation.dart';
import '../algorithms/models/algorithm_result.dart';
import '../algorithms/models/algorithm_step.dart';
import '../algorithms/searching/binary_search.dart';
import '../algorithms/searching/linear_search.dart';

class SearchProvider extends ChangeNotifier {
  List<int> input = [12, 5, 23, 8, 16, 3, 19];
  int target = 16;
  String algorithm = 'Linear Search';
  AlgorithmResult<int>? result;
  List<AlgorithmStep> _steps = const [];
  int currentStep = -1;
  String? error;
  bool playing = false;
  bool get complete => _steps.isNotEmpty && currentStep >= _steps.length - 1;
  AlgorithmStep? get step => currentStep >= 0 && currentStep < _steps.length ? _steps[currentStep] : null;

  void configure({List<int>? values, int? searchTarget, String? selected}) {
    input = values ?? input; target = searchTarget ?? target; algorithm = selected ?? algorithm; reset();
  }
  void run() {
    try {
      result = algorithm == 'Linear Search' ? const LinearSearch().run(input, target) : const BinarySearch().run(input, target);
      _steps = result!.steps; currentStep = -1; error = null;
    } on ArgumentError catch (e) { error = e.message.toString(); result = null; _steps = const []; currentStep = -1; }
    notifyListeners();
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
  void reset() { playing = false; result = null; _steps = const []; currentStep = -1; error = null; notifyListeners(); }
}
