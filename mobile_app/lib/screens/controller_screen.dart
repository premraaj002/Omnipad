import 'package:flutter/material.dart' hide ConnectionState;
import 'package:omnipad_shared/omnipad_shared.dart';

import '../controllers/gamepad_controller.dart';
import '../core/theme.dart';
import '../networking/transport_channel.dart';
import '../widgets/analog_stick.dart';
import '../widgets/dpad_widget.dart';
import '../widgets/face_buttons_cluster.dart';
import '../widgets/layout_editable_wrapper.dart';
import '../widgets/trigger_control.dart';
import 'input_tester_screen.dart';
import 'pairing_screen.dart';
import 'settings_screen.dart';

/// Primary landscape gaming controller interface.
class ControllerScreen extends StatelessWidget {
  const ControllerScreen({super.key, required this.controller});

  final GamepadController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final mapping = controller.mapping;
        final state = controller.state;
        final layout = controller.activeProfile.layout;
        final editMode = controller.editMode;

        ControlLayoutItem item(String id) =>
            layout[id] ??
            ControllerProfile.defaultLayout()[id] ??
            const ControlLayoutItem(id: 'fallback', x: 0.5, y: 0.5);

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 1.25,
                colors: [Color(0xFF131C30), OmniTheme.bgDark],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  if (!controller.fullScreenMode)
                    _TopHudBar(controller: controller),
                  if (editMode && !controller.fullScreenMode)
                    Container(
                      width: double.infinity,
                      color: OmniTheme.accentAmber.withValues(alpha: 0.16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.drag_indicator,
                            size: 16,
                            color: OmniTheme.accentAmber,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Layout Edit Mode: Drag controls to move, tap a control to resize or adjust opacity.',
                              style: TextStyle(
                                fontSize: 12,
                                color: OmniTheme.accentAmber,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: controller.restoreDefaultLayout,
                            child: const Text('Restore Default'),
                          ),
                          FilledButton.tonal(
                            onPressed: controller.toggleEditMode,
                            child: const Text('Done'),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final canvasSize = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return Stack(
                          children: [
                            // L2 / LT
                            LayoutEditableWrapper(
                              item: item('l2'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) =>
                                  controller.updateControlLayout('l2', u),
                              child: AnalogTriggerControl(
                                label: mapping.leftTriggerLabel,
                                value: state.leftTrigger,
                                analogMode: controller.analogTriggers,
                                editMode: editMode,
                                onChanged: controller.setLeftTrigger,
                              ),
                            ),
                            // L1 / LB
                            LayoutEditableWrapper(
                              item: item('l1'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) =>
                                  controller.updateControlLayout('l1', u),
                              child: ShoulderButton(
                                label: mapping
                                    .descriptorFor(GamepadButton.leftShoulder)
                                    .shortLabel,
                                pressed: state
                                    .isPressed(GamepadButton.leftShoulder),
                                editMode: editMode,
                                onChanged: (p) => controller.setButton(
                                  GamepadButton.leftShoulder,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.shoulderStrength,
                                ),
                              ),
                            ),
                            // R1 / RB
                            LayoutEditableWrapper(
                              item: item('r1'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) =>
                                  controller.updateControlLayout('r1', u),
                              child: ShoulderButton(
                                label: mapping
                                    .descriptorFor(GamepadButton.rightShoulder)
                                    .shortLabel,
                                pressed: state
                                    .isPressed(GamepadButton.rightShoulder),
                                editMode: editMode,
                                onChanged: (p) => controller.setButton(
                                  GamepadButton.rightShoulder,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.shoulderStrength,
                                ),
                              ),
                            ),
                            // R2 / RT
                            LayoutEditableWrapper(
                              item: item('r2'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) =>
                                  controller.updateControlLayout('r2', u),
                              child: AnalogTriggerControl(
                                label: mapping.rightTriggerLabel,
                                value: state.rightTrigger,
                                analogMode: controller.analogTriggers,
                                editMode: editMode,
                                onChanged: controller.setRightTrigger,
                              ),
                            ),
                            // Left Analog Stick
                            LayoutEditableWrapper(
                              item: item('left_stick'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) => controller.updateControlLayout(
                                  'left_stick', u),
                              child: AnalogStick(
                                label: 'L',
                                externalX: state.leftStickX,
                                externalY: state.leftStickY,
                                thumbPressed:
                                    state.isPressed(GamepadButton.leftThumb),
                                editMode: editMode,
                                onChanged: controller.setLeftStick,
                                onThumbClick: (p) => controller.setButton(
                                  GamepadButton.leftThumb,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.faceButtonStrength,
                                ),
                              ),
                            ),
                            // D-Pad
                            LayoutEditableWrapper(
                              item: item('dpad'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) =>
                                  controller.updateControlLayout('dpad', u),
                              child: DpadWidget(
                                buttonsMask: state.buttonsMask,
                                editMode: editMode,
                                onDirectionChanged: (bit, p) =>
                                    controller.setButton(
                                  bit,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.dpadStrength,
                                ),
                              ),
                            ),
                            // Face Buttons
                            LayoutEditableWrapper(
                              item: item('face_buttons'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) => controller.updateControlLayout(
                                  'face_buttons', u),
                              child: FaceButtonsCluster(
                                mapping: mapping,
                                buttonsMask: state.buttonsMask,
                                editMode: editMode,
                                onButtonChanged: (bit, p) =>
                                    controller.setButton(
                                  bit,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.faceButtonStrength,
                                ),
                              ),
                            ),
                            // Right Analog Stick
                            LayoutEditableWrapper(
                              item: item('right_stick'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) => controller.updateControlLayout(
                                  'right_stick', u),
                              child: AnalogStick(
                                label: 'R',
                                accentColor: OmniTheme.accentViolet,
                                externalX: state.rightStickX,
                                externalY: state.rightStickY,
                                thumbPressed:
                                    state.isPressed(GamepadButton.rightThumb),
                                editMode: editMode,
                                onChanged: controller.setRightStick,
                                onThumbClick: (p) => controller.setButton(
                                  GamepadButton.rightThumb,
                                  p,
                                  hapticStrength:
                                      controller.hapticSettings.faceButtonStrength,
                                ),
                              ),
                            ),
                            // Center Cluster (Back/Create, Guide/PS, Start/Options)
                            LayoutEditableWrapper(
                              item: item('center_cluster'),
                              canvasSize: canvasSize,
                              editMode: editMode,
                              onUpdate: (u) => controller.updateControlLayout(
                                  'center_cluster', u),
                              child: _CenterSystemCluster(
                                controller: controller,
                                editMode: editMode,
                              ),
                            ),
                            if (controller.fullScreenMode)
                              Positioned(
                                top: 6,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: Opacity(
                                    opacity: 0.45,
                                    child: InkWell(
                                      onTap: controller.toggleFullScreenMode,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: OmniTheme.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: OmniTheme.border,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.fullscreen_exit,
                                              size: 16,
                                              color: OmniTheme.textPrimary,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Exit Fullscreen',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopHudBar extends StatelessWidget {
  const _TopHudBar({required this.controller});

  final GamepadController controller;

  @override
  Widget build(BuildContext context) {
    final conn = controller.connectionState;
    final statusColor = switch (conn) {
      ConnectionState.connected => OmniTheme.accentEmerald,
      ConnectionState.connecting ||
      ConnectionState.pairing ||
      ConnectionState.reconnecting =>
        OmniTheme.accentAmber,
      ConnectionState.disconnected => OmniTheme.accentRose,
    };

    final statusText = switch (conn) {
      ConnectionState.connected =>
        '${controller.connectedHostName ?? "PC"} • ${controller.latencyMs} ms',
      ConnectionState.connecting => 'Connecting...',
      ConnectionState.pairing => 'Pairing...',
      ConnectionState.reconnecting => 'Reconnecting...',
      ConnectionState.disconnected => 'Disconnected',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xCC0D1320),
        border: Border(bottom: BorderSide(color: OmniTheme.border)),
      ),
      child: Row(
        children: [
          // Connection pill
          InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PairingScreen(controller: controller),
              ),
            ),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Mode Selector (Xbox / PlayStation)
          SegmentedButton<ControllerMode>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            segments: const [
              ButtonSegment(
                value: ControllerMode.xbox360,
                label: Text('Xbox'),
              ),
              ButtonSegment(
                value: ControllerMode.dualShock4,
                label: Text('PlayStation'),
              ),
            ],
            selected: {controller.mode},
            onSelectionChanged: (sel) => controller.setMode(sel.first),
          ),
          const Spacer(),
          // Gyro toggle
          _HudToggleChip(
            icon: Icons.screen_rotation_alt,
            label: 'Gyro',
            active: controller.gyroSettings.enabled,
            onTap: controller.toggleGyro,
          ),
          const SizedBox(width: 6),
          // Haptic toggle
          _HudToggleChip(
            icon: Icons.vibration,
            label: 'Haptics',
            active: controller.hapticSettings.enabled,
            onTap: controller.toggleHaptics,
          ),
          const SizedBox(width: 8),
          // Battery indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: OmniTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: OmniTheme.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  controller.batteryPercent > 20
                      ? Icons.battery_std
                      : Icons.battery_alert,
                  size: 15,
                  color: controller.batteryPercent > 20
                      ? OmniTheme.accentEmerald
                      : OmniTheme.accentRose,
                ),
                const SizedBox(width: 3),
                Text(
                  '${controller.batteryPercent}%',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Full Screen Mode',
            icon: const Icon(Icons.fullscreen),
            onPressed: controller.toggleFullScreenMode,
          ),
          IconButton(
            tooltip: 'Edit Layout',
            icon: Icon(
              Icons.tune,
              color: controller.editMode
                  ? OmniTheme.accentAmber
                  : OmniTheme.textPrimary,
            ),
            onPressed: controller.toggleEditMode,
          ),
          IconButton(
            tooltip: 'Controller Tester',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => InputTesterScreen(controller: controller),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings & Profiles',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudToggleChip extends StatelessWidget {
  const _HudToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? OmniTheme.accentCyan.withValues(alpha: 0.18)
              : OmniTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? OmniTheme.accentCyan : OmniTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? OmniTheme.accentCyan : OmniTheme.textMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: active ? OmniTheme.accentCyan : OmniTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterSystemCluster extends StatelessWidget {
  const _CenterSystemCluster({
    required this.controller,
    required this.editMode,
  });

  final GamepadController controller;
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    final mapping = controller.mapping;
    final state = controller.state;
    final strength = controller.hapticSettings.systemButtonStrength;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SystemPillButton(
          label: mapping.descriptorFor(GamepadButton.back).shortLabel,
          pressed: state.isPressed(GamepadButton.back),
          editMode: editMode,
          onChanged: (p) => controller.setButton(
            GamepadButton.back,
            p,
            hapticStrength: strength,
          ),
        ),
        const SizedBox(width: 10),
        _SystemPillButton(
          label: mapping.descriptorFor(GamepadButton.guide).shortLabel,
          pressed: state.isPressed(GamepadButton.guide),
          accent: Color(mapping.descriptorFor(GamepadButton.guide).colorHex),
          isCircular: true,
          editMode: editMode,
          onChanged: (p) => controller.setButton(
            GamepadButton.guide,
            p,
            hapticStrength: strength,
          ),
        ),
        const SizedBox(width: 10),
        _SystemPillButton(
          label: mapping.descriptorFor(GamepadButton.start).shortLabel,
          pressed: state.isPressed(GamepadButton.start),
          editMode: editMode,
          onChanged: (p) => controller.setButton(
            GamepadButton.start,
            p,
            hapticStrength: strength,
          ),
        ),
      ],
    );
  }
}

class _SystemPillButton extends StatelessWidget {
  const _SystemPillButton({
    required this.label,
    required this.pressed,
    required this.onChanged,
    this.accent = OmniTheme.accentCyan,
    this.isCircular = false,
    this.editMode = false,
  });

  final String label;
  final bool pressed;
  final void Function(bool pressed) onChanged;
  final Color accent;
  final bool isCircular;
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: editMode ? null : (_) => onChanged(true),
      onPointerUp: editMode ? null : (_) => onChanged(false),
      onPointerCancel: editMode ? null : (_) => onChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: isCircular ? 48 : 66,
        height: isCircular ? 48 : 34,
        decoration: BoxDecoration(
          shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isCircular ? null : BorderRadius.circular(16),
          color: pressed ? accent : OmniTheme.surfaceElevated,
          border: Border.all(
            color: pressed ? Colors.white : accent.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: pressed ? Colors.black : OmniTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
