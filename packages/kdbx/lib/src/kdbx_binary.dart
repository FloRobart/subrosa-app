import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' show GZipDecoder, GZipEncoder;
import 'package:kdbx/src/kdbx_format.dart' show KdbxFormat;
import 'package:kdbx/src/kdbx_header.dart';
import 'package:kdbx/src/kdbx_xml.dart';
import 'package:kdbx/src/utils/byte_utils.dart';
import 'package:quiver/core.dart';
import 'package:xml/xml.dart';

class KdbxBinary {
  KdbxBinary({
    required this.isInline,
    required this.isProtected,
    required this.value,
  });
  final bool isInline;
  final bool isProtected;
  final Uint8List value;
  int? _valueHashCode;

  static KdbxBinary readBinaryInnerHeader(InnerHeaderField field) {
    final flags = field.bytes[0];
    final isProtected = flags & 0x01 == 0x01;
    final value = Uint8List.sublistView(field.bytes, 1);
    return KdbxBinary(
      isInline: false,
      isProtected: isProtected,
      value: value,
    );
  }

  int get valueHashCode => _valueHashCode ??= hashObjects(value);

  /// Overwrites the content with zeros. The binary is unusable afterwards;
  /// see [KdbxFile.wipeSecrets] (SubRosa patch).
  void wipe() {
    value.fillRange(0, value.length, 0);
    _valueHashCode = null;
  }

  bool valueEqual(KdbxBinary other) =>
      valueHashCode == other.valueHashCode && ByteUtils.eq(value, other.value);

  InnerHeaderField writeToInnerHeader() {
    final writer = WriterHelper();
    final flags = isProtected ? 0x01 : 0x00;
    writer.writeUint8(flags);
    writer.writeBytes(value);
    return InnerHeaderField(
      InnerHeaderFields.Binary,
      writer.output.takeBytes(),
    );
  }

  static KdbxBinary readBinaryXml(
    XmlElement valueNode, {
    required bool isInline,
  }) {
    final isProtected = valueNode.getAttributeBool(KdbxXml.ATTR_PROTECTED);
    final isCompressed = valueNode.getAttributeBool(KdbxXml.ATTR_COMPRESSED);
    var value = base64.decode(valueNode.text.trim());
    if (isCompressed) {
      value = _gzipDecode(value);
    }
    return KdbxBinary(
      isInline: isInline,
      isProtected: isProtected,
      value: value,
    );
  }

  void saveToXml(XmlElement valueNode) {
    final content = base64.encode(_gzipEncode(value));
    valueNode.addAttributeBool(KdbxXml.ATTR_PROTECTED, isProtected);
    valueNode.addAttributeBool(KdbxXml.ATTR_COMPRESSED, true);
    valueNode.children.add(XmlText(content));
  }

  /// SubRosa patch: a browser has no gzip in dart:io. The web version uses the pure
  /// Dart codec instead, like [KdbxFormat] does for the body of the file.
  static Uint8List _gzipDecode(Uint8List bytes) {
    if (KdbxFormat.dartWebWorkaround) {
      return GZipDecoder().decodeBytes(bytes);
    }
    return gzip.decode(bytes) as Uint8List;
  }

  static List<int> _gzipEncode(Uint8List bytes) {
    if (KdbxFormat.dartWebWorkaround) {
      return GZipEncoder().encode(bytes);
    }
    return gzip.encode(bytes);
  }
}
