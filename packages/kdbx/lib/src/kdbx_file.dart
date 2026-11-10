import 'dart:async';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:kdbx/src/credentials/credentials.dart';
import 'package:kdbx/src/crypto/protected_value.dart';
import 'package:kdbx/src/kdbx_consts.dart';
import 'package:kdbx/src/kdbx_dao.dart';
import 'package:kdbx/src/kdbx_entry.dart';
import 'package:kdbx/src/kdbx_exceptions.dart';
import 'package:kdbx/src/kdbx_format.dart';
import 'package:kdbx/src/kdbx_group.dart';
import 'package:kdbx/src/kdbx_header.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/utils/sequence.dart';
import 'package:logging/logging.dart';
import 'package:quiver/check.dart';
import 'package:synchronized/synchronized.dart';
import 'package:xml/xml.dart' as xml;

final _logger = Logger('kdbx_file');

typedef FileSaveCallback<T> = Future<T> Function(Uint8List bytes);

class KdbxFile {
  KdbxFile(
    this.ctx,
    this.kdbxFormat,
    this._credentials,
    this.header,
    this.body,
  ) {
    for (final obj in _allObjects) {
      obj.file = this;
    }
  }

  static final protectedValues = Expando<ProtectedValue>();

  static ProtectedValue? protectedValueForNode(xml.XmlElement node) {
    return protectedValues[node];
  }

  static void setProtectedValueForNode(
    xml.XmlElement node,
    ProtectedValue? value,
  ) {
    protectedValues[node] = value;
  }

  final KdbxFormat kdbxFormat;
  final KdbxReadWriteContext ctx;
  Credentials get credentials => _credentials;
  set credentials(Credentials credentials) {
    // the derived key belongs to the old credentials.
    _forgetTransformedKey();
    body.meta.modify(() => _credentials = credentials);
  }

  Credentials _credentials;

  Uint8List? _transformedKey;

  /// Records the key derivation output for [transformedKeyCredentials].
  /// Called by [KdbxFormat] after reading or writing a kdbx4 file.
  ///
  /// The file keeps a private copy: it zeroes it on [dispose], which must not
  /// reach a buffer the caller still owns, such as the
  /// [TransformedKeyCredentials] the file was opened with.
  void setTransformedKey(Uint8List transformedKey) {
    _forgetTransformedKey();
    _transformedKey = Uint8List.fromList(transformedKey);
  }

  /// Zeroes and forgets the derived key, if any.
  void _forgetTransformedKey() {
    final transformedKey = _transformedKey;
    if (transformedKey == null) {
      return;
    }
    transformedKey.fillRange(0, transformedKey.length, 0);
    _transformedKey = null;
  }

  /// Fingerprint of the key derivation parameters currently in the header.
  ///
  /// Changes on every save. Compare against
  /// [TransformedKeyCredentials.kdfFingerprint] to tell whether a stored
  /// derived key still applies to this file.
  String get kdfFingerprint => header.kdfFingerprint;

  /// Credentials which reopen this file without re-running the key derivation
  /// function, or `null` if the file has not been read or written yet in this
  /// session (or is not kdbx4).
  ///
  /// Intended for environments that cannot afford Argon2 — notably the iOS
  /// AutoFill extension, whose process memory limit is far below what Argon2
  /// needs at usual KeePass settings.
  ///
  /// Security: this is as good as the master password *for the current
  /// revision of the file*. It expires on the next save, since
  /// [KdbxHeader.generateSalts] rotates the KDF salt — which bounds the damage
  /// a leaked copy can do, unlike the composite hash. Store it accordingly.
  ///
  /// The returned credentials own their copy of the key: [dispose] does not
  /// touch it, [TransformedKeyCredentials.wipe] does.
  TransformedKeyCredentials? get transformedKeyCredentials {
    final transformedKey = _transformedKey;
    if (transformedKey == null) {
      return null;
    }
    return TransformedKeyCredentials(
      transformedKey: Uint8List.fromList(transformedKey),
      kdfFingerprint: kdfFingerprint,
    );
  }

  final KdbxHeader header;
  final KdbxBody body;
  final Set<KdbxObject> dirtyObjects = {};
  bool get isDirty => dirtyObjects.isNotEmpty;
  final StreamController<Set<KdbxObject>> _dirtyObjectsChanged =
      StreamController<Set<KdbxObject>>.broadcast();

  /// lock used by [KdbxFormat] to synchronize saves,
  /// because save actions are not thread save.
  /// see [KdbxFileInternal.saveLock].
  final Lock _saveLock = Lock();

  Stream<Set<KdbxObject>> get dirtyObjectsChanged =>
      _dirtyObjectsChanged.stream;

  // ignore: prefer_function_declarations_over_variables
  static final FileSaveCallback<Uint8List> _saveToBytes = (bytes) async {
    return bytes;
  };

  // @Deprecated('Use [saveTo] instead.')
  Future<Uint8List> save() async {
    return kdbxFormat.save(this, _saveToBytes);
  }

  Future<T> saveTo<T>(FileSaveCallback<T> saveBytes) {
    return kdbxFormat.save(this, saveBytes);
  }

  /// Marks all dirty objects as clean. Called by [KdbxFormat.save].
  void onSaved(TimeSequence savedAt) {
    final cleanedObjects = dirtyObjects.where((e) => e.clean(savedAt)).toList();

    dirtyObjects.removeAll(cleanedObjects);
    _logger.finer('Saved. Remaining dirty objects: ${dirtyObjects.length}');
    _dirtyObjectsChanged.add(dirtyObjects);
  }

