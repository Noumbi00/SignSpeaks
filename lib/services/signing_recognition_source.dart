import 'dart:async';
import 'dart:math';

import '../core/app_constants.dart';

/// A single prediction frame from the recognition pipeline (demo or future ML).
class SignPrediction {
  const SignPrediction({required this.label, required this.confidence});

  final String label;
  final double confidence;
}

/// Pluggable recognition source — swap in TFLite / MediaPipe later without
/// rewriting the whole [SigningModeScreen].
abstract class RecognitionSource {
  Stream<SignPrediction> get predictions;

  Future<void> start();

  Future<void> stop();
}

/// MVP demo: emits plausible labels on a timer (no camera ML required).
class DemoRecognitionSource implements RecognitionSource {
  DemoRecognitionSource({Random? random}) : _random = random ?? Random();

  final Random _random;
  final _controller = StreamController<SignPrediction>.broadcast();

  static const _labels = <String>[
    'HELLO',
    'THANK_YOU',
    'PLEASE',
    'HELP',
  ];

  Timer? _timer;

  @override
  Stream<SignPrediction> get predictions => _controller.stream;

  @override
  Future<void> start() async {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: SigningConstants.demoTickMs),
      (_) => _emit(),
    );
    _emit();
  }

  void _emit() {
    final label = _labels[_random.nextInt(_labels.length)];
    final confidence = 0.55 + _random.nextDouble() * 0.44;
    if (!_controller.isClosed) {
      _controller.add(SignPrediction(label: label, confidence: confidence));
    }
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }
}

/// Majority vote over the last [window] labels to reduce UI flicker.
class MajorityVoteBuffer {
  MajorityVoteBuffer({this.window = SigningConstants.majorityWindowSize});

  final int window;
  final List<String> _buf = [];

  void push(String label) {
    _buf.add(label);
    while (_buf.length > window) {
      _buf.removeAt(0);
    }
  }

  void clear() => _buf.clear();

  /// Stabilized label; empty if no samples yet.
  ///
  /// Tie-break: among labels with the same top count, prefer the **most recent**
  /// occurrence (scans from newest → oldest).
  String stabilizedLabel() {
    if (_buf.isEmpty) return '';
    final counts = <String, int>{};
    for (final l in _buf) {
      counts[l] = (counts[l] ?? 0) + 1;
    }
    var maxCount = 0;
    for (final c in counts.values) {
      if (c > maxCount) maxCount = c;
    }
    for (var i = _buf.length - 1; i >= 0; i--) {
      final l = _buf[i];
      if ((counts[l] ?? 0) == maxCount) return l;
    }
    return _buf.last;
  }
}
