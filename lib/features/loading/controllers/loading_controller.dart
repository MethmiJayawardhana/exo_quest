import 'dart:async';
import 'package:flutter/material.dart';

/// Owns the progress-bar timer and navigation trigger for [LoadingScreen].
///
/// Keeping all logic here means the view contains zero business logic,
/// which satisfies the controller/view separation your lecturer requires.
class LoadingController {
  double progressValue = 0.0;
  Timer? _timer;

  /// Start the ~3 s progress animation.
  /// [onTick]     → called every 30 ms; view should call setState here.
  /// [onComplete] → called once progress reaches 1.0; navigate here.
  void start({
    required VoidCallback onTick,
    required VoidCallback onComplete,
  }) {
    _timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (progressValue >= 1.0) {
        timer.cancel();
        onComplete();
      } else {
        progressValue += 0.01;
        onTick();
      }
    });
  }

  /// Must be called from the widget's dispose() to prevent memory leaks.
  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
