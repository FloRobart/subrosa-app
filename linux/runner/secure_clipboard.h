#ifndef RUNNER_SECURE_CLIPBOARD_H_
#define RUNNER_SECURE_CLIPBOARD_H_

#include <glib.h>

/**
 * Copies a text to the clipboard. A sensitive text also offers the
 * "x-kde-passwordManagerHint" target with the value "secret": the clipboard managers
 * that honour it, like Klipper of KDE, keep it out of their history.
 * Returns FALSE when GTK refused to take the clipboard: the caller then falls back to
 * the clipboard of Flutter.
 */
gboolean secure_clipboard_copy_text(const gchar* text, gboolean is_sensitive);

#endif  /* RUNNER_SECURE_CLIPBOARD_H_ */
