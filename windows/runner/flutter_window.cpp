#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <optional>
#include <string>
#include <utility>
#include <variant>

#include "flutter/generated_plugin_registrant.h"
#include "secure_clipboard.h"

namespace {

/* Name of the channel of PlatformChannelService, the same as on Android */
constexpr char kPlatformChannelName[] = "fr.subrosa.app/platform";
constexpr char kCopyToClipboardMethod[] = "copyToClipboard";

/** The arguments of copyToClipboard. The text points into the arguments of the call. */
struct CopyArguments {
  const std::string* text = nullptr;
  bool is_sensitive = false;
};

/**
 * Reads the arguments of copyToClipboard: a map with the text and whether it is
 * sensitive. Returns false when one of them is missing or of another type.
 */
bool ReadCopyArguments(const flutter::EncodableValue* arguments,
                       CopyArguments* copy_arguments) {
  const auto* map = std::get_if<flutter::EncodableMap>(arguments);
  if (map == nullptr) {
    return false;
  }

  const auto text = map->find(flutter::EncodableValue("text"));
  const auto is_sensitive = map->find(flutter::EncodableValue("isSensitive"));
  if (text == map->end() || is_sensitive == map->end()) {
    return false;
  }

  copy_arguments->text = std::get_if<std::string>(&text->second);
  const auto* is_sensitive_value = std::get_if<bool>(&is_sensitive->second);
  if (copy_arguments->text == nullptr || is_sensitive_value == nullptr) {
    return false;
  }

  copy_arguments->is_sensitive = *is_sensitive_value;
  return true;
}

}  /* namespace */

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterPlatformChannel();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  platform_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::RegisterPlatformChannel() {
  platform_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), kPlatformChannelName,
          &flutter::StandardMethodCodec::GetInstance());

  platform_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        HandlePlatformCall(call, std::move(result));
      });
}

/**
 * The other methods of the channel (screen protection, scheduled removal from the
 * clipboard) only exist on Android: Dart falls back to Flutter for them.
 */
void FlutterWindow::HandlePlatformCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() != kCopyToClipboardMethod) {
    result->NotImplemented();
    return;
  }

  CopyArguments copy_arguments;
  if (!ReadCopyArguments(call.arguments(), &copy_arguments)) {
    result->Error("bad_arguments", "copyToClipboard expects a text and isSensitive");
    return;
  }

  if (!CopyTextToClipboard(GetHandle(), *copy_arguments.text,
                           copy_arguments.is_sensitive)) {
    result->Error("clipboard_unavailable", "The clipboard could not be filled");
    return;
  }
  result->Success();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
