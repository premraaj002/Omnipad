/// Supported virtual controller emulation modes.
enum ControllerMode {
  xbox360('xbox360', 'Xbox 360', 'XInput Virtual Controller'),
  dualShock4('dualshock4', 'PlayStation (DS4)', 'DualShock 4 Virtual Controller');

  const ControllerMode(this.id, this.displayName, this.driverDescription);

  final String id;
  final String displayName;
  final String driverDescription;

  int get wireValue => switch (this) {
        ControllerMode.xbox360 => 0,
        ControllerMode.dualShock4 => 1,
      };

  static ControllerMode fromWireValue(int value) =>
      value == 1 ? ControllerMode.dualShock4 : ControllerMode.xbox360;

  static ControllerMode fromId(String id) => values.firstWhere(
        (m) => m.id == id,
        orElse: () => ControllerMode.xbox360,
      );
}
