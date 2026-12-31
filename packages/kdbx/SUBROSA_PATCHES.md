# kdbx (vendored copy)

This folder is a copy of the `kdbx` package of AuthPass, version 2.5.0,
taken from the `master` branch of https://github.com/authpass/kdbx.dart on 2026-11-09.
The package is distributed under the GNU GPL v3 (see `LICENSE`), like SubRosa.

The copy lives inside the SubRosa repository because the published package
cannot open the databases created by recent versions of KeePassXC and KeePassDX.

## Removed files

- `bin/` (command line tool) and its dependencies `args` and `logging_appenders`
- `example/`, `.github/`, `.idea/`, `pubspec.lock`, `dart_test.yaml`
- `test/pytest/` (Docker based Python tests)

## Patches

1. `lib/src/crypto/key_encrypter_kdf.dart`: support of the Argon2id key derivation
   function (KDF UUID `9E298B19-56DB-4773-B23D-FC3EC6F0A1E6`). Upstream only knows
   Argon2d and refuses the files of KeePassXC 2.7+, whose default is Argon2id.
2. `lib/kdbx_advanced.dart`: new file exporting the header, cipher, KDF dictionary and pure
   Dart Argon2 classes, which SubRosa needs to apply the security settings chosen by the user
   and to run the key derivation in a background isolate.
3. `pubspec.yaml`: dependencies of the removed command line tool dropped, `publish_to: none`.
4. Merge of permanent deletions (`KdbxFile.merge`), which upstream marks as unfinished.
   Before the patch, an object missing locally was always imported from the other file,
   even when the local file had recorded its permanent deletion (`DeletedObject`), and an
   incoming deletion was always applied, even to an object modified after it. Between two
   devices this resurrected deleted entries, or deleted them again at every synchronisation.
   The patch implements the KeePass rules, in both directions:
   - `lib/src/kdbx_format.dart` (`KdbxBody.merge`, `MergeContext`): the deleted objects of
     both files are merged first, with their original deletion time (the most recent one
     when both files know the deletion). After the tree merge, every known deletion is
     applied: an object whose last modification is not after the deletion is removed, an
     object modified after the deletion is kept and the obsolete deletion is forgotten.
     A deletion wins over a group only when it also wins over everything inside it.
     `MergeContext.deletionWinsOver` and `MergeContext.discardDeletedObject` hold the rules;
     `KdbxReadWriteContext.addDeletedObject` now honours the deletion time it receives.
   - `lib/src/kdbx_group.dart` (`_mergeSubObjects`, `_importObject`): an object which only
     exists in the other file is not imported when its deletion wins locally (the deletion
     record is kept so that the other device deletes the object at its next merge); when
     the object was modified after the deletion, it is imported and the record is dropped.
   - `lib/src/kdbx_entry.dart` (`_overwriteFrom`): the history of an imported entry is cloned
     as history entries. Upstream cloned the revisions as regular entries, which added them
     to the group as duplicates of the imported entry (an assertion in debug builds).
   - `lib/src/kdbx_deleted_object.dart`: `toString` for the merge change log.
   - Tests: `test/merge/kdbx_merge_deleted_objects_test.dart`.
