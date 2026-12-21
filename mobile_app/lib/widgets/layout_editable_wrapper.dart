import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:omnipad_shared/omnipad_shared.dart';

import '../core/theme.dart';

/// Positions a control group on the landscape canvas and enables drag, resize,
/// rotation, and opacity adjustment when [editMode] is active.
class LayoutEditableWrapper extends StatelessWidget {
  const LayoutEditableWrapper({
    super.key,
    required this.item,
    required this.canvasSize,
    required this.editMode,
    required this.onUpdate,
    required this.child,
  });

  final ControlLayoutItem item;
  final Size canvasSize;
  final bool editMode;
  final void Function(ControlLayoutItem updated) onUpdate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final left = item.x * canvasSize.width;
    final top = item.y * canvasSize.height;

    return Positioned(
      left: left,
      top: top,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Opacity(
          opacity: item.opacity,
          child: Transform.rotate(
            angle: item.rotationDeg * math.pi / 180.0,
            child: Transform.scale(
              scale: item.scale,
              child: editMode
                ? GestureDetector(
                    onPanUpdate: (details) {
                      onUpdate(
                        item.copyWith(
                          x: item.x + details.delta.dx / canvasSize.width,
                          y: item.y + details.delta.dy / canvasSize.height,
                        ),
                      );
                    },
                    onLongPress: () => _showControlEditor(context),
                    onTap: () => _showControlEditor(context),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: OmniTheme.accentAmber,
                          width: 2,
                        ),
                        color: OmniTheme.accentAmber.withValues(alpha: 0.08),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          child,
                          Positioned(
                            right: -6,
                            top: -10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: OmniTheme.accentAmber,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'EDIT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : child,
            ),
          ),
        ),
      ),
    );
  }

  void _showControlEditor(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: OmniTheme.surface,
      builder: (ctx) {
        var current = item;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customize "${item.id}"',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(width: 80, child: Text('Size')),
                      Expanded(
                        child: Slider(
                          value: current.scale,
                          min: 0.6,
                          max: 1.6,
                          onChanged: (v) {
                            current = current.copyWith(scale: v);
                            setModalState(() {});
                            onUpdate(current);
                          },
                        ),
                      ),
                      Text('${(current.scale * 100).round()}%'),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 80, child: Text('Opacity')),
                      Expanded(
                        child: Slider(
                          value: current.opacity,
                          min: 0.25,
                          max: 1.0,
                          onChanged: (v) {
                            current = current.copyWith(opacity: v);
                            setModalState(() {});
                            onUpdate(current);
                          },
                        ),
                      ),
                      Text('${(current.opacity * 100).round()}%'),
                    ],
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 80, child: Text('Rotate')),
                      Expanded(
                        child: Slider(
                          value: current.rotationDeg,
                          min: -180.0,
                          max: 180.0,
                          onChanged: (v) {
                            current = current.copyWith(rotationDeg: v);
                            setModalState(() {});
                            onUpdate(current);
                          },
                        ),
                      ),
                      Text('${current.rotationDeg.round()}°'),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final deg in [-90.0, -45.0, 0.0, 45.0, 90.0])
                        ActionChip(
                          label: Text('${deg.round()}°'),
                          onPressed: () {
                            current = current.copyWith(rotationDeg: deg);
                            setModalState(() {});
                            onUpdate(current);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
