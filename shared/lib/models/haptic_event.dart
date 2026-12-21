/// Haptic pattern presets for local UI feedback and remote vibration tests.
enum HapticPattern {
  continuous(0, 'Continuous'),
  light(1, 'Light Tap'),
  medium(2, 'Medium Impact'),
  strong(3, 'Strong Rumble'),
  pulse(4, 'Double Pulse');

  const HapticPattern(this.wireValue, this.label);

  final int wireValue;
  final String label;

  static HapticPattern fromWireValue(int value) => values.firstWhere(
        (p) => p.wireValue == value,
        orElse: () => HapticPattern.continuous,
      );
}

/// Bidirectional vibration / lightbar event sent from Windows host to Android.
class HapticEvent {
  const HapticEvent({
    required this.sequence,
    required this.echoTimestampMs,
    required this.largeMotor,
    required this.smallMotor,
    this.lightbarR = 0,
    this.lightbarG = 0,
    this.lightbarB = 0,
    this.pattern = HapticPattern.continuous,
    this.durationMs = 0,
    this.isTest = false,
  });

  final int sequence;
  final int echoTimestampMs;
  /// Heavy / low-frequency motor intensity (0..255).
  final int largeMotor;
  /// Light / high-frequency motor intensity (0..255).
  final int smallMotor;
  final int lightbarR;
  final int lightbarG;
  final int lightbarB;
  final HapticPattern pattern;
  final int durationMs;
  final bool isTest;

  int get combinedIntensity =>
      ((largeMotor * 0.65) + (smallMotor * 0.35)).round().clamp(0, 255);

  bool get isStop => largeMotor == 0 && smallMotor == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HapticEvent &&
          runtimeType == other.runtimeType &&
          sequence == other.sequence &&
          echoTimestampMs == other.echoTimestampMs &&
          largeMotor == other.largeMotor &&
          smallMotor == other.smallMotor &&
          lightbarR == other.lightbarR &&
          lightbarG == other.lightbarG &&
          lightbarB == other.lightbarB &&
          pattern == other.pattern &&
          durationMs == other.durationMs &&
          isTest == other.isTest;

  @override
  int get hashCode => Object.hash(
        sequence,
        echoTimestampMs,
        largeMotor,
        smallMotor,
        lightbarR,
        lightbarG,
        lightbarB,
        pattern,
        durationMs,
        isTest,
      );
}
