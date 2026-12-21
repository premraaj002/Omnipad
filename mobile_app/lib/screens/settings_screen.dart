import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../controllers/gamepad_controller.dart';
import '../core/theme.dart';

/// Gyroscope tuning, Haptics configuration, and Persistent Profile management.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final GamepadController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controller Settings & Profiles')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final gyro = controller.gyroSettings;
          final haptics = controller.hapticSettings;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _SectionTitle('Profiles'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final p in controller.profiles)
                            ChoiceChip(
                              label: Text(p.name),
                              selected: p.id == controller.activeProfile.id,
                              onSelected: (_) => controller.selectProfile(p.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Analog Triggers (LT/RT, L2/R2)'),
                        subtitle: Text(
                          controller.analogTriggers
                              ? 'Analog 0–100% (drag for partial throttle/brake)'
                              : 'Single-Click Digital (instant 100% on press)',
                        ),
                        value: controller.analogTriggers,
                        onChanged: controller.setAnalogTriggers,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: () => _promptNewProfile(context),
                            icon: const Icon(Icons.add),
                            label: const Text('Save As New Profile'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: controller.restoreDefaultLayout,
                            icon: const Icon(Icons.restore),
                            label: const Text('Reset Layout'),
                          ),
                          if (controller.profiles.length > 1) ...[
                            const SizedBox(width: 10),
                            TextButton.icon(
                              onPressed: () => controller
                                  .deleteProfile(controller.activeProfile.id),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: OmniTheme.accentRose,
                              ),
                              label: const Text(
                                'Delete Active',
                                style: TextStyle(color: OmniTheme.accentRose),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Gyroscope & Motion Control'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Enable Gyroscope Motion Control'),
                        subtitle: Text(
                          'Live Output: X=${controller.gyroOutput.x.toStringAsFixed(2)}, Y=${controller.gyroOutput.y.toStringAsFixed(2)}',
                        ),
                        value: gyro.enabled,
                        onChanged: (v) => controller
                            .updateGyroSettings(gyro.copyWith(enabled: v)),
                      ),
                      SwitchListTile(
                        title: const Text('Tilt Steering Mode (Racing)'),
                        subtitle: const Text(
                          'Uses phone tilt angle instead of angular velocity aiming',
                        ),
                        value: gyro.tiltSteeringMode,
                        onChanged: (v) => controller.updateGyroSettings(
                          gyro.copyWith(tiltSteeringMode: v),
                        ),
                      ),
                      ListTile(
                        title: const Text('Target Controller Axis'),
                        trailing: DropdownButton<GyroTargetAxis>(
                          value: gyro.targetAxis,
                          items: GyroTargetAxis.values
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a,
                                  child: Text(a.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              controller.updateGyroSettings(
                                gyro.copyWith(targetAxis: v),
                              );
                            }
                          },
                        ),
                      ),
                      _SliderRow(
                        label: 'Sensitivity X',
                        value: gyro.sensitivityX,
                        min: 0.2,
                        max: 4.0,
                        onChanged: (v) => controller.updateGyroSettings(
                          gyro.copyWith(sensitivityX: v),
                        ),
                      ),
                      _SliderRow(
                        label: 'Sensitivity Y',
                        value: gyro.sensitivityY,
                        min: 0.2,
                        max: 4.0,
                        onChanged: (v) => controller.updateGyroSettings(
                          gyro.copyWith(sensitivityY: v),
                        ),
                      ),
                      _SliderRow(
                        label: 'Dead Zone',
                        value: gyro.deadZone,
                        min: 0.0,
                        max: 0.25,
                        onChanged: (v) => controller.updateGyroSettings(
                          gyro.copyWith(deadZone: v),
                        ),
                      ),
                      _SliderRow(
                        label: 'Smoothing Filter',
                        value: gyro.smoothing,
                        min: 0.0,
                        max: 0.9,
                        onChanged: (v) => controller.updateGyroSettings(
                          gyro.copyWith(smoothing: v),
                        ),
                      ),
                      Wrap(
                        spacing: 12,
                        children: [
                          FilterChip(
                            label: const Text('Enable X'),
                            selected: gyro.enableX,
                            onSelected: (v) => controller.updateGyroSettings(
                              gyro.copyWith(enableX: v),
                            ),
                          ),
                          FilterChip(
                            label: const Text('Enable Y'),
                            selected: gyro.enableY,
                            onSelected: (v) => controller.updateGyroSettings(
                              gyro.copyWith(enableY: v),
                            ),
                          ),
                          FilterChip(
                            label: const Text('Invert X'),
                            selected: gyro.invertX,
                            onSelected: (v) => controller.updateGyroSettings(
                              gyro.copyWith(invertX: v),
                            ),
                          ),
                          FilterChip(
                            label: const Text('Invert Y'),
                            selected: gyro.invertY,
                            onSelected: (v) => controller.updateGyroSettings(
                              gyro.copyWith(invertY: v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: controller.calibrateGyro,
                        icon: const Icon(Icons.compass_calibration),
                        label: Text(
                          controller.isCalibratingGyro
                              ? 'Calibrating... Hold Still'
                              : 'Calibrate Gyroscope (Zero Drift)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Haptic Feedback & Game Rumble'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Enable Haptic Feedback'),
                        value: haptics.enabled,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(enabled: v),
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('Sync PC Game Rumble'),
                        subtitle: const Text(
                          'Receives real-time vibration events from Windows games',
                        ),
                        value: haptics.gameRumbleEnabled,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(gameRumbleEnabled: v),
                        ),
                      ),
                      _SliderRow(
                        label: 'Global Intensity',
                        value: haptics.globalIntensity,
                        min: 0.1,
                        max: 1.0,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(globalIntensity: v),
                        ),
                      ),
                      _StrengthDropdown(
                        label: 'Face Buttons (A/B/X/Y)',
                        value: haptics.faceButtonStrength,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(faceButtonStrength: v),
                        ),
                      ),
                      _StrengthDropdown(
                        label: 'Shoulder Buttons (LB/RB)',
                        value: haptics.shoulderStrength,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(shoulderStrength: v),
                        ),
                      ),
                      _StrengthDropdown(
                        label: 'Triggers (LT/RT)',
                        value: haptics.triggerStrength,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(triggerStrength: v),
                        ),
                      ),
                      _StrengthDropdown(
                        label: 'D-Pad',
                        value: haptics.dpadStrength,
                        onChanged: (v) => controller.updateHapticSettings(
                          haptics.copyWith(dpadStrength: v),
                        ),
                      ),
                      const Divider(),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final pat in [
                            HapticPattern.light,
                            HapticPattern.medium,
                            HapticPattern.strong,
                            HapticPattern.pulse,
                          ])
                            OutlinedButton(
                              onPressed: () => controller.testLocalHaptic(pat),
                              child: Text('Test ${pat.label}'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _promptNewProfile(BuildContext context) async {
    final textCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Profile Name'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. FPS Gyro / Racing'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (name != null && name.isNotEmpty) {
      controller.createProfile(name);
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: OmniTheme.accentCyan,
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final void Function(double) onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 140, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(value.toStringAsFixed(2), textAlign: TextAlign.end),
        ),
      ],
    );
  }
}

class _StrengthDropdown extends StatelessWidget {
  const _StrengthDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: DropdownButton<int>(
        value: value.clamp(0, 3),
        items: const [
          DropdownMenuItem(value: 0, child: Text('Off')),
          DropdownMenuItem(value: 1, child: Text('Light')),
          DropdownMenuItem(value: 2, child: Text('Medium')),
          DropdownMenuItem(value: 3, child: Text('Strong')),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
}
