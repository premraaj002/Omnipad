import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../networking/desktop_network_server.dart';
import '../profiles/desktop_profile_store.dart';
import '../virtual_controller/virtual_controller_driver.dart';

/// Central Windows desktop service coordinating the network receiver,
/// virtual controller driver (ViGEmBus), bidirectional rumble forwarding,
/// profiles, and diagnostic telemetry.
class DesktopReceiverService extends ChangeNotifier {
  DesktopReceiverService({
    VirtualControllerDriver? driver,
    DesktopProfileStore? profileStore,
  })  : _driver = driver ?? ViGEmNativeDriver(),
        _profileStore = profileStore ?? DesktopProfileStore() {
    _server = DesktopNetworkServer(
      onInputReceived: _onInput,
      onClientConnected: _onConnected,
      onClientDisconnected: _onDisconnected,
      onModeSwitchRequested: _onRemoteModeSwitch,
      onBatteryUpdated: _onBattery,
      onLog: addLog,
    );
  }

  final VirtualControllerDriver _driver;
  final DesktopProfileStore _profileStore;
  late final DesktopNetworkServer _server;

  StreamSubscription<HapticEvent>? _rumbleSub;
  Timer? _ppsTimer;

  ControllerMode _mode = ControllerMode.xbox360;
  GamepadInputState _liveState = const GamepadInputState();
  HapticEvent? _lastRumble;

  String? _connectedDeviceName;
  String? _connectedIp;
  int _clientBattery = 100;
  int _packetsThisSecond = 0;
  int _packetsPerSecond = 0;
  List<String> _localIps = [];
  List<ControllerProfile> _profiles = [];
  final List<String> _logs = [];

  int _tcpPort = ProtocolConstants.tcpControlPort;
  int _udpPort = ProtocolConstants.udpInputPort;
  bool _running = false;
  bool _disposed = false;
  DateTime _lastUiNotify = DateTime.fromMillisecondsSinceEpoch(0);
  GamepadInputState? _lastSubmittedState;
  bool _submitInFlight = false;

  VirtualDriverStatus get driverStatus => _driver.status;
  String? get driverError => _driver.lastError;
  ControllerMode get mode => _mode;
  ControllerMapping get mapping => ControllerMapping.forMode(_mode);
  GamepadInputState get liveState => _liveState;
  HapticEvent? get lastRumble => _lastRumble;

  String get pairingCode => _server.pairingCode;
  bool get isClientConnected => _server.isClientConnected;
  String? get connectedDeviceName => _connectedDeviceName;
  String? get connectedIp => _connectedIp;
  int get clientBattery => _clientBattery;
  int get packetsPerSecond => _packetsPerSecond;
  int get packetsReceived => _server.sequenceTracker.receivedCount;
  int get packetsDropped => _server.sequenceTracker.droppedCount;
  double get packetLossPercent => _server.sequenceTracker.packetLossPercent;
  List<String> get localIps => List.unmodifiable(_localIps);
  List<ControllerProfile> get profiles => List.unmodifiable(_profiles);
  List<String> get logs => List.unmodifiable(_logs);
  int get tcpPort => _tcpPort;
  int get udpPort => _udpPort;
  bool get isRunning => _running;

