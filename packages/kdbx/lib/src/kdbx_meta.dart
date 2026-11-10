import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:kdbx/src/internal/extension_utils.dart';
import 'package:kdbx/src/kdbx_binary.dart';
import 'package:kdbx/src/kdbx_custom_data.dart';
import 'package:kdbx/src/kdbx_exceptions.dart';
import 'package:kdbx/src/kdbx_format.dart';
import 'package:kdbx/src/kdbx_header.dart';
import 'package:kdbx/src/kdbx_object.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:logging/logging.dart';
import 'package:quiver/iterables.dart';
import 'package:xml/xml.dart' as xml;
import 'package:xml/xml.dart';

final _logger = Logger('kdbx_meta');

class KdbxMeta extends KdbxNode implements KdbxNodeContext {
  KdbxMeta.create({
    required String databaseName,
    required this.ctx,
    String? generator,
  }) : customData = KdbxCustomData.create(ctx),
       binaries = [],
       _customIcons = {},
       super.create('Meta') {
    this.databaseName.set(databaseName);
    databaseDescription.set(null, force: true);
    defaultUserName.set(null, force: true);
    this.generator.set(generator ?? 'kdbx.dart');
    settingsChanged.setToNow();
    masterKeyChanged.setToNow();
    recycleBinChanged.setToNow();
    historyMaxItems.set(Consts.DefaultHistoryMaxItems);
    historyMaxSize.set(Consts.DefaultHistoryMaxSize);
  }

  KdbxMeta.read(super.node, this.ctx)
    : customData =
          node
              .singleElement(KdbxXml.NODE_CUSTOM_DATA)
              ?.let((e) => KdbxCustomData.read(e, ctx)) ??
          KdbxCustomData.create(ctx),
      binaries = node
          .singleElement(KdbxXml.NODE_BINARIES)
          ?.let((el) sync* {
            for (final binaryNode in el.findElements(KdbxXml.NODE_BINARY)) {
              final id = int.parse(binaryNode.getAttribute(KdbxXml.ATTR_ID)!);
              yield MapEntry(
                id,
                KdbxBinary.readBinaryXml(binaryNode, isInline: false),
              );
            }
          })
          .toList()
          .let((binaries) {
            binaries.sort((a, b) => a.key.compareTo(b.key));
            for (var i = 0; i < binaries.length; i++) {
              if (i != binaries[i].key) {
                throw KdbxCorruptedFileException(
                  'Invalid ID for binary. expected $i,'
                  ' but was ${binaries[i].key}',
                );
              }
            }
            return binaries.map((e) => e.value).toList();
          }),
      _customIcons = _readCustomIcons(node),
      super.read();

  /// Reads the `CustomIcons` of the meta, with the name and the last
  /// modification time that kdbx 4.1 files may give to each icon.
  static Map<KdbxUuid?, KdbxCustomIcon> _readCustomIcons(
    xml.XmlElement metaNode,
  ) {
    final customIconsNode = metaNode.singleElement(KdbxXml.NODE_CUSTOM_ICONS);
    if (customIconsNode == null) {
      return {};
    }

    final customIcons = <KdbxUuid?, KdbxCustomIcon>{};
    for (final iconNode in customIconsNode.findElements(KdbxXml.NODE_ICON)) {
      final icon = KdbxCustomIcon(
        uuid: KdbxUuid(iconNode.singleTextNode(KdbxXml.NODE_UUID)),
        data: base64.decode(iconNode.singleTextNode(KdbxXml.NODE_DATA)),
        name: iconNode
            .singleElement(KdbxXml.NODE_NAME)
            ?.innerText
            .nullIfBlank(),
        lastModificationTime: _readIconLastModificationTime(iconNode),
      );
      customIcons[icon.uuid] = icon;
    }
    return customIcons;
  }

  static DateTime? _readIconLastModificationTime(xml.XmlElement iconNode) {
    final encoded = iconNode
        .singleElement(KdbxXml.NODE_LAST_MODIFICATION_TIME)
        ?.innerText
        .trim();
    if (encoded == null || encoded.isEmpty) {
      return null;
    }
    return DateTimeUtcNode.decodeDateTime(encoded);
  }

