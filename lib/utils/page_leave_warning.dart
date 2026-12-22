/// Asks the browser to warn the user before the page closes or reloads, each time
/// [hasUnsentWork] answers true. Returns the function that stops the warning.
///
/// Outside a browser there is no page to leave: `page_leave_warning_web.dart` replaces
/// this file in the web version, through a conditional import.
void Function() warnBeforePageLeave(bool Function() hasUnsentWork) {
  return () {};
}
