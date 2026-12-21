import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../core/theme.dart';

/// Diamond 4-button action cluster adapting automatically to Xbox or PlayStation mode.
class FaceButtonsCluster extends StatelessWidget {
  const FaceButtonsCluster({
    super.key,
    required this.mapping,
    required this.buttonsMask,
    required this.onButtonChanged,
    this.size = 148,
    this.editMode = false,
  });

  final ControllerMapping mapping;
  final int buttonsMask;
  final void Function(int bit, bool pressed) onButtonChanged;
  final double size;
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    final btnSize = size * 0.34;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            child: _FaceButton(
              descriptor: mapping.descriptorFor(GamepadButton.north),
              pressed: (buttonsMask & GamepadButton.north) != 0,
              size: btnSize,
              editMode: editMode,
              onChanged: (p) => onButtonChanged(GamepadButton.north, p),
            ),
          ),
          Positioned(
            bottom: 0,
            child: _FaceButton(
              descriptor: mapping.descriptorFor(GamepadButton.south),
              pressed: (buttonsMask & GamepadButton.south) != 0,
              size: btnSize,
              editMode: editMode,
              onChanged: (p) => onButtonChanged(GamepadButton.south, p),
            ),
          ),
          Positioned(
            left: 0,
            child: _FaceButton(
              descriptor: mapping.descriptorFor(GamepadButton.west),
              pressed: (buttonsMask & GamepadButton.west) != 0,
              size: btnSize,
              editMode: editMode,
              onChanged: (p) => onButtonChanged(GamepadButton.west, p),
            ),
          ),
          Positioned(
            right: 0,
            child: _FaceButton(
              descriptor: mapping.descriptorFor(GamepadButton.east),
              pressed: (buttonsMask & GamepadButton.east) != 0,
              size: btnSize,
              editMode: editMode,
              onChanged: (p) => onButtonChanged(GamepadButton.east, p),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaceButton extends StatelessWidget {
  const _FaceButton({
    required this.descriptor,
    required this.pressed,
    required this.size,
    required this.editMode,
    required this.onChanged,
  });

  final ButtonDescriptor descriptor;
  final bool pressed;
  final double size;
  final bool editMode;
  final void Function(bool pressed) onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = Color(descriptor.colorHex);
    return Listener(
      onPointerDown: editMode ? null : (_) => onChanged(true),
      onPointerUp: editMode ? null : (_) => onChanged(false),
      onPointerCancel: editMode ? null : (_) => onChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: pressed
                ? [accent, accent.withValues(alpha: 0.75)]
                : [OmniTheme.surfaceElevated, OmniTheme.surface],
          ),
          border: Border.all(
            color: pressed ? Colors.white : accent.withValues(alpha: 0.75),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: pressed ? 0.45 : 0.12),
              blurRadius: pressed ? 16 : 6,
            ),
          ],
        ),
        child: Center(
          child: Text(
            descriptor.shortLabel,
            style: TextStyle(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800,
              color: pressed ? Colors.black : accent,
            ),
          ),
        ),
      ),
    );
  }
}
