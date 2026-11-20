#include "secure_clipboard.h"

#include <gtk/gtk.h>

#include <cstring>

/* Numbers telling the targets of the clipboard apart in clipboard_get_cb */
enum ClipboardTarget : guint {
  kTextTarget = 1,
  kPasswordManagerHintTarget = 2,
};

static constexpr char kPasswordManagerHint[] = "x-kde-passwordManagerHint";
static constexpr char kSecretHintValue[] = "secret";

/** Gives the text, or the hint, to the application reading the clipboard. */
static void clipboard_get_cb(GtkClipboard* clipboard,
                             GtkSelectionData* selection_data,
                             guint target,
                             gpointer user_data) {
  if (target == kPasswordManagerHintTarget) {
    gtk_selection_data_set(
        selection_data, gtk_selection_data_get_target(selection_data), 8,
        reinterpret_cast<const guchar*>(kSecretHintValue),
        static_cast<gint>(strlen(kSecretHintValue)));
    return;
  }

  gtk_selection_data_set_text(selection_data, static_cast<const gchar*>(user_data), -1);
}

/** Wipes and frees the copy of the text once another content replaced it. */
static void clipboard_clear_cb(GtkClipboard* clipboard, gpointer user_data) {
  gchar* text = static_cast<gchar*>(user_data);
  memset(text, 0, strlen(text));
  g_free(text);
}

gboolean secure_clipboard_copy_text(const gchar* text, gboolean is_sensitive) {
  GtkTargetList* target_list = gtk_target_list_new(nullptr, 0);
  gtk_target_list_add_text_targets(target_list, kTextTarget);
  if (is_sensitive) {
    gtk_target_list_add(target_list, gdk_atom_intern_static_string(kPasswordManagerHint),
                        0, kPasswordManagerHintTarget);
  }

  gint target_count = 0;
  GtkTargetEntry* targets = gtk_target_table_new_from_list(target_list, &target_count);
  gchar* text_copy = g_strdup(text);

  GtkClipboard* clipboard = gtk_clipboard_get(GDK_SELECTION_CLIPBOARD);
  const gboolean copied =
      gtk_clipboard_set_with_data(clipboard, targets, target_count, clipboard_get_cb,
                                  clipboard_clear_cb, text_copy);
  if (!copied) {
    /* GTK keeps nothing when it refuses: the copy is wiped here */
    clipboard_clear_cb(clipboard, text_copy);
  }

  gtk_target_table_free(targets, target_count);
  gtk_target_list_unref(target_list);
  return copied;
}
