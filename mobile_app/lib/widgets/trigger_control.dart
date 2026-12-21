import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Trigger control (LT/RT or L2/R2) supporting either:
/// - [analogMode] = true: continuous drag depth `0.0..1.0` (0–100% acceleration)
/// - [analogMode] = false: instant single-click digital (`1.0` on press, `0.0` on release)
class AnalogTriggerControl extends StatefulWidget {
  const AnalogTriggerControl({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.analogMode = true,
    this.width = 92,
    this.height = 50,
    this.editMode = false,
  });

  final String label;
  final double value;
  final void Function(double value) onChanged;
  final bool analogMode;
  final double width;
  final double height;
  final bool editMode;

  @override
  State<AnalogTriggerControl> createState() => _AnalogTriggerControlState();
}

class _AnalogTriggerControlState extends State<AnalogTriggerControl> {
  void _updateDrag(Offset localPos) {
    if (widget.editMode || !widget.analogMode) return;
    // Vertical drag downward increases trigger depth smoothly from 0.15 to 1.0.
    final ratio = ((localPos.dy / widget.height) * 1.15).clamp(0.15, 1.0);
    widget.onChanged(ratio);
  }

  @override
  Widget build(BuildContext context) {
    final pct = (widget.value * 100).round();
    final active = widget.value > 0.02;

    final box = Container(
      width: widget.width,
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: OmniTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? OmniTheme.accentViolet : OmniTheme.border,
          width: 1.5,
        ),
      ),
      child: Stack(
        children: [
          FractionallySizedBox(
            widthFactor: widget.value.clamp(0.0, 1.0),
            heightFactor: 1.0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    OmniTheme.accentViolet.withValues(alpha: 0.75),
                    OmniTheme.accentCyan.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Text(
              active
                  ? (widget.analogMode ? '${widget.label} $pct%' : widget.label)
                  : widget.label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: OmniTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );

    if (!widget.analogMode) {
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: widget.editMode ? null : (_) => widget.onChanged(1.0),
        onPointerUp: widget.editMode ? null : (_) => widget.onChanged(0.0),
        onPointerCancel: widget.editMode ? null : (_) => widget.onChanged(0.0),
        child: box,
      );
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: widget.editMode ? null : (_) => widget.onChanged(1.0),
      onPointerMove:
          widget.editMode ? null : (e) => _updateDrag(e.localPosition),
      onPointerUp: widget.editMode ? null : (_) => widget.onChanged(0.0),
      onPointerCancel: widget.editMode ? null : (_) => widget.onChanged(0.0),
      child: box,
    );
  }
}

/// Digital bumper button (LB/RB or L1/R1).
class ShoulderButton extends StatelessWidget {
  const ShoulderButton({
    super.key,
    required this.label,
    required this.pressed,
    required this.onChanged,
    this.width = 88,
    this.height = 44,
    this.editMode = false,
  });

  final String label;
  final bool pressed;
  final void Function(bool pressed) onChanged;
  final double width;
  final double height;
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: editMode ? null : (_) => onChanged(true),
      onPointerUp: editMode ? null : (_) => onChanged(false),
      onPointerCancel: editMode ? null : (_) => onChanged(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 50),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: pressed ? OmniTheme.accentCyan : OmniTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: pressed ? OmniTheme.accentCyan : OmniTheme.border,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: pressed ? Colors.black : OmniTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