5. Edge cases of the file format (audit finding B7). Upstream only knew AES and ChaCha20:
   a KDBX 4 Twofish file ran the whole Argon2 derivation and then failed with an untranslated
   `UnsupportedError`, a KDBX 3 Twofish file passed an `assert` which vanishes in release,
   was decrypted with AES and reported as a wrong password, an uncompressed KDBX 4 file threw
   a `StateError`, and the `HeaderHash` of KDBX 3 files was never compared.
   - `lib/src/internal/consts.dart`: `Cipher.twofish` (uuid `AD68F29F-576F-4BB9-A36A-D47AF965346C`)
     and `Cipher.isImplemented`. Twofish is only known to be refused cleanly.
   - `lib/src/kdbx_format.dart` (`read`, `_checkCipherIsImplemented`): right after the header is
     parsed and before any key derivation, a Twofish file throws
     `KdbxUnsupportedException('Twofish ...')`, for KDBX 3 and KDBX 4 alike. An unknown cipher
     uuid throws `KdbxUnsupportedException` too, a missing `CipherID` field
     `KdbxCorruptedFileException`. The remaining `UnsupportedError`s of the cipher dispatch
     became `KdbxUnsupportedException`.
   - `lib/src/kdbx_header.dart`: the `cipher` getter is now a real check in release builds
     (non nullable, throws instead of asserting that a KDBX 3 file uses AES); the setter refuses
     a cipher which cannot be written. New `compression` setter.
   - `lib/src/kdbx_format.dart` (`_loadV4`): uncompressed KDBX 4 files are read (writing
     already handled `Compression.none`, for KDBX 3 and 4).
   - `lib/src/kdbx_format.dart` (`_loadV3`, `_loadXml`, `_verifyV3HeaderHash`): the `HeaderHash`
     stored in the meta is compared with the SHA-256 of the raw header bytes, before anything
     else is decoded; a mismatch throws `KdbxCorruptedFileException`. KDBX 3.0 files without the
     field are accepted as before.
   - Tests: `test/cipher_support_test.dart`, `test/kdbx_uncompressed_test.dart`,
     `test/kdbx3_header_hash_test.dart`.
6. KDBX 4.1 round trip and history limits (audit finding B8). Upstream dropped the `Name` and
   `LastModificationTime` of the custom icons and the `LastModificationTime` of the custom data
   items on save, and stored `HistoryMaxItems`/`HistoryMaxSize` without ever applying them.
   - `lib/src/kdbx_meta.dart`: `KdbxCustomIcon` carries the optional `name` and
     `lastModificationTime`; both are read, and written back to KDBX 4.1 files only, like
     KeePass does (a 4.0 file keeps them in memory but does not write them). In `KdbxMeta.merge`
     an icon known on both sides is replaced by the other one when it is more recent
     (`KdbxCustomIcon.isNewerThan`, an undated icon counts as the oldest).
   - `lib/src/kdbx_custom_data.dart`: `KdbxCustomData` now takes the read/write context
     (`create(ctx)`, `read(node, ctx)`), keeps the `LastModificationTime` of each item
     (`lastModificationTimeOf`), stamps the current time when a value is set, and writes the
     times to KDBX 4.1 files only. `merge` follows KeePass: an item dated on both sides is taken
     from the other file only when its date is more recent, otherwise the previous rule
     (other settings newer, or item missing here) applies and the date comes along.
   - `lib/src/kdbx_xml.dart`: `DateTimeUtcNode.decodeDateTime`/`encodeDateTime`, the date
     codec shared with these fields; new node name constants.
   - `lib/src/kdbx_entry.dart` (`applyHistoryLimits`, `sizeEstimate`): after a history entry
     is pushed (`onBeforeModify`) and at the end of a merge, the oldest history entries
     (by modification time) are dropped beyond `HistoryMaxItems`, then beyond `HistoryMaxSize`
     bytes. A negative limit means unlimited as in KeePass; a limit missing from the file is
     not applied. The size of a history entry is estimated as the UTF-8 length of the keys and
     values of its strings plus the length of its binaries.
   - Not fixed, by design of the format: KDBX dates have a 1-second precision. Two
     modifications of the same group in the same second compare as equal in a merge, so
     neither "wins": the local version is kept. Entries are compared by their content too
     since patch 18.
   - Tests: `test/kdbx41_roundtrip_test.dart`, `test/kdbx_history_limits_test.dart`.
