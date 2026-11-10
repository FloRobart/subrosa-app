import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';

part 'autofill_match.freezed.dart';

/// An account matching an autofill request.
@freezed
abstract class AutofillMatch with _$AutofillMatch {
  const factory AutofillMatch({
    required EntrySummary entry,

    /// True when the domain or the package of the account is the one of the request,
    /// false when the account only looks similar.
    required bool isExact,
  }) = _AutofillMatch;
}
