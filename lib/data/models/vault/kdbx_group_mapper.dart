import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';

/// Conversions between the folders of the kdbx package and the domain models.
extension KdbxGroupMapper on KdbxGroup {
  GroupSummary toSummary({required KdbxUuid? recycleBinUuid}) {
    return GroupSummary(
      uuid: uuid.uuid,
      name: name.get() ?? '',
      parentUuid: parent?.uuid.uuid,
      entryCount: entries.length,
      groupCount: groups.length,
      isRecycleBin: recycleBinUuid != null && uuid == recycleBinUuid,
    );
  }
}
