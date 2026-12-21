import 'dart:typed_data';

import '../constants/protocol_constants.dart';
import '../models/controller_mode.dart';
import '../models/gamepad_input_state.dart';
import '../models/haptic_event.dart';

/// Decoded UDP controller input packet including sequence and timing metadata.
class DecodedInputPacket {
  const DecodedInputPacket({
    required this.sequence,
    required this.timestampMicros,
    required this.state,
  });

  final int sequence;
  final int timestampMicros;
  final GamepadInputState state;
}

/// Compact binary encoder/decoder for low-latency UDP input and haptic packets.
abstract final class UdpPacketCodec {
  static int _clampAxisToInt16(double value) =>
      (value.clamp(-1.0, 1.0) * 32767.0).round().clamp(-32767, 32767);

  static double _int16ToAxis(int raw) =>
      (raw / 32767.0).clamp(-1.0, 1.0);

  static int _clampTriggerToUint16(double value) =>
      (value.clamp(0.0, 1.0) * 65535.0).round().clamp(0, 65535);

  static double _uint16ToTrigger(int raw) =>
      (raw / 65535.0).clamp(0.0, 1.0);

  /// Encodes [GamepadInputState] into a fixed 32-byte big-endian binary packet.
  static Uint8List encodeInputPacket({
    required int sequence,
    required int timestampMicros,
    required GamepadInputState state,
  }) {
    final buffer = ByteData(ProtocolConstants.inputPacketSize);
    buffer.setUint16(0, ProtocolConstants.inputPacketMagic, Endian.big);
    buffer.setUint8(2, ProtocolConstants.protocolVersion);

    var flags = state.mode.wireValue & 0x01;
    if (state.gyroActive) {
      flags |= 0x02;
    }
    buffer.setUint8(3, flags);
    buffer.setUint32(4, sequence & 0xFFFFFFFF, Endian.big);
    buffer.setUint64(8, timestampMicros, Endian.big);
    buffer.setUint32(16, state.buttonsMask & 0xFFFFFFFF, Endian.big);
    buffer.setInt16(20, _clampAxisToInt16(state.leftStickX), Endian.big);
    buffer.setInt16(22, _clampAxisToInt16(state.leftStickY), Endian.big);
    buffer.setInt16(24, _clampAxisToInt16(state.rightStickX), Endian.big);
    buffer.setInt16(26, _clampAxisToInt16(state.rightStickY), Endian.big);
    buffer.setUint16(28, _clampTriggerToUint16(state.leftTrigger), Endian.big);
    buffer.setUint16(30, _clampTriggerToUint16(state.rightTrigger), Endian.big);

    return buffer.buffer.asUint8List();
  }

  /// Decodes a 32-byte binary input packet, or returns `null` if invalid.
  static DecodedInputPacket? decodeInputPacket(Uint8List bytes) {
    if (bytes.length < ProtocolConstants.inputPacketSize) {
      return null;
    }
    final buffer = ByteData.sublistView(bytes);
    if (buffer.getUint16(0, Endian.big) != ProtocolConstants.inputPacketMagic) {
      return null;
    }
    if (buffer.getUint8(2) != ProtocolConstants.protocolVersion) {
      return null;
    }

    final flags = buffer.getUint8(3);
    final mode = ControllerMode.fromWireValue(flags & 0x01);
    final gyroActive = (flags & 0x02) != 0;
    final sequence = buffer.getUint32(4, Endian.big);
    final timestampMicros = buffer.getUint64(8, Endian.big);
    final buttonsMask = buffer.getUint32(16, Endian.big);

    final state = GamepadInputState(
      mode: mode,
      buttonsMask: buttonsMask,
      leftStickX: _int16ToAxis(buffer.getInt16(20, Endian.big)),
      leftStickY: _int16ToAxis(buffer.getInt16(22, Endian.big)),
      rightStickX: _int16ToAxis(buffer.getInt16(24, Endian.big)),
      rightStickY: _int16ToAxis(buffer.getInt16(26, Endian.big)),
      leftTrigger: _uint16ToTrigger(buffer.getUint16(28, Endian.big)),
      rightTrigger: _uint16ToTrigger(buffer.getUint16(30, Endian.big)),
      gyroActive: gyroActive,
    );

    return DecodedInputPacket(
      sequence: sequence,
      timestampMicros: timestampMicros,
      state: state,
    );
  }

