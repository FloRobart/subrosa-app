import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/models/vault/kdbx_keys.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

/// Conversions between the accounts of the kdbx package and the domain models.
extension KdbxEntryMapper on KdbxEntry {
  /// Value of a field, or an empty string when the field does not exist.
  String fieldText(KdbxKey key) => getString(key)?.getText() ?? '';

  DateTime get _lastModified =>
      times.lastModificationTime.get() ??
      times.creationTime.get() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  /// The expiry date, only when the account is set to expire.
  DateTime? get _expiresAt {
    if (times.expires.get() != true) {
      return null;
    }

    return times.expiryTime.get();
  }

  EntrySummary toSummary() {
    return EntrySummary(
      uuid: uuid.uuid,
      title: fieldText(KdbxKeys.title),
      username: fieldText(KdbxKeys.username),
      url: fieldText(KdbxKeys.url),
      androidPackage: androidPackage(),
      groupUuid: parent?.uuid.uuid ?? '',
      lastModified: _lastModified,
      iconIndex: icon.get()?.index ?? KdbxIcon.Key.index,
      expiresAt: _expiresAt,
    );
  }

  /// The Android package of the account, from its URL or its `AndroidApp` field.
  String? androidPackage() {
    final fromUrl = DomainMatcher.androidPackageOf(fieldText(KdbxKeys.url));
    if (fromUrl != null) {
      return fromUrl;
    }

    final fromField = fieldText(
      KdbxKey(Constantes.androidAppCustomFieldName),
    ).trim();
    if (fromField.isEmpty) {
      return null;
    }

    return fromField;
  }

  EntryDetails toDetails() {
    return EntryDetails(
      uuid: uuid.uuid,
      title: fieldText(KdbxKeys.title),
      username: fieldText(KdbxKeys.username),
      password: fieldText(KdbxKeys.password),
      url: fieldText(KdbxKeys.url),
      notes: fieldText(KdbxKeys.notes),
      customFields: customFields(),
      groupUuid: parent?.uuid.uuid ?? '',
      groupName: parent?.name.get() ?? '',
      createdAt: times.creationTime.get() ?? _lastModified,
      lastModified: _lastModified,
      iconIndex: icon.get()?.index ?? KdbxIcon.Key.index,
      expiresAt: _expiresAt,
    );
  }

  /// The fields that are not standard KeePass fields.
  List<EntryField> customFields() {
    return stringEntries
        .where((entry) => !KdbxKeys.standardKeys.contains(entry.key))
        .map(
          (entry) => EntryField(
            name: entry.key.key,
            value: entry.value?.getText() ?? '',
            isProtected: entry.value is ProtectedValue,
          ),
        )
        .toList();
  }

  /// Writes the values of a draft into the account. The password and the protected
  /// custom fields are stored encrypted in memory. A standard field that another
  /// KeePass client protected in memory (a user name, notes) stays protected.
  void applyDraft(EntryDraft draft) {
    _setStandardField(KdbxKeys.title, draft.title.trim());
    _setStandardField(KdbxKeys.username, draft.username.trim());
    setString(KdbxKeys.password, ProtectedValue.fromString(draft.password));
    _setStandardField(KdbxKeys.url, draft.url.trim());
    _setStandardField(KdbxKeys.notes, draft.notes);

    /* Custom fields removed by the user disappear from the account */
    final keptKeys = draft.customFields.map((field) => KdbxKey(field.name));
    final removedKeys = stringEntries
        .map((entry) => entry.key)
        .where((key) => !KdbxKeys.standardKeys.contains(key))
        .where((key) => !keptKeys.contains(key))
        .toList();
    for (final key in removedKeys) {
      removeString(key);
    }

    for (final field in draft.customFields) {
      final value = field.isProtected
          ? ProtectedValue.fromString(field.value)
          : PlainValue(field.value);
      setString(KdbxKey(field.name), value);
    }
  }

  void _setStandardField(KdbxKey key, String text) {
    final wasProtected = getString(key) is ProtectedValue;
    setString(
      key,
      wasProtected ? ProtectedValue.fromString(text) : PlainValue(text),
    );
  }
}
