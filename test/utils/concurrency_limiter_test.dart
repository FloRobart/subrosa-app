import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/concurrency_limiter.dart';

void main() {
  group('ConcurrencyLimiter', () {
    test(
      'runs at most the given number of tasks at once, the others in order',
      () async {
        final limiter = ConcurrencyLimiter(2);
        final ends = List.generate(4, (_) => Completer<void>());
        final startedTasks = <int>[];

        final results = [
          for (var index = 0; index < 4; index++)
            limiter.run(() async {
              startedTasks.add(index);
              await ends[index].future;
              return index;
            }),
        ];

        await pumpEventQueue();
        expect(startedTasks, [0, 1]);

        ends[1].complete();
        await pumpEventQueue();
        expect(startedTasks, [0, 1, 2]);

        ends[0].complete();
        ends[2].complete();
        ends[3].complete();
        expect(await Future.wait(results), [0, 1, 2, 3]);
        expect(startedTasks, [0, 1, 2, 3]);
      },
    );

    test('gives the place of a failed task to the next one', () async {
      final limiter = ConcurrencyLimiter(1);

      await expectLater(
        limiter.run<void>(() async => throw StateError('failed')),
        throwsStateError,
      );
      expect(await limiter.run(() async => 'next'), 'next');
    });
  });
}
