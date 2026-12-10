import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/punycode.dart';

/// Sample (A) of RFC 3492, Arabic (Egyptian), built from its code points so
/// that the right-to-left text does not get reordered by an editor.
final String rfcArabicSample = String.fromCharCodes([
  0x0644,
  0x064A,
  0x0647,
  0x0645,
  0x0627,
  0x0628,
  0x062A,
  0x0643,
  0x0644,
  0x0645,
  0x0648,
  0x0634,
  0x0639,
  0x0631,
  0x0628,
  0x064A,
  0x061F,
]);

/// Sample (B) of RFC 3492, Chinese (simplified).
const String rfcChineseSample = '他们为什么不说中文';

void main() {
  group('punycodeEncode', () {
    test('encodes known labels', () {
      expect(punycodeEncode('bücher'), 'bcher-kva');
      expect(punycodeEncode('münchen'), 'mnchen-3ya');
      expect(punycodeEncode('例え'), 'r8jz45g');
      expect(punycodeEncode('ñandú'), 'and-6ma2c');
    });

    test('encodes the samples of RFC 3492', () {
      expect(punycodeEncode(rfcArabicSample), 'egbpdaj6bu4bxfgehfvwxn');
      expect(punycodeEncode(rfcChineseSample), 'ihqwcrb4cv8a8dqg056pqjye');
      expect(punycodeEncode(r'-> $1.00 <-'), r'-> $1.00 <--');
    });

    test('encodes a label with a code point outside the basic plane', () {
      expect(punycodeEncode('😀'), 'e28h');
    });
  });

  group('punycodeDecode', () {
    test('decodes known labels', () {
      expect(punycodeDecode('bcher-kva'), 'bücher');
      expect(punycodeDecode('mnchen-3ya'), 'münchen');
      expect(punycodeDecode('r8jz45g'), '例え');
      expect(punycodeDecode('and-6ma2c'), 'ñandú');
      expect(punycodeDecode('egbpdaj6bu4bxfgehfvwxn'), rfcArabicSample);
      expect(punycodeDecode(r'-> $1.00 <--'), r'-> $1.00 <-');
    });

    test('round-trips with punycodeEncode', () {
      const labels = ['bücher', '例え', 'ñandú', 'crème-brûlée', '😀', 'plain'];
      for (final label in labels) {
        expect(punycodeDecode(punycodeEncode(label)), label);
      }
    });

    test('rejects invalid input', () {
      expect(() => punycodeDecode('bcher-kv!'), throwsFormatException);
      expect(() => punycodeDecode('bcher-k'), throwsFormatException);
      expect(() => punycodeDecode('-abc'), throwsFormatException);
    });
  });

  group('hostToAscii', () {
    test('encodes the labels with non-ASCII code points', () {
      expect(hostToAscii('bücher.de'), 'xn--bcher-kva.de');
      expect(hostToAscii('www.münchen.de'), 'www.xn--mnchen-3ya.de');
    });

    test('percent-decodes the host of a Uri first', () {
      expect(hostToAscii('b%c3%bccher.de'), 'xn--bcher-kva.de');
      expect(hostToAscii('b%C3%BCcher.de'), 'xn--bcher-kva.de');
      expect(
        hostToAscii(Uri.parse('https://bücher.de/login').host),
        'xn--bcher-kva.de',
      );
    });

    test('lowercases the host', () {
      expect(hostToAscii('Example.COM'), 'example.com');
      expect(hostToAscii('BÜCHER.de'), 'xn--bcher-kva.de');
    });

    test('keeps ASCII and already encoded labels unchanged', () {
      expect(hostToAscii('xn--bcher-kva.de'), 'xn--bcher-kva.de');
      expect(hostToAscii('accounts.google.com'), 'accounts.google.com');
      expect(hostToAscii('localhost'), 'localhost');
    });

    test('keeps a malformed percent-encoding as it is', () {
      expect(hostToAscii('bad%zz.com'), 'bad%zz.com');
    });
  });
}