  Iterable<KdbxObject> get _allObjects => body.rootGroup
      .getAllGroups()
      .cast<KdbxObject>()
      .followedBy(body.rootGroup.getAllEntries());

  void dirtyObject(KdbxObject kdbxObject) {
    dirtyObjects.add(kdbxObject);
    _dirtyObjectsChanged.add(UnmodifiableSetView(Set.of(dirtyObjects)));
  }

  /// Releases the file: closes the change stream and zeroes the derived key
  /// ([transformedKeyCredentials] becomes `null`).
  ///
  /// The protected values and the binaries are left untouched, because a
  /// [merge] shares them with the file they were merged into. Call
  /// [wipeSecrets] on a file which is discarded for good.
  void dispose() {
    _forgetTransformedKey();
    _dirtyObjectsChanged.close();
  }

  bool _isWiped = false;

  /// Whether [wipeSecrets] was called. A wiped file cannot be saved anymore.
  bool get isWiped => _isWiped;

  /// Erases every secret this file holds from memory, then [dispose]s it:
  /// the protected values of all entries (of every group, history entries
  /// included), the content of every binary, the credentials and the derived
  /// key are overwritten with zeros.
  ///
  /// The file must never be used afterwards: the protected values read as
  /// empty strings, the credentials throw, and [save] refuses to run so that
  /// the file on disk cannot be overwritten with garbage.
  ///
  /// Do NOT call this on a file whose objects were just merged into another
  /// file: [merge] shares the [ProtectedValue] and [KdbxBinary] instances of
  /// the imported objects, so wiping the source file would also empty the
  /// secrets of the destination. Such a source file only gets [dispose].
  /// Only a file that is discarded for good (vault locked, closed) is wiped.
  ///
  /// The Dart strings previously returned by `getText()` cannot be erased:
  /// they are immutable and belong to the garbage collector.
  ///
  /// SubRosa patch.
  void wipeSecrets() {
    body.rootGroup.getAllEntries().forEach(_wipeEntrySecrets);
    for (final binary in ctx.binariesIterable) {
      binary.wipe();
    }
    _credentials.wipe();
    _isWiped = true;
    dispose();
  }

  /// Wipes the protected values and the binaries of [entry] and of its
  /// history. Inline binaries are not listed by the context, hence the loop
  /// over the binaries of the entry; wiping a shared binary twice is harmless.
  void _wipeEntrySecrets(KdbxEntry entry) {
    for (final stringEntry in entry.stringEntries) {
      final value = stringEntry.value;
      if (value is ProtectedValue) {
        value.wipe();
      }
    }
    for (final binaryEntry in entry.binaryEntries) {
      binaryEntry.value.wipe();
    }
    entry.history.forEach(_wipeEntrySecrets);
  }

  CachedValue<KdbxGroup>? _recycleBin;

  /// Returns the recycle bin, if it exists, null otherwise.
  KdbxGroup? get recycleBin => (_recycleBin ??= _findRecycleBin()).value;

  CachedValue<KdbxGroup> _findRecycleBin() {
    final uuid = body.meta.recycleBinUUID.get();
    if (uuid?.isNil != false) {
      return CachedValue.withNull();
    }
    try {
      return CachedValue.withValue(findGroupByUuid(uuid));
    } catch (e, stackTrace) {
      _logger.warning(() {
        final groupDebug = body.rootGroup
            .getAllGroups()
            .map((g) => '${g.uuid}: ${g.name}')
            .join('\n');
        return 'All Groups: $groupDebug';
      });
      _logger.severe(
        'Inconsistency error, uuid $uuid not found in groups.',
        e,
        stackTrace,
      );
      return CachedValue.withNull();
    }
  }

  KdbxGroup _createRecycleBin() {
    body.meta.recycleBinEnabled.set(true);
    final group = createGroup(parent: body.rootGroup, name: 'Trash');
    group.icon.set(KdbxIcon.TrashBin);
    group.enableAutoType.set(false);
    group.enableSearching.set(false);
    body.meta.recycleBinUUID.set(group.uuid);
    _recycleBin = CachedValue.withValue(group);
    return group;
  }

  KdbxGroup getRecycleBinOrCreate() {
    return recycleBin ?? _createRecycleBin();
  }

  /// Upgrade v3 file to v4.
  void upgrade(int majorVersion) {
    checkArgument(majorVersion == 4, message: 'Must be majorVersion 4');
    body.meta.settingsChanged.setToNow();
    body.meta.headerHash.remove();
    header.upgrade(majorVersion);
  }

  /// Merges the given file into this file.
  /// Both files must have the same origin (ie. same root group UUID).
  ///
  /// Upstream marks this merge as unfinished. SubRosa patched the handling
  /// of permanent deletions (see `SUBROSA_PATCHES.md`): a deletion wins over
  /// an object which was not modified after it, in both directions.
  MergeContext merge(KdbxFile other) {
    if (other.body.rootGroup.uuid != body.rootGroup.uuid) {
      throw KdbxUnsupportedException(
        'Root groups of source and dest file do not match.',
      );
    }
    return body.merge(other.body);
  }
}

extension KdbxInternal on KdbxFile {
  Lock get saveLock => _saveLock;
}

class CachedValue<T> {
  CachedValue.withNull() : value = null;
  CachedValue.withValue(this.value) : assert(value != null);

  final T? value;
}
