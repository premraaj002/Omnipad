import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omnipad_mobile/controllers/gamepad_controller.dart';
import 'package:omnipad_mobile/main.dart';
import 'package:omnipad_shared/omnipad_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ControllerScreen switches labels between Xbox and PlayStation modes',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final controller = GamepadController();
    await tester.runAsync(() => controller.initialize());
    addTearDown(controller.dispose);

    await tester.pumpWidget(OmniPadMobileApp(controller: controller));
    await tester.pump();

    // Xbox labels visible initially
    expect(find.text('A'), findsOneWidget);
    expect(find.text('LB'), findsOneWidget);
    expect(find.text('LT'), findsOneWidget);

    // Switch to PlayStation mode
    await tester.tap(find.text('PlayStation'));
    await tester.pump();

    expect(find.text('✕'), findsOneWidget);
    expect(find.text('L1'), findsOneWidget);
    expect(find.text('L2'), findsOneWidget);
  });

  test('GamepadController updates sticks, triggers, and buttons', () async {
    final controller = GamepadController();
    await controller.initialize();
    addTearDown(controller.dispose);

    controller.setButton(GamepadButton.south, true);
    expect(controller.state.isPressed(GamepadButton.south), isTrue);

    controller.setLeftStick(0.75, -0.5);
    expect(controller.state.leftStickX, closeTo(0.75, 0.001));
    expect(controller.state.leftStickY, closeTo(-0.5, 0.001));

    controller.setRightTrigger(0.62);
    expect(controller.state.rightTrigger, closeTo(0.62, 0.001));

    controller.setAnalogTriggers(false);
    expect(controller.analogTriggers, isFalse);

    controller.toggleFullScreenMode();
    expect(controller.fullScreenMode, isTrue);
  });
}
