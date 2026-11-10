import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

abstract class StringValue {
  /// retrieves the (decrypted) stored value.
  String? getText();
}

class PlainValue implements StringValue {
  PlainValue(this.text);

  final String? text;

  @override
  String? getText() {
    return text;
  }

  /// Never prints the text: a plain value may still hold something the user
  /// considers private, such as notes or an OTP url (SubRosa patch).
  @override
  String toString() {
    return 'PlainValue{***}';
  }

  @override
  bool operator ==(Object other) => other is PlainValue && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

class ProtectedValue implements StringValue {
  ProtectedValue(this._value, this._salt);

  factory ProtectedValue.fromString(String value) {
    final valueBytes = utf8.encode(value);
    final salt = _randomBytes(valueBytes.length);
    final obfuscated = _xor(valueBytes, salt);

    // The plain bytes are not needed anymore: do not leave them lying around
    // for the garbage collector.
    valueBytes.fillRange(0, valueBytes.length, 0);
    return ProtectedValue(obfuscated, salt);
  }

  factory ProtectedValue.fromBinary(Uint8List value) {
    final salt = _randomBytes(value.length);
    return ProtectedValue(_xor(value, salt), salt);
  }

  static final _random = Random.secure();

  final Uint8List _value;
  final Uint8List _salt;

  bool _isWiped = false;

  /// Whether [wipe] was called: the value is gone for good.
  bool get isWiped => _isWiped;

  Uint8List get binaryValue => _isWiped ? Uint8List(0) : _xor(_value, _salt);

  Uint8List get hash => sha256.convert(binaryValue).bytes as Uint8List;

  static Uint8List _randomBytes(int length) {
    return Uint8List.fromList(
      List.generate(length, (i) => _random.nextInt(0xff)),
    );
  }

  static Uint8List _xor(Uint8List a, Uint8List b) {
    assert(a.length == b.length);
    final ret = Uint8List(a.length);
    for (var i = 0; i < a.length; i++) {
      ret[i] = a[i] ^ b[i];
    }
    return ret;
  }

  @override
  String getText() {
    return utf8.decode(binaryValue);
  }

  /// Overwrites the obfuscated value and its salt with zeros and forgets the
  /// cached hash code, so that the secret no longer sits in memory.
  ///
  /// Afterwards [getText] returns an empty string and [binaryValue] is empty
  /// ([isWiped] tells the two apart from a genuinely empty value); the
  /// instance must not be used for anything else than being released.
  /// The strings previously returned by [getText] cannot be erased: Dart
  /// strings are immutable and belong to the garbage collector.
  ///
  /// SubRosa patch, see [KdbxFile.wipeSecrets].
  void wipe() {
    _value.fillRange(0, _value.length, 0);
    _salt.fillRange(0, _salt.length, 0);
    _hashCodeCached = null;
    _isWiped = true;
  }

  @override
  bool operator ==(Object other) =>
      other is ProtectedValue && other.getText() == getText();

  int? _hashCodeCached;

  @override
  int get hashCode => _hashCodeCached ??= getText().hashCode;

  /// Never prints anything derived from the value. Upstream printed the
  /// SHA-256 of the secret, which is a fast hash that an attacker with the
  /// logs can test guesses against (SubRosa patch).
  @override
  String toString() {
    return 'ProtectedValue{***}';
  }
}
