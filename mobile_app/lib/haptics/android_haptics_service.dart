import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

/// Controls native Android VibrationEffect hardware and fallback haptics.
class AndroidHapticsService {
  static const MethodChannel _channel =
      MethodChannel('com.omnipad.omnipad_mobile/haptics');

  bool _hasVibrator = true;
  bool _hasAmplitudeControl = false;

  bool get hasVibrator => _hasVibrator;
  bool get hasAmplitudeControl => _hasAmplitudeControl;

  Future<void> initialize() async {
    try {
      final caps = await _channel.invokeMapMethod<String, dynamic>('getCapabilities');
      if (caps != null) {
        _hasVibrator = caps['hasVibrator'] as bool? ?? true;
        _hasAmplitudeControl = caps['hasAmplitudeControl'] as bool? ?? false;
      }
    } catch (e) {
      debugPrint('Haptics capability query unavailable: $e');
    }
  }

  /// Triggers tactile feedback for a button press based on [strength] (0=off, 1=light, 2=medium, 3=strong).
  Future<void> triggerButtonPress(HapticSettings settings, int strength) async {
    if (!settings.enabled || strength <= 0 || !_hasVibrator) return;

    final baseAmp = switch (strength) {
      1 => 70,
      2 => 150,
      _ => 240,
    };
    final scaledAmp = (baseAmp * settings.globalIntensity).round().clamp(1, 255);
    final duration = switch (strength) {
      1 => 14,
      2 => 24,
      _ => 38,
    };

    try {
      await _channel.invokeMethod('vibrateOneShot', {
        'durationMs': duration,
        'amplitude': scaledAmp,
      });
    } catch (_) {
      await HapticFeedback.lightImpact();
    }
  }

  /// Processes a remote [HapticEvent] received from the Windows host (game rumble or test).
  Future<void> handleRemoteEvent(
    HapticSettings settings,
    HapticEvent event,
  ) async {
    if (!settings.enabled || !settings.gameRumbleEnabled || !_hasVibrator) {
      return;
    }

    if (event.isStop) {
      await cancel();
      return;
    }

    if (event.pattern != HapticPattern.continuous) {
      await playPattern(event.pattern, intensity: settings.globalIntensity);
      return;
    }

    final large = (event.largeMotor * settings.globalIntensity).round().clamp(0, 255);
    final small = (event.smallMotor * settings.globalIntensity).round().clamp(0, 255);
    final duration = event.durationMs > 0 ? event.durationMs : 140;

    try {
      await _channel.invokeMethod('vibrateGameRumble', {
        'largeMotor': large,
        'smallMotor': small,
        'durationMs': duration,
      });
    } catch (_) {
      await HapticFeedback.mediumImpact();
    }
  }

  Future<void> playPattern(HapticPattern pattern, {double intensity = 1.0}) async {
    if (!_hasVibrator) return;
    final amp = (220 * intensity).round().clamp(1, 255);
    try {
      switch (pattern) {
        case HapticPattern.light:
          await _channel.invokeMethod('vibrateOneShot', {
            'durationMs': 18,
            'amplitude': (85 * intensity).round().clamp(1, 255),
          });
        case HapticPattern.medium:
          await _channel.invokeMethod('vibrateOneShot', {
            'durationMs': 35,
            'amplitude': (160 * intensity).round().clamp(1, 255),
          });
        case HapticPattern.strong:
          await _channel.invokeMethod('vibrateOneShot', {
            'durationMs': 70,
            'amplitude': (255 * intensity).round().clamp(1, 255),
          });
        case HapticPattern.pulse:
          await _channel.invokeMethod('vibrateWaveform', {
            'timings': [0, 45, 55, 65],
            'amplitudes': [0, amp, 0, amp],
            'repeat': -1,
          });
        case HapticPattern.continuous:
          await _channel.invokeMethod('vibrateOneShot', {
            'durationMs': 120,
            'amplitude': amp,
          });
      }
    } catch (_) {
      await HapticFeedback.heavyImpact();
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod('cancel');
    } catch (_) {}
  }
}
