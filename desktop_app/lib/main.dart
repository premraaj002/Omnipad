import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'screens/dashboard_screen.dart';
import 'services/desktop_receiver_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final service = DesktopReceiverService();
  await service.initialize();
  runApp(OmniPadDesktopApp(service: service));
}

class OmniPadDesktopApp extends StatelessWidget {
  const OmniPadDesktopApp({super.key, required this.service});

  final DesktopReceiverService service;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniPad Desktop Receiver',
      debugShowCheckedModeBanner: false,
      theme: DesktopTheme.darkTheme(),
      home: DashboardScreen(service: service),
    );
  }
}
