import 'package:flutter/foundation.dart';

class VisualizationProvider extends ChangeNotifier {
  double _speed = 1;
  double get speed => _speed;
  void setSpeed(double value) {
    if (_speed == value) return;
    _speed = value;
    notifyListeners();
  }
}
