# OmniPad — Universal Mobile Virtual Game Controller

**OmniPad** turns an Android smartphone into a low-latency wireless game controller for Windows PC games, supporting both **Xbox 360** and **PlayStation (DualShock 4)** virtual controllers with **gyroscope motion controls** and **bidirectional game rumble**.

## Architecture

```
omnipad/
├── shared/          # omnipad_shared: binary UDP protocol, TCP control messages, mappings, gyro & profile models
├── mobile_app/      # Flutter Android app: landscape gamepad UI, layout editor, sensors_plus gyro, native Android haptics
├── desktop_app/     # Flutter Windows app: dashboard UI, UDP/TCP receiver, C++ ViGEmBus native virtual controller bridge
├── documentation/   # Driver setup, protocol spec, build & pairing guides
└── DEVELOPMENT_STATUS.md
```

## Quick Start

See [documentation/BUILD_AND_SETUP.md](documentation/BUILD_AND_SETUP.md) for:
1. Installing **ViGEmBus v1.22.0** on Windows (requires Administrator once).
2. Building and running `desktop_app` on Windows.
3. Building and running `mobile_app` on Android.
4. Pairing over Wi-Fi LAN (auto-discovery, pairing code, or manual IP).