7. Memory wiping (audit finding M7): the application erases the secrets of a vault when it is
   locked, instead of leaving them to the garbage collector.
   - `lib/src/crypto/protected_value.dart`: `ProtectedValue.wipe()` overwrites the obfuscated
     value and its salt with zeros and clears the cached hash code; afterwards `getText()`
     returns an empty string, `binaryValue` is empty and `isWiped` is true. The plain bytes
     built by `fromString` are zeroed once obfuscated.
   - `lib/src/credentials/credentials.dart`, `lib/src/credentials/keyfile.dart`: `wipe()` on
     the `Credentials` and `CredentialsPart` interfaces. `KeyFileComposite` wipes its password
     and its key file, `HashCredentials` zeroes `hash`, `TransformedKeyCredentials` zeroes
     `transformedKey` (`isWiped`), `PasswordCredentials` and `KeyFileCredentials` wipe their
     `ProtectedValue`. `getHash()` throws a `StateError` once wiped, and a wiped transformed
     key is refused when opening a file, so that zeros never surface as a wrong password.
   - `lib/src/kdbx_binary.dart`: `KdbxBinary.wipe()` zeroes the content.
   - `lib/src/kdbx_file.dart`: `dispose()` also zeroes and forgets the derived key. The file
     keeps a private copy of that key (`setTransformedKey`, `transformedKeyCredentials`), so
     that disposing it never zeroes a `TransformedKeyCredentials` the application holds.
     `wipeSecrets()` wipes every `ProtectedValue` of every entry of every group (history
     entries included; the `protectedValues` expando points to the same objects), every binary
     (shared ones and inline ones), the credentials, then calls `dispose()`. `isWiped` is then
     true and `save()` throws a `StateError`, so that the file on disk cannot be overwritten
     with an undecryptable blob. It must only be called on a file discarded for good, never
     on a file whose objects were just merged into another one: `merge` shares the
     `ProtectedValue` and `KdbxBinary` instances of the imported objects.
   - Tests: `test/wipe_secrets_test.dart`.
8. `toString` of secrets (package part of audit finding B10). `ProtectedValue.toString()`
   printed `base64(sha256(value))`, a fast hash of the secret that anybody with the logs can
   test guesses against; it now prints `ProtectedValue{***}`. `PlainValue.toString()` no
   longer prints its text, and the credentials classes got constant `toString()`s so that a
   future field cannot leak. `KdbxEntry.toString()` keeps printing the title or the user name
   (plain values, needed by the merge log), and prints the placeholder when they are protected.
   - Tests: `test/secret_to_string_test.dart`.
9. Wiping during a save (audit of 2026-11-20, critical finding). A KDBX 4 save serialises the
   protected values after the key derivation, which takes a while: a vault locked during that
   time was written with every secret empty, in a file that the master password still opened.
   - `lib/src/kdbx_format.dart` (`save`, `_saveSynchronized`, `_refuseWipedFile`): the
     `isWiped` check also runs once the save holds the save lock, and again after the key
     derivation, before anything is serialised. A wiped file throws a `StateError` and the
     save callback is never called.
   - `lib/src/kdbx_file.dart`: `wipeSecretsAfterSaves()` takes the save lock, so that a save
     already running completes with the real content before the secrets are wiped.
     `wipeSecrets()` also zeroes the inner random stream key of a KDBX 4 file (the KDBX 3 key
     is stored in clear in the outer header and is left alone).
   - Tests: `test/wipe_secrets_test.dart` (group "Wiping while a save is running").
10. Recycle bin deleted for good. Upstream cached the recycle bin: once it was deleted for good,
    `recycleBin` kept returning the detached group, and the next deletion moved the object out
    of the file without any deleted object record.
    - `lib/src/kdbx_file.dart`: `recycleBin` never returns a group which is no longer in the
      tree; `refreshRecycleBin()` drops the cached recycle bin and sets `RecycleBinUUID` back to
      the nil uuid when the recycle bin left the tree. It runs after `deletePermanently`
      (`lib/src/kdbx_dao.dart`) and after `merge`, which may also name another recycle bin.
    - Tests: `test/recycle_bin_test.dart`.
