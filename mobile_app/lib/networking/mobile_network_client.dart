import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:omnipad_shared/omnipad_shared.dart';

import 'transport_channel.dart';

/// Wi-Fi LAN implementation of [OmniTransport] using:
/// - UDP broadcast for host discovery
/// - TCP JSON-lines for pairing, auth, mode switch, heartbeat, and RTT ping/pong
/// - UDP binary packets (32B input, 20B haptic) for low-latency streaming
class WifiLanTransport implements OmniTransport {
  WifiLanTransport({
    required this.onStateChanged,
    required this.onHapticEvent,
    required this.onModeChangedByHost,
  });

  final void Function() onStateChanged;
  final void Function(HapticEvent event) onHapticEvent;
  final void Function(ControllerMode mode) onModeChangedByHost;

  ConnectionState _connectionState = ConnectionState.disconnected;
  @override
  ConnectionState get connectionState => _connectionState;

  int _latencyMs = 0;
  @override
  int get latencyMs => _latencyMs;

  String? _connectedHostName;
  @override
  String? get connectedHostName => _connectedHostName;

  String? _lastError;
  @override
  String? get lastError => _lastError;

  Socket? _tcpSocket;
  RawDatagramSocket? _udpSocket;
  StreamSubscription<String>? _tcpSub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  String? _sessionToken;
  InternetAddress? _hostAddress;
  int _hostUdpPort = ProtocolConstants.udpInputPort;
  int _sequence = 0;

  // Saved for automatic reconnection.
  String? _lastHostIp;
  int _lastTcpPort = ProtocolConstants.tcpControlPort;
  String? _lastPairingCode;
  String _lastDeviceName = 'Android';
  ControllerMode _lastMode = ControllerMode.xbox360;
  bool _manualDisconnect = false;
  int _reconnectAttempts = 0;

  int get packetsSent => _sequence;

