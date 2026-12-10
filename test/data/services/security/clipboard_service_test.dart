import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_impl.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_local.dart';
import 'package:subrosa_app/data/services/security/clipboard_service.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';

/// The clipboard of the device, shared by the fake native side and by the mocked
/// Flutter clipboard (SystemChannels.platform).
class _FakeClipboard {
  String? text;

  /// False to behave like Android 10+ in the background: reading fails.
  bool readable = true;

  /// Every value written through the Flutter clipboard, '' being a removal.
  final List<String> flutterWrites = [];
}

/// A platform channel that records its calls instead of reaching Android.
/// [hasNativeClear] tells whether the native removal exists, as on Android.
class _FakePlatformChannelService extends PlatformChannelService {
  _FakePlatformChannelService(this.clipboard, {required this.hasNativeClear});

  final _FakeClipboard clipboard;
  final bool hasNativeClear;

  final List<({String text, bool isSensitive})> copies = [];
  final List<Duration> scheduledDelays = [];
  int cancelCount = 0;
  int clearCount = 0;

  @override
  Future<void> copyToClipboard(String text, {required bool isSensitive}) async {
    copies.add((text: text, isSensitive: isSensitive));
    clipboard.text = text;
  }

  @override
  Future<bool> clearClipboard() async {
    clearCount += 1;
    if (hasNativeClear) {
      clipboard.text = null;
    }
    return hasNativeClear;
  }

  @override
  Future<bool> scheduleClipboardClear(Duration delay) async {
    scheduledDelays.add(delay);
    return hasNativeClear;
  }

