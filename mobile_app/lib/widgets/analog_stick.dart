import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Multi-touch virtual analog stick outputting normalized `[-1.0, 1.0]` axes.
class AnalogStick extends StatefulWidget {
  const AnalogStick({
    super.key,
    required this.label,
    required this.onChanged,
    required this.onThumbClick,
    this.thumbPressed = false,
    this.externalX = 0.0,
    this.externalY = 0.0,
    this.size = 136,
    this.accentColor = OmniTheme.accentCyan,
    this.editMode = false,
  });

  final String label;
  final void Function(double x, double y) onChanged;
  final void Function(bool pressed) onThumbClick;
  final bool thumbPressed;
  final double externalX;
  final double externalY;
  final double size;
  final Color accentColor;
  final bool editMode;

  @override
  State<AnalogStick> createState() => _AnalogStickState();
}

class _AnalogStickState extends State<AnalogStick> {
  double _dx = 0.0;
  double _dy = 0.0;
  bool _active = false;

  void _updateFromLocal(Offset localPos) {
    if (widget.editMode) return;
    final radius = widget.size / 2.0;
    // Shorter travel radius gives higher effective DPI / faster 100% reach.
    final maxTravel = radius * 0.55;
    final center = Offset(radius, radius);
    var delta = localPos - center;
    final dist = delta.distance;
    if (dist > maxTravel && dist > 0) {
      delta = Offset(
        delta.dx / dist * maxTravel,
        delta.dy / dist * maxTravel,
      );
    }
    final nx = (delta.dx / maxTravel).clamp(-1.0, 1.0);
    // Gamepad Y axis: up is +1.0, down is -1.0 (or standard XInput: up=+1, down=-1).
    final ny = (-delta.dy / maxTravel).clamp(-1.0, 1.0);
    setState(() {
      _dx = nx;
      _dy = ny;
      _active = true;
    });
    widget.onChanged(nx, ny);
  }

  void _reset() {
    setState(() {
      _dx = 0.0;
      _dy = 0.0;
      _active = false;
    });
    widget.onChanged(0.0, 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size / 2.0;
    final maxTravel = radius * 0.55;
    final displayX = _active ? _dx : widget.externalX;
    final displayY = _active ? _dy : widget.externalY;
    final knobOffset = Offset(
      displayX * maxTravel,
      -displayY * maxTravel,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown:
              widget.editMode ? null : (e) => _updateFromLocal(e.localPosition),
          onPointerMove:
              widget.editMode ? null : (e) => _updateFromLocal(e.localPosition),
          onPointerUp: widget.editMode ? null : (_) => _reset(),
          onPointerCancel: widget.editMode ? null : (_) => _reset(),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF1A2336), Color(0xFF0E1420)],
              ),
              border: Border.all(
                color: _active
                    ? widget.accentColor.withValues(alpha: 0.85)
                    : OmniTheme.border,
                width: 2,
              ),
              boxShadow: _active
                  ? [
                      BoxShadow(
                        color: widget.accentColor.withValues(alpha: 0.25),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Subtle deadzone / crosshair guide
                Container(
                  width: widget.size * 0.34,
                  height: widget.size * 0.34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: OmniTheme.border.withValues(alpha: 0.45),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: knobOffset,
                  child: Container(
                    width: math.max(44, widget.size * 0.42),
                    height: math.max(44, widget.size * 0.42),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _active
                            ? [
                                widget.accentColor,
                                widget.accentColor.withValues(alpha: 0.65),
                              ]
                            : [
                                const Color(0xFF334155),
                                const Color(0xFF1E293B),
                              ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _active ? Colors.black : OmniTheme.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown:
              widget.editMode ? null : (_) => widget.onThumbClick(true),
          onPointerUp:
              widget.editMode ? null : (_) => widget.onThumbClick(false),
          onPointerCancel:
              widget.editMode ? null : (_) => widget.onThumbClick(false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: widget.thumbPressed
                  ? widget.accentColor
                  : OmniTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: OmniTheme.border),
            ),
            child: Text(
              '${widget.label} Click',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: widget.thumbPressed ? Colors.black : OmniTheme.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
