#pragma once

#include <cstdint>
#include <functional>
#include <string>

namespace omnipad {

enum class VirtualControllerType {
  Xbox360 = 0,
  DualShock4 = 2,
};

struct RumbleNotification {
  uint8_t large_motor = 0;
  uint8_t small_motor = 0;
  uint8_t lightbar_r = 0;
  uint8_t lightbar_g = 0;
  uint8_t lightbar_b = 0;
};

struct GamepadReportInput {
  uint32_t buttons_mask = 0;
  int16_t left_x = 0;
  int16_t left_y = 0;
  int16_t right_x = 0;
  int16_t right_y = 0;
  uint8_t left_trigger = 0;
  uint8_t right_trigger = 0;
};

/// Native Windows bridge to the ViGEmBus kernel driver (v1.17+ / v1.22.0).
/// Supports virtual Xbox 360 (XInput) and DualShock 4 (DirectInput/HID) devices
/// as well as asynchronous rumble & lightbar notification callbacks.
class ViGEmBridge {
 public:
  ViGEmBridge();
  ~ViGEmBridge();

  ViGEmBridge(const ViGEmBridge&) = delete;
  ViGEmBridge& operator=(const ViGEmBridge&) = delete;

  bool IsDriverInstalled() const;
  bool Connect(std::string* error_out);
  void Disconnect();

  bool PlugInTarget(VirtualControllerType type, std::string* error_out);
  void UnplugTarget();

  bool SubmitReport(const GamepadReportInput& input, std::string* error_out);

  void SetRumbleCallback(std::function<void(const RumbleNotification&)> cb);

  bool is_connected() const;
  bool is_target_plugged() const;
  VirtualControllerType active_type() const;

 private:
  struct Impl;
  Impl* impl_;
};

}  // namespace omnipad
