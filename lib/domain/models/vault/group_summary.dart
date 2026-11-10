import 'package:freezed_annotation/freezed_annotation.dart';

part 'group_summary.freezed.dart';

/// A folder of the vault.
@freezed
abstract class GroupSummary with _$GroupSummary {
  const factory GroupSummary({
    required String uuid,
    required String name,
    String? parentUuid,
    required int entryCount,
    required int groupCount,
    required bool isRecycleBin,
  }) = _GroupSummary;
}
