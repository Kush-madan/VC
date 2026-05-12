import 'package:flutter/material.dart';

class ConnectivityService extends ChangeNotifier {
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  // Toggle used to demo offline mode (replaces real connectivity_plus in this build)
  void toggle() {
    _isOnline = !_isOnline;
    notifyListeners();
  }

  void setOnline(bool value) {
    if (_isOnline == value) return;
    _isOnline = value;
    notifyListeners();
  }
}
