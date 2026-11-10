import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';

part 'group_content.freezed.dart';

/// What the vault screen shows for one folder: its path, its sub folders and its accounts.
@freezed
abstract class GroupContent with _$GroupContent {
  const factory GroupContent({
    required GroupSummary group,

    /// From the root folder to the current one, included.
    required List<GroupSummary> breadcrumbs,
    required List<GroupSummary> groups,
    required List<EntrySummary> entries,
  }) = _GroupContent;
}