  @override
  Future<bool> cancelClipboardClear() async {
    cancelCount += 1;
    return hasNativeClear;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secret = 'correct horse battery staple';
  late _FakeClipboard clipboard;

  /// Answers the Flutter clipboard with the fake clipboard.
  void mockFlutterClipboard() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          switch (call.method) {
            case 'Clipboard.setData':
              final text =
                  (call.arguments as Map<Object?, Object?>)['text'] as String;
              clipboard.flutterWrites.add(text);
              clipboard.text = text;
              return null;
            case 'Clipboard.getData':
              if (!clipboard.readable) {
                throw PlatformException(code: 'unavailable');
              }
              final text = clipboard.text;
              return text == null ? null : {'text': text};
            default:
              return null;
          }
        });
  }

  /// A service whose delay setting is [clearSeconds] (0 is "never").
  ({ClipboardService service, _FakePlatformChannelService channel})
  createService({required bool hasNativeClear, int clearSeconds = 30}) {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesKeys.clipboardClearSeconds: clearSeconds,
    });
    final channel = _FakePlatformChannelService(
      clipboard,
      hasNativeClear: hasNativeClear,
    );
    final service = ClipboardService(
      platformChannel: channel,
      settingsRepository: const SettingsRepositoryImpl(
        local: SettingsRepositoryLocal(),
      ),
    );

    return (service: service, channel: channel);
  }

  setUp(() {
    clipboard = _FakeClipboard();
    mockFlutterClipboard();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('ClipboardService with the native removal (Android)', () {
    test(
      'copies a secret with the sensitive flag and schedules its removal natively',
      () async {
        final (:service, :channel) = createService(hasNativeClear: true);

        await service.copySecret(secret);

        expect(channel.copies, [(text: secret, isSensitive: true)]);
        expect(channel.scheduledDelays, [const Duration(seconds: 30)]);
        expect(clipboard.flutterWrites, isEmpty);
      },
    );

    test(
      'schedules nothing for "never", but still empties the clipboard at lock',
      () async {
        final (:service, :channel) = createService(
          hasNativeClear: true,
          clearSeconds: 0,
        );

        await service.copySecret(secret);
        expect(channel.scheduledDelays, isEmpty);

        await service.clearSecret();

        expect(channel.clearCount, 1);
        expect(clipboard.text, isNull);
      },
    );

    test(
      'cancels the native removal and empties the clipboard at lock',
      () async {
        final (:service, :channel) = createService(hasNativeClear: true);
        await service.copySecret(secret);
        final cancelsBeforeLock = channel.cancelCount;

        await service.clearSecret();

        expect(channel.cancelCount, cancelsBeforeLock + 1);
        expect(channel.clearCount, 1);
        expect(clipboard.text, isNull);
      },
    );

    test('does nothing at lock when no secret was copied', () async {
      final (:service, :channel) = createService(hasNativeClear: true);

      await service.clearSecret();

      expect(channel.cancelCount, 0);
      expect(channel.clearCount, 0);
    });

    test('empties the clipboard only once per copied secret', () async {
      final (:service, :channel) = createService(hasNativeClear: true);
      await service.copySecret(secret);

      await service.clearSecret();
      await service.clearSecret();

      expect(channel.clearCount, 1);
    });

    test(
      'copying a value that is not secret drops the pending removal',
      () async {
        final (:service, :channel) = createService(hasNativeClear: true);
        await service.copySecret(secret);
        final cancelsAfterSecret = channel.cancelCount;

        await service.copyText('alice@example.com');

        expect(channel.cancelCount, cancelsAfterSecret + 1);
        expect(channel.copies.last, (
          text: 'alice@example.com',
          isSensitive: false,
        ));

        /* The clipboard holds the user name: nothing to empty at lock */
        await service.clearSecret();
        expect(channel.clearCount, 0);
        expect(clipboard.text, 'alice@example.com');
      },
    );

    test('a new secret replaces the previous schedule', () async {
      final (:service, :channel) = createService(hasNativeClear: true);

      await service.copySecret(secret);
      await service.copySecret('another secret');

      expect(channel.scheduledDelays, hasLength(2));
      expect(channel.cancelCount, 2);
    });
  });

  /* The widget tester drives a fake clock: pump() makes the Dart timer fire */
  group('ClipboardService without the native removal (other platforms)', () {
    testWidgets(
      'empties the clipboard after the delay when it still holds the secret',
      (tester) async {
        final (:service, :channel) = createService(hasNativeClear: false);

        await service.copySecret(secret);
        expect(channel.scheduledDelays, [const Duration(seconds: 30)]);

        await tester.pump(const Duration(seconds: 29));
        expect(clipboard.text, secret);

        await tester.pump(const Duration(seconds: 1));
        expect(clipboard.flutterWrites, ['']);
        expect(clipboard.text, '');
      },
    );

    testWidgets(
      'leaves the clipboard alone when the user copied something else',
      (tester) async {
        final (:service, channel: _) = createService(hasNativeClear: false);
        await service.copySecret(secret);

        clipboard.text = 'copied in another application';
        await tester.pump(const Duration(seconds: 30));

        expect(clipboard.flutterWrites, isEmpty);
        expect(clipboard.text, 'copied in another application');
      },
    );

    testWidgets('empties the clipboard anyway when it cannot be read', (
      tester,
    ) async {
      final (:service, channel: _) = createService(hasNativeClear: false);
      await service.copySecret(secret);

      clipboard.readable = false;
      await tester.pump(const Duration(seconds: 30));

      expect(clipboard.flutterWrites, ['']);
    });

    testWidgets('empties the clipboard at lock and cancels the timer', (
      tester,
    ) async {
      final (:service, channel: _) = createService(hasNativeClear: false);
      await service.copySecret(secret);

      await service.clearSecret();
      expect(clipboard.flutterWrites, ['']);

      /* The timer was cancelled: no second removal */
      await tester.pump(const Duration(seconds: 30));
      expect(clipboard.flutterWrites, ['']);
    });

    testWidgets('empties the clipboard at lock for "never"', (tester) async {
      final (:service, channel: _) = createService(
        hasNativeClear: false,
        clearSeconds: 0,
      );
      await service.copySecret(secret);

      await tester.pump(const Duration(minutes: 10));
      expect(clipboard.text, secret);

      await service.clearSecret();
      expect(clipboard.flutterWrites, ['']);
    });
  });
}
