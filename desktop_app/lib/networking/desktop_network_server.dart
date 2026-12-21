import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:omnipad_shared/omnipad_shared.dart';

/// Manages LAN UDP discovery, TCP pairing/control server, UDP input receiver,
/// and UDP haptic feedback sender.
class DesktopNetworkServer {
  DesktopNetworkServer({
    required this.onInputReceived,
    required this.onClientConnected,
    required this.onClientDisconnected,
    required this.onModeSwitchRequested,
    required this.onBatteryUpdated,
    required this.onLog,
  });

  final void Function(GamepadInputState state, int packetTimestampMicros)
      onInputReceived;
  final void Function(String deviceName, String ip, ControllerMode mode)
      onClientConnected;
  final void Function(String reason) onClientDisconnected;
  final void Function(ControllerMode mode) onModeSwitchRequested;
  final void Function(int batteryPercent) onBatteryUpdated;
  final void Function(String message) onLog;

  ServerSocket? _tcpServer;
  RawDatagramSocket? _udpInputSocket;
  RawDatagramSocket? _udpDiscoverySocket;
  Socket? _clientSocket;
  StreamSubscription<String>? _clientSub;
  Timer? _timeoutTimer;

  InternetAddress? _clientIp;
  int? _clientUdpPort;
  String? _sessionToken;
  String _pairingCode = _generatePairingCode();
  ControllerMode _activeMode = ControllerMode.xbox360;
  DateTime? _lastPacketTime;

  final PacketSequenceTracker sequenceTracker = PacketSequenceTracker();

  String get pairingCode => _pairingCode;
  bool get isClientConnected => _clientSocket != null;
  String? get clientIp => _clientIp?.address;

  static String _generatePairingCode() {
    final rng = Random.secure();
    return (100000 + rng.nextInt(900000)).toString();
  }

  void regeneratePairingCode() {
    _pairingCode = _generatePairingCode();
    onLog('Generated new pairing code: $_pairingCode');
  }

  void setActiveMode(ControllerMode mode) {
    _activeMode = mode;
    if (_clientSocket != null && _sessionToken != null) {
      _clientSocket!.write(
        TcpControlMessage.modeSwitch(mode: mode, sessionToken: _sessionToken!)
            .encodeLine(),
      );
    }
  }

  Future<void> start({
    int tcpPort = ProtocolConstants.tcpControlPort,
    int udpPort = ProtocolConstants.udpInputPort,
    int discoveryPort = ProtocolConstants.udpDiscoveryPort,
  }) async {
    await stop();

    _tcpServer = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort);
    _tcpServer!.listen(_handleTcpClient);

