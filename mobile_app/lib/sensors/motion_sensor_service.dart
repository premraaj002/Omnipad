import 'dart:async';

import 'package:omnipad_shared/omnipad_shared.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Streams smartphone gyroscope & accelerometer data through [GyroProcessor].
class MotionSensorService {
  final GyroProcessor _processor = GyroProcessor();

  StreamSubscription<GyroscopeEvent>? _gyroSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  double _gx = 0, _gy = 0, _gz = 0;
  double _ax = 0, _ay = 0, _az = 9.81;

  GyroOutput _latest = GyroOutput.zero;
  GyroOutput get latest => _latest;
  bool get isCalibrating => _processor.isCalibrating;

  void startListening({
    required GyroSettings Function() getSettings,
    required void Function(GyroOutput output) onOutput,
    required void Function(GyroSettings calibrated) onCalibrated,
  }) {
    stopListening();

    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        _ax = event.x;
        _ay = event.y;
        _az = event.z;
      },
      onError: (_) {},
    );

    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (event) {
        _gx = event.x;
        _gy = event.y;
        _gz = event.z;

        final settings = getSettings();
        if (_processor.isCalibrating) {
          final calibrated = _processor.feedCalibrationSample(
            _gx,
            _gy,
            _gz,
            settings,
          );
          if (calibrated != null) {
            onCalibrated(calibrated);
          }
        }

        _latest = _processor.process(
          settings: settings,
          gyroX: _gx,
          gyroY: _gy,
          gyroZ: _gz,
          accelX: _ax,
          accelY: _ay,
          accelZ: _az,
        );
        onOutput(_latest);
      },
      onError: (_) {},
    );
  }

  void startCalibration() => _processor.startCalibration();

  void stopListening() {
    _gyroSub?.cancel();
    _accelSub?.cancel();
    _gyroSub = null;
    _accelSub = null;
    _processor.reset();
    _latest = GyroOutput.zero;
  }
}
