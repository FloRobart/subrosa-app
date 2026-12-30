import 'package:clock/clock.dart';
import 'package:kdbx/kdbx.dart';

import 'test_utils.dart';

/// A vault shared by several devices: each one has its own copy of the file, and they
/// all have the same clock, which only moves when something happens.
class SharedVault {
  static final start = DateTime.utc(2026, 3, 1, 12);

  final _testUtil = TestUtil();

  /// The time on the devices.
  DateTime now = start;

  void resetClock() {
    now = start;
  }

  void proceedMinutes(int minutes) {
    now = now.add(Duration(minutes: minutes));
  }

  /// Runs [body] with the clock of the devices.
  Future<void> withFakeClock(Future<void> Function() body) =>
      withClock(Clock(() => now), body);

  /// Gives a copy of [original] to each of the [count] devices.
  Future<List<KdbxFile>> shareWith(int count, KdbxFile original) async {
    final bytes = await original.save();

    return [
      for (var device = 0; device < count; device++)
        await _testUtil.readKdbxFileBytes(bytes),
    ];
  }

  /// Changes the vault of [device] a minute later, then saves it: the application saves
  /// after every change.
  Future<void> change(KdbxFile device, void Function() applyChange) async {
    proceedMinutes(1);
    applyChange();
    await device.save();
  }

  /// [device] merges the file of another device, a minute later, then saves.
  Future<void> receive(
    KdbxFile device, {
    required KdbxFile from,
    bool hasOwnChanges = true,
  }) async {
    proceedMinutes(1);
    device.merge(
      await _testUtil.saveAndRead(from),
      hasOwnChanges: hasOwnChanges,
    );
    await device.save();
  }
}
