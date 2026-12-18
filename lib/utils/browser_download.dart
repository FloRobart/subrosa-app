import 'dart:typed_data';

/// Saves [bytes] as a file named [fileName] through the browser.
///
/// Only the web version downloads files this way: `browser_download_web.dart` replaces
/// this file there, through a conditional import. The applications save their files with
/// the dialog of the system instead.
void downloadInBrowser(String fileName, Uint8List bytes) {
  throw UnsupportedError('Only a browser downloads files.');
}