  @override
  final KdbxReadWriteContext ctx;

  final KdbxCustomData customData;

  /// only used in Kdbx 3
  final List<KdbxBinary>? binaries;

  final Map<KdbxUuid?, KdbxCustomIcon> _customIcons;

  Map<KdbxUuid?, KdbxCustomIcon> get customIcons =>
      UnmodifiableMapView(_customIcons);

  void addCustomIcon(KdbxCustomIcon customIcon) {
    if (_customIcons.containsKey(customIcon.uuid)) {
      return;
    }
    modify(() => _customIcons[customIcon.uuid] = customIcon);
  }

  StringNode get generator => StringNode(this, 'Generator');

  StringNode get databaseName =>
      StringNode(this, 'DatabaseName')
        ..setOnModifyListener(() => databaseNameChanged.setToNow());
  DateTimeUtcNode get databaseNameChanged =>
      DateTimeUtcNode(this, 'DatabaseNameChanged');

  StringNode get databaseDescription =>
      StringNode(this, 'DatabaseDescription')
        ..setOnModifyListener(() => databaseDescriptionChanged.setToNow());
  DateTimeUtcNode get databaseDescriptionChanged =>
      DateTimeUtcNode(this, 'DatabaseDescriptionChanged');

  StringNode get defaultUserName =>
      StringNode(this, 'DefaultUserName')
        ..setOnModifyListener(() => defaultUserNameChanged.setToNow());
  DateTimeUtcNode get defaultUserNameChanged =>
      DateTimeUtcNode(this, 'DefaultUserNameChanged');

  DateTimeUtcNode get masterKeyChanged =>
      DateTimeUtcNode(this, 'MasterKeyChanged');

  Base64Node get headerHash => Base64Node(this, 'HeaderHash');

  BooleanNode get recycleBinEnabled => BooleanNode(this, 'RecycleBinEnabled');

  UuidNode get recycleBinUUID =>
      UuidNode(this, 'RecycleBinUUID')
        ..setOnModifyListener(() => recycleBinChanged.setToNow());

  DateTimeUtcNode get settingsChanged =>
      DateTimeUtcNode(this, 'SettingsChanged');

  DateTimeUtcNode get recycleBinChanged =>
      DateTimeUtcNode(this, 'RecycleBinChanged');

  UuidNode get entryTemplatesGroup =>
      UuidNode(this, 'EntryTemplatesGroup')
        ..setOnModifyListener(() => entryTemplatesGroupChanged.setToNow());
  DateTimeUtcNode get entryTemplatesGroupChanged =>
      DateTimeUtcNode(this, 'EntryTemplatesGroupChanged');

  IntNode get historyMaxItems => IntNode(this, 'HistoryMaxItems');

  /// max size of history in bytes.
  IntNode get historyMaxSize => IntNode(this, 'HistoryMaxSize');

  /// not sure what this node is supposed to do actually.
  IntNode get maintenanceHistoryDays => IntNode(this, 'MaintenanceHistoryDays');

  //  void addCustomIcon

  @override
  xml.XmlElement toXml() {
    final ret = super.toXml()..replaceSingle(customData.toXml());
    XmlUtils.removeChildrenByName(ret, KdbxXml.NODE_BINARIES);
    // with kdbx >= 4 we assume the binaries were already written in the header.
    if (ctx.versionMajor < 4) {
      ret.children.add(
        XmlElement(XmlName(KdbxXml.NODE_BINARIES))
          ..children.addAll(
            enumerate(ctx.binariesIterable).map((indexed) {
              final xmlBinary = XmlUtils.createNode(KdbxXml.NODE_BINARY)
                ..addAttribute(KdbxXml.ATTR_ID, indexed.index.toString());
              indexed.value.saveToXml(xmlBinary);
              return xmlBinary;
            }),
          ),
      );
    }
    XmlUtils.removeChildrenByName(ret, KdbxXml.NODE_CUSTOM_ICONS);
    ret.children.add(
      XmlElement(XmlName(KdbxXml.NODE_CUSTOM_ICONS))
        ..children.addAll(customIcons.values.map(_customIconToXml)),
    );
    return ret;
  }

