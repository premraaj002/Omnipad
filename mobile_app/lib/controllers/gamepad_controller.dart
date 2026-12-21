import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../haptics/android_haptics_service.dart';
import '../networking/mobile_network_client.dart';
import '../networking/transport_channel.dart';
import '../profiles/profile_storage_service.dart';
import '../sensors/motion_sensor_service.dart';

/// Central controller coordinating gamepad state, 120Hz UDP streaming,
/// gyroscope motion, Android haptics, and persistent profiles.
class GamepadController extends ChangeNotifier {
  GamepadController({
    AndroidHapticsService? haptics,
    MotionSensorService? motion,
    ProfileStorageService? storage,
  })  : _haptics = haptics ?? AndroidHapticsService(),
        _motion = motion ?? MotionSensorService(),
        _storage = storage ?? ProfileStorageService() {
    _transport = WifiLanTransport(
      onStateChanged: () {
        _syncTxTimer();
        notifyListeners();
      },
      onHapticEvent: _onRemoteHaptic,
      onModeChangedByHost: _onHostModeChange,
    );
  }

  static const MethodChannel _deviceChannel =
      MethodChannel('com.omnipad.omnipad_mobile/device');

  final AndroidHapticsService _haptics;
  final MotionSensorService _motion;
  final ProfileStorageService _storage;
  late final WifiLanTransport _transport;

  List<ControllerProfile> _profiles = [ControllerProfile.createDefault()];
  String _activeProfileId = 'default';

  GamepadInputState _state = const GamepadInputState();
  GyroOutput _gyroOutput = GyroOutput.zero;
  double _touchRightX = 0.0;
  double _touchRightY = 0.0;
  double _touchLeftX = 0.0;
  double _touchLeftY = 0.0;

  bool _editMode = false;
  bool _fullScreenMode = false;
  int _batteryPercent = 100;
  String _lastHostIp = '192.168.1.100';
  HapticEvent? _lastRumbleEvent;

  Timer? _txTimer;
  Timer? _batteryTimer;

  List<ControllerProfile> get profiles => List.unmodifiable(_profiles);
  ControllerProfile get activeProfile => _profiles.firstWhere(
        (p) => p.id == _activeProfileId,
        orElse: () => _profiles.first,
      );
  ControllerMode get mode => activeProfile.mode;
  bool get analogTriggers => activeProfile.analogTriggers;
  ControllerMapping get mapping => ControllerMapping.forMode(mode);
  GyroSettings get gyroSettings => activeProfile.gyro;
  HapticSettings get hapticSettings => activeProfile.haptics;
  GamepadInputState get state => _state;
  GyroOutput get gyroOutput => _gyroOutput;
  bool get editMode => _editMode;
  bool get fullScreenMode => _fullScreenMode;
  int get batteryPercent => _batteryPercent;
  String get lastHostIp => _lastHostIp;
  HapticEvent? get lastRumbleEvent => _lastRumbleEvent;

  ConnectionState get connectionState => _transport.connectionState;
  int get latencyMs => _transport.latencyMs;
  String? get connectedHostName => _transport.connectedHostName;
  String? get lastError => _transport.lastError;
  int get packetsSent => _transport.packetsSent;
  bool get isCalibratingGyro => _motion.isCalibrating;

  Future<void> initialize() async {
    await _haptics.initialize();
    final loaded = await _storage.loadAll();
    _profiles = loaded.profiles;
    _activeProfileId = loaded.activeId;
    _lastHostIp = await _storage.loadLastHostIp() ?? '192.168.1.100';
    _state = _state.copyWith(
      mode: activeProfile.mode,
      gyroActive: activeProfile.gyro.enabled,
    );

    await _refreshBattery();
    _batteryTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshBattery(),
    );

    if (activeProfile.gyro.enabled) {
      _startSensors();
    }

