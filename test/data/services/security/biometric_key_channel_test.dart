import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/security/biometric_key_channel.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('fr.subrosa.app/biometric_key');
  const keyChannel = BiometricKeyChannel();
  const promptTexts = BiometricPromptTexts(
    title: 'Déverrouiller SubRosa',
    subtitle: 'Empreinte ou visage',
    negativeButton: 'Annuler',
  );
  final receivedCalls = <MethodCall>[];

  /// Answers the calls of Dart like the native side, with [answer].
  void answerNatively(Future<Object?> Function(MethodCall call) answer) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) {
          receivedCalls.add(call);
          return answer(call);
        });
  }

  /// Fails every call with the error [code], like a prompt that ended without success.
  void failNatively(String code) {
    answerNatively((_) async => throw PlatformException(code: code));
  }

  setUp(receivedCalls.clear);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
  });

  group('readKey', () {
    test(
      'gives back the key decrypted after the prompt, which shows the texts given',
      () async {
        final storedKey = Uint8List.fromList([1, 2, 3]);
        answerNatively((_) async => storedKey);

        expect(await keyChannel.readKey(promptTexts), storedKey);

        final call = receivedCalls.single;
        expect(call.method, 'readKey');
        expect(call.arguments, {
          'title': 'Déverrouiller SubRosa',
          'subtitle': 'Empreinte ou visage',
          'negativeButton': 'Annuler',
        });
      },
    );

    test(
      'keeps the key when the prompt is cancelled, timed out or locked out',
      () async {
        failNatively('cancelled');

        await expectLater(
          keyChannel.readKey(promptTexts),
          throwsA(isA<BiometricCancelledException>()),
        );
      },
    );

    test(
      'keeps the key when the native side fails in an unexpected way',
      () async {
        failNatively('error');

        await expectLater(
          keyChannel.readKey(promptTexts),
          throwsA(isA<BiometricCancelledException>()),
        );
      },
    );

    test(
      'reports a key the Keystore invalidated, or a device without biometrics',
      () async {
        failNatively('invalidated');
        await expectLater(
          keyChannel.readKey(promptTexts),
          throwsA(isA<BiometricKeyInvalidatedException>()),
        );

        failNatively('unavailable');
        await expectLater(
          keyChannel.readKey(promptTexts),
          throwsA(isA<BiometricKeyInvalidatedException>()),
        );
      },
    );

    test('reports a missing answer as an invalidated key', () async {
      answerNatively((_) async => null);

      await expectLater(
        keyChannel.readKey(promptTexts),
        throwsA(isA<BiometricKeyInvalidatedException>()),
      );
    });
  });

  group('storeKey', () {
    test('sends the key with the texts of the prompt', () async {
      answerNatively((_) async => null);
      final key = Uint8List.fromList([4, 5, 6]);

      await keyChannel.storeKey(key, promptTexts);

      final call = receivedCalls.single;
      expect(call.method, 'storeKey');
      expect((call.arguments as Map)['key'], key);
      expect((call.arguments as Map)['title'], 'Déverrouiller SubRosa');
    });

    test('reports a cancelled prompt', () async {
      failNatively('cancelled');

      await expectLater(
        keyChannel.storeKey(Uint8List(1), promptTexts),
        throwsA(isA<BiometricCancelledException>()),
      );
    });

    test('reports a device that cannot protect the key', () async {
      failNatively('unavailable');

      await expectLater(
        keyChannel.storeKey(Uint8List(1), promptTexts),
        throwsA(isA<BiometricUnavailableException>()),
      );
    });
  });

  test(
    'deleteKey never fails: a key out of reach is as good as deleted',
    () async {
      failNatively('error');

      await keyChannel.deleteKey();

      expect(receivedCalls.single.method, 'deleteKey');
    },
  );
}
