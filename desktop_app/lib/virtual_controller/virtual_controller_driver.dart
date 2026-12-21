import 'dart:async';

import 'package:flutter/services.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

enum VirtualDriverStatus {
  uninitialized,
  driverNotInstalled,
  ready,
  pluggedIn,
  error,
}

/// Hardware-agnostic abstraction for Windows virtual gamepad drivers.
/// Keeps ViGEmBus isolated so alternative drivers can be swapped cleanly.
abstract class VirtualControllerDriver {
  VirtualDriverStatus get status;
  String? get lastError;
  Stream<HapticEvent> get rumbleEvents;

  Future<bool> checkAvailability();
  Future<bool> plugIn(ControllerMode mode);
  Future<void> unplug();
  Future<void> submitInput(GamepadInputState state);
  Future<void> dispose();
}

/// Production Windows virtual gamepad driver backed by ViGEmBus (Xbox 360 & DualShock 4)
/// via the C++ `ViGEmBridge` native runner plugin.
class ViGEmNativeDriver implements VirtualControllerDriver {
  static const MethodChannel _channel =
      MethodChannel('com.omnipad.omnipad_desktop/vigem');
  static const EventChannel _rumbleChannel =
      EventChannel('com.omnipad.omnipad_desktop/vigem_rumble');

  final StreamController<HapticEvent> _rumbleController =
      StreamController<HapticEvent>.broadcast();
  StreamSubscription<dynamic>? _rumbleSub;

  VirtualDriverStatus _status = VirtualDriverStatus.uninitialized;
  String? _lastError;
  int _rumbleSeq = 0;

  @override
  VirtualDriverStatus get status => _status;

  @override
  String? get lastError => _lastError;

  @override
  Stream<HapticEvent> get rumbleEvents => _rumbleController.stream;

  @override
  Future<bool> checkAvailability() async {
    try {
      final installed =
          await _channel.invokeMethod<bool>('isDriverInstalled') ?? false;
      _status = installed
          ? VirtualDriverStatus.ready
          : VirtualDriverStatus.driverNotInstalled;
      _lastError = installed
          ? null
          : 'ViGEmBus driver not detected. Install ViGEmBus v1.22.0 (Administrator required once).';
      return installed;
    } catch (e) {
      _status = VirtualDriverStatus.error;
      _lastError = 'Native ViGEm bridge unavailable: $e';
      return false;
    }
  }

  @override
  Future<bool> plugIn(ControllerMode mode) async {
    try {
      final ok = await _channel.invokeMethod<bool>('plugIn', {
            'mode': mode.id,
          }) ??
          false;
      if (ok) {
        _status = VirtualDriverStatus.pluggedIn;
        _lastError = null;
        _ensureRumbleSubscription();
      }
      return ok;
    } on PlatformException catch (e) {
      _status = VirtualDriverStatus.error;
      _lastError = e.message ?? e.code;
      return false;
    }
  }

  void _ensureRumbleSubscription() {
    _rumbleSub ??= _rumbleChannel.receiveBroadcastStream().listen((raw) {
      if (raw is Map) {
        _rumbleSeq = (_rumbleSeq + 1) & 0xFFFFFFFF;
        _rumbleController.add(
          HapticEvent(
            sequence: _rumbleSeq,
            echoTimestampMs: DateTime.now().millisecondsSinceEpoch,
            largeMotor: (raw['largeMotor'] as int?) ?? 0,
            smallMotor: (raw['smallMotor'] as int?) ?? 0,
            lightbarR: (raw['lightbarR'] as int?) ?? 0,
            lightbarG: (raw['lightbarG'] as int?) ?? 0,
            lightbarB: (raw['lightbarB'] as int?) ?? 0,
          ),
        );
      }
    }, onError: (_) {});
  }

  @override
  Future<void> unplug() async {
    try {
      await _channel.invokeMethod('unplug');
      if (_status == VirtualDriverStatus.pluggedIn) {
        _status = VirtualDriverStatus.ready;
      }
    } catch (_) {}
  }

  @override
  Future<void> submitInput(GamepadInputState state) async {
    if (_status != VirtualDriverStatus.pluggedIn) return;
    try {
      await _channel.invokeMethod('submitReport', {
        'buttonsMask': state.buttonsMask,
        'leftX': (state.leftStickX.clamp(-1.0, 1.0) * 32767).round(),
        'leftY': (state.leftStickY.clamp(-1.0, 1.0) * 32767).round(),
        'rightX': (state.rightStickX.clamp(-1.0, 1.0) * 32767).round(),
        'rightY': (state.rightStickY.clamp(-1.0, 1.0) * 32767).round(),
        'leftTrigger': (state.leftTrigger.clamp(0.0, 1.0) * 255).round(),
        'rightTrigger': (state.rightTrigger.clamp(0.0, 1.0) * 255).round(),
      });
    } on PlatformException catch (e) {
      _lastError = e.message ?? e.code;
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await _rumbleSub?.cancel();
    await unplug();
    await _rumbleController.close();
  }
}

/// In-memory loopback driver used by unit/widget tests when no kernel driver is loaded.
class DiagnosticLoopbackDriver implements VirtualControllerDriver {
  final StreamController<HapticEvent> _rumbleController =
      StreamController<HapticEvent>.broadcast();

  VirtualDriverStatus _status = VirtualDriverStatus.ready;
  GamepadInputState? lastSubmitted;
  ControllerMode? pluggedMode;

  @override
  VirtualDriverStatus get status => _status;

  @override
  String? get lastError => null;

  @override
  Stream<HapticEvent> get rumbleEvents => _rumbleController.stream;

  @override
  Future<bool> checkAvailability() async => true;

  @override
  Future<bool> plugIn(ControllerMode mode) async {
    pluggedMode = mode;
    _status = VirtualDriverStatus.pluggedIn;
    return true;
  }

  @override
  Future<void> unplug() async {
    pluggedMode = null;
    _status = VirtualDriverStatus.ready;
  }

  @override
  Future<void> submitInput(GamepadInputState state) async {
    lastSubmitted = state;
  }

  void simulateGameRumble(HapticEvent event) {
    _rumbleController.add(event);
  }

  @override
  Future<void> dispose() async {
    await _rumbleController.close();
  }
}
