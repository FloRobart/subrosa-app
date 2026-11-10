import 'package:intl/intl.dart';
import 'package:subrosa_app/config/constantes.dart';

/// Name of a new vault: `subrosa_keepass_<creation date>.kdbx`.
String buildDefaultVaultFileName(DateTime createdAt) {
  final formattedDate =
      DateFormat(Constantes.vaultFileNameDateFormat).format(createdAt);

  return '${Constantes.vaultFileNamePrefix}$formattedDate${Constantes.vaultFileExtension}';
}

/// Makes a file name coming from outside the application (a file picker, the server)
/// safe to use inside the private storage: only the last path segment is kept, the
/// characters with a meaning for a file system are replaced, hidden names are refused
/// and the KeePass extension is enforced. A name with nothing left gets a default name.
///
/// `../../shared_prefs/settings.xml` gives `settings.xml.kdbx`, `..` gives a default
/// name, `Coffre privé.kdbx` is kept.
String sanitizeVaultFileName(String fileName, {DateTime? now}) {
  final lastSegment = fileName.replaceAll('\\', '/').split('/').last;
  final safeCharacters = lastSegment
      .replaceAll(_controlCharacters, '')
      .replaceAll(_unsafeCharacters, '_');
  final baseName = _withoutExtension(safeCharacters)
      .replaceAll(_leadingDots, '')
      .replaceAll(_trailingDots, '')
      .trim();

  if (baseName.isEmpty) {
    return buildDefaultVaultFileName(now ?? DateTime.now());
  }

  return '${_shortened(baseName)}${Constantes.vaultFileExtension}';
}

final RegExp _controlCharacters = RegExp(r'[\x00-\x1F\x7F]');
final RegExp _unsafeCharacters = RegExp(r'[^\p{L}\p{N} ._-]', unicode: true);
final RegExp _leadingDots = RegExp(r'^[. ]+');
final RegExp _trailingDots = RegExp(r'[. ]+$');

String _withoutExtension(String fileName) {
  final extension = Constantes.vaultFileExtension;
  if (!fileName.toLowerCase().endsWith(extension)) {
    return fileName;
  }

  return fileName.substring(0, fileName.length - extension.length);
}

String _shortened(String baseName) {
  if (baseName.length <= Constantes.maxVaultFileNameLength) {
    return baseName;
  }

  return baseName.substring(0, Constantes.maxVaultFileNameLength).trim();
}
