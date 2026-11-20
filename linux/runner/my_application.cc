#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include <cstring>

#include "flutter/generated_plugin_registrant.h"
#include "secure_clipboard.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  FlMethodChannel* platform_channel;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

/* Name of the channel of PlatformChannelService, the same as on Android */
static constexpr char kPlatformChannelName[] = "fr.subrosa.app/platform";
static constexpr char kCopyToClipboardMethod[] = "copyToClipboard";

/**
 * Reads the arguments of copyToClipboard: a map with the text and whether it is
 * sensitive. Returns FALSE when one of them is missing or of another type.
 */
static gboolean read_copy_arguments(FlValue* arguments,
                                    const gchar** text,
                                    gboolean* is_sensitive) {
  if (arguments == nullptr || fl_value_get_type(arguments) != FL_VALUE_TYPE_MAP) {
    return FALSE;
  }

  FlValue* text_value = fl_value_lookup_string(arguments, "text");
  FlValue* is_sensitive_value = fl_value_lookup_string(arguments, "isSensitive");
  if (text_value == nullptr || fl_value_get_type(text_value) != FL_VALUE_TYPE_STRING) {
    return FALSE;
  }
  if (is_sensitive_value == nullptr ||
      fl_value_get_type(is_sensitive_value) != FL_VALUE_TYPE_BOOL) {
    return FALSE;
  }

  *text = fl_value_get_string(text_value);
  *is_sensitive = fl_value_get_bool(is_sensitive_value);
  return TRUE;
}

/** Copies the text received from Dart, or tells why it could not. */
static FlMethodResponse* copy_to_clipboard(FlValue* arguments) {
  const gchar* text = nullptr;
  gboolean is_sensitive = FALSE;
  if (!read_copy_arguments(arguments, &text, &is_sensitive)) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "bad_arguments", "copyToClipboard expects a text and isSensitive", nullptr));
  }
  if (!secure_clipboard_copy_text(text, is_sensitive)) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "clipboard_unavailable", "The clipboard could not be filled", nullptr));
  }

  return FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
}

/**
 * Answers the native calls of PlatformChannelService (lib/data/services/security): on
 * Linux, only the copy to the clipboard. The other methods (screen protection,
 * scheduled removal from the clipboard) only exist on Android: Dart falls back to
 * Flutter for them.
 */
static FlMethodResponse* answer_platform_call(FlMethodCall* method_call) {
  if (strcmp(fl_method_call_get_name(method_call), kCopyToClipboardMethod) != 0) {
    return FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }

  return copy_to_clipboard(fl_method_call_get_args(method_call));
}

static void platform_call_cb(FlMethodChannel* channel,
                             FlMethodCall* method_call,
                             gpointer user_data) {
  g_autoptr(FlMethodResponse) response = answer_platform_call(method_call);
  fl_method_call_respond(method_call, response, nullptr);
}

/** Creates the channel of PlatformChannelService on the engine of |view|. */
static void register_platform_channel(MyApplication* self, FlView* view) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlBinaryMessenger* messenger =
      fl_engine_get_binary_messenger(fl_view_get_engine(view));

  self->platform_channel = fl_method_channel_new(messenger, kPlatformChannelName,
                                                 FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(self->platform_channel, platform_call_cb,
                                            self, nullptr);
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "SubRosa");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "SubRosa");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));
  register_platform_channel(self, view);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  g_clear_object(&self->platform_channel);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
