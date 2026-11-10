/// Punycode (RFC 3492), the encoding of internationalized domain name labels
/// into ASCII, and the conversion of a host to its ASCII form.
///
/// Only the Punycode transformation is implemented. The full IDNA processing
/// (Unicode normalization to NFC, case folding and the mapping of UTS #46) is
/// not available in core Dart and is not done here: [hostToAscii] only
/// lowercases the host before encoding it. Labels typed in a browser address
/// bar are already normalized, so this covers the hosts seen by the app.
library;

// -----------------------------------------------------------------------------
// Parameters of RFC 3492
// -----------------------------------------------------------------------------

const int _base = 36;
const int _minimumThreshold = 1;
const int _maximumThreshold = 26;
const int _skew = 38;
const int _damp = 700;
const int _initialBias = 72;

/// The first non-basic code point: every code point below it is ASCII.
const int _initialCodePoint = 128;

const int _maximumCodePoint = 0x10FFFF;

const int _delimiter = 0x2D; // '-'
const int _lowercaseA = 0x61; // 'a'
const int _uppercaseA = 0x41; // 'A'
const int _digitZero = 0x30; // '0'

// -----------------------------------------------------------------------------
// Public API
// -----------------------------------------------------------------------------

/// The Punycode encoding of one label, without the `xn--` prefix:
/// `bücher` gives `bcher-kva`, `münchen` gives `mnchen-3ya`, `例え` gives
/// `r8jz45g`. A label made of ASCII only is copied and ends with `-`.
String punycodeEncode(String label) {
  return _PunycodeEncoder(label.runes.toList()).encode();
}

/// The label encoded by [encoded], the inverse of [punycodeEncode]:
/// `bcher-kva` gives `bücher`. Throws a [FormatException] when the input is
/// not valid Punycode.
String punycodeDecode(String encoded) {
  return _PunycodeDecoder(encoded).decode();
}

/// The ASCII form of [host]: percent-decoded when it contains `%` (the host of
/// a Dart [Uri] is `b%c3%bccher.de` for `bücher.de`), lowercased, and every
/// label with a non-ASCII code point is replaced by its `xn--` Punycode form.
/// ASCII labels and labels already starting with `xn--` are kept unchanged.
///
/// `bücher.de` and `b%c3%bccher.de` give `xn--bcher-kva.de`, `Example.COM`
/// gives `example.com`, `xn--bcher-kva.de` is returned as is.
String hostToAscii(String host) {
  final decoded = host.contains('%') ? _percentDecode(host) : host;
  final lowercased = decoded.toLowerCase();

  return lowercased.split('.').map(_labelToAscii).join('.');
}

// -----------------------------------------------------------------------------
// Host helpers
// -----------------------------------------------------------------------------

/// [host] with its percent-encoded bytes decoded, or [host] itself when the
/// encoding is malformed.
String _percentDecode(String host) {
  try {
    return Uri.decodeComponent(host);
  } on FormatException {
    return host;
  } on ArgumentError {
    return host;
  }
}

/// [label] when it is ASCII or already encoded, its `xn--` form otherwise.
String _labelToAscii(String label) {
  if (label.startsWith('xn--') || _isAscii(label)) {
    return label;
  }

  return 'xn--${punycodeEncode(label)}';
}

bool _isAscii(String label) {
  return label.codeUnits.every((codeUnit) => codeUnit < _initialCodePoint);
}

// -----------------------------------------------------------------------------
// Encoder
// -----------------------------------------------------------------------------

/// Encodes a list of code points following section 6.3 of RFC 3492. The names
/// of the fields follow the variables of the RFC: `n` is the code point being
/// encoded, `delta` the number of insertions skipped since the last one.
class _PunycodeEncoder {
  _PunycodeEncoder(this._codePoints);

  final List<int> _codePoints;
  final StringBuffer _output = StringBuffer();

  int _currentCodePoint = _initialCodePoint;
  int _delta = 0;
  int _bias = _initialBias;

  /// Number of code points already written, `h` in the RFC.
  int _handledCount = 0;

  /// Number of basic (ASCII) code points copied at the start, `b` in the RFC.
  int _basicCount = 0;

  String encode() {
    _copyBasicCodePoints();

    while (_handledCount < _codePoints.length) {
      _encodeNextCodePoint();
    }

    return _output.toString();
  }

  /// Copies the ASCII code points first, followed by the delimiter when there
  /// is at least one of them.
  void _copyBasicCodePoints() {
    for (final codePoint in _codePoints) {
      if (codePoint < _initialCodePoint) {
        _output.writeCharCode(codePoint);
      }
    }

    _basicCount = _output.length;
    _handledCount = _basicCount;
    if (_basicCount > 0) {
      _output.writeCharCode(_delimiter);
    }
  }

  /// Moves to the smallest code point not handled yet and writes a delta for
  /// each of its occurrences.
  void _encodeNextCodePoint() {
    final nextCodePoint = _smallestCodePointFrom(_currentCodePoint);
    _delta += (nextCodePoint - _currentCodePoint) * (_handledCount + 1);
    _currentCodePoint = nextCodePoint;

    for (final codePoint in _codePoints) {
      if (codePoint < _currentCodePoint) {
        _delta++;
      }

      if (codePoint == _currentCodePoint) {
        _writeDelta();
      }
    }

    _delta++;
    _currentCodePoint++;
  }

  /// The smallest code point of the input greater than or equal to [minimum].
  int _smallestCodePointFrom(int minimum) {
    var smallest = _maximumCodePoint + 1;
    for (final codePoint in _codePoints) {
      if (codePoint >= minimum && codePoint < smallest) {
        smallest = codePoint;
      }
    }

    return smallest;
  }

