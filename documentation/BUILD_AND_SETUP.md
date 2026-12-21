# OmniPad — Build, Driver Setup & Architecture Guide

## 1. Windows Virtual Controller Driver (ViGEmBus v1.22.0)

Windows games require a kernel-mode virtual bus driver to see emulated Xbox 360 (XInput) and PlayStation DualShock 4 (DirectInput/HID) controllers.

- **Driver:** ViGEmBus **v1.22.0** (Microsoft-signed, compatible with Windows 10 & Windows 11).
- **Administrator Permission:** **Required once** during driver installation. Normal OmniPad execution does **not** require Administrator privileges.
- **Installation:**
  1. Download `ViGEmBus_1.22.0_x64_x86_arm64.exe` from the official ViGEmBus v1.22.0 release archive.
  2. Run the installer as **Administrator**.
  3. Restart OmniPad Desktop Receiver; the top status bar will show `ViGEmBus: Xbox 360 Active` or `ViGEmBus: PlayStation (DS4) Active`.

### PlayStation Mode Technical Scope
- ViGEmBus emulates a genuine **DualShock 4 (PS4)** controller (`VID 0x054C`, `PID 0x05C4`) with Cross, Circle, Square, Triangle, L1/R1, continuous analog L2/R2, L3/R3, D-pad, Options, Share/Create, PS button, and dual-motor rumble + lightbar notifications.
- ViGEmBus does **not** emulate DualSense (PS5) adaptive triggers or HD voice-coil haptics.

---

## 2. Building & Running Desktop Receiver (Windows)

Requirements:
- Flutter 3.50.1+ / Dart 3.14+
- Visual Studio 2022/2026 with **Desktop development with C++** workload

```powershell
cd desktop_app
flutter pub get
flutter test
flutter build windows --release
```

The native C++ bridge (`windows/native/vigem_bridge.cpp` and `windows/runner/vigem_plugin.cpp`) links `setupapi.lib` and communicates directly with `ViGEmBus.sys` via Windows `DeviceIoControl`—no external ViGEmClient `.dll` or `.lib` download is needed.

---

## 3. Building & Running Mobile App (Android)

Requirements:
- Flutter 3.50.1+ / Android SDK 34–36

```powershell
cd mobile_app
flutter pub get
flutter test
flutter build apk --release
```

Install the APK on your Android phone (`adb install build/app/outputs/flutter-apk/app-release.apk`).

---

## 4. Network Protocol Summary

| Channel | Port | Format | Purpose |
| :--- | :--- | :--- | :--- |
| UDP Discovery | `47201` | UTF-8 text | Broadcast LAN host discovery |
| TCP Control | `47202` | JSON lines | 6-digit pairing auth, mode switch, heartbeat (battery %), ping/pong RTT |
| UDP Input | `47200` | 32-byte binary | 120Hz gamepad state (sequence, timestamp, mode, buttons mask, 4x int16 sticks, 2x uint16 triggers) |
| UDP Haptics | Mobile ephemeral | 20-byte binary | Game rumble (large/small motor 0–255), DS4 lightbar RGB, test patterns |
