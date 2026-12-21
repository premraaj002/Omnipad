import '../models/controller_mode.dart';
import '../models/gamepad_input_state.dart';

/// Descriptor for a controller button in a specific mode (Xbox vs PlayStation).
class ButtonDescriptor {
  const ButtonDescriptor({
    required this.bit,
    required this.label,
    required this.shortLabel,
    required this.nativeName,
    this.colorHex = 0xFF94A3B8,
  });

  final int bit;
  final String label;
  final String shortLabel;
  final String nativeName;
  final int colorHex;
}

/// Complete mode-specific button, shoulder, trigger, and stick mapping metadata.
class ControllerMapping {
  const ControllerMapping._({
    required this.mode,
    required this.buttons,
    required this.leftTriggerLabel,
    required this.rightTriggerLabel,
    required this.leftStickLabel,
    required this.rightStickLabel,
  });

  final ControllerMode mode;
  final Map<int, ButtonDescriptor> buttons;
  final String leftTriggerLabel;
  final String rightTriggerLabel;
  final String leftStickLabel;
  final String rightStickLabel;

  ButtonDescriptor descriptorFor(int buttonBit) =>
      buttons[buttonBit] ??
      ButtonDescriptor(
        bit: buttonBit,
        label: 'Btn',
        shortLabel: '?',
        nativeName: 'UNKNOWN',
      );

  static ControllerMapping forMode(ControllerMode mode) => switch (mode) {
        ControllerMode.xbox360 => xbox360,
        ControllerMode.dualShock4 => dualShock4,
      };

  static final ControllerMapping xbox360 = ControllerMapping._(
    mode: ControllerMode.xbox360,
    leftTriggerLabel: 'LT',
    rightTriggerLabel: 'RT',
    leftStickLabel: 'LS',
    rightStickLabel: 'RS',
    buttons: {
      GamepadButton.south: const ButtonDescriptor(
        bit: GamepadButton.south,
        label: 'A',
        shortLabel: 'A',
        nativeName: 'XUSB_GAMEPAD_A',
        colorHex: 0xFF22C55E,
      ),
      GamepadButton.east: const ButtonDescriptor(
        bit: GamepadButton.east,
        label: 'B',
        shortLabel: 'B',
        nativeName: 'XUSB_GAMEPAD_B',
        colorHex: 0xFFEF4444,
      ),
      GamepadButton.west: const ButtonDescriptor(
        bit: GamepadButton.west,
        label: 'X',
        shortLabel: 'X',
        nativeName: 'XUSB_GAMEPAD_X',
        colorHex: 0xFF3B82F6,
      ),
      GamepadButton.north: const ButtonDescriptor(
        bit: GamepadButton.north,
        label: 'Y',
        shortLabel: 'Y',
        nativeName: 'XUSB_GAMEPAD_Y',
        colorHex: 0xFFEAB308,
      ),
      GamepadButton.leftShoulder: const ButtonDescriptor(
        bit: GamepadButton.leftShoulder,
        label: 'LB',
        shortLabel: 'LB',
        nativeName: 'XUSB_GAMEPAD_LEFT_SHOULDER',
      ),
      GamepadButton.rightShoulder: const ButtonDescriptor(
        bit: GamepadButton.rightShoulder,
        label: 'RB',
        shortLabel: 'RB',
        nativeName: 'XUSB_GAMEPAD_RIGHT_SHOULDER',
      ),
      GamepadButton.back: const ButtonDescriptor(
        bit: GamepadButton.back,
        label: 'Back',
        shortLabel: 'BACK',
        nativeName: 'XUSB_GAMEPAD_BACK',
      ),
      GamepadButton.start: const ButtonDescriptor(
        bit: GamepadButton.start,
        label: 'Start',
        shortLabel: 'START',
        nativeName: 'XUSB_GAMEPAD_START',
      ),
      GamepadButton.guide: const ButtonDescriptor(
        bit: GamepadButton.guide,
        label: 'Xbox Guide',
        shortLabel: 'XBOX',
        nativeName: 'XUSB_GAMEPAD_GUIDE',
        colorHex: 0xFF10B981,
      ),
      GamepadButton.leftThumb: const ButtonDescriptor(
        bit: GamepadButton.leftThumb,
        label: 'L3',
        shortLabel: 'L3',
        nativeName: 'XUSB_GAMEPAD_LEFT_THUMB',
      ),
      GamepadButton.rightThumb: const ButtonDescriptor(
        bit: GamepadButton.rightThumb,
        label: 'R3',
        shortLabel: 'R3',
        nativeName: 'XUSB_GAMEPAD_RIGHT_THUMB',
      ),
      GamepadButton.dpadUp: const ButtonDescriptor(
        bit: GamepadButton.dpadUp,
        label: 'D-Pad Up',
        shortLabel: 'UP',
        nativeName: 'XUSB_GAMEPAD_DPAD_UP',
      ),
      GamepadButton.dpadDown: const ButtonDescriptor(
        bit: GamepadButton.dpadDown,
        label: 'D-Pad Down',
        shortLabel: 'DOWN',
        nativeName: 'XUSB_GAMEPAD_DPAD_DOWN',
      ),
      GamepadButton.dpadLeft: const ButtonDescriptor(
        bit: GamepadButton.dpadLeft,
        label: 'D-Pad Left',
        shortLabel: 'LEFT',
        nativeName: 'XUSB_GAMEPAD_DPAD_LEFT',
      ),
      GamepadButton.dpadRight: const ButtonDescriptor(
        bit: GamepadButton.dpadRight,
        label: 'D-Pad Right',
        shortLabel: 'RIGHT',
        nativeName: 'XUSB_GAMEPAD_DPAD_RIGHT',
      ),
    },
  );