  /// Writes [_delta] as a variable-length integer, then adapts the bias.
  void _writeDelta() {
    var remaining = _delta;

    // `k` in the RFC: the weight of each digit, growing by base for each digit.
    for (var digitWeight = _base; ; digitWeight += _base) {
      final threshold = _thresholdOf(digitWeight, _bias);
      if (remaining < threshold) {
        break;
      }

      final digit = threshold + (remaining - threshold) % (_base - threshold);
      _output.writeCharCode(_digitCharCode(digit));
      remaining = (remaining - threshold) ~/ (_base - threshold);
    }

    _output.writeCharCode(_digitCharCode(remaining));
    _bias = _adaptBias(
      _delta,
      _handledCount + 1,
      isFirstTime: _handledCount == _basicCount,
    );
    _delta = 0;
    _handledCount++;
  }
}

// -----------------------------------------------------------------------------
// Decoder
// -----------------------------------------------------------------------------

/// Decodes a Punycode string following section 6.2 of RFC 3492.
class _PunycodeDecoder {
  _PunycodeDecoder(this._encoded);

  final String _encoded;
  final List<int> _output = [];

  int _currentCodePoint = _initialCodePoint;
  int _insertionIndex = 0;
  int _bias = _initialBias;

  /// Position of the next digit to read in [_encoded].
  int _position = 0;

  String decode() {
    _copyBasicCodePoints();

    while (_position < _encoded.length) {
      _decodeNextCodePoint();
    }

    return String.fromCharCodes(_output);
  }

  /// Copies the ASCII code points before the last delimiter, when there is
  /// one, and places the reading position after that delimiter.
  void _copyBasicCodePoints() {
    final delimiterIndex = _encoded.lastIndexOf('-');
    if (delimiterIndex <= 0) {
      return;
    }

    for (final codeUnit in _encoded.codeUnits.take(delimiterIndex)) {
      if (codeUnit >= _initialCodePoint) {
        throw FormatException('Non-ASCII character in Punycode', _encoded);
      }

      _output.add(codeUnit);
    }

    _position = delimiterIndex + 1;
  }

  /// Reads one variable-length integer, then inserts the code point it
  /// describes at the position it describes.
  void _decodeNextCodePoint() {
    final previousInsertionIndex = _insertionIndex;
    var weight = 1;

    // `k` in the RFC: the weight of each digit, growing by base for each digit.
    for (var digitWeight = _base; ; digitWeight += _base) {
      final digit = _readDigit();
      _insertionIndex += digit * weight;

      final threshold = _thresholdOf(digitWeight, _bias);
      if (digit < threshold) {
        break;
      }

      weight *= _base - threshold;
    }

    final outputLength = _output.length + 1;
    _bias = _adaptBias(
      _insertionIndex - previousInsertionIndex,
      outputLength,
      isFirstTime: previousInsertionIndex == 0,
    );
    _currentCodePoint += _insertionIndex ~/ outputLength;
    _insertionIndex %= outputLength;

    if (_currentCodePoint > _maximumCodePoint) {
      throw FormatException('Code point out of range in Punycode', _encoded);
    }

    _output.insert(_insertionIndex, _currentCodePoint);
    _insertionIndex++;
  }

  /// The value of the digit at the reading position, which is then advanced.
  int _readDigit() {
    if (_position >= _encoded.length) {
      throw FormatException('Truncated Punycode', _encoded);
    }

    final digit = _digitValue(_encoded.codeUnitAt(_position));
    if (digit == null) {
      throw FormatException('Invalid Punycode digit', _encoded, _position);
    }

    _position++;
    return digit;
  }
}

// -----------------------------------------------------------------------------
// Shared helpers of RFC 3492
// -----------------------------------------------------------------------------

/// The threshold `t` of a digit: clamps `digitWeight - bias` between the
/// minimum and the maximum threshold.
int _thresholdOf(int digitWeight, int bias) {
  if (digitWeight <= bias) {
    return _minimumThreshold;
  }

  if (digitWeight >= bias + _maximumThreshold) {
    return _maximumThreshold;
  }

  return digitWeight - bias;
}

/// The bias adaptation function of section 6.1 of RFC 3492.
int _adaptBias(int delta, int codePointCount, {required bool isFirstTime}) {
  var scaledDelta = isFirstTime ? delta ~/ _damp : delta ~/ 2;
  scaledDelta += scaledDelta ~/ codePointCount;

  const divisionLimit = ((_base - _minimumThreshold) * _maximumThreshold) ~/ 2;
  var divisions = 0;
  while (scaledDelta > divisionLimit) {
    scaledDelta ~/= _base - _minimumThreshold;
    divisions += _base;
  }

  return divisions +
      (_base - _minimumThreshold + 1) * scaledDelta ~/ (scaledDelta + _skew);
}

/// The character of a digit: `a`-`z` for 0-25, `0`-`9` for 26-35.
int _digitCharCode(int digit) {
  if (digit < 26) {
    return _lowercaseA + digit;
  }

  return _digitZero + digit - 26;
}

/// The value of a digit character, null when the character is not a digit.
/// Uppercase letters are accepted, as the RFC allows them in decoding.
int? _digitValue(int codeUnit) {
  if (codeUnit >= _lowercaseA && codeUnit < _lowercaseA + 26) {
    return codeUnit - _lowercaseA;
  }

  if (codeUnit >= _uppercaseA && codeUnit < _uppercaseA + 26) {
    return codeUnit - _uppercaseA;
  }

  if (codeUnit >= _digitZero && codeUnit < _digitZero + 10) {
    return codeUnit - _digitZero + 26;
  }

  return null;
}