11. Key derivation parameters read from the header (audit finding: limits bypassed with
    negative values). A UInt64 above 2^63 reads as a negative Dart integer, and the native
    Argon2 library received the values as 32-bit unsigned integers: a crafted header made it
    derive with billions of iterations.
    - `lib/src/crypto/key_encrypter_kdf.dart` (`_argon2ArgumentsOf`): missing parameters, a
      memory below 8 KiB or above 2^32 - 1 KiB, iterations outside 1..2^32 - 1, a parallelism
      outside 1..2^24 - 1 and a version other than 0x10 or 0x13 throw
      `KdbxCorruptedFileException` before anything is derived. Negative AES-KDF rounds too.
    - Tests: `test/kdf_parameters_test.dart`.
12. Type of the AES-KDF rounds. KeePass declares `R` as a UInt64 and KeePass 2.x refuses another
    type; upstream wrote an Int64.
    - `lib/src/crypto/key_encrypter_kdf.dart`: `KdfField.rounds` is a UInt64. Reading ignores
      the stored type, so the files written before keep opening.
    - `lib/src/kdbx_header.dart` (`generateSalts`, `_rewriteAesKdfRoundsAsUInt64`): the rounds
      of a file read with an Int64 are rewritten as a UInt64 at its next save.
    - Tests: `test/kdf_parameters_test.dart`.

13. Moves that cut a group from the root (audit finding DATA-2). Upstream `KdbxDao.move`
    accepted a destination inside the moved group: the group and the destination then
    pointed at each other, out of reach of the root group. Everything inside vanished at the
    next save, and walking the parents of an object never ended.
    - `lib/src/kdbx_dao.dart`: new `canMove`; `move` throws a `StateError` for a group moved
      into itself or into a group it holds.
    - `lib/src/kdbx_group.dart` (`_mergeMovedObject`): a move of the other file that would
      create such a loop is not applied (two groups moved into each other on two devices).
      Each file keeps its own move: the content is merged, the two trees stay different
      until the user moves one of the groups again.
    - Tests: `test/move_into_own_group_test.dart`.

14. Attachments of the web version. With `KdbxFormat.dartWebWorkaround`, upstream already
    reads and writes the body of a file with the pure Dart gzip of `package:archive`, but
    the compressed attachments of a KDBX 3 file still went through the gzip of `dart:io`,
    which throws in a browser.
    - `lib/src/kdbx_binary.dart` (`_gzipDecode`, `_gzipEncode`): the same choice as
      `KdbxFormat` between `package:archive` and `dart:io`.

15. Taking a change back. When the file could not be written, the application must forget the
    change it announced as failed, without leaving a trace in the dates or in the history.
    - `lib/src/kdbx_undo.dart` (`KdbxUndo`): remembers a few objects before a change and puts
      back their fields, dates, history, place, deletion records and recycle bin. An object
      changed or saved since is left as it is.
    - `lib/src/kdbx_object.dart`, `lib/src/kdbx_entry.dart`, `lib/src/kdbx_group.dart`,
      `lib/src/kdbx_format.dart`: the internal accessors it needs.
    - Tests: `test/kdbx_undo_test.dart`.

16. Case sensitive names. Upstream compared the names of the strings and of the attachments
    of an entry without their case, while KeePass, KeePassXC and KeePassDX tell them apart.
    Of two names that only differ by their case (`Email` and `email`), only one was kept when
    the file was read, with the value of the other: a custom `password` replaced the standard
    `Password`. The next save, whatever it changed, then lost the other one for good.
    - `lib/src/kdbx_entry.dart` (`KdbxKey`): the names are compared as they are written.
    - `lib/src/kdbx_format.dart` (`KdbxFormat`): the check of the lowercase names of
      `KdbxKeyCommon` is gone with them.
    - Tests: `test/case_sensitive_names_test.dart`.

17. Empty protected values. Upstream skipped the protected values which are empty when it read
    a file: the string had no value at all, and the next save wrote it without its protection.
    What the user typed later in this field (a PIN, for example) was then shown in clear.
    - `lib/src/kdbx_format.dart` (`_loadXml`): an empty value is read as an empty
      `ProtectedValue`.
    - Tests: `test/empty_protected_value_test.dart`.

