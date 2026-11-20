import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the number of interactions reported by the forms of the application.
final userActivityProvider = NotifierProvider<UserActivityNotifier, int>(
  UserActivityNotifier.new,
);

/// Records the interactions that the automatic lock cannot see by itself: the text
/// typed with the soft keyboard of a phone reaches the application through the input
/// method, without any touch on the screen of the application. The automatic lock
/// listens to it to restart its inactivity delay.
class UserActivityNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Called when the user changes a field of a form.
  void report() {
    state = state + 1;
  }
}
