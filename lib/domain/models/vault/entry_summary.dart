import 'package:clock/clock.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'entry_summary.freezed.dart';

/// An account of the vault, without its secret values, as shown in the lists.
@freezed
abstract class EntrySummary with _$EntrySummary {
  const EntrySummary._();

  const factory EntrySummary({
    required String uuid,
    required String title,
    required String username,
    required String url,

    /// Android package of the application the account belongs to, read from a URL
    /// `androidapp://...` or from the custom field `AndroidApp` (KeePassDX convention).
    String? androidPackage,
    required String groupUuid,
    required DateTime lastModified,

    /// Index of the standard KeePass icon.
    required int iconIndex,

    /// When the account stops being valid (KeePass "Expires"), null when it never expires.
    DateTime? expiresAt,
  }) = _EntrySummary;

  /// True when the expiry date set in KeePass is past: the account is still shown,
  /// but not proposed by the autofill.
  bool get isExpired {
    final expiry = expiresAt;
    return expiry != null && !expiry.isAfter(clock.now());
  }
}