  static final ControllerMapping dualShock4 = ControllerMapping._(
    mode: ControllerMode.dualShock4,
    leftTriggerLabel: 'L2',
    rightTriggerLabel: 'R2',
    leftStickLabel: 'L3',
    rightStickLabel: 'R3',
    buttons: {
      GamepadButton.south: const ButtonDescriptor(
        bit: GamepadButton.south,
        label: 'Cross',
        shortLabel: '✕',
        nativeName: 'DS4_BUTTON_CROSS',
        colorHex: 0xFF60A5FA,
      ),
      GamepadButton.east: const ButtonDescriptor(
        bit: GamepadButton.east,
        label: 'Circle',
        shortLabel: '○',
        nativeName: 'DS4_BUTTON_CIRCLE',
        colorHex: 0xFFF87171,
      ),
      GamepadButton.west: const ButtonDescriptor(
        bit: GamepadButton.west,
        label: 'Square',
        shortLabel: '□',
        nativeName: 'DS4_BUTTON_SQUARE',
        colorHex: 0xFFF472B6,
      ),
      GamepadButton.north: const ButtonDescriptor(
        bit: GamepadButton.north,
        label: 'Triangle',
        shortLabel: '△',
        nativeName: 'DS4_BUTTON_TRIANGLE',
        colorHex: 0xFF34D399,
      ),
      GamepadButton.leftShoulder: const ButtonDescriptor(
        bit: GamepadButton.leftShoulder,
        label: 'L1',
        shortLabel: 'L1',
        nativeName: 'DS4_BUTTON_SHOULDER_LEFT',
      ),
      GamepadButton.rightShoulder: const ButtonDescriptor(
        bit: GamepadButton.rightShoulder,
        label: 'R1',
        shortLabel: 'R1',
        nativeName: 'DS4_BUTTON_SHOULDER_RIGHT',
      ),
      GamepadButton.back: const ButtonDescriptor(
        bit: GamepadButton.back,
        label: 'Create',
        shortLabel: 'CREATE',
        nativeName: 'DS4_BUTTON_SHARE',
      ),
      GamepadButton.start: const ButtonDescriptor(
        bit: GamepadButton.start,
        label: 'Options',
        shortLabel: 'OPT',
        nativeName: 'DS4_BUTTON_OPTIONS',
      ),
      GamepadButton.guide: const ButtonDescriptor(
        bit: GamepadButton.guide,
        label: 'PS',
        shortLabel: 'PS',
        nativeName: 'DS4_SPECIAL_BUTTON_PS',
        colorHex: 0xFF38BDF8,
      ),
      GamepadButton.leftThumb: const ButtonDescriptor(
        bit: GamepadButton.leftThumb,
        label: 'L3',
        shortLabel: 'L3',
        nativeName: 'DS4_BUTTON_THUMB_LEFT',
      ),
      GamepadButton.rightThumb: const ButtonDescriptor(
        bit: GamepadButton.rightThumb,
        label: 'R3',
        shortLabel: 'R3',
        nativeName: 'DS4_BUTTON_THUMB_RIGHT',
      ),
      GamepadButton.dpadUp: const ButtonDescriptor(
        bit: GamepadButton.dpadUp,
        label: 'D-Pad Up',
        shortLabel: 'UP',
        nativeName: 'DS4_BUTTON_DPAD_NORTH',
      ),
      GamepadButton.dpadDown: const ButtonDescriptor(
        bit: GamepadButton.dpadDown,
        label: 'D-Pad Down',
        shortLabel: 'DOWN',
        nativeName: 'DS4_BUTTON_DPAD_SOUTH',
      ),
      GamepadButton.dpadLeft: const ButtonDescriptor(
        bit: GamepadButton.dpadLeft,
        label: 'D-Pad Left',
        shortLabel: 'LEFT',
        nativeName: 'DS4_BUTTON_DPAD_WEST',
      ),
      GamepadButton.dpadRight: const ButtonDescriptor(
        bit: GamepadButton.dpadRight,
        label: 'D-Pad Right',
        shortLabel: 'RIGHT',
        nativeName: 'DS4_BUTTON_DPAD_EAST',
      ),
      GamepadButton.touchpadClick: const ButtonDescriptor(
        bit: GamepadButton.touchpadClick,
        label: 'Touchpad',
        shortLabel: 'PAD',
        nativeName: 'DS4_SPECIAL_BUTTON_TOUCHPAD',
      ),
    },
  );
}
