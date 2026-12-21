import 'dart:math' as math;

import '../models/controller_profile.dart';

/// Processed 2D stick output from gyroscope/accelerometer motion sensors.
class GyroOutput {
  const GyroOutput({
    required this.x,
    required this.y,
    required this.rawX,
    required this.rawY,
  });

  final double x;
  final double y;
  final double rawX;
  final double rawY;

  static const zero = GyroOutput(x: 0.0, y: 0.0, rawX: 0.0, rawY: 0.0);
}

/// Processes raw gyroscope (rad/s) and accelerometer (m/s^2) samples into
/// smoothed, dead-zoned, calibrated controller stick axes in `[-1.0, 1.0]`.
class GyroProcessor {
  double _filteredX = 0.0;
  double _filteredY = 0.0;

  final List<double> _calSamplesX = [];
  final List<double> _calSamplesY = [];
  final List<double> _calSamplesZ = [];
  bool _calibrating = false;

  bool get isCalibrating => _calibrating;

  void startCalibration() {
    _calSamplesX.clear();
    _calSamplesY.clear();
    _calSamplesZ.clear();
    _calibrating = true;
  }

  /// Feeds a raw gyro sample during calibration; returns `GyroSettings` with
  /// updated bias once [targetSamples] have been collected.
  GyroSettings? feedCalibrationSample(
    double gx,
    double gy,
    double gz,
    GyroSettings current, {
    int targetSamples = 40,
  }) {
    if (!_calibrating) return null;
    _calSamplesX.add(gx);
    _calSamplesY.add(gy);
    _calSamplesZ.add(gz);
    if (_calSamplesX.length < targetSamples) return null;

    _calibrating = false;
    final avgX = _calSamplesX.reduce((a, b) => a + b) / _calSamplesX.length;
    final avgY = _calSamplesY.reduce((a, b) => a + b) / _calSamplesY.length;
    final avgZ = _calSamplesZ.reduce((a, b) => a + b) / _calSamplesZ.length;
    return current.copyWith(biasX: avgX, biasY: avgY, biasZ: avgZ);
  }

  /// Processes either angular velocity (motion aiming) or gravity tilt (steering).
  GyroOutput process({
    required GyroSettings settings,
    required double gyroX,
    required double gyroY,
    required double gyroZ,
    double accelX = 0.0,
    double accelY = 0.0,
    double accelZ = 9.81,
  }) {
    if (!settings.enabled) {
      _filteredX = 0.0;
      _filteredY = 0.0;
      return GyroOutput.zero;
    }

    double rawX;
    double rawY;

    if (settings.tiltSteeringMode) {
      // Landscape phone tilt: roll around Z/Y for steering, pitch for forward/back.
      final rollRad = math.atan2(accelY, math.sqrt(accelX * accelX + accelZ * accelZ));
      final pitchRad = math.atan2(-accelX, math.sqrt(accelY * accelY + accelZ * accelZ));
      rawX = (rollRad / (math.pi / 4.0)) * settings.sensitivityX;
      rawY = (pitchRad / (math.pi / 4.0)) * settings.sensitivityY;
    } else {
      // Motion aiming using bias-corrected angular rate (rad/s).
      // In landscape, yaw around phone X/Z maps to horizontal aim, pitch around Y maps to vertical aim.
      final cx = gyroX - settings.biasX;
      final cy = gyroY - settings.biasY;
      final cz = gyroZ - settings.biasZ;
      rawX = (cz * 0.7 + cx * 0.3) * settings.sensitivityX * 0.45;
      rawY = cy * settings.sensitivityY * 0.45;
    }

    if (!settings.enableX) rawX = 0.0;
    if (!settings.enableY) rawY = 0.0;

    if (settings.invertX) rawX = -rawX;
    if (settings.invertY) rawY = -rawY;

    rawX = _applyDeadZone(rawX, settings.deadZone).clamp(-1.0, 1.0);
    rawY = _applyDeadZone(rawY, settings.deadZone).clamp(-1.0, 1.0);

    // Exponential moving average smoothing: higher smoothing -> slower, steadier response.
    final alpha = (1.0 - settings.smoothing.clamp(0.0, 0.92)).clamp(0.08, 1.0);
    _filteredX = _filteredX + alpha * (rawX - _filteredX);
    _filteredY = _filteredY + alpha * (rawY - _filteredY);

    return GyroOutput(
      x: _filteredX.clamp(-1.0, 1.0),
      y: _filteredY.clamp(-1.0, 1.0),
      rawX: rawX,
      rawY: rawY,
    );
  }

  double _applyDeadZone(double value, double deadZone) {
    final absVal = value.abs();
    if (absVal <= deadZone) return 0.0;
    final scaled = (absVal - deadZone) / (1.0 - deadZone);
    return value.isNegative ? -scaled : scaled;
  }

  void reset() {
    _filteredX = 0.0;
    _filteredY = 0.0;
    _calibrating = false;
    _calSamplesX.clear();
    _calSamplesY.clear();
    _calSamplesZ.clear();
  }
}
