import 'dart:typed_data';

import 'package:omnipad_shared/omnipad_shared.dart';
import 'package:test/test.dart';

void main() {
  group('ControllerMapping (Xbox & PlayStation)', () {
    test('Xbox mode maps A/B/X/Y, LB/RB, LT/RT, Start/Back/Guide', () {
      final xbox = ControllerMapping.forMode(ControllerMode.xbox360);
      expect(xbox.descriptorFor(GamepadButton.south).label, 'A');
      expect(xbox.descriptorFor(GamepadButton.east).label, 'B');
      expect(xbox.descriptorFor(GamepadButton.west).label, 'X');
      expect(xbox.descriptorFor(GamepadButton.north).label, 'Y');
      expect(xbox.descriptorFor(GamepadButton.leftShoulder).label, 'LB');
      expect(xbox.descriptorFor(GamepadButton.rightShoulder).label, 'RB');
      expect(xbox.leftTriggerLabel, 'LT');
      expect(xbox.rightTriggerLabel, 'RT');
      expect(xbox.descriptorFor(GamepadButton.start).label, 'Start');
      expect(xbox.descriptorFor(GamepadButton.back).label, 'Back');
      expect(xbox.descriptorFor(GamepadButton.guide).label, 'Xbox Guide');
    });

    test('PlayStation mode maps Cross/Circle/Square/Triangle, L1/R1, L2/R2, Options/Create/PS', () {
      final ps = ControllerMapping.forMode(ControllerMode.dualShock4);
      expect(ps.descriptorFor(GamepadButton.south).label, 'Cross');
      expect(ps.descriptorFor(GamepadButton.east).label, 'Circle');
      expect(ps.descriptorFor(GamepadButton.west).label, 'Square');
      expect(ps.descriptorFor(GamepadButton.north).label, 'Triangle');
      expect(ps.descriptorFor(GamepadButton.leftShoulder).label, 'L1');
      expect(ps.descriptorFor(GamepadButton.rightShoulder).label, 'R1');
      expect(ps.leftTriggerLabel, 'L2');
      expect(ps.rightTriggerLabel, 'R2');
      expect(ps.descriptorFor(GamepadButton.start).label, 'Options');
      expect(ps.descriptorFor(GamepadButton.back).label, 'Create');
      expect(ps.descriptorFor(GamepadButton.guide).label, 'PS');
    });
  });

  group('UdpPacketCodec', () {
    test('round-trips 32-byte input packet with analog sticks, triggers, and buttons', () {
      final state = GamepadInputState(
        mode: ControllerMode.dualShock4,
        buttonsMask: GamepadButton.south |
            GamepadButton.north |
            GamepadButton.dpadLeft |
            GamepadButton.rightShoulder,
        leftStickX: -0.75,
        leftStickY: 0.5,
        rightStickX: 1.0,
        rightStickY: -1.0,
        leftTrigger: 0.35,
        rightTrigger: 0.92,
        gyroActive: true,
      );

      final bytes = UdpPacketCodec.encodeInputPacket(
        sequence: 42,
        timestampMicros: 123456789,
        state: state,
      );

      expect(bytes.length, ProtocolConstants.inputPacketSize);

      final decoded = UdpPacketCodec.decodeInputPacket(bytes);
      expect(decoded, isNotNull);
      expect(decoded!.sequence, 42);
      expect(decoded.timestampMicros, 123456789);
      expect(decoded.state.mode, ControllerMode.dualShock4);
      expect(decoded.state.gyroActive, isTrue);
      expect(decoded.state.buttonsMask, state.buttonsMask);
      expect(decoded.state.leftStickX, closeTo(-0.75, 0.001));
      expect(decoded.state.leftStickY, closeTo(0.5, 0.001));
      expect(decoded.state.rightStickX, closeTo(1.0, 0.001));
      expect(decoded.state.rightStickY, closeTo(-1.0, 0.001));
      expect(decoded.state.leftTrigger, closeTo(0.35, 0.001));
      expect(decoded.state.rightTrigger, closeTo(0.92, 0.001));
    });

    test('round-trips 20-byte haptic packet with motors, lightbar, and pattern', () {
      const event = HapticEvent(
        sequence: 7,
        echoTimestampMs: 998877,
        largeMotor: 210,
        smallMotor: 95,
        lightbarR: 12,
        lightbarG: 180,
        lightbarB: 255,
        pattern: HapticPattern.pulse,
        durationMs: 250,
        isTest: true,
      );

      final bytes = UdpPacketCodec.encodeHapticPacket(event);
      expect(bytes.length, ProtocolConstants.hapticPacketSize);

      final decoded = UdpPacketCodec.decodeHapticPacket(bytes);
      expect(decoded, event);
    });

    test('rejects truncated or corrupted packets', () {
      expect(UdpPacketCodec.decodeInputPacket(Uint8List(10)), isNull);
      expect(UdpPacketCodec.decodeHapticPacket(Uint8List(19)), isNull);

      final badMagic = Uint8List(ProtocolConstants.inputPacketSize);
      expect(UdpPacketCodec.decodeInputPacket(badMagic), isNull);
    });
  });

  group('PacketSequenceTracker', () {
    test('tracks packet loss and rejects out-of-order packets', () {
      final tracker = PacketSequenceTracker();
      expect(tracker.accept(1), isTrue);
      expect(tracker.accept(2), isTrue);
      expect(tracker.accept(5), isTrue); // 3 and 4 dropped
      expect(tracker.accept(4), isFalse); // out of order
      expect(tracker.accept(5), isFalse); // duplicate

      expect(tracker.receivedCount, 3);
      expect(tracker.droppedCount, 2);
      expect(tracker.outOfOrderCount, 2);
      expect(tracker.packetLossPercent, closeTo(40.0, 0.01));
    });
  });

  group('GyroProcessor', () {
    test('calibrates bias, applies dead zone, inversion, and smoothing', () {
      final processor = GyroProcessor();
      var settings = const GyroSettings(
        enabled: true,
        sensitivityX: 1.5,
        sensitivityY: 1.5,
        deadZone: 0.05,
        smoothing: 0.0,
        invertX: true,
      );

      processor.startCalibration();
      GyroSettings? calibrated;
      for (var i = 0; i < 40; i++) {
        calibrated = processor.feedCalibrationSample(0.1, -0.2, 0.05, settings);
      }
      expect(calibrated, isNotNull);
      expect(calibrated!.biasX, closeTo(0.1, 0.0001));
      expect(calibrated.biasY, closeTo(-0.2, 0.0001));
      expect(calibrated.biasZ, closeTo(0.05, 0.0001));

      // Stationary sample after calibration should produce zero output.
      final stationary = processor.process(
        settings: calibrated,
        gyroX: 0.1,
        gyroY: -0.2,
        gyroZ: 0.05,
      );
      expect(stationary.x, 0.0);
      expect(stationary.y, 0.0);

      // Positive yaw rotation with invertX=true should produce negative X output.
      final rotated = processor.process(
        settings: calibrated,
        gyroX: 0.1,
        gyroY: -0.2,
        gyroZ: 1.5,
      );
      expect(rotated.x, lessThan(0.0));
    });

    test('tilt steering maps phone roll/pitch to [-1, 1]', () {
      final processor = GyroProcessor();
      const settings = GyroSettings(
        enabled: true,
        tiltSteeringMode: true,
        sensitivityX: 1.0,
        sensitivityY: 1.0,
        deadZone: 0.02,
        smoothing: 0.0,
      );

      final tiltedRight = processor.process(
        settings: settings,
        gyroX: 0,
        gyroY: 0,
        gyroZ: 0,
        accelX: 0,
        accelY: 6.9,
        accelZ: 6.9,
      );
      expect(tiltedRight.x, greaterThan(0.5));
      expect(tiltedRight.x, lessThanOrEqualTo(1.0));
    });
  });

  group('TcpControlMessage & ControllerProfile', () {
    test('serializes and deserializes TCP control messages', () {
      final req = TcpControlMessage.pairRequest(
        deviceName: 'Pixel 9',
        pairingCode: '482910',
        mobileUdpPort: 47200,
        mode: ControllerMode.dualShock4,
      );
      final parsed = TcpControlMessage.decodeLine(req.encodeLine());
      expect(parsed, isNotNull);
      expect(parsed!.type, ControlMessageType.pairRequest);
      expect(parsed.payload['pairingCode'], '482910');
      expect(parsed.payload['mode'], 'dualshock4');
    });

    test('serializes and deserializes ControllerProfile', () {
      final profile = ControllerProfile.createDefault(
        id: 'fps',
        name: 'FPS Gyro',
        mode: ControllerMode.xbox360,
      );
      final rotatedLayout = Map<String, ControlLayoutItem>.from(profile.layout);
      rotatedLayout['r2'] = rotatedLayout['r2']!.copyWith(rotationDeg: 90.0);
      final updated = profile.copyWith(layout: rotatedLayout);
      final roundTrip = ControllerProfile.fromJson(updated.toJson());
      expect(roundTrip.id, 'fps');
      expect(roundTrip.name, 'FPS Gyro');
      expect(roundTrip.layout.length, profile.layout.length);
      expect(roundTrip.layout['r2']?.rotationDeg, 90.0);
    });
  });
}
