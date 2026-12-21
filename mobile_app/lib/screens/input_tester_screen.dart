import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../controllers/gamepad_controller.dart';
import '../core/theme.dart';

/// Live controller testing screen displaying real-time button states,
/// analog stick coordinates, continuous triggers, gyro output, and rumble events.
class InputTesterScreen extends StatelessWidget {
  const InputTesterScreen({super.key, required this.controller});

  final GamepadController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Controller Tester')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.state;
          final mapping = controller.mapping;
          final rumble = controller.lastRumbleEvent;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mode: ${controller.mode.displayName} • Packets Sent: ${controller.packetsSent}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Left Stick: (${s.leftStickX.toStringAsFixed(3)}, ${s.leftStickY.toStringAsFixed(3)})',
                      ),
                      Text(
                        'Right Stick: (${s.rightStickX.toStringAsFixed(3)}, ${s.rightStickY.toStringAsFixed(3)})',
                      ),
                      Text(
                        '${mapping.leftTriggerLabel}: ${(s.leftTrigger * 100).toStringAsFixed(1)}% • '
                        '${mapping.rightTriggerLabel}: ${(s.rightTrigger * 100).toStringAsFixed(1)}%',
                      ),
                      Text(
                        'Gyro Output: (${controller.gyroOutput.x.toStringAsFixed(3)}, ${controller.gyroOutput.y.toStringAsFixed(3)})',
                      ),
                      Text(
                        rumble == null
                            ? 'Last Game Rumble: None'
                            : 'Last Game Rumble: Large=${rumble.largeMotor} Small=${rumble.smallMotor}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Digital Button States',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final bit in GamepadButton.allButtons)
                    Chip(
                      backgroundColor: s.isPressed(bit)
                          ? OmniTheme.accentCyan
                          : OmniTheme.surfaceElevated,
                      label: Text(
                        mapping.descriptorFor(bit).label,
                        style: TextStyle(
                          color: s.isPressed(bit)
                              ? Colors.black
                              : OmniTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