  Future<void> initialize({bool startServer = true}) async {
    _profiles = await _profileStore.loadProfiles();
    await _refreshLocalIps();
    await _driver.checkAvailability();

    _rumbleSub = _driver.rumbleEvents.listen((event) {
      _lastRumble = event;
      _server.sendHapticEvent(event);
      addLog(
        'Game rumble -> Mobile (Large=${event.largeMotor}, Small=${event.smallMotor})',
      );
      notifyListeners();
    });

    _ppsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _packetsPerSecond = _packetsThisSecond;
      _packetsThisSecond = 0;
      notifyListeners();
    });

    if (startServer) {
      await startReceiver();
    }
    notifyListeners();
  }

  Future<void> _refreshLocalIps() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      _localIps = [
        for (final iface in interfaces)
          for (final addr in iface.addresses) addr.address,
      ];
    } catch (_) {
      _localIps = ['127.0.0.1'];
    }
  }

  Future<void> startReceiver({int? tcpPort, int? udpPort}) async {
    _tcpPort = tcpPort ?? _tcpPort;
    _udpPort = udpPort ?? _udpPort;
    await _server.start(tcpPort: _tcpPort, udpPort: _udpPort);
    _running = true;
    await _plugVirtualController(_mode);
    notifyListeners();
  }

  Future<void> stopReceiver() async {
    await _driver.unplug();
    await _server.stop();
    _running = false;
    _connectedDeviceName = null;
    _connectedIp = null;
    notifyListeners();
  }

  Future<void> _plugVirtualController(ControllerMode targetMode) async {
    final available = await _driver.checkAvailability();
    if (!available) {
      addLog('ViGEmBus not detected — running in dashboard monitor mode.');
      return;
    }
    final ok = await _driver.plugIn(targetMode);
    addLog(
      ok
          ? 'Plugged in virtual ${targetMode.displayName}'
          : 'Failed to plug in ${targetMode.displayName}: ${_driver.lastError}',
    );
  }

  Future<void> setMode(ControllerMode nextMode) async {
    if (_mode == nextMode) return;
    _mode = nextMode;
    _liveState = _liveState.copyWith(mode: nextMode);
    _server.setActiveMode(nextMode);
    await _plugVirtualController(nextMode);
    addLog('Switched controller mode to ${nextMode.displayName}');
    notifyListeners();
  }

  void regeneratePairingCode() {
    _server.regeneratePairingCode();
    notifyListeners();
  }

  Future<void> pulseVirtualControllerTest() async {
    final active = GamepadInputState(
      mode: _mode,
      buttonsMask: GamepadButton.south,
      leftStickX: 0.85,
      leftStickY: 0.65,
      rightTrigger: 0.8,
    );
    _liveState = active;
    await _driver.submitInput(active);
    addLog('Sent local virtual controller test pulse (A + Stick + Trigger)');
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 600));
    final neutral = GamepadInputState(mode: _mode);
    _liveState = neutral;
    await _driver.submitInput(neutral);
    notifyListeners();
  }

  void sendTestRumble({
    int largeMotor = 200,
    int smallMotor = 140,
    HapticPattern pattern = HapticPattern.continuous,
    int durationMs = 240,
  }) {
    final event = HapticEvent(
      sequence: DateTime.now().millisecondsSinceEpoch & 0xFFFFFFFF,
      echoTimestampMs: DateTime.now().millisecondsSinceEpoch,
      largeMotor: largeMotor,
      smallMotor: smallMotor,
      pattern: pattern,
      durationMs: durationMs,
      isTest: true,
    );
    _lastRumble = event;
    _server.sendHapticEvent(event);
    addLog(
      'Sent test vibration (${pattern.label}: L=$largeMotor, S=$smallMotor)',
    );
    notifyListeners();
  }

  void _onInput(GamepadInputState state, int timestampMicros) {
    _packetsThisSecond++;
    if (state.mode != _mode) {
      _mode = state.mode;
      _plugVirtualController(_mode);
    }
    _liveState = state;
    if (!_submitInFlight && state != _lastSubmittedState) {
      _submitInFlight = true;
      _lastSubmittedState = state;
      _driver.submitInput(state).whenComplete(() => _submitInFlight = false);
    }

    // Throttle UI rebuilds to ~30Hz so 120Hz UDP packets never stall the UI thread.
    final now = DateTime.now();
    if (now.difference(_lastUiNotify).inMilliseconds >= 33) {
      _lastUiNotify = now;
      notifyListeners();
    }
  }

  void _onConnected(String deviceName, String ip, ControllerMode mode) {
    _connectedDeviceName = deviceName;
    _connectedIp = ip;
    if (_mode != mode) {
      _mode = mode;
      _plugVirtualController(mode);
    }
    notifyListeners();
  }

  void _onDisconnected(String reason) {
    addLog('Disconnected: $reason');
    _connectedDeviceName = null;
    _connectedIp = null;
    _liveState = GamepadInputState(mode: _mode);
    _driver.submitInput(_liveState);
    notifyListeners();
  }

  void _onRemoteModeSwitch(ControllerMode nextMode) {
    setMode(nextMode);
  }

  void _onBattery(int percent) {
    _clientBattery = percent;
    notifyListeners();
  }

  void addLog(String message) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _logs.insert(0, '[$ts] $message');
    if (_logs.length > 200) {
      _logs.removeLast();
    }
    notifyListeners();
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ppsTimer?.cancel();
    _rumbleSub?.cancel();
    _server.stop();
    _driver.dispose();
    super.dispose();
  }
}