    _udpInputSocket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      udpPort,
    );
    _udpInputSocket!.listen(_handleUdpInput);

    _udpDiscoverySocket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      discoveryPort,
    );
    _udpDiscoverySocket!.broadcastEnabled = true;
    _udpDiscoverySocket!.listen((event) {
      if (event != RawSocketEvent.read) return;
      final dgram = _udpDiscoverySocket?.receive();
      if (dgram == null) return;
      final msg = utf8.decode(dgram.data, allowMalformed: true).trim();
      if (msg == ProtocolConstants.discoveryRequestMagic) {
        final response =
            '${ProtocolConstants.discoveryResponseMagic}|${Platform.localHostname}|$tcpPort|$udpPort|${_activeMode.id}';
        _udpDiscoverySocket?.send(
          utf8.encode(response),
          dgram.address,
          dgram.port,
        );
      }
    });

    _timeoutTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_clientSocket != null && _lastPacketTime != null) {
        final elapsed = DateTime.now().difference(_lastPacketTime!);
        if (elapsed.inMilliseconds > ProtocolConstants.connectionTimeoutMs) {
          onLog('Client heartbeat/input timed out after ${elapsed.inSeconds}s');
          _dropClient('Connection timed out');
        }
      }
    });

    onLog('Receiver listening on TCP:$tcpPort, UDP:$udpPort, Discovery:$discoveryPort');
  }

  void _handleTcpClient(Socket socket) {
    socket.setOption(SocketOption.tcpNoDelay, true);
    final remoteIp = socket.remoteAddress;
    onLog('Incoming TCP connection from ${remoteIp.address}');

    var authenticated = false;
    late StreamSubscription<String> sub;
    sub = utf8.decoder
        .bind(socket)
        .transform(const LineSplitter())
        .listen(
      (line) {
        final msg = TcpControlMessage.decodeLine(line);
        if (msg == null) return;

        if (!authenticated) {
          if (msg.type == ControlMessageType.pairRequest) {
            final code = msg.payload['pairingCode'] as String? ?? '';
            final deviceName =
                msg.payload['deviceName'] as String? ?? 'Mobile';
            final mobileUdpPort =
                msg.payload['mobileUdpPort'] as int? ?? ProtocolConstants.udpInputPort;
            final requestedMode = ControllerMode.fromId(
              msg.payload['mode'] as String? ?? 'xbox360',
            );

            if (code == _pairingCode) {
              authenticated = true;
              _dropClient('Replaced by new connection', notify: false);
              _clientSocket = socket;
              _clientSub = sub;
              _clientIp = remoteIp;
              _clientUdpPort = mobileUdpPort;
              _sessionToken =
                  'tok_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(99999)}';
              _lastPacketTime = DateTime.now();
              sequenceTracker.reset();

              socket.write(
                TcpControlMessage.pairResponse(
                  accepted: true,
                  sessionToken: _sessionToken!,
                  hostName: Platform.localHostname,
                  udpInputPort: _udpInputSocket?.port ?? ProtocolConstants.udpInputPort,
                  activeMode: requestedMode,
                ).encodeLine(),
              );
              onLog('Paired with $deviceName (${remoteIp.address})');
              onClientConnected(deviceName, remoteIp.address, requestedMode);
            } else {
              onLog('Rejected pairing from ${remoteIp.address}: invalid code');
              socket.write(
                TcpControlMessage.pairResponse(
                  accepted: false,
                  sessionToken: '',
                  hostName: Platform.localHostname,
                  udpInputPort: ProtocolConstants.udpInputPort,
                  activeMode: _activeMode,
                  reason: 'Invalid pairing code',
                ).encodeLine(),
              );
              socket.close();
            }
          }
          return;
        }

        _lastPacketTime = DateTime.now();
        switch (msg.type) {
          case ControlMessageType.ping:
            final t = msg.payload['t'] as int? ?? 0;
            socket.write(
              TcpControlMessage.pong(
                t,
                DateTime.now().millisecondsSinceEpoch,
              ).encodeLine(),
            );
          case ControlMessageType.heartbeat:
            final batt = msg.payload['batteryPercent'] as int?;
            if (batt != null) onBatteryUpdated(batt);
          case ControlMessageType.modeSwitch:
            final modeId = msg.payload['mode'] as String?;
            if (modeId != null) {
              final next = ControllerMode.fromId(modeId);
              _activeMode = next;
              onModeSwitchRequested(next);
            }
          case ControlMessageType.disconnect:
            _dropClient('Client disconnected');
          default:
            break;
        }
      },
      onError: (_) => _dropClient('TCP socket error'),
      onDone: () {
        if (authenticated && _clientSocket == socket) {
          _dropClient('TCP connection closed');
        }
      },
    );
  }

  void _handleUdpInput(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final dgram = _udpInputSocket?.receive();
    if (dgram == null) return;
    if (_clientIp != null && dgram.address.address != _clientIp!.address) {
      return;
    }

    final decoded = UdpPacketCodec.decodeInputPacket(dgram.data);
    if (decoded == null) return;
    if (!sequenceTracker.accept(decoded.sequence)) return;

    _lastPacketTime = DateTime.now();
    onInputReceived(decoded.state, decoded.timestampMicros);
  }

  /// Sends a [HapticEvent] (from game rumble or dashboard test) to the paired phone.
  void sendHapticEvent(HapticEvent event) {
    final udp = _udpInputSocket;
    final ip = _clientIp;
    final port = _clientUdpPort;
    if (udp == null || ip == null || port == null) return;
    final bytes = UdpPacketCodec.encodeHapticPacket(event);
    udp.send(bytes, ip, port);
  }

  void _dropClient(String reason, {bool notify = true}) {
    _clientSub?.cancel();
    _clientSub = null;
    try {
      _clientSocket?.destroy();
    } catch (_) {}
    _clientSocket = null;
    _clientIp = null;
    _clientUdpPort = null;
    _sessionToken = null;
    if (notify) {
      onClientDisconnected(reason);
    }
  }

  Future<void> stop() async {
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    _dropClient('Server stopped', notify: false);
    await _tcpServer?.close();
    _tcpServer = null;
    _udpInputSocket?.close();
    _udpInputSocket = null;
    _udpDiscoverySocket?.close();
    _udpDiscoverySocket = null;
  }
}
