import 'controller_mode.dart';

/// Canonical digital button bits shared across Xbox and PlayStation modes.
abstract final class GamepadButton {
  static const int south = 1 << 0; // Xbox A / PS Cross
  static const int east = 1 << 1; // Xbox B / PS Circle
  static const int west = 1 << 2; // Xbox X / PS Square
  static const int north = 1 << 3; // Xbox Y / PS Triangle

  static const int leftShoulder = 1 << 4; // LB / L1
  static const int rightShoulder = 1 << 5; // RB / R1

  static const int back = 1 << 6; // Back / Create (Share)
  static const int start = 1 << 7; // Start / Options
  static const int guide = 1 << 8; // Xbox Guide / PS Button

  static const int leftThumb = 1 << 9; // L3
  static const int rightThumb = 1 << 10; // R3

  static const int dpadUp = 1 << 11;
  static const int dpadDown = 1 << 12;
  static const int dpadLeft = 1 << 13;
  static const int dpadRight = 1 << 14;

  static const int touchpadClick = 1 << 15; // DS4 Touchpad click (optional)

  static const List<int> allButtons = [
    south,
    east,
    west,
    north,
    leftShoulder,
    rightShoulder,
    back,
    start,
    guide,
    leftThumb,
    rightThumb,
    dpadUp,
    dpadDown,
    dpadLeft,
    dpadRight,
    touchpadClick,
  ];
}

/// Real-time normalized controller input state.
///
/// Axes are normalized to `[-1.0, 1.0]`, triggers to `[0.0, 1.0]`.
class GamepadInputState {
  const GamepadInputState({
    this.mode = ControllerMode.xbox360,
    this.buttonsMask = 0,
    this.leftStickX = 0.0,
    this.leftStickY = 0.0,
    this.rightStickX = 0.0,
    this.rightStickY = 0.0,
    this.leftTrigger = 0.0,
    this.rightTrigger = 0.0,
    this.gyroActive = false,
  });

  final ControllerMode mode;
  final int buttonsMask;
  final double leftStickX;
  final double leftStickY;
  final double rightStickX;
  final double rightStickY;
  final double leftTrigger;
  final double rightTrigger;
  final bool gyroActive;

  bool isPressed(int buttonBit) => (buttonsMask & buttonBit) != 0;

  GamepadInputState copyWith({
    ControllerMode? mode,
    int? buttonsMask,
    double? leftStickX,
    double? leftStickY,
    double? rightStickX,
    double? rightStickY,
    double? leftTrigger,
    double? rightTrigger,
    bool? gyroActive,
  }) {
    return GamepadInputState(
      mode: mode ?? this.mode,
      buttonsMask: buttonsMask ?? this.buttonsMask,
      leftStickX: leftStickX ?? this.leftStickX,
      leftStickY: leftStickY ?? this.leftStickY,
      rightStickX: rightStickX ?? this.rightStickX,
      rightStickY: rightStickY ?? this.rightStickY,
      leftTrigger: leftTrigger ?? this.leftTrigger,
      rightTrigger: rightTrigger ?? this.rightTrigger,
      gyroActive: gyroActive ?? this.gyroActive,
    );
  }

  GamepadInputState withButton(int buttonBit, bool pressed) {
    final nextMask =
        pressed ? (buttonsMask | buttonBit) : (buttonsMask & ~buttonBit);
    return copyWith(buttonsMask: nextMask);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GamepadInputState &&
          runtimeType == other.runtimeType &&
          mode == other.mode &&
          buttonsMask == other.buttonsMask &&
          leftStickX == other.leftStickX &&
          leftStickY == other.leftStickY &&
          rightStickX == other.rightStickX &&
          rightStickY == other.rightStickY &&
          leftTrigger == other.leftTrigger &&
          rightTrigger == other.rightTrigger &&
          gyroActive == other.gyroActive;

  @override
  int get hashCode => Object.hash(
        mode,
        buttonsMask,
        leftStickX,
        leftStickY,
        rightStickX,
        rightStickY,
        leftTrigger,
        rightTrigger,
        gyroActive,
      );
}
