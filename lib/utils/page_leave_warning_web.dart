import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Name of the event the browser sends before the page closes or reloads.
const String _beforeUnloadEvent = 'beforeunload';

/// Asks the browser to warn the user before the page closes or reloads, each time
/// [hasUnsentWork] answers true. Returns the function that stops the warning.
void Function() warnBeforePageLeave(bool Function() hasUnsentWork) {
  final listener = ((web.BeforeUnloadEvent event) {
    if (!hasUnsentWork()) {
      return;
    }

    /* Every browser shows its own message: the text below is never displayed, the
       older versions of Chrome and Edge only need it to be set */
    event.preventDefault();
    event.returnValue = 'Des modifications ne sont pas encore envoyées.';
  }).toJS;

  web.window.addEventListener(_beforeUnloadEvent, listener);
  return () => web.window.removeEventListener(_beforeUnloadEvent, listener);
}
