import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';

import '../../core/app_constants.dart';
import '../../data/loaders/asset_json_loader.dart';
import '../../data/models/sign_catalog.dart';

/// Plays MP4 (via [VideoPlayerController]) or Lottie JSON from the sign catalog,
/// or the bundled **placeholder** when the asset is missing or video init fails.
class SignAnimationWidget extends StatefulWidget {
  const SignAnimationWidget({
    super.key,
    required this.signId,
    required this.signPack,
    this.mediaHeight = 200,
    this.showOuterCard = true,
    this.showTitle = true,
  });

  final String? signId;
  final String signPack;
  final double mediaHeight;
  final bool showOuterCard;
  final bool showTitle;

  @override
  State<SignAnimationWidget> createState() => _SignAnimationWidgetState();
}

class _SignAnimationWidgetState extends State<SignAnimationWidget> {
  SignCatalog? _catalog;
  VideoPlayerController? _video;
  String _lottieAsset = AssetPaths.placeholderLottie;

  /// True while [VideoPlayerController.initialize] is in progress for the current attempt.
  bool _videoLoading = false;

  /// When an MP4 was expected but load/init failed — show debug hint only in debug mode.
  bool _animationUnavailableDebug = false;

  /// Bumps on each [_resolveAndPrepare] so stale async work does not update state.
  int _prepareGeneration = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_ensureCatalogLoaded());
  }

  @override
  void didUpdateWidget(covariant SignAnimationWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signId != widget.signId ||
        oldWidget.signPack != widget.signPack) {
      unawaited(_resolveAndPrepare());
    }
  }

  Future<void> _ensureCatalogLoaded() async {
    if (_catalog != null) return;
    final json = await loadJsonObject(AssetPaths.signCatalog);
    final cat = SignCatalog.tryParse(json);
    if (!mounted) return;
    setState(() => _catalog = cat);
    await _resolveAndPrepare();
  }

  Future<void> _disposeVideo() async {
    final v = _video;
    _video = null;
    if (v != null) {
      await v.dispose();
    }
  }

  void _log(String message) {
    debugPrint('[SignAnimation] $message');
  }

  Future<void> _resolveAndPrepare() async {
    final gen = ++_prepareGeneration;
    final id = widget.signId;
    final pack = widget.signPack;

    _animationUnavailableDebug = false;

    if (id == null || id.isEmpty) {
      _log('signId=(empty) pack=$pack path=(none)');
      await _disposeVideo();
      if (!mounted || gen != _prepareGeneration) return;
      setState(() {
        _lottieAsset = AssetPaths.placeholderLottie;
        _videoLoading = false;
      });
      return;
    }

    final cat = _catalog;
    if (cat == null) {
      _log('signId=$id pack=$pack path=(catalog not loaded yet)');
      return;
    }

    final entry = cat[id];
    var lottie = AssetPaths.placeholderLottie;
    String? videoPath;
    var resolvedForLog = '(none)';

    if (entry != null) {
      final cand = entry.assetForPack(pack).trim();
      resolvedForLog = cand.isEmpty ? '(empty)' : cand;

      if (cand.isEmpty) {
        _log('signId=$id pack=$pack path=(empty lsf/asl entry)');
      } else if (!await assetExists(cand)) {
        _log('signId=$id pack=$pack path=$cand (asset missing from bundle)');
      } else if (cand.toLowerCase().endsWith('.mp4')) {
        videoPath = cand;
      } else {
        lottie = cand;
        _log('signId=$id pack=$pack path=$cand (lottie/json)');
      }
    } else {
      _log('signId=$id pack=$pack path=(no catalog entry for id)');
    }

    if (videoPath != null) {
      _log('signId=$id pack=$pack path=$videoPath (mp4 — loading)');
      if (!mounted || gen != _prepareGeneration) return;
      setState(() {
        _videoLoading = true;
      });

      await _disposeVideo();
      if (!mounted || gen != _prepareGeneration) return;

      final c = VideoPlayerController.asset(videoPath);
      try {
        await c.initialize();
        if (!mounted || gen != _prepareGeneration) {
          await c.dispose();
          return;
        }
        await c.setLooping(true);
        await c.setVolume(0);
        await c.play();
        if (!mounted || gen != _prepareGeneration) {
          await c.dispose();
          return;
        }
        _log('signId=$id pack=$pack path=$videoPath (mp4 — ready)');
        setState(() {
          _video = c;
          _lottieAsset = AssetPaths.placeholderLottie;
          _videoLoading = false;
          _animationUnavailableDebug = false;
        });
        return;
      } catch (e, st) {
        _log(
          'signId=$id pack=$pack path=$videoPath (mp4 — init failed: $e)',
        );
        if (kDebugMode) {
          debugPrintStack(stackTrace: st);
        }
        await c.dispose();
        if (!mounted || gen != _prepareGeneration) return;
        setState(() {
          _video = null;
          _lottieAsset = AssetPaths.placeholderLottie;
          _videoLoading = false;
          _animationUnavailableDebug = true;
        });
        return;
      }
    }

    _log('signId=$id pack=$pack path=$resolvedForLog (fallback lottie)');
    await _disposeVideo();
    if (!mounted || gen != _prepareGeneration) return;

    final catalogAsset = entry?.assetForPack(pack).trim() ?? '';
    final expectedMp4Fallback =
        catalogAsset.isNotEmpty && catalogAsset.toLowerCase().endsWith('.mp4');

    setState(() {
      _video = null;
      _lottieAsset = lottie;
      _videoLoading = false;
      _animationUnavailableDebug = kDebugMode && expectedMp4Fallback;
    });
  }

  @override
  void dispose() {
    unawaited(_disposeVideo());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = widget.signId == null || widget.signId!.isEmpty
        ? '—'
        : widget.signId!;

    final media = ColoredBox(
      color: scheme.surface,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          if (_videoLoading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_video != null && _video!.value.isInitialized)
            FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: _video!.value.size.width,
                height: _video!.value.size.height,
                child: VideoPlayer(_video!),
              ),
            )
          else
            Lottie.asset(
              _lottieAsset,
              fit: BoxFit.contain,
              repeat: true,
            ),
          if (kDebugMode && _animationUnavailableDebug)
            Positioned(
              left: 8,
              right: 8,
              bottom: 6,
              child: Text(
                'Animation unavailable',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurface.withValues(alpha: 0.65),
                    ),
              ),
            ),
        ],
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showTitle) ...[
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
        ],
        SizedBox(
          height: widget.mediaHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: media,
          ),
        ),
      ],
    );

    if (!widget.showOuterCard) {
      return content;
    }

    return Card(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: content,
      ),
    );
  }
}
