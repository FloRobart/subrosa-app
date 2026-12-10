import 'package:intl/intl.dart';
import 'package:subrosa_app/config/constantes.dart';

/// Name of a new vault: `subrosa_keepass_<creation date>.kdbx`.
String buildDefaultVaultFileName(DateTime createdAt) {
  final formattedDate = DateFormat(
    Constantes.vaultFileNameDateFormat,
  ).format(createdAt);

  return '${Constantes.vaultFileNamePrefix}$formattedDate${Constantes.vaultFileExtension}';
}

/// Makes a file name coming from outside the application (a file picker, the server)
/// safe to use inside the private storage and accepted by the synchronisation server,
/// which checks the same rules:
/// - only the last path segment is kept;
/// - the base name keeps letters and digits of any script, combining accents, spaces
///   and `_ - . ( ) '`: any other character is replaced by `_`, control characters
///   are dropped, and so are the letters and accents that draw nothing;
/// - it never starts with a dot, a space or a lone accent, nor ends with a dot or a space;
/// - a name Windows keeps for its devices (`CON`, `NUL`, `COM1`...) gets a leading `_`;
/// - the KeePass extension is enforced, in lower case.
///
/// A name with nothing left gets a default name.
///
/// `../../shared_prefs/settings.xml` gives `settings.xml.kdbx`, `..` gives a default
/// name, `Coffre d'Alice (2).kdbx` is kept, `CON.kdbx` gives `_CON.kdbx`.
String sanitizeVaultFileName(String fileName, {DateTime? now}) {
  final lastSegment = fileName.replaceAll('\\', '/').split('/').last;
  final safeCharacters = lastSegment
      .replaceAll(_controlCharacters, '')
      .replaceAll(_unsafeCharacters, '_')
      .replaceAll(_invisibleLetters, '');

  /* Trimmed again once shortened: the cut can leave a dot or a space at the end */
  final baseName = _trimmedEdges(
    _shortened(_trimmedEdges(_withoutExtension(safeCharacters))),
  );

  if (baseName.isEmpty) {
    return buildDefaultVaultFileName(now ?? DateTime.now());
  }

  return '${_withoutWindowsReservedName(baseName)}${Constantes.vaultFileExtension}';
}

/* Same allow list as the synchronisation server (vaults.schema.ts) */
final RegExp _controlCharacters = RegExp(r'[\x00-\x1F\x7F]');
final RegExp _unsafeCharacters = RegExp(
  r"[^\p{L}\p{M}\p{N} ._\-()']",
  unicode: true,
);

/* Characters that draw nothing although Unicode files them among the letters and the
   accents, which the allow list above therefore keeps: the fillers of Hangul, the
   variation selectors... The server refuses them: a name made of them would look empty */
final RegExp _invisibleLetters = RegExp(
  r'[\p{Default_Ignorable_Code_Point}\u{16FE4}]',
  unicode: true,
);
final RegExp _leadingUnsafeCharacters = RegExp(r'^[\p{M}. ]+', unicode: true);
final RegExp _trailingUnsafeCharacters = RegExp(r'[. ]+$');
final RegExp _windowsReservedName = RegExp(
  r'^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\.|$)',
  caseSensitive: false,
);

String _withoutExtension(String fileName) {
  final extension = Constantes.vaultFileExtension;
  if (!fileName.toLowerCase().endsWith(extension)) {
    return fileName;
  }

  return fileName.substring(0, fileName.length - extension.length);
}

/// Removes what a base name must neither start nor end with.
String _trimmedEdges(String baseName) {
  return baseName
      .replaceAll(_leadingUnsafeCharacters, '')
      .replaceAll(_trailingUnsafeCharacters, '');
}

/// Shortens a base name to [Constantes.maxVaultFileNameLength] characters, counted in
/// code points: a letter outside the basic plane is never cut in half.
String _shortened(String baseName) {
  final characters = baseName.runes;
  if (characters.length <= Constantes.maxVaultFileNameLength) {
    return baseName;
  }

  return String.fromCharCodes(
    characters.take(Constantes.maxVaultFileNameLength),
  );
}

/// Adds a leading `_` to a name that Windows keeps for one of its devices.
String _withoutWindowsReservedName(String baseName) {
  if (!_windowsReservedName.hasMatch(baseName)) {
    return baseName;
  }

  return '_$baseName';
}
