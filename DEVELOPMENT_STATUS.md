# OmniPad — Development Status

**Last Updated:** 2026-12-07
**Flutter Version:** 3.50.1 (stable)
**Dart Version:** 3.14.0
**Target Platforms:** Android (Mobile Controller), Windows 11 x64 (Desktop Receiver + Virtual Gamepad)

---

## Completed Features

- [x] Environment inspection (Flutter 3.50.1, Dart 3.14.0, Android SDK 36, Visual Studio Community 2026 18.12.1).
- [x] `omnipad_shared`: 32-byte binary UDP input codec, 20-byte binary UDP haptic codec, TCP JSON-line control protocol, Xbox 360 & PlayStation (DS4) mappings, `GyroProcessor` (calibration, dead zone, smoothing, inversion, tilt steering), `ControllerProfile` models, and 10 passing unit tests.
- [x] `mobile_app`: Landscape gaming controller UI, Xbox/PlayStation mode switching, multi-touch analog sticks, 8-way D-pad, continuous analog triggers, layout customizer (drag/resize/opacity/save/restore), `sensors_plus` gyro integration, native Android `VibrationEffect` & battery `MethodChannel`s in `MainActivity.kt`, LAN discovery + TCP pairing + 120Hz UDP streaming + auto-reconnect, live tester screen, and passing widget/controller tests.
- [x] `desktop_app`: Windows C++ `ViGEmBridge` (`vigem_bridge.cpp` + `vigem_plugin.cpp`) supporting virtual Xbox 360 and DualShock 4 controllers + async game rumble notifications, `VirtualControllerDriver` abstraction, LAN discovery + TCP pairing + UDP receiver/haptic sender, Windows dashboard UI (Overview/Pairing, Visualizer, Gyro & Rumble Tester, Network & Profiles, Diagnostic Logs), and passing end-to-end TCP/UDP + widget tests.
- [x] Documentation (`README.md`, `documentation/BUILD_AND_SETUP.md`).

---

## Known Limitations

- **ViGEmBus Driver Installation:** Windows virtual controller emulation requires **ViGEmBus v1.22.0** to be installed once with Administrator privileges. Without ViGEmBus installed, `desktop_app` runs cleanly in dashboard/monitor mode and displays an installation notice.
- **PlayStation DualSense:** Emulates **DualShock 4** (including rumble & lightbar); DualSense adaptive triggers and HD voice-coil haptics are not supported by ViGEmBus.
- **Android APK Runtime:** Verified via `flutter test` and static analysis; physical Android hardware vibration/gyro requires running on an Android device.
