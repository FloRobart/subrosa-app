import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';

final _logger = Logger('WebsiteIconCacheLocal');

/// The two keys of the cache, derived from the random secret kept in the secure storage.
class _CacheKeys {
  _CacheKeys(Uint8List secret)
    : fileNameKey = _derive(secret, 'SubRosa website icons: file names'),
      contentKey = _derive(secret, 'SubRosa website icons: contents');

  /// Key of the HMAC that turns a website into the name of its file.
  final Uint8List fileNameKey;

  /// Key of the AES-256-GCM encryption of the files.
  final Uint8List contentKey;

  static Uint8List _derive(Uint8List secret, String purpose) {
    return Uint8List.fromList(
      Hmac(sha256, secret).convert(utf8.encode(purpose)).bytes,
    );
  }
}

/// The icons of the websites kept on the device, so that each website is asked for its
/// icon once in a while, not at every display.
///
/// The list of the websites of the vault is private: each file is encrypted with
/// AES-256-GCM, and named by an HMAC of its website, with a random secret kept in the
/// secure storage of the platform. Without that secret, the folder only shows how many
/// websites were asked. When the secure storage cannot be reached, nothing is written:
/// the icons are then downloaded again at each launch.
///
/// Content of a file before its encryption:
///
/// | Offset | Size | Content                                               |
/// |--------|------|-------------------------------------------------------|
/// | 0      | 1    | Version of the format, [_formatVersion]               |
/// | 1      | 1    | Outcome of the lookup, index in [WebsiteIconOutcome]  |
/// | 2      | 1    | 1 when the icon is opaque, 0 otherwise                |
/// | 3      | 8    | When the website was asked, in milliseconds since 1970 |
/// | 11     | rest | The PNG of the icon, empty when none was found        |
///
/// A file holds the 12-byte nonce, then the encrypted content followed by its 16-byte
/// tag. The name of the file is authenticated with the content: the files of two
/// websites cannot be swapped.
class WebsiteIconCacheLocal {
  WebsiteIconCacheLocal({
    required this.secureStorage,
    Future<Directory> Function()? cacheDirectory,
  }) : _cacheDirectory = cacheDirectory ?? _defaultCacheDirectory;

  final SecureStorageService secureStorage;

  /// The folder of the icons, in the cache of the application: the system may empty
  /// it, the icons are then downloaded again.
  final Future<Directory> Function() _cacheDirectory;

  static const int _formatVersion = 1;
  static const int _secretLength = 32;
  static const int _fileNameHexLength = 32;
  static const int _nonceLength = 12;
  static const int _tagLength = 16;
  static const int _headerLength = 11;
  static const int _outcomeOffset = 1;
  static const int _opaqueFlagOffset = 2;
  static const int _checkedAtOffset = 3;
  static const String _fileExtension = '.icon';

  /// The keys, loaded or created once: two first uses at the same time share them.
  Future<_CacheKeys>? _keysLoading;

  static Future<Directory> _defaultCacheDirectory() async {
    final cacheDirectory = await getApplicationCacheDirectory();

    return Directory(
      path.join(cacheDirectory.path, Constantes.websiteIconsFolderName),
    );
  }

  /*=============*/
  /* READ, WRITE */
  /*=============*/
  /// The lookup kept for [website], null when none is kept, when it expired or when its
  /// file cannot be read.
  Future<WebsiteIconLookup?> read(String website) async {
    try {
      final keys = await _keys();
      final file = await _fileOf(website, keys);
      if (!await file.exists()) {
        return null;
      }

      final lookup = _decrypt(
        await file.readAsBytes(),
        keys,
        fileName: path.basename(file.path),
      );
      if (lookup == null) {
        await file.delete();
        return null;
      }

      return lookup.isExpiredAt(clock.now()) ? null : lookup;
    } on SecureStorageUnavailableException {
      return null;
    } on FileSystemException catch (error) {
      _logger.warning('Website icon unreadable: ${error.osError?.errorCode}');
      return null;
    }
  }

  /// Keeps [lookup] for [website], in place of the one kept before. Nothing is written
  /// when the secure storage cannot be reached.
  Future<void> write(String website, WebsiteIconLookup lookup) async {
    try {
      final keys = await _keys();
      final file = await _fileOf(website, keys);
      final encrypted = _encrypt(
        lookup,
        keys,
        fileName: path.basename(file.path),
      );

      /* Written aside, then renamed: a file is never left half written */
      final temporaryFile = File(
        '${file.path}${Constantes.vaultTemporaryExtension}',
      );
      await temporaryFile.writeAsBytes(encrypted, flush: true);
      await temporaryFile.rename(file.path);
    } on SecureStorageUnavailableException {
      return;
    } on FileSystemException catch (error) {
      _logger.warning('Website icon not kept: ${error.osError?.errorCode}');
    }
  }

  /// Deletes every icon kept, and the secret that encrypted them: the next icons are
  /// encrypted with a new one.
  Future<void> clear() async {
    _keysLoading = null;
    await _deleteFolder();

    try {
      await secureStorage.delete(SecureStorageKeys.websiteIconsCacheKey);
    } on SecureStorageUnavailableException {
      /* Nothing was encrypted with it either */
    }
  }

