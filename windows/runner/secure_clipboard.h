#ifndef RUNNER_SECURE_CLIPBOARD_H_
#define RUNNER_SECURE_CLIPBOARD_H_

#include <windows.h>

#include <string>

/**
 * Copies a text to the clipboard. A sensitive text is flagged with the formats that
 * keep it out of the clipboard history (Win+V) and out of the cloud clipboard.
 * Returns false when the clipboard could not be opened or filled: the caller then
 * falls back to the clipboard of Flutter.
 */
bool CopyTextToClipboard(HWND owner, const std::string& utf8_text, bool is_sensitive);

#endif  /* RUNNER_SECURE_CLIPBOARD_H_ */
