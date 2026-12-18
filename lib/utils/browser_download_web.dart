import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// How long the browser keeps the address of the downloaded bytes: long enough for the
/// download to start, even behind the dialog where the user chooses the folder.
const Duration _downloadAddressLifetime = Duration(minutes: 1);

/// Saves [bytes] as a file named [fileName]: the browser downloads it, into its download
/// folder or where the user chooses.
void downloadInBrowser(String fileName, Uint8List bytes) {
  final blob = web.Blob(
    <web.BlobPart>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/octet-stream'),
  );
  final address = web.URL.createObjectURL(blob);

  /* Some browsers only download through a link that belongs to the page */
  final link = web.HTMLAnchorElement()
    ..href = address
    ..download = fileName;
  web.document.body?.append(link);
  link.click();
  link.remove();

  Timer(_downloadAddressLifetime, () => web.URL.revokeObjectURL(address));
}
