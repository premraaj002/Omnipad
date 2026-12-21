import 'dart:convert';

import '../models/controller_mode.dart';

/// Message types exchanged over the reliable TCP control channel.
enum ControlMessageType {
  pairRequest('pair_request'),
  pairResponse('pair_response'),
  modeSwitch('mode_switch'),
  heartbeat('heartbeat'),
  ping('ping'),
  pong('pong'),
  hapticTest('haptic_test'),
  disconnect('disconnect'),
  error('error');

  const ControlMessageType(this.wireName);

  final String wireName;

  static ControlMessageType? fromWireName(String? name) {
    for (final value in values) {
      if (value.wireName == name) return value;
    }
    return null;
  }
}

/// JSON-line control message for pairing, authentication, mode switching, and RTT pings.
class TcpControlMessage {
  const TcpControlMessage({
    required this.type,
    required this.payload,
  });

  final ControlMessageType type;
  final Map<String, dynamic> payload;

  String encodeLine() => '${jsonEncode({'type': type.wireName, 'payload': payload})}\n';

  static TcpControlMessage? decodeLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      final type = ControlMessageType.fromWireName(decoded['type'] as String?);
      if (type == null) return null;
      final payload =
          (decoded['payload'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      return TcpControlMessage(type: type, payload: payload);
    } catch (_) {
      return null;
    }
  }

  factory TcpControlMessage.pairRequest({
    required String deviceName,
    required String pairingCode,
    required int mobileUdpPort,
    required ControllerMode mode,
  }) =>
      TcpControlMessage(
        type: ControlMessageType.pairRequest,
        payload: {
          'deviceName': deviceName,
          'pairingCode': pairingCode,
          'mobileUdpPort': mobileUdpPort,
          'mode': mode.id,
        },
      );

  factory TcpControlMessage.pairResponse({
    required bool accepted,
    required String sessionToken,
    required String hostName,
    required int udpInputPort,
    required ControllerMode activeMode,
    String? reason,
  }) =>
      TcpControlMessage(
        type: ControlMessageType.pairResponse,
        payload: {
          'accepted': accepted,
          'sessionToken': sessionToken,
          'hostName': hostName,
          'udpInputPort': udpInputPort,
          'activeMode': activeMode.id,
          if (reason != null) 'reason': reason,
        },
      );

  factory TcpControlMessage.modeSwitch({
    required ControllerMode mode,
    required String sessionToken,
  }) =>
      TcpControlMessage(
        type: ControlMessageType.modeSwitch,
        payload: {
          'mode': mode.id,
          'sessionToken': sessionToken,
        },
      );

  factory TcpControlMessage.heartbeat({
    required String sessionToken,
    required int batteryPercent,
  }) =>
      TcpControlMessage(
        type: ControlMessageType.heartbeat,
        payload: {
          'sessionToken': sessionToken,
          'batteryPercent': batteryPercent,
        },
      );

  factory TcpControlMessage.ping(int clientTimestampMs) => TcpControlMessage(
        type: ControlMessageType.ping,
        payload: {'t': clientTimestampMs},
      );

  factory TcpControlMessage.pong(int clientTimestampMs, int serverTimestampMs) =>
      TcpControlMessage(
        type: ControlMessageType.pong,
        payload: {'t': clientTimestampMs, 's': serverTimestampMs},
      );
}
