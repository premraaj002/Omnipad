#include "vigem_bridge.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <Windows.h>
#include <SetupAPI.h>
#include <winioctl.h>

#include <atomic>
#include <cstring>
#include <mutex>
#include <thread>

#pragma comment(lib, "setupapi.lib")

namespace omnipad {

namespace {

// {96E42B22-F5E9-42F8-B043-ED0F932F014F}
static const GUID kGuidDevInterfaceBusEnumViGEm = {
    0x96E42B22,
    0xF5E9,
    0x42F8,
    {0xB0, 0x43, 0xED, 0x0F, 0x93, 0x2F, 0x01, 0x4F}};

constexpr DWORD kFileDeviceBusEnum = 0x0000002A;
constexpr DWORD kViGEmBase = 0x801;
constexpr DWORD kViGEmPluginTarget = CTL_CODE(
    kFileDeviceBusEnum, kViGEmBase + 0x000, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr DWORD kViGEmUnplugTarget = CTL_CODE(
    kFileDeviceBusEnum, kViGEmBase + 0x001, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr DWORD kViGEmCheckVersion = CTL_CODE(
    kFileDeviceBusEnum, kViGEmBase + 0x002, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr DWORD kXusbRequestNotification =
    CTL_CODE(kFileDeviceBusEnum, kViGEmBase + 0x200, METHOD_BUFFERED,
             FILE_READ_ACCESS | FILE_WRITE_ACCESS);
constexpr DWORD kXusbSubmitReport = CTL_CODE(
    kFileDeviceBusEnum, kViGEmBase + 0x201, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr DWORD kDs4SubmitReport = CTL_CODE(
    kFileDeviceBusEnum, kViGEmBase + 0x202, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr DWORD kDs4RequestNotification =
    CTL_CODE(kFileDeviceBusEnum, kViGEmBase + 0x203, METHOD_BUFFERED,
             FILE_READ_ACCESS | FILE_WRITE_ACCESS);

constexpr uint32_t kViGEmBusVersion = 0x0001;

#pragma pack(push, 1)
struct ViGEmCheckVersionPacket {
  ULONG Size;
  ULONG Version;
};

struct ViGEmPluginTargetPacket {
  ULONG Size;
  ULONG SerialNo;
  ULONG TargetType;
  USHORT VendorId;
  USHORT ProductId;
};

struct ViGEmUnplugTargetPacket {
  ULONG Size;
  ULONG SerialNo;
};

struct XusbReport {
  USHORT wButtons;
  BYTE bLeftTrigger;
  BYTE bRightTrigger;
  SHORT sThumbLX;
  SHORT sThumbLY;
  SHORT sThumbRX;
  SHORT sThumbRY;
};

struct XusbSubmitReportPacket {
  ULONG Size;
  ULONG SerialNo;
  XusbReport Report;
};

struct XusbRequestNotificationPacket {
  ULONG Size;
  ULONG SerialNo;
  BYTE LargeMotor;
  BYTE SmallMotor;
  BYTE LedNumber;
};

struct Ds4Report {
  BYTE bThumbLX;
  BYTE bThumbLY;
  BYTE bThumbRX;
  BYTE bThumbRY;
  USHORT wButtons;
  BYTE bSpecial;
  BYTE bTriggerL;
  BYTE bTriggerR;
};

struct Ds4SubmitReportPacket {
  ULONG Size;
  ULONG SerialNo;
  Ds4Report Report;
};

struct Ds4LightbarColor {
  BYTE Red;
  BYTE Green;
  BYTE Blue;
};

struct Ds4RequestNotificationPacket {
  ULONG Size;
  ULONG SerialNo;
  BYTE LargeMotor;
  BYTE SmallMotor;
  Ds4LightbarColor LightbarColor;
};
#pragma pack(pop)

// Canonical GamepadButton bit positions from omnipad_shared.
constexpr uint32_t kBtnSouth = 1u << 0;
constexpr uint32_t kBtnEast = 1u << 1;
constexpr uint32_t kBtnWest = 1u << 2;
constexpr uint32_t kBtnNorth = 1u << 3;
constexpr uint32_t kBtnL1 = 1u << 4;
constexpr uint32_t kBtnR1 = 1u << 5;
constexpr uint32_t kBtnBack = 1u << 6;
constexpr uint32_t kBtnStart = 1u << 7;
constexpr uint32_t kBtnGuide = 1u << 8;
constexpr uint32_t kBtnL3 = 1u << 9;
constexpr uint32_t kBtnR3 = 1u << 10;
constexpr uint32_t kBtnDpadUp = 1u << 11;
constexpr uint32_t kBtnDpadDown = 1u << 12;
constexpr uint32_t kBtnDpadLeft = 1u << 13;
constexpr uint32_t kBtnDpadRight = 1u << 14;
constexpr uint32_t kBtnTouchpad = 1u << 15;

USHORT MapToXusbButtons(uint32_t mask) {
  USHORT w = 0;
  if (mask & kBtnDpadUp) w |= 0x0001;
  if (mask & kBtnDpadDown) w |= 0x0002;
  if (mask & kBtnDpadLeft) w |= 0x0004;
  if (mask & kBtnDpadRight) w |= 0x0008;
  if (mask & kBtnStart) w |= 0x0010;
  if (mask & kBtnBack) w |= 0x0020;
  if (mask & kBtnL3) w |= 0x0040;
  if (mask & kBtnR3) w |= 0x0080;
  if (mask & kBtnL1) w |= 0x0100;
  if (mask & kBtnR1) w |= 0x0200;
  if (mask & kBtnGuide) w |= 0x0400;
  if (mask & kBtnSouth) w |= 0x1000;
  if (mask & kBtnEast) w |= 0x2000;
  if (mask & kBtnWest) w |= 0x4000;
  if (mask & kBtnNorth) w |= 0x8000;
  return w;
}

BYTE MapToDs4Dpad(uint32_t mask) {
  const bool up = (mask & kBtnDpadUp) != 0;
  const bool down = (mask & kBtnDpadDown) != 0;
  const bool left = (mask & kBtnDpadLeft) != 0;
  const bool right = (mask & kBtnDpadRight) != 0;
  if (up && right) return 1;
  if (down && right) return 3;
  if (down && left) return 5;
  if (up && left) return 7;
  if (up) return 0;
  if (right) return 2;
  if (down) return 4;
  if (left) return 6;
  return 8;  // Neutral
}

USHORT MapToDs4Buttons(uint32_t mask) {
  USHORT w = MapToDs4Dpad(mask);
  if (mask & kBtnWest) w |= (1u << 4);   // Square
  if (mask & kBtnSouth) w |= (1u << 5);  // Cross
  if (mask & kBtnEast) w |= (1u << 6);   // Circle
  if (mask & kBtnNorth) w |= (1u << 7);  // Triangle
  if (mask & kBtnL1) w |= (1u << 8);
  if (mask & kBtnR1) w |= (1u << 9);
  if (mask & kBtnBack) w |= (1u << 12);   // Share / Create
  if (mask & kBtnStart) w |= (1u << 13);  // Options
  if (mask & kBtnL3) w |= (1u << 14);
  if (mask & kBtnR3) w |= (1u << 15);
  return w;
}

BYTE AxisInt16ToDs4Byte(int16_t v, bool invert) {
  int32_t val = invert ? -static_cast<int32_t>(v) : static_cast<int32_t>(v);
  int32_t mapped = ((val + 32768) * 255) / 65535;
  if (mapped < 0) mapped = 0;
  if (mapped > 255) mapped = 255;
  return static_cast<BYTE>(mapped);
}

std::wstring FindViGEmDevicePath() {
  HDEVINFO dev_info = SetupDiGetClassDevsW(
      &kGuidDevInterfaceBusEnumViGEm, nullptr, nullptr,
      DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
  if (dev_info == INVALID_HANDLE_VALUE) {
    return L"";
  }

  SP_DEVICE_INTERFACE_DATA iface_data{};
  iface_data.cbSize = sizeof(iface_data);
  if (!SetupDiEnumDeviceInterfaces(dev_info, nullptr,
                                   &kGuidDevInterfaceBusEnumViGEm, 0,
                                   &iface_data)) {
    SetupDiDestroyDeviceInfoList(dev_info);
    return L"";
  }

  DWORD required_size = 0;
  SetupDiGetDeviceInterfaceDetailW(dev_info, &iface_data, nullptr, 0,
                                   &required_size, nullptr);
  if (required_size == 0) {
    SetupDiDestroyDeviceInfoList(dev_info);
    return L"";
  }

  std::wstring result;
  auto* detail = reinterpret_cast<PSP_DEVICE_INTERFACE_DETAIL_DATA_W>(
      new BYTE[required_size]);
  detail->cbSize = sizeof(SP_DEVICE_INTERFACE_DETAIL_DATA_W);
  if (SetupDiGetDeviceInterfaceDetailW(dev_info, &iface_data, detail,
                                       required_size, nullptr, nullptr)) {
    result = detail->DevicePath;
  }
  delete[] reinterpret_cast<BYTE*>(detail);
  SetupDiDestroyDeviceInfoList(dev_info);
  return result;
}

bool SyncDeviceIoControl(HANDLE handle, HANDLE reusable_event, DWORD ioctl,
                         void* in_buf, DWORD in_size, void* out_buf,
                         DWORD out_size) {
  ResetEvent(reusable_event);
  OVERLAPPED ov{};
  ov.hEvent = reusable_event;

  DWORD bytes = 0;
  BOOL ok = DeviceIoControl(handle, ioctl, in_buf, in_size, out_buf, out_size,
                            &bytes, &ov);
  if (!ok && GetLastError() == ERROR_IO_PENDING) {
    ok = GetOverlappedResult(handle, &ov, &bytes, TRUE);
  }
  return ok == TRUE;
}

}  // namespace

struct ViGEmBridge::Impl {
  HANDLE bus_handle = INVALID_HANDLE_VALUE;
  HANDLE io_event = nullptr;
  ULONG serial_no = 1;
  std::atomic<bool> connected{false};
  std::atomic<bool> plugged{false};
  std::atomic<bool> stop_rumble_thread{false};
  VirtualControllerType active_type = VirtualControllerType::Xbox360;
  std::thread rumble_thread;
  std::mutex cb_mutex;
  std::function<void(const RumbleNotification&)> rumble_cb;
};

ViGEmBridge::ViGEmBridge() : impl_(new Impl()) {
  impl_->io_event = CreateEventW(nullptr, TRUE, FALSE, nullptr);
}

ViGEmBridge::~ViGEmBridge() {
  Disconnect();
  if (impl_->io_event) {
    CloseHandle(impl_->io_event);
    impl_->io_event = nullptr;
  }
  delete impl_;
}

bool ViGEmBridge::IsDriverInstalled() const {
  return !FindViGEmDevicePath().empty();
}

bool ViGEmBridge::Connect(std::string* error_out) {
  if (impl_->connected.load()) return true;

  const std::wstring path = FindViGEmDevicePath();
  if (path.empty()) {
    if (error_out) {
      *error_out =
          "ViGEmBus driver not found. Install ViGEmBus v1.22.0 (requires Administrator).";
    }
    return false;
  }

  HANDLE h = CreateFileW(path.c_str(), GENERIC_READ | GENERIC_WRITE,
                         FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                         OPEN_EXISTING,
                         FILE_ATTRIBUTE_NORMAL | FILE_FLAG_OVERLAPPED, nullptr);
  if (h == INVALID_HANDLE_VALUE) {
    if (error_out) {
      *error_out = "Failed to open ViGEmBus device handle.";
    }
    return false;
  }

  ViGEmCheckVersionPacket ver{};
  ver.Size = sizeof(ver);
  ver.Version = kViGEmBusVersion;
  if (!SyncDeviceIoControl(h, impl_->io_event, kViGEmCheckVersion, &ver,
                           sizeof(ver), nullptr, 0)) {
    const DWORD err = GetLastError();
    CloseHandle(h);
    if (error_out) {
      *error_out =
          "ViGEmBus version check failed (Win32 error " + std::to_string(err) + ").";
    }
    return false;
  }

  impl_->bus_handle = h;
  impl_->connected.store(true);
  return true;
}

void ViGEmBridge::Disconnect() {
  UnplugTarget();
  if (impl_->bus_handle != INVALID_HANDLE_VALUE) {
    CloseHandle(impl_->bus_handle);
    impl_->bus_handle = INVALID_HANDLE_VALUE;
  }
  impl_->connected.store(false);
}

bool ViGEmBridge::PlugInTarget(VirtualControllerType type,
                               std::string* error_out) {
  if (!impl_->connected.load()) {
    if (!Connect(error_out)) return false;
  }

  if (impl_->plugged.load()) {
    UnplugTarget();
  }

  ViGEmPluginTargetPacket pkt{};
  pkt.Size = sizeof(pkt);
  pkt.SerialNo = impl_->serial_no;
  pkt.TargetType = static_cast<ULONG>(type);
  pkt.VendorId = (type == VirtualControllerType::Xbox360) ? 0x045E : 0x054C;
  pkt.ProductId = (type == VirtualControllerType::Xbox360) ? 0x028E : 0x05C4;

  if (!SyncDeviceIoControl(impl_->bus_handle, impl_->io_event, kViGEmPluginTarget,
                           &pkt, sizeof(pkt), nullptr, 0)) {
    if (error_out) {
      *error_out = "Failed to plug in virtual controller on ViGEmBus.";
    }
    return false;
  }

  impl_->active_type = type;
  impl_->plugged.store(true);
  impl_->stop_rumble_thread.store(false);

  // Start background thread listening for game rumble / lightbar notifications.
  impl_->rumble_thread = std::thread([this, type]() {
    while (!impl_->stop_rumble_thread.load() && impl_->plugged.load()) {
      OVERLAPPED ov{};
      ov.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
      if (!ov.hEvent) break;

      RumbleNotification note{};
      bool ok = false;

      if (type == VirtualControllerType::Xbox360) {
        XusbRequestNotificationPacket req{};
        req.Size = sizeof(req);
        req.SerialNo = impl_->serial_no;
        DWORD bytes = 0;
        BOOL issued = DeviceIoControl(
            impl_->bus_handle, kXusbRequestNotification, &req, sizeof(req),
            &req, sizeof(req), &bytes, &ov);
        if (!issued && GetLastError() == ERROR_IO_PENDING) {
          while (!impl_->stop_rumble_thread.load()) {
            DWORD wait_res = WaitForSingleObject(ov.hEvent, 150);
            if (wait_res == WAIT_OBJECT_0) {
              ok = GetOverlappedResult(impl_->bus_handle, &ov, &bytes, FALSE) ==
                   TRUE;
              break;
            }
          }
        } else if (issued) {
          ok = true;
        }
        if (ok) {
          note.large_motor = req.LargeMotor;
          note.small_motor = req.SmallMotor;
        }
      } else {
        Ds4RequestNotificationPacket req{};
        req.Size = sizeof(req);
        req.SerialNo = impl_->serial_no;
        DWORD bytes = 0;
        BOOL issued = DeviceIoControl(
            impl_->bus_handle, kDs4RequestNotification, &req, sizeof(req), &req,
            sizeof(req), &bytes, &ov);
        if (!issued && GetLastError() == ERROR_IO_PENDING) {
          while (!impl_->stop_rumble_thread.load()) {
            DWORD wait_res = WaitForSingleObject(ov.hEvent, 150);
            if (wait_res == WAIT_OBJECT_0) {
              ok = GetOverlappedResult(impl_->bus_handle, &ov, &bytes, FALSE) ==
                   TRUE;
              break;
            }
          }
        } else if (issued) {
          ok = true;
        }
        if (ok) {
          note.large_motor = req.LargeMotor;
          note.small_motor = req.SmallMotor;
          note.lightbar_r = req.LightbarColor.Red;
          note.lightbar_g = req.LightbarColor.Green;
          note.lightbar_b = req.LightbarColor.Blue;
        }
      }

      if (!ok && impl_->stop_rumble_thread.load()) {
        CancelIoEx(impl_->bus_handle, &ov);
      }
      CloseHandle(ov.hEvent);

      if (ok) {
        std::lock_guard<std::mutex> lock(impl_->cb_mutex);
        if (impl_->rumble_cb) {
          impl_->rumble_cb(note);
        }
      } else if (!impl_->stop_rumble_thread.load()) {
        Sleep(50);
      }
    }
  });

  return true;
}

void ViGEmBridge::UnplugTarget() {
  if (!impl_->plugged.load()) return;
  impl_->stop_rumble_thread.store(true);
  if (impl_->bus_handle != INVALID_HANDLE_VALUE) {
    CancelIoEx(impl_->bus_handle, nullptr);
  }
  if (impl_->rumble_thread.joinable()) {
    impl_->rumble_thread.join();
  }
  if (impl_->bus_handle != INVALID_HANDLE_VALUE) {
    ViGEmUnplugTargetPacket pkt{};
    pkt.Size = sizeof(pkt);
    pkt.SerialNo = impl_->serial_no;
    SyncDeviceIoControl(impl_->bus_handle, impl_->io_event, kViGEmUnplugTarget,
                        &pkt, sizeof(pkt), nullptr, 0);
  }
  impl_->plugged.store(false);
}

bool ViGEmBridge::SubmitReport(const GamepadReportInput& input,
                               std::string* error_out) {
  if (!impl_->plugged.load() || impl_->bus_handle == INVALID_HANDLE_VALUE) {
    if (error_out) *error_out = "No virtual controller plugged in.";
    return false;
  }

  if (impl_->active_type == VirtualControllerType::Xbox360) {
    XusbSubmitReportPacket pkt{};
    pkt.Size = sizeof(pkt);
    pkt.SerialNo = impl_->serial_no;
    pkt.Report.wButtons = MapToXusbButtons(input.buttons_mask);
    pkt.Report.bLeftTrigger = input.left_trigger;
    pkt.Report.bRightTrigger = input.right_trigger;
    pkt.Report.sThumbLX = input.left_x;
    pkt.Report.sThumbLY = input.left_y;
    pkt.Report.sThumbRX = input.right_x;
    pkt.Report.sThumbRY = input.right_y;
    if (!SyncDeviceIoControl(impl_->bus_handle, impl_->io_event,
                             kXusbSubmitReport, &pkt, sizeof(pkt), nullptr,
                             0)) {
      if (error_out) {
        *error_out = "XUSB submit failed (Win32 error " +
                     std::to_string(GetLastError()) + ").";
      }
      return false;
    }
    return true;
  } else {
    Ds4SubmitReportPacket pkt{};
    pkt.Size = sizeof(pkt);
    pkt.SerialNo = impl_->serial_no;
    pkt.Report.bThumbLX = AxisInt16ToDs4Byte(input.left_x, false);
    pkt.Report.bThumbLY = AxisInt16ToDs4Byte(input.left_y, true);
    pkt.Report.bThumbRX = AxisInt16ToDs4Byte(input.right_x, false);
    pkt.Report.bThumbRY = AxisInt16ToDs4Byte(input.right_y, true);
    pkt.Report.wButtons = MapToDs4Buttons(input.buttons_mask);
    BYTE special = 0;
    if (input.buttons_mask & kBtnGuide) special |= 0x01;
    if (input.buttons_mask & kBtnTouchpad) special |= 0x02;
    pkt.Report.bSpecial = special;
    pkt.Report.bTriggerL = input.left_trigger;
    pkt.Report.bTriggerR = input.right_trigger;
    if (!SyncDeviceIoControl(impl_->bus_handle, impl_->io_event,
                             kDs4SubmitReport, &pkt, sizeof(pkt), nullptr,
                             0)) {
      if (error_out) {
        *error_out = "DS4 submit failed (Win32 error " +
                     std::to_string(GetLastError()) + ").";
      }
      return false;
    }
    return true;
  }
}

void ViGEmBridge::SetRumbleCallback(
    std::function<void(const RumbleNotification&)> cb) {
  std::lock_guard<std::mutex> lock(impl_->cb_mutex);
  impl_->rumble_cb = std::move(cb);
}

bool ViGEmBridge::is_connected() const { return impl_->connected.load(); }
bool ViGEmBridge::is_target_plugged() const { return impl_->plugged.load(); }
VirtualControllerType ViGEmBridge::active_type() const {
  return impl_->active_type;
}

}  // namespace omnipad