  /// The name and the last modification time of an icon are only written to
  /// kdbx 4.1 files, like KeePass does.
  XmlElement _customIconToXml(KdbxCustomIcon icon) {
    final writesKdbx41Fields = ctx.header.version >= KdbxVersion.V4_1;
    final name = icon.name;
    final lastModificationTime = icon.lastModificationTime;

    return XmlUtils.createNode(KdbxXml.NODE_ICON, [
      XmlUtils.createTextNode(KdbxXml.NODE_UUID, icon.uuid.uuid),
      XmlUtils.createTextNode(KdbxXml.NODE_DATA, base64.encode(icon.data)),
      if (writesKdbx41Fields && name != null)
        XmlUtils.createTextNode(KdbxXml.NODE_NAME, name),
      if (writesKdbx41Fields && lastModificationTime != null)
        XmlUtils.createTextNode(
          KdbxXml.NODE_LAST_MODIFICATION_TIME,
          DateTimeUtcNode.encodeDateTime(
            lastModificationTime,
            versionMajor: ctx.versionMajor,
          ),
        ),
    ]);
  }

  // Merge in changes in [other] into this meta data.
  void merge(KdbxMeta other) {
    // FIXME make sure this is finished
    if (other.databaseNameChanged.isAfter(databaseNameChanged)) {
      databaseName.set(other.databaseName.get());
      databaseNameChanged.set(other.databaseNameChanged.get());
    }
    if (other.databaseDescriptionChanged.isAfter(databaseDescriptionChanged)) {
      databaseDescription.set(other.databaseDescription.get());
      databaseDescriptionChanged.set(other.databaseDescriptionChanged.get());
    }
    if (other.defaultUserNameChanged.isAfter(defaultUserNameChanged)) {
      defaultUserName.set(other.defaultUserName.get());
      defaultUserNameChanged.set(other.defaultUserNameChanged.get());
    }
    if (other.masterKeyChanged.isAfter(masterKeyChanged)) {
      // throw UnimplementedError(
      //     'Other database changed master key. not supported.');
      _logger.shout('MasterKey was changed? We will not merge this (yet).');
    }
    if (other.recycleBinChanged.isAfter(recycleBinChanged)) {
      recycleBinEnabled.set(other.recycleBinEnabled.get());
      recycleBinUUID.set(other.recycleBinUUID.get());
      recycleBinChanged.set(other.recycleBinChanged.get());
    }
    final otherIsNewer = other.settingsChanged.isAfter(settingsChanged);
    // merge custom data
    customData.merge(other.customData, otherIsNewer);
    // merge custom icons: an icon unknown here is imported, a known one is
    // replaced when the other file modified it more recently.
    for (final otherCustomIcon in other._customIcons.values) {
      final localCustomIcon = _customIcons[otherCustomIcon.uuid];
      if (localCustomIcon == null ||
          otherCustomIcon.isNewerThan(localCustomIcon)) {
        modify(() => _customIcons[otherCustomIcon.uuid] = otherCustomIcon);
      }
    }

    settingsChanged.set(other.settingsChanged.get());
  }
}

class KdbxCustomIcon {
  KdbxCustomIcon({
    required this.uuid,
    required this.data,
    this.name,
    this.lastModificationTime,
  });

  /// uuid of the icon, must be unique within each file.
  final KdbxUuid uuid;

  /// Encoded png data of the image. will be base64 encoded into the kdbx file.
  final Uint8List data;

  /// Name given to the icon (kdbx 4.1), `null` when the file has none.
  final String? name;

  /// When the icon was last modified (kdbx 4.1), `null` when the file does
  /// not say. Decides which version of an icon wins in a merge.
  final DateTime? lastModificationTime;

  /// Whether this icon was modified after [other]. An icon without a date
  /// counts as the oldest one.
  bool isNewerThan(KdbxCustomIcon other) {
    final mine = lastModificationTime;
    final theirs = other.lastModificationTime;
    if (mine == null) {
      return false;
    }
    if (theirs == null) {
      return true;
    }
    return mine.isAfter(theirs);
  }
}
