import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';

final _logger = Logger('TrustedBrowsersLocal');

/// The browsers the user chose to trust, kept in the shared preferences of the device:
/// for each package, the certificates that signed it on the day the user trusted it.
class TrustedBrowsersLocal {
  const TrustedBrowsersLocal();

  /// The certificates trusted for [packageName], empty when the user never trusted it.
  Future<Set<String>> certificatesOf(String packageName) async {
    final browsers = await _readBrowsers();
    return browsers[packageName] ?? {};
  }

  /// Remembers [certificates] as the signature of [packageName], instead of the ones
  /// remembered before.
  Future<void> trust(String packageName, Set<String> certificates) async {
    final browsers = await _readBrowsers();
    browsers[packageName] = certificates;

    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      SharedPreferencesKeys.autofillTrustedBrowsers,
      jsonEncode(
        browsers.map((name, trusted) => MapEntry(name, trusted.toList())),
      ),
    );
  }

  /// A value that cannot be read is dropped: the browsers it listed are asked again.
  /// The preferences are read again from the device first: the choice is made in the
  /// autofill window, which has its own cache of them.
  Future<Map<String, Set<String>>> _readBrowsers() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.reload();
    final encodedBrowsers = sharedPreferences.getString(
      SharedPreferencesKeys.autofillTrustedBrowsers,
    );
    if (encodedBrowsers == null) {
      return {};
    }

    try {
      final decodedBrowsers =
          jsonDecode(encodedBrowsers) as Map<String, dynamic>;
      return decodedBrowsers.map(
        (name, trusted) =>
            MapEntry(name, (trusted as List).cast<String>().toSet()),
      );
    } on Object catch (error) {
      _logger.warning('Unreadable trusted browsers, forgotten: $error');
      return {};
    }
  }
}