  @override
  Future<List<DiscoveredHost>> discoverHosts({
    Duration timeout = const Duration(milliseconds: 1400),
  }) async {
    final hosts = <String, DiscoveredHost>{};
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;
        final msg = utf8.decode(datagram.data, allowMalformed: true).trim();
        final parts = msg.split('|');
        if (parts.length >= 5 &&
            parts[0] == ProtocolConstants.discoveryResponseMagic) {
          final ip = datagram.address.address;
          hosts[ip] = DiscoveredHost(
            hostName: parts[1],
            ipAddress: ip,
            tcpPort: int.tryParse(parts[2]) ?? ProtocolConstants.tcpControlPort,
            udpPort: int.tryParse(parts[3]) ?? ProtocolConstants.udpInputPort,
            activeMode: ControllerMode.fromId(parts[4]),
          );
        }
      });

      final payload = utf8.encode(ProtocolConstants.discoveryRequestMagic);
      socket.send(
        payload,
        InternetAddress('255.255.255.255'),
        ProtocolConstants.udpDiscoveryPort,
      );
      await Future<void>.delayed(timeout);
    } catch (e) {
      _lastError = 'Discovery error: $e';
    } finally {
      socket?.close();
    }
    return hosts.values.toList();
  }

  @override
  Future<bool> connectAndPair({
    required String hostIp,
    required int tcpPort,
    required String pairingCode,
    required String deviceName,
    required ControllerMode mode,
  }) async {
    _manualDisconnect = false;
    _lastHostIp = hostIp.trim();
    _lastTcpPort = tcpPort;
    _lastPairingCode = pairingCode.trim();
    _lastDeviceName = deviceName;
    _lastMode = mode;
    _lastError = null;

    await _closeSockets();
    _setState(ConnectionState.connecting);

    try {
      _udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _udpSocket!.listen(_handleUdpEvent);

      _tcpSocket = await Socket.connect(
        _lastHostIp!,
        tcpPort,
        timeout: const Duration(seconds: 4),
      );
      _tcpSocket!.setOption(SocketOption.tcpNoDelay, true);
      _hostAddress = _tcpSocket!.remoteAddress;

      _setState(ConnectionState.pairing);

      final completer = Completer<bool>();
      _tcpSub = utf8.decoder
          .bind(_tcpSocket!)
          .transform(const LineSplitter())
          .listen(
        (line) {
          final msg = TcpControlMessage.decodeLine(line);
          if (msg == null) return;
          if (!completer.isCompleted &&
              msg.type == ControlMessageType.pairResponse) {
            final accepted = msg.payload['accepted'] as bool? ?? false;
            if (accepted) {
              _sessionToken = msg.payload['sessionToken'] as String? ?? '';
              _connectedHostName =
                  msg.payload['hostName'] as String? ?? _lastHostIp;
              _hostUdpPort = msg.payload['udpInputPort'] as int? ??
                  ProtocolConstants.udpInputPort;
              _reconnectAttempts = 0;
              _setState(ConnectionState.connected);
              _startPingTimer();
              completer.complete(true);
            } else {
              _lastError =
                  msg.payload['reason'] as String? ?? 'Pairing rejected';
              _setState(ConnectionState.disconnected);
              completer.complete(false);
            }
            return;
          }
          _handleTcpMessage(msg);
        },
        onError: (Object err) {
          _lastError = 'TCP error: $err';
          if (!completer.isCompleted) completer.complete(false);
          _handleUnexpectedDrop();
        },
        onDone: () {
          if (!completer.isCompleted) {
            _lastError = 'Connection closed during pairing';
            completer.complete(false);
          }
          _handleUnexpectedDrop();
        },
      );

      final req = TcpControlMessage.pairRequest(
        deviceName: deviceName,
        pairingCode: pairingCode,
        mobileUdpPort: _udpSocket!.port,
        mode: mode,
      );
      _tcpSocket!.write(req.encodeLine());

      return await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          _lastError = 'Pairing timed out';
          _setState(ConnectionState.disconnected);
          return false;
        },
      );
    } catch (e) {
      _lastError = 'Connection failed: $e';
      _setState(ConnectionState.disconnected);
      await _closeSockets();
      return false;
    }
  }

  void _handleUdpEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final datagram = _udpSocket?.receive();
    if (datagram == null) return;
    final haptic = UdpPacketCodec.decodeHapticPacket(datagram.data);
    if (haptic != null) {
      onHapticEvent(haptic);
    }
  }

  void _handleTcpMessage(TcpControlMessage msg) {
    switch (msg.type) {
      case ControlMessageType.pong:
        final sentMs = msg.payload['t'] as int?;
        if (sentMs != null) {
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          _latencyMs = (nowMs - sentMs).clamp(0, 9999);
          onStateChanged();
        }
      case ControlMessageType.modeSwitch:
        final modeId = msg.payload['mode'] as String?;
        if (modeId != null) {
          _lastMode = ControllerMode.fromId(modeId);
          onModeChangedByHost(_lastMode);
        }
      case ControlMessageType.hapticTest:
        final large = msg.payload['largeMotor'] as int? ?? 180;
        final small = msg.payload['smallMotor'] as int? ?? 180;
        final pattern = HapticPattern.fromWireValue(
          msg.payload['pattern'] as int? ?? 0,
        );
        onHapticEvent(
          HapticEvent(
            sequence: 0,
            echoTimestampMs: DateTime.now().millisecondsSinceEpoch,
            largeMotor: large,
            smallMotor: small,
            pattern: pattern,
            durationMs: 180,
            isTest: true,
          ),
        );
      case ControlMessageType.disconnect:
        _manualDisconnect = true;
        disconnect();
      default:
        break;
    }
  }

  @override
  void sendInputState(GamepadInputState state) {
    if (_connectionState != ConnectionState.connected) return;
    final udp = _udpSocket;
    final addr = _hostAddress;
    if (udp == null || addr == null) return;

    _sequence = (_sequence + 1) & 0xFFFFFFFF;
    final bytes = UdpPacketCodec.encodeInputPacket(
      sequence: _sequence,
      timestampMicros: DateTime.now().microsecondsSinceEpoch,
      state: state,
    );
    udp.send(bytes, addr, _hostUdpPort);
  }

  @override
  Future<void> sendModeSwitch(ControllerMode mode) async {
    _lastMode = mode;
    final token = _sessionToken;
    if (_tcpSocket == null || token == null) return;
    _tcpSocket!.write(
      TcpControlMessage.modeSwitch(mode: mode, sessionToken: token).encodeLine(),
    );
  }

  @override
  Future<void> sendHeartbeat(int batteryPercent) async {
    final token = _sessionToken;
    if (_tcpSocket == null ||
        token == null ||
        _connectionState != ConnectionState.connected) {
      return;
    }
    _tcpSocket!.write(
      TcpControlMessage.heartbeat(
        sessionToken: token,
        batteryPercent: batteryPercent,
      ).encodeLine(),
    );
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_connectionState == ConnectionState.connected && _tcpSocket != null) {
        _tcpSocket!.write(
          TcpControlMessage.ping(DateTime.now().millisecondsSinceEpoch)
              .encodeLine(),
        );
      }
    });
  }

  void _handleUnexpectedDrop() {
    if (_manualDisconnect || _lastHostIp == null || _lastPairingCode == null) {
      _setState(ConnectionState.disconnected);
      return;
    }
    if (_reconnectAttempts >= 5) {
      _lastError = 'Unable to reconnect after 5 attempts';
      _setState(ConnectionState.disconnected);
      return;
    }
    _setState(ConnectionState.reconnecting);
    _reconnectTimer?.cancel();
    final delaySec = (1 << _reconnectAttempts).clamp(1, 8);
    _reconnectAttempts++;
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (!_manualDisconnect) {
        connectAndPair(
          hostIp: _lastHostIp!,
          tcpPort: _lastTcpPort,
          pairingCode: _lastPairingCode!,
          deviceName: _lastDeviceName,
          mode: _lastMode,
        );
      }
    });
  }

  @override
  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    if (_tcpSocket != null) {
      try {
        _tcpSocket!.write(
          const TcpControlMessage(
            type: ControlMessageType.disconnect,
            payload: {},
          ).encodeLine(),
        );
      } catch (_) {}
    }
    await _closeSockets();
    _sessionToken = null;
    _connectedHostName = null;
    _latencyMs = 0;
    _setState(ConnectionState.disconnected);
  }

  Future<void> _closeSockets() async {
    _pingTimer?.cancel();
    await _tcpSub?.cancel();
    _tcpSub = null;
    try {
      await _tcpSocket?.close();
    } catch (_) {}
    _tcpSocket = null;
    _udpSocket?.close();
    _udpSocket = null;
  }

  void _setState(ConnectionState next) {
    _connectionState = next;
    onStateChanged();
  }
}
