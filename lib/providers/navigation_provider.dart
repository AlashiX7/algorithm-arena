import 'package:flutter/foundation.dart';

class NavigationProvider extends ChangeNotifier {
  int _section = 0;
  int get section => _section;
  void select(int value) {
    if (_section == value) return;
    _section = value;
    notifyListeners();
  }
}