18. Merge of an entry changed in both files. Upstream kept the version with the latest date as a
    whole: a string added on one device disappeared as soon as another device had moved the entry
    or changed anything else in it later, and only the history still held it. A version received
    was dated from the merge on top of that, and so was an entry moved like in the other file. The
    old content of the entry could then look like the most recent one, and replace the new content
    on every device: a string and a new password were lost by moving the entry to a group.
    - `lib/src/kdbx_entry.dart` (`merge`): a version that this file already knows brings nothing;
      a version made from the current one replaces it, with its own dates; two versions changed
      apart are merged value by value (strings, attachments, icon, colors, tags, expiry, custom
      data). The merged version is dated one second after both. The history receives every version
      of the two files once, the oldest first, within its limits.
    - `lib/src/kdbx_entry_timeline.dart` (`KdbxEntryTimeline`), `lib/src/kdbx_entry_content.dart`
      (`KdbxEntryContent`), `lib/src/utils/three_way_merge.dart` (`mergeThreeWays`): the histories
      tell what each file changed. A value that both files had is the old one. When both files have
      a new one, the last one typed wins, and a removal never wins over a value it did not know.
    - `lib/src/kdbx_file.dart`, `lib/src/kdbx_format.dart`: `KdbxFile.merge` takes `hasOwnChanges`.
      Without any common version in the histories (`HistoryMaxItems` at 0, for example), it tells
      a string removed in the other file from a string added in this one.
    - `lib/src/kdbx_group.dart` (`_followMove`), `lib/src/kdbx_times.dart` (`lastMoveWith`): a move
      made in the other file keeps its date, and does not count as a change of the content.
    - `lib/src/kdbx_format.dart` (`MergeContext.deletionWinsOver`): two files may hold the same
      content under two dates, when both devices moved the entry for example. It then takes the date
      of the other file, even an older one, so that the next merges find their common version. The
      last move is therefore read apart from this date: an entry moved after its permanent deletion
      is kept.
    - `lib/src/kdbx_xml.dart` (`isUnset`, equality of `KdbxColor`),
      `lib/src/kdbx_custom_data.dart` (`applyMergedItems`): what the comparison needs.
    - Limits: when the history is too short to tell what changed (five versions or less), or when
      the clock of a device is wrong by many minutes, a removed string may come back. No value is
      lost.
    - Tests: `test/merge/kdbx_merge_entry_test.dart`,
      `test/merge/kdbx_merge_deleted_objects_test.dart`, `test/three_way_merge_test.dart`.

19. Dates of the groups. A group has no history: the most recent of two versions wins as a
    whole. Upstream dated a group from any change of what it held, and from its moves: a device
    which added an entry to it, or only received one, brought back its old name after another
    device had renamed it. The other version also came with its older place: a group moved to
    the recycle bin on one device stayed where it was on the others when one of them had renamed
    it or added an entry to it. Emptying the recycle bin then deleted this entry everywhere.
    - `lib/src/kdbx_group.dart` (`_modifyKeepingDate`): `LastModificationTime` only tells when the
      name, the notes, the icon or the settings of the group last changed. An entry or a group
      added to it, moved or removed does not change it, and neither does a move of the group,
      which has its own date (`LocationChanged`).
    - `lib/src/kdbx_group.dart` (`merge`): the last change of the content and the last move are
      merged apart, whichever file each one comes from.
    - `lib/src/kdbx_group.dart` (`_mergeMovedObject`): a move which is not followed (patch 13) does
      not give its date to the place kept by this file. Both files had the same date for two
      places, and stayed different even once the user had moved one of the groups again.
    - `lib/src/kdbx_group.dart` (`_isPlaceToFollow`): an object already in two places with the same
      date, in the recycle bin of one file only, leaves it. This repairs the vaults merged before
      this patch: emptying that recycle bin deleted the object from every file.
    - Moving a group is no longer a change made after its permanent deletion
      (`MergeContext.deletionWinsOver`): only the entries and the groups created or modified later
      bring it back.
    - Limits: KeePassXC and the versions of SubRosa before this patch still date a group from the
      entries added to it. An object already in two places with the same date, both out of the
      recycle bin, stays so until it is moved again.
    - Tests: `test/merge/kdbx_merge_group_test.dart`, `test/merge/kdbx_merge_entry_test.dart`.

