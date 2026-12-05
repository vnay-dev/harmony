import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:harmony/tutor/kitten_tutor_voice.dart';

/// Approved production KittenTTS settings for Harmony tutor speech.
///
/// Source of truth from the Harmony voice-lab experiments:
/// Kitten TTS, Micro model, Luna voice, 1.1× speed, analytics off,
/// on-device WAV at [sampleRateHz] (24 kHz) after the initial model download.
///
/// The KittenTTS plugin is not linked in the Shruti-only Play Store build
/// while Find My Shruti is disabled. Re-add the `kittentts` path dependency
/// and restore [openSdk] before shipping Assist Mode.
abstract final class KittenTtsDefaults {
  static const String model = 'micro';
  static const String voice = 'luna';
  static const double speed = 1.1;

  /// KittenTTS output sample rate. Matches package `outputSampleRate`.
  static const int sampleRateHz = 24000;

  /// Micro + Luna + 1.1× with analytics off. Used by every production path.
  static KittenTtsConfig config({String? storageDirectory}) {
    return KittenTtsConfig(
      model: model,
      defaultVoice: voice,
      speed: speed,
      analytics: false,
      storageDirectory: storageDirectory,
    );
  }
}

/// Local stand-in for KittenTTS SDK config so Assist code compiles without the
/// plugin linked into the app binary.
@immutable
class KittenTtsConfig {
  const KittenTtsConfig({
    required this.model,
    required this.defaultVoice,
    required this.speed,
    this.analytics = false,
    this.storageDirectory,
  });

  final String model;
  final String defaultVoice;
  final double speed;
  final bool analytics;
  final String? storageDirectory;
}

/// Progress callback used while opening a synthesizer.
///
/// The optional [info] argument is reserved for SDK download details when
/// KittenTTS is linked again.
typedef KittenTtsProgressHandler =
    void Function(double progress, [Object? info]);

/// Opens a [KittenTutorSynthesizer] for [KittenTtsBootstrap].
///
/// Production will use [KittenTtsBootstrap.openSdk] once `kittentts` is linked.
/// Tests inject a fake so no model is downloaded.
typedef KittenTtsOpener =
    Future<KittenTutorSynthesizer> Function({
      required KittenTtsConfig config,
      KittenTtsProgressHandler? onProgress,
      bool forceRedownload,
    });

/// Ready-state for first-run model download / cache load.
enum KittenTtsReadyState {
  /// [ensureReady] has not been called, or resources were disposed.
  idle,

  /// Download or ONNX session setup is in progress.
  loading,

  /// [synthesizer] is ready for [KittenTutorVoice].
  ready,

  /// Last [ensureReady] / [retry] failed; call [retry].
  failed,
}

/// Downloads and initializes Kitten Micro, reporting progress and allowing retry.
///
/// Caches model files through the KittenTTS SDK when that plugin is linked.
/// Later [ensureReady] calls reuse the cache. Does not speak audio — hand
/// [synthesizer] to [KittenTutorVoice].
///
/// Assist Mode uses this by default before starting the tutor session (unless
/// HTTP tutor voice is selected).
class KittenTtsBootstrap extends ChangeNotifier {
  KittenTtsBootstrap({KittenTtsConfig? config, KittenTtsOpener? open})
    : _config = config ?? KittenTtsDefaults.config(),
      _open = open ?? openSdk;

  final KittenTtsConfig _config;
  final KittenTtsOpener _open;

  KittenTtsReadyState _state = KittenTtsReadyState.idle;
  double _progress = 0;
  Object? _progressInfo;
  Object? _error;
  KittenTutorSynthesizer? _synthesizer;
  Future<KittenTutorSynthesizer>? _inFlight;
  bool _disposed = false;

  KittenTtsConfig get config => _config;

  KittenTtsReadyState get state => _state;

  /// Setup progress from `0` to `1` while [state] is [KittenTtsReadyState.loading].
  double get progress => _progress;

  /// Latest download/setup details, when the opener reported them.
  Object? get progressInfo => _progressInfo;

  /// Failure from the last attempt, when [state] is [KittenTtsReadyState.failed].
  Object? get error => _error;

  /// Ready synthesizer, or null until [ensureReady] succeeds.
  KittenTutorSynthesizer? get synthesizer => _synthesizer;

  bool get isReady =>
      _state == KittenTtsReadyState.ready && _synthesizer != null;

  /// Production opener placeholder while `kittentts` is not a pub dependency.
  ///
  /// Re-implement against `KittenTTS.create` when Assist Mode ships again.
  static Future<KittenTutorSynthesizer> openSdk({
    required KittenTtsConfig config,
    KittenTtsProgressHandler? onProgress,
    bool forceRedownload = false,
  }) {
    return Future<KittenTutorSynthesizer>.error(
      StateError(
        'KittenTTS is not linked in this build. Add the kittentts dependency '
        'and restore the SDK opener before enabling Find My Shruti.',
      ),
    );
  }

  /// Initializes the model (download if needed) and returns a synthesizer.
  ///
  /// Concurrent callers share one in-flight future. When already ready, returns
  /// the cached synthesizer unless [forceRedownload] is true.
  Future<KittenTutorSynthesizer> ensureReady({bool forceRedownload = false}) {
    if (_disposed) {
      return Future<KittenTutorSynthesizer>.error(
        StateError('KittenTtsBootstrap is disposed.'),
      );
    }
    if (!forceRedownload && _synthesizer != null && isReady) {
      return Future<KittenTutorSynthesizer>.value(_synthesizer!);
    }
    final existing = _inFlight;
    if (existing != null && !forceRedownload) {
      return existing;
    }

    final future = _openReady(forceRedownload: forceRedownload);
    _inFlight = future;
    return future;
  }

  /// Retries after [KittenTtsReadyState.failed].
  ///
  /// Uses a normal create (cache preserved). Pass [forceRedownload] to clear and
  /// fetch model files again.
  Future<KittenTutorSynthesizer> retry({bool forceRedownload = false}) {
    return ensureReady(forceRedownload: forceRedownload);
  }

  Future<KittenTutorSynthesizer> _openReady({
    required bool forceRedownload,
  }) async {
    _state = KittenTtsReadyState.loading;
    _progress = 0;
    _progressInfo = null;
    _error = null;
    _emit();

    final previous = _synthesizer;
    _synthesizer = null;
    if (previous != null) {
      try {
        await previous.dispose();
      } catch (_) {
        // Replace the old engine even if dispose fails.
      }
    }

    try {
      final synthesizer = await _open(
        config: _config,
        onProgress: (progress, [info]) {
          if (_disposed || _state != KittenTtsReadyState.loading) {
            return;
          }
          _progress = progress.clamp(0, 1);
          _progressInfo = info;
          _emit();
        },
        forceRedownload: forceRedownload,
      );
      if (_disposed) {
        await synthesizer.dispose();
        throw StateError('KittenTtsBootstrap is disposed.');
      }
      _synthesizer = synthesizer;
      _state = KittenTtsReadyState.ready;
      _progress = 1;
      _error = null;
      _emit();
      return synthesizer;
    } catch (error) {
      if (!_disposed) {
        _state = KittenTtsReadyState.failed;
        _error = error;
        _progress = 0;
        _emit();
      }
      rethrow;
    } finally {
      _inFlight = null;
    }
  }

  void _emit() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _inFlight = null;
    final synthesizer = _synthesizer;
    _synthesizer = null;
    _state = KittenTtsReadyState.idle;
    unawaited(synthesizer?.dispose() ?? Future<void>.value());
    super.dispose();
  }
}
