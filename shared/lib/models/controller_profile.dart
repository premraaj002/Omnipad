import 'controller_mode.dart';

/// Target controller axis driven by gyroscope/tilt motion.
enum GyroTargetAxis {
  rightStick('right_stick', 'Right Stick (Aiming)'),
  leftStick('left_stick', 'Left Stick (Steering)');

  const GyroTargetAxis(this.id, this.label);

  final String id;
  final String label;

  static GyroTargetAxis fromId(String id) => values.firstWhere(
        (e) => e.id == id,
        orElse: () => GyroTargetAxis.rightStick,
      );
}

/// Gyroscope & accelerometer motion processing configuration.
class GyroSettings {
  const GyroSettings({
    this.enabled = false,
    this.targetAxis = GyroTargetAxis.rightStick,
    this.sensitivityX = 1.4,
    this.sensitivityY = 1.4,
    this.deadZone = 0.04,
    this.smoothing = 0.35,
    this.invertX = false,
    this.invertY = false,
    this.enableX = true,
    this.enableY = true,
    this.tiltSteeringMode = false,
    this.biasX = 0.0,
    this.biasY = 0.0,
    this.biasZ = 0.0,
  });

  final bool enabled;
  final GyroTargetAxis targetAxis;
  final double sensitivityX;
  final double sensitivityY;
  final double deadZone;
  final double smoothing;
  final bool invertX;
  final bool invertY;
  final bool enableX;
  final bool enableY;
  final bool tiltSteeringMode;
  final double biasX;
  final double biasY;
  final double biasZ;