    notifyListeners();
  }

  void _syncTxTimer() {
    if (connectionState == ConnectionState.connected) {
      _txTimer ??= Timer.periodic(const Duration(milliseconds: 8), (_) {
        if (connectionState == ConnectionState.connected) {
          _transport.sendInputState(_state);
        }
      });
    } else {
      _txTimer?.cancel();
      _txTimer = null;
    }
  }

  Future<void> _refreshBattery() async {
    try {
      final level = await _deviceChannel.invokeMethod<int>('getBatteryLevel');
      if (level != null) {
        _batteryPercent = level;
        await _transport.sendHeartbeat(_batteryPercent);
        notifyListeners();
      }
    } catch (_) {}
  }

  void _onRemoteHaptic(HapticEvent event) {
    _lastRumbleEvent = event;
    _haptics.handleRemoteEvent(hapticSettings, event);
    notifyListeners();
  }

  void _onHostModeChange(ControllerMode nextMode) {
    setMode(nextMode, notifyHost: false);
  }

  void setButton(int buttonBit, bool pressed, {int hapticStrength = 1}) {
    if (_state.isPressed(buttonBit) == pressed) return;
    _state = _state.withButton(buttonBit, pressed);
    if (pressed) {
      _haptics.triggerButtonPress(hapticSettings, hapticStrength);
    }
    if (connectionState == ConnectionState.connected) {
      _transport.sendInputState(_state);
    }
    notifyListeners();
  }

  void setLeftStick(double x, double y) {
    _touchLeftX = x.clamp(-1.0, 1.0);
    _touchLeftY = y.clamp(-1.0, 1.0);
    _recomputeAxes();
    if (connectionState == ConnectionState.connected) {
      _transport.sendInputState(_state);
    }
    notifyListeners();
  }

  void setRightStick(double x, double y) {
    _touchRightX = x.clamp(-1.0, 1.0);
    _touchRightY = y.clamp(-1.0, 1.0);
    _recomputeAxes();
    if (connectionState == ConnectionState.connected) {
      _transport.sendInputState(_state);
    }
    notifyListeners();
  }

  void setLeftTrigger(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if ((clamped - _state.leftTrigger).abs() < 0.005) return;
    if (_state.leftTrigger < 0.1 && clamped >= 0.1) {
      _haptics.triggerButtonPress(
          hapticSettings, hapticSettings.triggerStrength);
    }
    _state = _state.copyWith(leftTrigger: clamped);
    if (connectionState == ConnectionState.connected) {
      _transport.sendInputState(_state);
    }
    notifyListeners();
  }

  void setRightTrigger(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if ((clamped - _state.rightTrigger).abs() < 0.005) return;
    if (_state.rightTrigger < 0.1 && clamped >= 0.1) {
      _haptics.triggerButtonPress(
          hapticSettings, hapticSettings.triggerStrength);
    }
    _state = _state.copyWith(rightTrigger: clamped);
    if (connectionState == ConnectionState.connected) {
      _transport.sendInputState(_state);
    }
    notifyListeners();
  }

  void _recomputeAxes() {
    var lx = _touchLeftX;
    var ly = _touchLeftY;
    var rx = _touchRightX;
    var ry = _touchRightY;

    if (gyroSettings.enabled) {
      if (gyroSettings.targetAxis == GyroTargetAxis.rightStick) {
        rx = (rx + _gyroOutput.x).clamp(-1.0, 1.0);
        ry = (ry + _gyroOutput.y).clamp(-1.0, 1.0);
      } else {
        lx = (lx + _gyroOutput.x).clamp(-1.0, 1.0);
        ly = (ly + _gyroOutput.y).clamp(-1.0, 1.0);
      }
    }

    _state = _state.copyWith(
      leftStickX: lx,
      leftStickY: ly,
      rightStickX: rx,
      rightStickY: ry,
      gyroActive: gyroSettings.enabled,
    );
  }

  void setMode(ControllerMode nextMode, {bool notifyHost = true}) {
    _updateActiveProfile(activeProfile.copyWith(mode: nextMode));
    _state = _state.copyWith(mode: nextMode);
    if (notifyHost && connectionState == ConnectionState.connected) {
      _transport.sendModeSwitch(nextMode);
    }
    notifyListeners();
  }

  void toggleGyro() {
    final next = gyroSettings.copyWith(enabled: !gyroSettings.enabled);
    updateGyroSettings(next);
  }

  void updateGyroSettings(GyroSettings next) {
    _updateActiveProfile(activeProfile.copyWith(gyro: next));
    if (next.enabled) {
      _startSensors();
    } else {
      _motion.stopListening();
      _gyroOutput = GyroOutput.zero;
    }
    _recomputeAxes();
    notifyListeners();
  }

  void calibrateGyro() {
    if (!gyroSettings.enabled) {
      updateGyroSettings(gyroSettings.copyWith(enabled: true));
    }
    _motion.startCalibration();
    notifyListeners();
  }

  void _startSensors() {
    _motion.startListening(
      getSettings: () => gyroSettings,
      onOutput: (out) {
        _gyroOutput = out;
        _recomputeAxes();
        notifyListeners();
      },
      onCalibrated: (calibrated) {
        _updateActiveProfile(activeProfile.copyWith(gyro: calibrated));
        notifyListeners();
      },
    );
  }

  void toggleHaptics() {
    updateHapticSettings(
      hapticSettings.copyWith(enabled: !hapticSettings.enabled),
    );
  }

  void updateHapticSettings(HapticSettings next) {
    _updateActiveProfile(activeProfile.copyWith(haptics: next));
    notifyListeners();
  }

  Future<void> testLocalHaptic(HapticPattern pattern) =>
      _haptics.playPattern(pattern, intensity: hapticSettings.globalIntensity);

  void toggleEditMode() {
    _editMode = !_editMode;
    if (_editMode) {
      _fullScreenMode = false;
    }
    notifyListeners();
  }

  void toggleFullScreenMode() {
    _fullScreenMode = !_fullScreenMode;
    if (_fullScreenMode) {
      _editMode = false;
    }
    notifyListeners();
  }

  void setAnalogTriggers(bool enabled) {
    _updateActiveProfile(activeProfile.copyWith(analogTriggers: enabled));
    notifyListeners();
  }

  void updateControlLayout(String id, ControlLayoutItem item) {
    final updated = Map<String, ControlLayoutItem>.from(activeProfile.layout);
    updated[id] = item;
    _updateActiveProfile(activeProfile.copyWith(layout: updated));
    notifyListeners();
  }

  void restoreDefaultLayout() {
    _updateActiveProfile(
      activeProfile.copyWith(layout: ControllerProfile.defaultLayout()),
    );
    notifyListeners();
  }

  void selectProfile(String profileId) {
    if (!_profiles.any((p) => p.id == profileId)) return;
    _activeProfileId = profileId;
    _storage.saveAll(_profiles, _activeProfileId);
    _state = _state.copyWith(
      mode: activeProfile.mode,
      gyroActive: activeProfile.gyro.enabled,
    );
    if (activeProfile.gyro.enabled) {
      _startSensors();
    } else {
      _motion.stopListening();
      _gyroOutput = GyroOutput.zero;
    }
    notifyListeners();
  }

  void createProfile(String name) {
    final id = 'prof_${DateTime.now().millisecondsSinceEpoch}';
    final created = activeProfile.copyWith(id: id, name: name);
    _profiles = [..._profiles, created];
    _activeProfileId = id;
    _storage.saveAll(_profiles, _activeProfileId);
    notifyListeners();
  }

  void deleteProfile(String profileId) {
    if (_profiles.length <= 1) return;
    _profiles = _profiles.where((p) => p.id != profileId).toList();
    if (_activeProfileId == profileId) {
      _activeProfileId = _profiles.first.id;
    }
    _storage.saveAll(_profiles, _activeProfileId);
    notifyListeners();
  }

  void _updateActiveProfile(ControllerProfile updated) {
    _profiles = [
      for (final p in _profiles)
        if (p.id == _activeProfileId) updated else p,
    ];
    _storage.saveAll(_profiles, _activeProfileId);
  }

  Future<List<DiscoveredHost>> discoverHosts() => _transport.discoverHosts();

  Future<bool> connect({
    required String hostIp,
    required String pairingCode,
    int tcpPort = ProtocolConstants.tcpControlPort,
  }) async {
    _lastHostIp = hostIp.trim();
    await _storage.saveLastHostIp(_lastHostIp);
    return _transport.connectAndPair(
      hostIp: _lastHostIp,
      tcpPort: tcpPort,
      pairingCode: pairingCode,
      deviceName: Platform.localHostname,
      mode: mode,
    );
  }

  Future<void> disconnect() => _transport.disconnect();

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _txTimer?.cancel();
    _batteryTimer?.cancel();
    _motion.stopListening();
    _transport.disconnect();
    super.dispose();
  }
}
