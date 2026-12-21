import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controllers/gamepad_controller.dart';
import 'core/theme.dart';
import 'screens/controller_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final controller = GamepadController();
  await controller.initialize();

  runApp(OmniPadMobileApp(controller: controller));
}

class OmniPadMobileApp extends StatelessWidget {
  const OmniPadMobileApp({super.key, required this.controller});

  final GamepadController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniPad',
      debugShowCheckedModeBanner: false,
      theme: OmniTheme.darkTheme(),
      home: ControllerScreen(controller: controller),
    );
  }
}
