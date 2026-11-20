#include "secure_clipboard.h"

#include <cstring>

namespace {

/**
 * Converts the UTF-8 text received from Dart into the UTF-16 text of the clipboard.
 * Returns false for a text that is not valid UTF-8.
 */
bool Utf16FromUtf8(const std::string& utf8_text, std::wstring* utf16_text) {
  utf16_text->clear();
  if (utf8_text.empty()) {
    return true;
  }

  const int utf8_length = static_cast<int>(utf8_text.size());
  const int utf16_length = MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, utf8_text.data(), utf8_length, nullptr, 0);
  if (utf16_length <= 0) {
    return false;
  }

  utf16_text->resize(utf16_length);
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8_text.data(),
                      utf8_length, utf16_text->data(), utf16_length);
  return true;
}

/**
 * Puts a copy of |size| bytes on the open clipboard under |format|. The clipboard owns
 * the memory once the call succeeded; it is freed here otherwise.
 */
bool SetClipboardBytes(UINT format, const void* bytes, size_t size) {
  HGLOBAL memory = GlobalAlloc(GMEM_MOVEABLE, size);
  if (memory == nullptr) {
    return false;
  }

  void* destination = GlobalLock(memory);
  if (destination == nullptr) {
    GlobalFree(memory);
    return false;
  }
  std::memcpy(destination, bytes, size);
  GlobalUnlock(memory);

  if (SetClipboardData(format, memory) == nullptr) {
    GlobalFree(memory);
    return false;
  }
  return true;
}

/**
 * Flags the content of the open clipboard as secret: Windows keeps it out of the
 * clipboard history and of the cloud clipboard, and the clipboard monitors that honour
 * the flag ignore it. See "Cloud Clipboard and Clipboard History Formats" in the
 * documentation of the Windows clipboard formats.
 */
void ExcludeFromClipboardHistory() {
  const DWORD not_allowed = 0;

  SetClipboardBytes(
      RegisterClipboardFormatW(L"ExcludeClipboardContentFromMonitorProcessing"),
      &not_allowed, sizeof(not_allowed));
  SetClipboardBytes(RegisterClipboardFormatW(L"CanIncludeInClipboardHistory"),
                    &not_allowed, sizeof(not_allowed));
  SetClipboardBytes(RegisterClipboardFormatW(L"CanUploadToCloudClipboard"),
                    &not_allowed, sizeof(not_allowed));
}

}  /* namespace */

bool CopyTextToClipboard(HWND owner, const std::string& utf8_text, bool is_sensitive) {
  std::wstring utf16_text;
  if (!Utf16FromUtf8(utf8_text, &utf16_text)) {
    return false;
  }
  if (!OpenClipboard(owner)) {
    return false;
  }

  EmptyClipboard();
  const size_t byte_count = (utf16_text.size() + 1) * sizeof(wchar_t);
  const bool copied = SetClipboardBytes(CF_UNICODETEXT, utf16_text.c_str(), byte_count);
  if (copied && is_sensitive) {
    ExcludeFromClipboardHistory();
  }
  CloseClipboard();

  /* The secret must not stay in the memory of the runner */
  SecureZeroMemory(utf16_text.data(), utf16_text.size() * sizeof(wchar_t));
  return copied;
}
