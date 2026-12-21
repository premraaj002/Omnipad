import 'package:omnipad_shared/omnipad_shared.dart';

/// Discovered OmniPad Windows receiver on the local network.
class DiscoveredHost {
  const DiscoveredHost({
    required this.hostName,
    required this.ipAddress,
    required this.tcpPort,
    required this.udpPort,
    required this.activeMode,
  });

  final String hostName;
  final String ipAddress;
  final int tcpPort;
  final int udpPort;
  final ControllerMode activeMode;
}

enum ConnectionState {
  disconnected,
  connecting,
  pairing,
  connected,
  reconnecting,
}

/// Transport abstraction allowing Wi-Fi LAN now and USB/Bluetooth in the future.
abstract class OmniTransport {
  ConnectionState get connectionState;
  int get latencyMs;
  String? get connectedHostName;
  String? get lastError;

  Future<List<DiscoveredHost>> discoverHosts({Duration timeout});
  Future<bool> connectAndPair({
    required String hostIp,
    required int tcpPort,
    required String pairingCode,
    required String deviceName,
    required ControllerMode mode,
  });
  void sendInputState(GamepadInputState state);
  Future<void> sendModeSwitch(ControllerMode mode);
  Future<void> sendHeartbeat(int batteryPercent);
  Future<void> disconnect();
}