  GyroSettings copyWith({
    bool? enabled,
    GyroTargetAxis? targetAxis,
    double? sensitivityX,
    double? sensitivityY,
    double? deadZone,
    double? smoothing,
    bool? invertX,
    bool? invertY,
    bool? enableX,
    bool? enableY,
    bool? tiltSteeringMode,
    double? biasX,
    double? biasY,
    double? biasZ,
  }) {
    return GyroSettings(
      enabled: enabled ?? this.enabled,
      targetAxis: targetAxis ?? this.targetAxis,
      sensitivityX: sensitivityX ?? this.sensitivityX,
      sensitivityY: sensitivityY ?? this.sensitivityY,
      deadZone: deadZone ?? this.deadZone,
      smoothing: smoothing ?? this.smoothing,
      invertX: invertX ?? this.invertX,
      invertY: invertY ?? this.invertY,
      enableX: enableX ?? this.enableX,
      enableY: enableY ?? this.enableY,
      tiltSteeringMode: tiltSteeringMode ?? this.tiltSteeringMode,
      biasX: biasX ?? this.biasX,
      biasY: biasY ?? this.biasY,
      biasZ: biasZ ?? this.biasZ,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'targetAxis': targetAxis.id,
        'sensitivityX': sensitivityX,
        'sensitivityY': sensitivityY,
        'deadZone': deadZone,
        'smoothing': smoothing,
        'invertX': invertX,
        'invertY': invertY,
        'enableX': enableX,
        'enableY': enableY,
        'tiltSteeringMode': tiltSteeringMode,
        'biasX': biasX,
        'biasY': biasY,
        'biasZ': biasZ,
      };

  factory GyroSettings.fromJson(Map<String, dynamic> json) => GyroSettings(
        enabled: json['enabled'] as bool? ?? false,
        targetAxis: GyroTargetAxis.fromId(json['targetAxis'] as String? ?? ''),
        sensitivityX: (json['sensitivityX'] as num?)?.toDouble() ?? 1.4,
        sensitivityY: (json['sensitivityY'] as num?)?.toDouble() ?? 1.4,
        deadZone: (json['deadZone'] as num?)?.toDouble() ?? 0.04,
        smoothing: (json['smoothing'] as num?)?.toDouble() ?? 0.35,
        invertX: json['invertX'] as bool? ?? false,
        invertY: json['invertY'] as bool? ?? false,
        enableX: json['enableX'] as bool? ?? true,
        enableY: json['enableY'] as bool? ?? true,
        tiltSteeringMode: json['tiltSteeringMode'] as bool? ?? false,
        biasX: (json['biasX'] as num?)?.toDouble() ?? 0.0,
        biasY: (json['biasY'] as num?)?.toDouble() ?? 0.0,
        biasZ: (json['biasZ'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Per-control haptic feedback configuration.
class HapticSettings {
  const HapticSettings({
    this.enabled = true,
    this.gameRumbleEnabled = true,
    this.globalIntensity = 1.0,
    this.faceButtonStrength = 1, // 0=off, 1=light, 2=medium, 3=strong
    this.shoulderStrength = 2,
    this.triggerStrength = 2,
    this.dpadStrength = 1,
    this.systemButtonStrength = 2,
  });

  final bool enabled;
  final bool gameRumbleEnabled;
  final double globalIntensity;
  final int faceButtonStrength;
  final int shoulderStrength;
  final int triggerStrength;
  final int dpadStrength;
  final int systemButtonStrength;

  HapticSettings copyWith({
    bool? enabled,
    bool? gameRumbleEnabled,
    double? globalIntensity,
    int? faceButtonStrength,
    int? shoulderStrength,
    int? triggerStrength,
    int? dpadStrength,
    int? systemButtonStrength,
  }) {
    return HapticSettings(
      enabled: enabled ?? this.enabled,
      gameRumbleEnabled: gameRumbleEnabled ?? this.gameRumbleEnabled,
      globalIntensity: globalIntensity ?? this.globalIntensity,
      faceButtonStrength: faceButtonStrength ?? this.faceButtonStrength,
      shoulderStrength: shoulderStrength ?? this.shoulderStrength,
      triggerStrength: triggerStrength ?? this.triggerStrength,
      dpadStrength: dpadStrength ?? this.dpadStrength,
      systemButtonStrength: systemButtonStrength ?? this.systemButtonStrength,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'gameRumbleEnabled': gameRumbleEnabled,
        'globalIntensity': globalIntensity,
        'faceButtonStrength': faceButtonStrength,
        'shoulderStrength': shoulderStrength,
        'triggerStrength': triggerStrength,
        'dpadStrength': dpadStrength,
        'systemButtonStrength': systemButtonStrength,
      };

  factory HapticSettings.fromJson(Map<String, dynamic> json) => HapticSettings(
        enabled: json['enabled'] as bool? ?? true,
        gameRumbleEnabled: json['gameRumbleEnabled'] as bool? ?? true,
        globalIntensity:
            (json['globalIntensity'] as num?)?.toDouble() ?? 1.0,
        faceButtonStrength: json['faceButtonStrength'] as int? ?? 1,
        shoulderStrength: json['shoulderStrength'] as int? ?? 2,
        triggerStrength: json['triggerStrength'] as int? ?? 2,
        dpadStrength: json['dpadStrength'] as int? ?? 1,
        systemButtonStrength: json['systemButtonStrength'] as int? ?? 2,
      );
}

/// Normalized position (0..1 of screen width/height), scale, opacity, and rotation for one control group.
class ControlLayoutItem {
  const ControlLayoutItem({
    required this.id,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.opacity = 0.92,
    this.rotationDeg = 0.0,
  });

  final String id;
  final double x;
  final double y;
  final double scale;
  final double opacity;
  final double rotationDeg;

  ControlLayoutItem copyWith({
    double? x,
    double? y,
    double? scale,
    double? opacity,
    double? rotationDeg,
  }) {
    return ControlLayoutItem(
      id: id,
      x: (x ?? this.x).clamp(0.04, 0.96),
      y: (y ?? this.y).clamp(0.06, 0.94),
      scale: (scale ?? this.scale).clamp(0.6, 1.6),
      opacity: (opacity ?? this.opacity).clamp(0.25, 1.0),
      rotationDeg: (rotationDeg ?? this.rotationDeg).clamp(-180.0, 180.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'scale': scale,
        'opacity': opacity,
        'rotationDeg': rotationDeg,
      };

  factory ControlLayoutItem.fromJson(Map<String, dynamic> json) =>
      ControlLayoutItem(
        id: json['id'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
        opacity: (json['opacity'] as num?)?.toDouble() ?? 0.92,
        rotationDeg: (json['rotationDeg'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Persistent controller profile storing mode, control layout, gyro, and haptic settings.
class ControllerProfile {
  const ControllerProfile({
    required this.id,
    required this.name,
    this.mode = ControllerMode.xbox360,
    this.analogTriggers = true,
    this.gyro = const GyroSettings(),
    this.haptics = const HapticSettings(),
    this.layout = const {},
  });

  final String id;
  final String name;
  final ControllerMode mode;
  final bool analogTriggers;
  final GyroSettings gyro;
  final HapticSettings haptics;
  final Map<String, ControlLayoutItem> layout;

  static Map<String, ControlLayoutItem> defaultLayout() => const {
        'l2': ControlLayoutItem(id: 'l2', x: 0.11, y: 0.14),
        'l1': ControlLayoutItem(id: 'l1', x: 0.24, y: 0.14),
        'r1': ControlLayoutItem(id: 'r1', x: 0.76, y: 0.14),
        'r2': ControlLayoutItem(id: 'r2', x: 0.89, y: 0.14),
        'left_stick': ControlLayoutItem(id: 'left_stick', x: 0.15, y: 0.44),
        'dpad': ControlLayoutItem(id: 'dpad', x: 0.27, y: 0.75),
        'face_buttons': ControlLayoutItem(id: 'face_buttons', x: 0.85, y: 0.44),
        'right_stick': ControlLayoutItem(id: 'right_stick', x: 0.73, y: 0.75),
        'center_cluster': ControlLayoutItem(id: 'center_cluster', x: 0.50, y: 0.84),
      };

  factory ControllerProfile.createDefault({
    String id = 'default',
    String name = 'Default Profile',
    ControllerMode mode = ControllerMode.xbox360,
  }) =>
      ControllerProfile(
        id: id,
        name: name,
        mode: mode,
        layout: defaultLayout(),
      );

  ControllerProfile copyWith({
    String? id,
    String? name,
    ControllerMode? mode,
    bool? analogTriggers,
    GyroSettings? gyro,
    HapticSettings? haptics,
    Map<String, ControlLayoutItem>? layout,
  }) {
    return ControllerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      analogTriggers: analogTriggers ?? this.analogTriggers,
      gyro: gyro ?? this.gyro,
      haptics: haptics ?? this.haptics,
      layout: layout ?? this.layout,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mode': mode.id,
        'analogTriggers': analogTriggers,
        'gyro': gyro.toJson(),
        'haptics': haptics.toJson(),
        'layout': layout.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory ControllerProfile.fromJson(Map<String, dynamic> json) {
    final rawLayout = json['layout'] as Map<String, dynamic>? ?? {};
    final parsedLayout = <String, ControlLayoutItem>{
      for (final entry in rawLayout.entries)
        entry.key:
            ControlLayoutItem.fromJson(entry.value as Map<String, dynamic>),
    };
    return ControllerProfile(
      id: json['id'] as String? ?? 'default',
      name: json['name'] as String? ?? 'Default Profile',
      mode: ControllerMode.fromId(json['mode'] as String? ?? 'xbox360'),
      analogTriggers: json['analogTriggers'] as bool? ?? true,
      gyro: json['gyro'] is Map<String, dynamic>
          ? GyroSettings.fromJson(json['gyro'] as Map<String, dynamic>)
          : const GyroSettings(),
      haptics: json['haptics'] is Map<String, dynamic>
          ? HapticSettings.fromJson(json['haptics'] as Map<String, dynamic>)
          : const HapticSettings(),
      layout: parsedLayout.isEmpty ? defaultLayout() : parsedLayout,
    );
  }
}
