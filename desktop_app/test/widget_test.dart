import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omnipad_desktop/main.dart';
import 'package:omnipad_desktop/networking/desktop_network_server.dart';
import 'package:omnipad_desktop/services/desktop_receiver_service.dart';
import 'package:omnipad_desktop/virtual_controller/virtual_controller_driver.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

void main() {
  test('End-to-end TCP pairing, UDP input streaming, and bidirectional haptic transmission',
      () async {
    final driver = DiagnosticLoopbackDriver();
    await driver.plugIn(ControllerMode.xbox360);

    final receivedInputs = <GamepadInputState>[];
    final server = DesktopNetworkServer(
      onInputReceived: (s, _) {
        receivedInputs.add(s);
        driver.submitInput(s);
      },
      onClientConnected: (_, _, _) {},
      onClientDisconnected: (_) {},
      onModeSwitchRequested: (_) {},
      onBatteryUpdated: (_) {},
      onLog: (_) {},
    );

    const tcpPort = 47302;
    const udpPort = 47300;
    const discPort = 47301;
    await server.start(
      tcpPort: tcpPort,
      udpPort: udpPort,
      discoveryPort: discPort,
    );
    addTearDown(() async {
      await server.stop();
      await driver.dispose();
    });

    // Mobile UDP socket
    final mobileUdp = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(mobileUdp.close);

    final hapticCompleter = Completer<HapticEvent>();
    mobileUdp.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      final dgram = mobileUdp.receive();
      if (dgram == null) return;
      final parsed = UdpPacketCodec.decodeHapticPacket(dgram.data);
      if (parsed != null && !hapticCompleter.isCompleted) {
        hapticCompleter.complete(parsed);
      }
    });

    // Pair over TCP
    final tcp = await Socket.connect(InternetAddress.loopbackIPv4, tcpPort);
    addTearDown(tcp.close);

    final pairCompleter = Completer<TcpControlMessage>();
    utf8.decoder.bind(tcp).transform(const LineSplitter()).listen((line) {
      final msg = TcpControlMessage.decodeLine(line);
      if (msg != null &&
          msg.type == ControlMessageType.pairResponse &&
          !pairCompleter.isCompleted) {
        pairCompleter.complete(msg);
      }
    });

    tcp.write(
      TcpControlMessage.pairRequest(
        deviceName: 'TestPhone',
        pairingCode: server.pairingCode,
        mobileUdpPort: mobileUdp.port,
        mode: ControllerMode.dualShock4,
      ).encodeLine(),
    );

    final pairResp = await pairCompleter.future.timeout(const Duration(seconds: 3));
    expect(pairResp.payload['accepted'], isTrue);

    // Stream UDP input packet
    final input = const GamepadInputState(
      mode: ControllerMode.dualShock4,
      buttonsMask: GamepadButton.south | GamepadButton.rightShoulder,
      leftStickX: 0.5,
      rightTrigger: 0.85,
    );
    final pkt = UdpPacketCodec.encodeInputPacket(
      sequence: 1,
      timestampMicros: 1000,
      state: input,
    );
    mobileUdp.send(pkt, InternetAddress.loopbackIPv4, udpPort);

    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(receivedInputs, isNotEmpty);
    expect(driver.lastSubmitted?.buttonsMask, input.buttonsMask);
    expect(driver.lastSubmitted?.leftStickX, closeTo(0.5, 0.001));
    expect(driver.lastSubmitted?.rightTrigger, closeTo(0.85, 0.001));

    // Bidirectional haptic transmission: Desktop sends rumble -> Mobile receives UDP haptic packet
    const rumble = HapticEvent(
      sequence: 9,
      echoTimestampMs: 555,
      largeMotor: 200,
      smallMotor: 120,
      lightbarR: 0,
      lightbarG: 128,
      lightbarB: 255,
    );
    server.sendHapticEvent(rumble);

    final receivedHaptic =
        await hapticCompleter.future.timeout(const Duration(seconds: 3));
    expect(receivedHaptic.largeMotor, 200);
    expect(receivedHaptic.smallMotor, 120);
    expect(receivedHaptic.lightbarB, 255);
  });

  testWidgets('DashboardScreen renders and switches between Xbox 360 and PlayStation (DS4)',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final service = DesktopReceiverService(driver: DiagnosticLoopbackDriver());
    await tester.runAsync(() => service.initialize(startServer: false));
    addTearDown(service.dispose);

    await tester.pumpWidget(OmniPadDesktopApp(service: service));
    await tester.pump();

    expect(find.text('Device Pairing'), findsOneWidget);
    expect(find.text('Xbox 360'), findsOneWidget);
    expect(find.text('PlayStation (DS4)'), findsOneWidget);

    await tester.tap(find.text('PlayStation (DS4)'));
    await tester.pump();
    expect(service.mode, ControllerMode.dualShock4);
  });
}