  /// Encodes a [HapticEvent] into a fixed 20-byte big-endian binary packet.
  static Uint8List encodeHapticPacket(HapticEvent event) {
    final buffer = ByteData(ProtocolConstants.hapticPacketSize);
    buffer.setUint16(0, ProtocolConstants.hapticPacketMagic, Endian.big);
    buffer.setUint8(2, ProtocolConstants.protocolVersion);
    buffer.setUint8(3, event.isTest ? 0x01 : 0x00);
    buffer.setUint32(4, event.sequence & 0xFFFFFFFF, Endian.big);
    buffer.setUint32(8, event.echoTimestampMs & 0xFFFFFFFF, Endian.big);
    buffer.setUint8(12, event.largeMotor.clamp(0, 255));
    buffer.setUint8(13, event.smallMotor.clamp(0, 255));
    buffer.setUint8(14, event.lightbarR.clamp(0, 255));
    buffer.setUint8(15, event.lightbarG.clamp(0, 255));
    buffer.setUint8(16, event.lightbarB.clamp(0, 255));
    buffer.setUint8(17, event.pattern.wireValue & 0xFF);
    buffer.setUint16(18, event.durationMs.clamp(0, 65535), Endian.big);
    return buffer.buffer.asUint8List();
  }

  /// Decodes a 20-byte binary haptic packet, or returns `null` if invalid.
  static HapticEvent? decodeHapticPacket(Uint8List bytes) {
    if (bytes.length < ProtocolConstants.hapticPacketSize) {
      return null;
    }
    final buffer = ByteData.sublistView(bytes);
    if (buffer.getUint16(0, Endian.big) !=
        ProtocolConstants.hapticPacketMagic) {
      return null;
    }
    if (buffer.getUint8(2) != ProtocolConstants.protocolVersion) {
      return null;
    }

    final flags = buffer.getUint8(3);
    return HapticEvent(
      sequence: buffer.getUint32(4, Endian.big),
      echoTimestampMs: buffer.getUint32(8, Endian.big),
      largeMotor: buffer.getUint8(12),
      smallMotor: buffer.getUint8(13),
      lightbarR: buffer.getUint8(14),
      lightbarG: buffer.getUint8(15),
      lightbarB: buffer.getUint8(16),
      pattern: HapticPattern.fromWireValue(buffer.getUint8(17)),
      durationMs: buffer.getUint16(18, Endian.big),
      isTest: (flags & 0x01) != 0,
    );
  }
}

/// Tracks UDP packet sequence numbers, out-of-order drops, and packet loss.
class PacketSequenceTracker {
  int? _lastSequence;
  int receivedCount = 0;
  int droppedCount = 0;
  int outOfOrderCount = 0;

  /// Returns `true` if [sequence] is newer than the last accepted packet.
  bool accept(int sequence) {
    final last = _lastSequence;
    if (last == null) {
      _lastSequence = sequence;
      receivedCount++;
      return true;
    }

    // Handle 32-bit wrap-around using signed 32-bit delta.
    final delta = (sequence - last).toSigned(32);
    if (delta <= 0) {
      outOfOrderCount++;
      return false;
    }

    if (delta > 1) {
      droppedCount += (delta - 1);
    }
    _lastSequence = sequence;
    receivedCount++;
    return true;
  }

  double get packetLossPercent {
    final totalExpected = receivedCount + droppedCount;
    if (totalExpected == 0) return 0.0;
    return (droppedCount / totalExpected) * 100.0;
  }

  void reset() {
    _lastSequence = null;
    receivedCount = 0;
    droppedCount = 0;
    outOfOrderCount = 0;
  }
}
