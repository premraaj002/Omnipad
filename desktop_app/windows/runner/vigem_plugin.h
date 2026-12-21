#pragma once

#include <Windows.h>
#include <flutter/flutter_engine.h>

namespace omnipad {

/// Registers the `com.omnipad.omnipad_desktop/vigem` MethodChannel and
/// `com.omnipad.omnipad_desktop/vigem_rumble` EventChannel on [engine].
void RegisterViGEmPlugin(flutter::FlutterEngine* engine, HWND hwnd);

/// Dispatches queued rumble notifications on the Windows UI thread.
bool HandleViGEmWindowMessage(UINT message);

}  // namespace omnipad