20. Settings of other applications. Upstream only copies the elements it knows: an entry received
    from another file lost its Auto-Type settings (`AutoType`) and the mark which leaves it out of
    the reports of KeePassXC (`QualityCheck`), a group lost its `Tags` and its `CustomData`.
    - `lib/src/kdbx_xml.dart` (`XmlContentNode`, `AutoTypeNode`): an element carried as it is, and
      compared without its indentation. The default Auto-Type settings, which KeePassXC writes in
      every entry, count as missing.
    - `lib/src/kdbx_entry.dart` (`_carriedNodes`, `_mergeCarriedSettingsOf`): the settings of an
      entry are merged apart from the rest, with the rules of patch 18, and written without making
      a new version. The most recent version may come from a device which had lost them: they
      would otherwise be lost on the last device which has them. The ones already lost come back
      from any file which still has them.
    - `lib/src/kdbx_group.dart` (`_mergeCarriedSettingsOf`): the settings of the most recent version
      of a group win, unless it has none.
    - Limit: without any history, nothing tells whether the tags and the custom data of a group were
      removed or lost: once removed, they may come back.
    - Tests: `test/merge/kdbx_merge_carried_settings_test.dart`.

21. Only one recycle bin. A file gets its recycle bin at its first deletion, and a new one after the
    previous one was deleted for good: two files may each have their own. Upstream kept both groups
    and named the last one. The other one became an ordinary group, and the entries deleted on that
    device were back among the others, on every device.
    - `lib/src/kdbx_recycle_bin_merge.dart` (`KdbxRecycleBinMerge`), called by `KdbxFile.merge`: a
      recycle bin that only one file holds is emptied into the one that the merged file names, then
      removed. The objects keep their dates, their history and the group they come from: an object
      restored meanwhile on another device leaves the recycle bin, and every device finds the same
      result on its own. The removal is not recorded as a deletion: a device which still uses this
      recycle bin may have put something else in it.
    - When the merged file names none, because a device deleted its own for good, the one which still
      holds something is named again.
    - A recycle bin that the other file holds as an ordinary group stays as it is: the user chose
      another one, as KeePass 2 allows.
    - `lib/src/kdbx_object.dart`: `restoreParent` is now `replaceParent`, `KdbxUndo` uses it too.
    - Limits: the ordinary group left by a merge made before this patch looks like any group of the
      user: it stays until it is deleted by hand. Other applications, and the versions of SubRosa
      before this patch, may still leave two recycle bins when they merge. Two devices which created
      theirs within the same second each keep their own, with everything in it.
    - Tests: `test/merge/kdbx_merge_recycle_bin_test.dart`, `test/kdbx_undo_test.dart`.

## Prebuilt native library used by the tests

`libargon2_ffi_plugin.so`, `argon2_ffi_plugin.dll` and `libargon2_ffi.dylib` come from the
upstream repository and are only loaded by the tests of this package (`test/internal/test_utils.dart`),
never by SubRosa itself, which builds the plugin of `packages/argon2_ffi` from its sources.
The upstream `.so` had the Argon2id bug fixed in `packages/argon2_ffi/SUBROSA_PATCHES.md`
(it returned uninitialised memory for the type 2): it was rebuilt on 2026-11-10 from the patched
sources with `gcc -shared -fPIC -O2`. The `.dll` and `.dylib` are still the upstream builds and
keep the bug; no test uses Argon2id through them.

Upgrading: download the new upstream version, apply the patches above again, run the
tests of this package (`dart test`) and the tests of SubRosa.
