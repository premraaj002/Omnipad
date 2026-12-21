import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../core/theme.dart';

/// 8-way touch-sliding D-Pad widget.
class DpadWidget extends StatefulWidget {
  const DpadWidget({
    super.key,
    required this.buttonsMask,
    required this.onDirectionChanged,
    this.size = 128,
    this.editMode = false,
  });

  final int buttonsMask;
  final void Function(int bit, bool pressed) onDirectionChanged;
  final double size;
  final bool editMode;

  @override
  State<DpadWidget> createState() => _DpadWidgetState();
}

class _DpadWidgetState extends State<DpadWidget> {
  void _handleTouch(Offset localPos) {
    if (widget.editMode) return;
    final half = widget.size / 2.0;
    final dx = localPos.dx - half;
    final dy = localPos.dy - half;
    final dead = widget.size * 0.14;

    widget.onDirectionChanged(GamepadButton.dpadLeft, dx < -dead);
    widget.onDirectionChanged(GamepadButton.dpadRight, dx > dead);
    widget.onDirectionChanged(GamepadButton.dpadUp, dy < -dead);
    widget.onDirectionChanged(GamepadButton.dpadDown, dy > dead);
  }

  void _releaseAll() {
    widget.onDirectionChanged(GamepadButton.dpadUp, false);
    widget.onDirectionChanged(GamepadButton.dpadDown, false);
    widget.onDirectionChanged(GamepadButton.dpadLeft, false);
    widget.onDirectionChanged(GamepadButton.dpadRight, false);
  }

  bool _pressed(int bit) => (widget.buttonsMask & bit) != 0;

  @override
  Widget build(BuildContext context) {
    final arm = widget.size * 0.34;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown:
          widget.editMode ? null : (e) => _handleTouch(e.localPosition),
      onPointerMove:
          widget.editMode ? null : (e) => _handleTouch(e.localPosition),
      onPointerUp: widget.editMode ? null : (_) => _releaseAll(),
      onPointerCancel: widget.editMode ? null : (_) => _releaseAll(),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Cross background
            Container(
              width: widget.size * 0.94,
              height: widget.size * 0.94,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: OmniTheme.surface.withValues(alpha: 0.72),
                border: Border.all(color: OmniTheme.border),
              ),
            ),
            Positioned(
              top: 4,
              child: _DpadArm(
                width: arm,
                height: arm,
                icon: Icons.keyboard_arrow_up_rounded,
                active: _pressed(GamepadButton.dpadUp),
              ),
            ),
            Positioned(
              bottom: 4,
              child: _DpadArm(
                width: arm,
                height: arm,
                icon: Icons.keyboard_arrow_down_rounded,
                active: _pressed(GamepadButton.dpadDown),
              ),
            ),
            Positioned(
              left: 4,
              child: _DpadArm(
                width: arm,
                height: arm,
                icon: Icons.keyboard_arrow_left_rounded,
                active: _pressed(GamepadButton.dpadLeft),
              ),
            ),
            Positioned(
              right: 4,
              child: _DpadArm(
                width: arm,
                height: arm,
                icon: Icons.keyboard_arrow_right_rounded,
                active: _pressed(GamepadButton.dpadRight),
              ),
            ),
            Container(
              width: arm * 0.7,
              height: arm * 0.7,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DpadArm extends StatelessWidget {
  const _DpadArm({
    required this.width,
    required this.height,
    required this.icon,
    required this.active,
  });

  final double width;
  final double height;
  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 50),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: active ? OmniTheme.accentCyan : OmniTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? OmniTheme.accentCyan : OmniTheme.border,
        ),
      ),
      child: Icon(
        icon,
        size: width * 0.65,
        color: active ? Colors.black : OmniTheme.textPrimary,
      ),
    );
  }
}
