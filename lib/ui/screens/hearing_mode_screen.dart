import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/app_constants.dart';
import '../../core/app_theme.dart';
import '../../data/loaders/asset_json_loader.dart';
import '../../data/models/keyword_map.dart';
import '../../data/sign_extraction.dart';
import '../../providers/app_settings_provider.dart';
import '../../services/nlp_offline_service.dart';
import '../../services/nlp_online_service.dart';
import '../../services/stt_service.dart';
import '../widgets/sign_animation_widget.dart';

/// Hearing path: live STT → offline normalize → keyword sign list → queued MP4.
class HearingModeScreen extends StatefulWidget {
  const HearingModeScreen({super.key});

  @override
  State<HearingModeScreen> createState() => _HearingModeScreenState();
}

class _HearingModeScreenState extends State<HearingModeScreen> {
  final _offline = NlpOfflineService();

  SttService? _sttService;

  String _rawTranscript = '';
  String _offlineNormalized = '';
  String? _onlineOptimized;
  bool _listening = false;

  List<String> _detectedSignIds = const [];

  KeywordMap? _keywordMap;
  String? _loadedKeywordLang;

  Timer? _animTimer;
  int _animIndex = 0;
  bool _animating = false;
  String? _currentAnimSignId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sttService ??= context.read<SttService>();
    final lang = context.read<AppSettingsProvider>().uiLang;
    if (_loadedKeywordLang == lang && _keywordMap != null) return;
    _loadedKeywordLang = lang;
    _reloadKeywords(lang);
  }

  Future<void> _reloadKeywords(String lang) async {
    final path = lang.toLowerCase() == 'fr'
        ? AssetPaths.keywordMapFr
        : AssetPaths.keywordMapEn;
    final json = await loadJsonObject(path);
    if (!mounted) return;
    setState(() => _keywordMap = KeywordMap.tryParse(json));
  }

  void _cancelAnimTimer() {
    _animTimer?.cancel();
    _animTimer = null;
    _animating = false;
  }

  /// Offline normalization is always applied **before** keyword extraction.
  Future<void> _applyOfflineDetection(String rawInput) async {
    final offline = _offline.normalize(rawInput);
    if (!mounted) return;
    final lower = offline.trim().toLowerCase();
    final ids = _keywordMap == null
        ? const <String>[]
        : extractSignsInOrder(lower, _keywordMap!);
    setState(() {
      _offlineNormalized = offline;
      _detectedSignIds = ids;
    });
  }

  Future<void> _maybeOnlineOptimize(String rawInput) async {
    final settings = context.read<AppSettingsProvider>();
    final onlineNlp = context.read<NlpOnlineService>();
    final canTryOnline =
        settings.onlineNlpEnabled &&
        settings.nlpApiKey.trim().isNotEmpty &&
        settings.nlpBaseUrl.trim().isNotEmpty;

    if (!canTryOnline) {
      if (!mounted) return;
      setState(() => _onlineOptimized = null);
      return;
    }

    final optimizedText = await onlineNlp.optimize(
      text: rawInput.trim(),
      locale: settings.uiLang,
      baseUrl: settings.nlpBaseUrl,
      apiKey: settings.nlpApiKey,
    );
    if (!mounted) return;
    setState(() => _onlineOptimized = optimizedText);
  }

  void _startPlaybackQueue() {
    _cancelAnimTimer();
    if (_detectedSignIds.isEmpty) {
      setState(() {
        _currentAnimSignId = null;
        _animIndex = 0;
      });
      return;
    }

    setState(() {
      _animating = true;
      _animIndex = 0;
      _currentAnimSignId = _detectedSignIds.first;
    });
    _scheduleAnimAdvance();
  }

  void _scheduleAnimAdvance() {
    _animTimer?.cancel();
    if (!_animating || _detectedSignIds.isEmpty) return;

    final delay = Duration(
      milliseconds: 1700 + Random().nextInt(501),
    );
    _animTimer = Timer(delay, () {
      if (!mounted || !_animating) return;
      final next = _animIndex + 1;
      if (next >= _detectedSignIds.length) {
        _cancelAnimTimer();
        setState(() {
          _currentAnimSignId =
              _detectedSignIds.isNotEmpty ? _detectedSignIds.last : null;
        });
        return;
      }
      setState(() {
        _animIndex = next;
        _currentAnimSignId = _detectedSignIds[next];
      });
      _scheduleAnimAdvance();
    });
  }

  Future<void> _toggleListen() async {
    final stt = _sttService ?? context.read<SttService>();
    final settings = context.read<AppSettingsProvider>();
    if (_listening) {
      await stt.stop();
      if (!mounted) return;
      setState(() => _listening = false);
      await _applyOfflineDetection(_rawTranscript);
      await _maybeOnlineOptimize(_rawTranscript);
      if (!mounted) return;
      _startPlaybackQueue();
      return;
    }

    _cancelAnimTimer();
    final perm = await Permission.microphone.request();
    if (!perm.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            settings.localeStrings.t(
              'hearing_mic_denied',
              fallback: 'Microphone permission denied.',
            ),
          ),
        ),
      );
      return;
    }

    final ok = await stt.init();
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech engine not available on this device.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _listening = true;
      _rawTranscript = '';
      _offlineNormalized = '';
      _onlineOptimized = null;
      _detectedSignIds = const [];
      _currentAnimSignId = null;
      _animIndex = 0;
    });

    await stt.startListening(
      localeId: stt.localeIdForUiLanguage(settings.uiLang),
      onResult: (words) {
        if (!mounted) return;
        setState(() => _rawTranscript = words);
        unawaited(_applyOfflineDetection(words));
      },
    );
  }

  @override
  void dispose() {
    _cancelAnimTimer();
    unawaited(_sttService?.cancel() ?? Future.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final t = settings.localeStrings.t;
    final textTheme = Theme.of(context).textTheme;
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t('hearing_title', fallback: 'Hearing mode')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: FilledButton.icon(
                  onPressed: _toggleListen,
                  icon: Icon(
                    _listening ? Icons.stop_rounded : Icons.mic_rounded,
                  ),
                  label: Text(
                    _listening
                        ? t('hearing_stop', fallback: 'Stop')
                        : t('hearing_start', fallback: 'Start listening'),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('hearing_raw', fallback: 'Raw transcript (live)'),
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 120),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        border: Border.all(color: AppTheme.dividerGrey),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _rawTranscript.isEmpty ? '…' : _rawTranscript,
                        style: textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t(
                        'hearing_normalized',
                        fallback: 'Normalized (offline, always)',
                      ),
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _offlineNormalized.isEmpty ? '—' : _offlineNormalized,
                      style: textTheme.bodyLarge,
                    ),
                    if (_onlineOptimized != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        t('hearing_optimized', fallback: 'Optimized (online)'),
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(_onlineOptimized!, style: textTheme.bodyLarge),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('hearing_detected', fallback: 'Detected signs (order)'),
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    if (_detectedSignIds.isEmpty)
                      Text('—', style: textTheme.bodyLarge)
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _detectedSignIds
                            .map(
                              (id) => Chip(
                                label: Text(id),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t('hearing_animation', fallback: 'Sign animation'),
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.dividerGrey,
                  width: hairline,
                ),
              ),
              child: SignAnimationWidget(
                signId: _currentAnimSignId,
                signPack: settings.signPack,
                mediaHeight: 360,
                showOuterCard: false,
                showTitle: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
