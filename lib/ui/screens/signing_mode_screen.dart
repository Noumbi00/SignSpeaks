import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/app_constants.dart';
import '../../core/app_theme.dart';
import '../../data/sign_sentence.dart';
import '../../providers/app_settings_provider.dart';
import '../../services/signing_recognition_source.dart';
import '../../services/tts_service.dart';

/// Deaf → hearing path: camera preview + (demo) recognition + auto TTS.
class SigningModeScreen extends StatefulWidget {
  const SigningModeScreen({super.key});

  @override
  State<SigningModeScreen> createState() => _SigningModeScreenState();
}

class _SigningModeScreenState extends State<SigningModeScreen> {
  CameraController? _camera;
  bool _cameraDenied = false;
  bool _demoMode = true;

  DemoRecognitionSource? _demoSource;
  StreamSubscription<SignPrediction>? _predSub;

  final MajorityVoteBuffer _vote = MajorityVoteBuffer();

  String _lastRawLabel = '';
  double _lastConfidence = 0;
  String _stabilized = '';

  TtsService? _tts;
  bool _ttsCompletionHooked = false;

  String? _ttsPrevStabilized;
  final List<String> _ttsPendingIds = [];
  Timer? _ttsDebounce;
  DateTime? _lastTtsAt;
  String _lastTtsSentence = '';
  bool _isSpeaking = false;
  String _lastSpokenDisplay = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tts ??= context.read<TtsService>();
    if (!_ttsCompletionHooked) {
      _tts!.setUtteranceCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _ttsCompletionHooked = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _initCamera();
    _startOrStopDemo();
  }

  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      if (!mounted) return;
      setState(() => _cameraDenied = true);
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final cam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } catch (_) {
      if (!mounted) return;
      setState(() => _cameraDenied = true);
    }
  }

  void _startOrStopDemo() {
    if (_demoMode) {
      final oldSub = _predSub;
      _predSub = null;
      if (oldSub != null) unawaited(oldSub.cancel());

      final oldSrc = _demoSource;
      _demoSource = null;
      if (oldSrc != null) unawaited(oldSrc.dispose());

      _vote.clear();
      _ttsPrevStabilized = null;
      _ttsPendingIds.clear();
      _demoSource = DemoRecognitionSource();
      _predSub = _demoSource!.predictions.listen((p) {
        if (!mounted) return;
        setState(() {
          _lastRawLabel = p.label;
          _lastConfidence = p.confidence;
          _vote.push(p.label);
          _stabilized = _vote.stabilizedLabel();
        });
        _onStabilizedForAutoTts(_stabilized);
      });
      unawaited(_demoSource!.start());
    } else {
      final sub = _predSub;
      _predSub = null;
      if (sub != null) unawaited(sub.cancel());
      final src = _demoSource;
      _demoSource = null;
      if (src != null) unawaited(src.dispose());
      _vote.clear();
      _ttsDebounce?.cancel();
      _ttsDebounce = null;
      _ttsPendingIds.clear();
      _ttsPrevStabilized = null;
      if (!mounted) return;
      setState(() {
        _lastRawLabel = '';
        _lastConfidence = 0;
        _stabilized = '';
      });
    }
  }

  void _onStabilizedForAutoTts(String stabilized) {
    if (!_demoMode) return;
    if (stabilized == _ttsPrevStabilized) return;
    _ttsPrevStabilized = stabilized;
    if (stabilized.isEmpty) return;
    if (!SigningConstants.mvpSignIds.contains(stabilized)) return;
    _ttsPendingIds.add(stabilized);
    _armTtsDebounce();
  }

  void _armTtsDebounce() {
    _ttsDebounce?.cancel();
    _ttsDebounce = Timer(
      const Duration(milliseconds: SigningConstants.autoTtsDebounceMs),
      _flushTts,
    );
  }

  Future<void> _flushTts() async {
    if (!mounted || _ttsPendingIds.isEmpty) return;
    final settings = context.read<AppSettingsProvider>();
    final sentence = sentenceFromSignIds(
      List<String>.from(_ttsPendingIds),
      settings.uiLang,
    );
    _ttsPendingIds.clear();
    if (sentence.isEmpty) return;

    final now = DateTime.now();
    if (_lastTtsAt != null &&
        sentence == _lastTtsSentence &&
        now.difference(_lastTtsAt!) <
            const Duration(milliseconds: SigningConstants.autoTtsCooldownMs)) {
      return;
    }

    if (_isSpeaking) {
      unawaited(_tts?.stop() ?? Future.value());
    }

    setState(() {
      _isSpeaking = true;
      _lastTtsSentence = sentence;
    });

    final tts = _tts ?? context.read<TtsService>();
    try {
      await tts.speakForUiLanguage(sentence, settings.uiLang);
      _lastTtsAt = DateTime.now();
      if (mounted) {
        setState(() => _lastSpokenDisplay = sentence);
      }
    } catch (_) {
      if (mounted) setState(() => _isSpeaking = false);
    }
  }

  Widget _cameraPreviewCard(BuildContext context) {
    final cam = _camera!;
    final ar = cam.value.aspectRatio;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 320,
            width: double.infinity,
            child: ColoredBox(
              color: Colors.black,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  final screenRatio = w / h;
                  var scale = screenRatio * ar;
                  if (scale < 1) scale = 1 / scale;
                  return ClipRect(
                    child: Center(
                      child: Transform.scale(
                        scale: scale,
                        child: AspectRatio(
                          aspectRatio: ar,
                          child: CameraPreview(cam),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ttsDebounce?.cancel();
    final sub = _predSub;
    if (sub != null) unawaited(sub.cancel());
    final src = _demoSource;
    if (src != null) unawaited(src.dispose());
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final t = settings.localeStrings.t;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t('signing_title', fallback: 'Signing mode')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_cameraDenied)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    t(
                      'signing_permission_denied',
                      fallback: 'Camera permission denied.',
                    ),
                    style: textTheme.bodyLarge,
                  ),
                ),
              )
            else if (_camera == null || !_camera!.value.isInitialized)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else
              _cameraPreviewCard(context),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: SwitchListTile(
                  title: Text('Demo'),
                  subtitle: Text(
                    t(
                      'signing_demo',
                      fallback: 'Demo mode (simulated predictions)',
                    ),
                    style: textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  value: _demoMode,
                  onChanged: (v) {
                    setState(() => _demoMode = v);
                    _startOrStopDemo();
                  },
                ),
              ),
            ),
            if (!_demoMode) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    t(
                      'signing_real_not_connected',
                      fallback: 'Real recognition not connected yet.',
                    ),
                    style: textTheme.bodyLarge,
                  ),
                ),
              ),
            ],
            if (_demoMode) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${t('signing_last', fallback: 'Last prediction')}: '
                              '${_lastRawLabel.isEmpty ? '—' : _lastRawLabel}',
                              style: textTheme.titleSmall,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.softIndigo.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(_lastConfidence * 100).toStringAsFixed(0)}%',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppTheme.softIndigo,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${t('signing_stabilized', fallback: 'Stabilized')}: '
                        '${_stabilized.isEmpty ? '—' : _stabilized}',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSpeaking
                          ? t('signing_speaking', fallback: 'Speaking…')
                          : t('signing_idle_tts', fallback: 'Voice output'),
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _lastSpokenDisplay.isEmpty ? '—' : _lastSpokenDisplay,
                      style: textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