  /*======*/
  /* KEYS */
  /*======*/
  /// Throws [SecureStorageUnavailableException] when the secure storage cannot be reached.
  Future<_CacheKeys> _keys() async {
    final loading = _keysLoading ??= _loadOrCreateKeys();

    try {
      return await loading;
    } on SecureStorageUnavailableException {
      /* Tried again at the next use: the keyring of Linux may be unlocked meanwhile */
      if (identical(_keysLoading, loading)) {
        _keysLoading = null;
      }
      rethrow;
    }
  }

  Future<_CacheKeys> _loadOrCreateKeys() async {
    final storedSecret = await secureStorage.read(
      SecureStorageKeys.websiteIconsCacheKey,
    );
    if (storedSecret != null) {
      try {
        final secret = base64Decode(storedSecret);
        if (secret.length == _secretLength) {
          return _CacheKeys(secret);
        }
      } on FormatException {
        /* A damaged secret is replaced below */
      }
    }

    /* The files encrypted with a lost secret can no longer be read */
    await _deleteFolder();
    final secret = _randomBytes(_secretLength);
    await secureStorage.write(
      SecureStorageKeys.websiteIconsCacheKey,
      base64Encode(secret),
    );

    return _CacheKeys(secret);
  }

  /*=======*/
  /* FILES */
  /*=======*/
  Future<File> _fileOf(String website, _CacheKeys keys) async {
    final directory = await _cacheDirectory();
    await directory.create(recursive: true);

    final digest = Hmac(sha256, keys.fileNameKey).convert(utf8.encode(website));
    final fileName =
        '${digest.toString().substring(0, _fileNameHexLength)}$_fileExtension';

    return File(path.join(directory.path, fileName));
  }

  Future<void> _deleteFolder() async {
    try {
      final directory = await _cacheDirectory();
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    } on FileSystemException catch (error) {
      _logger.warning('Website icons not deleted: ${error.osError?.errorCode}');
    }
  }

  /*============*/
  /* ENCRYPTION */
  /*============*/
  static Uint8List _encrypt(
    WebsiteIconLookup lookup,
    _CacheKeys keys, {
    required String fileName,
  }) {
    final content = _serialize(lookup);
    final nonce = _randomBytes(_nonceLength);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, _parametersOf(keys, nonce, fileName));

    return Uint8List.fromList([...nonce, ...cipher.process(content)]);
  }

  /// Null when the file was not encrypted with these keys for this name, or is damaged.
  static WebsiteIconLookup? _decrypt(
    Uint8List fileBytes,
    _CacheKeys keys, {
    required String fileName,
  }) {
    if (fileBytes.length < _nonceLength + _headerLength + _tagLength) {
      return null;
    }

    final nonce = Uint8List.fromList(fileBytes.sublist(0, _nonceLength));
    final encrypted = Uint8List.sublistView(fileBytes, _nonceLength);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(false, _parametersOf(keys, nonce, fileName));

    try {
      return _deserialize(cipher.process(encrypted));
    } on InvalidCipherTextException {
      return null;
    }
  }

  static AEADParameters<KeyParameter> _parametersOf(
    _CacheKeys keys,
    Uint8List nonce,
    String fileName,
  ) {
    return AEADParameters(
      KeyParameter(keys.contentKey),
      _tagLength * 8,
      nonce,
      Uint8List.fromList(utf8.encode(fileName)),
    );
  }

  static Uint8List _serialize(WebsiteIconLookup lookup) {
    final png = lookup.icon?.pngBytes ?? Uint8List(0);
    final isOpaque = lookup.icon?.isOpaque ?? false;

    final content = Uint8List(_headerLength + png.length);
    ByteData.sublistView(content)
      ..setUint8(0, _formatVersion)
      ..setUint8(_outcomeOffset, lookup.outcome.index)
      ..setUint8(_opaqueFlagOffset, isOpaque ? 1 : 0)
      ..setInt64(_checkedAtOffset, lookup.checkedAt.millisecondsSinceEpoch);
    content.setRange(_headerLength, content.length, png);

    return content;
  }

  static WebsiteIconLookup? _deserialize(Uint8List content) {
    if (content.length < _headerLength) {
      return null;
    }

    final header = ByteData.sublistView(content);
    final outcomeIndex = header.getUint8(_outcomeOffset);
    if (header.getUint8(0) != _formatVersion ||
        outcomeIndex >= WebsiteIconOutcome.values.length) {
      return null;
    }

    final checkedAt = DateTime.fromMillisecondsSinceEpoch(
      header.getInt64(_checkedAtOffset),
      isUtc: true,
    );

    switch (WebsiteIconOutcome.values[outcomeIndex]) {
      case WebsiteIconOutcome.found:
        final png = Uint8List.fromList(content.sublist(_headerLength));
        if (png.isEmpty) {
          return null;
        }

        final icon = WebsiteIcon(
          pngBytes: png,
          isOpaque: header.getUint8(_opaqueFlagOffset) == 1,
        );
        return WebsiteIconLookup.found(icon, checkedAt: checkedAt);
      case WebsiteIconOutcome.missing:
        return WebsiteIconLookup.missing(checkedAt: checkedAt);
      case WebsiteIconOutcome.unreachable:
        return WebsiteIconLookup.unreachable(checkedAt: checkedAt);
    }
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();

    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }
}
