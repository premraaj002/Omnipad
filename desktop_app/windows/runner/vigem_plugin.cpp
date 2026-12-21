#include "vigem_plugin.h"

#include <flutter/encodable_value.h>
#include <flutter/event_channel.h>
#include <flutter/event_stream_handler_functions.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <mutex>
#include <string>
#include <vector>

#include "../native/vigem_bridge.h"

namespace omnipad {

namespace {

constexpr UINT kWmRumbleEvent = WM_APP + 101;

class ViGEmPluginState {
 public:
  ViGEmBridge bridge;
  std::mutex sink_mutex;
  std::unique_ptr<flutter::EventSink<flutter::EncodableValue>> rumble_sink;
  std::vector<RumbleNotification> pending_rumbles;
  HWND hwnd = nullptr;

  void PostRumble(const RumbleNotification& note) {
    {
      std::lock_guard<std::mutex> lock(sink_mutex);
      pending_rumbles.push_back(note);
    }
    if (hwnd) {
      PostMessageW(hwnd, kWmRumbleEvent, 0, 0);
    }
  }

  void DrainRumblesOnUiThread() {
    std::vector<RumbleNotification> batch;
    {
      std::lock_guard<std::mutex> lock(sink_mutex);
      if (!rumble_sink || pending_rumbles.empty()) {
        pending_rumbles.clear();
        return;
      }
      batch.swap(pending_rumbles);
    }
    for (const auto& note : batch) {
      std::lock_guard<std::mutex> lock(sink_mutex);
      if (!rumble_sink) break;
      flutter::EncodableMap map;
      map[flutter::EncodableValue("largeMotor")] =
          flutter::EncodableValue(static_cast<int>(note.large_motor));
      map[flutter::EncodableValue("smallMotor")] =
          flutter::EncodableValue(static_cast<int>(note.small_motor));
      map[flutter::EncodableValue("lightbarR")] =
          flutter::EncodableValue(static_cast<int>(note.lightbar_r));
      map[flutter::EncodableValue("lightbarG")] =
          flutter::EncodableValue(static_cast<int>(note.lightbar_g));
      map[flutter::EncodableValue("lightbarB")] =
          flutter::EncodableValue(static_cast<int>(note.lightbar_b));
      rumble_sink->Success(flutter::EncodableValue(map));
    }
  }
};

std::unique_ptr<ViGEmPluginState> g_state;
std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> g_method_channel;
std::unique_ptr<flutter::EventChannel<flutter::EncodableValue>> g_event_channel;

int GetInt(const flutter::EncodableMap& map, const char* key, int fallback = 0) {
  auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return fallback;
  if (const auto* v = std::get_if<int32_t>(&it->second)) return *v;
  if (const auto* v64 = std::get_if<int64_t>(&it->second)) {
    return static_cast<int>(*v64);
  }
  return fallback;
}

}  // namespace

void RegisterViGEmPlugin(flutter::FlutterEngine* engine, HWND hwnd) {
  g_state = std::make_unique<ViGEmPluginState>();
  g_state->hwnd = hwnd;
  g_state->bridge.SetRumbleCallback([](const RumbleNotification& note) {
    if (g_state) {
      g_state->PostRumble(note);
    }
  });

  g_method_channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine->messenger(), "com.omnipad.omnipad_desktop/vigem",
          &flutter::StandardMethodCodec::GetInstance());

  g_method_channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (!g_state) {
          result->Error("UNINITIALIZED", "ViGEm plugin not initialized");
          return;
        }
        const auto& method = call.method_name();
        if (method == "isDriverInstalled") {
          result->Success(
              flutter::EncodableValue(g_state->bridge.IsDriverInstalled()));
        } else if (method == "plugIn") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          const std::string mode =
              args ? [&]() {
                auto it = args->find(flutter::EncodableValue("mode"));
                if (it != args->end()) {
                  if (const auto* s = std::get_if<std::string>(&it->second)) {
                    return *s;
                  }
                }
                return std::string("xbox360");
              }()
                   : "xbox360";

          const auto type = (mode == "dualshock4")
                                ? VirtualControllerType::DualShock4
                                : VirtualControllerType::Xbox360;
          std::string err;
          if (g_state->bridge.PlugInTarget(type, &err)) {
            result->Success(flutter::EncodableValue(true));
          } else {
            result->Error("VIGEM_PLUGIN_FAILED", err);
          }
        } else if (method == "unplug") {
          g_state->bridge.UnplugTarget();
          result->Success(flutter::EncodableValue(true));
        } else if (method == "submitReport") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!args) {
            result->Error("INVALID_ARGS", "Expected map");
            return;
          }
          GamepadReportInput report;
          report.buttons_mask =
              static_cast<uint32_t>(GetInt(*args, "buttonsMask"));
          report.left_x = static_cast<int16_t>(GetInt(*args, "leftX"));
          report.left_y = static_cast<int16_t>(GetInt(*args, "leftY"));
          report.right_x = static_cast<int16_t>(GetInt(*args, "rightX"));
          report.right_y = static_cast<int16_t>(GetInt(*args, "rightY"));
          report.left_trigger =
              static_cast<uint8_t>(GetInt(*args, "leftTrigger"));
          report.right_trigger =
              static_cast<uint8_t>(GetInt(*args, "rightTrigger"));

          std::string err;
          if (g_state->bridge.SubmitReport(report, &err)) {
            result->Success(flutter::EncodableValue(true));
          } else {
            result->Error("VIGEM_SUBMIT_FAILED", err);
          }
        } else {
          result->NotImplemented();
        }
      });

  g_event_channel =
      std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
          engine->messenger(), "com.omnipad.omnipad_desktop/vigem_rumble",
          &flutter::StandardMethodCodec::GetInstance());

  auto handler = std::make_unique<
      flutter::StreamHandlerFunctions<flutter::EncodableValue>>(
      [](const flutter::EncodableValue* arguments,
         std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&& events)
          -> std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> {
        if (g_state) {
          std::lock_guard<std::mutex> lock(g_state->sink_mutex);
          g_state->rumble_sink = std::move(events);
        }
        return nullptr;
      },
      [](const flutter::EncodableValue* arguments)
          -> std::unique_ptr<flutter::StreamHandlerError<flutter::EncodableValue>> {
        if (g_state) {
          std::lock_guard<std::mutex> lock(g_state->sink_mutex);
          g_state->rumble_sink.reset();
        }
        return nullptr;
      });
  g_event_channel->SetStreamHandler(std::move(handler));
}

bool HandleViGEmWindowMessage(UINT message) {
  if (message == kWmRumbleEvent && g_state) {
    g_state->DrainRumblesOnUiThread();
    return true;
  }
  return false;
}

}  // namespace omnipad
