import 'dart:async';
import 'dart:collection';

/// Runs at most [maxConcurrentTasks] tasks at the same time: the other ones wait for
/// their turn, in the order they were given.
class ConcurrencyLimiter {
  ConcurrencyLimiter(this.maxConcurrentTasks) : assert(maxConcurrentTasks > 0);

  final int maxConcurrentTasks;

  int _runningTaskCount = 0;
  final Queue<Completer<void>> _waitingTasks = Queue();

  /// Runs [task] as soon as fewer than [maxConcurrentTasks] tasks run, and returns its
  /// result, or rethrows its error.
  Future<T> run<T>(Future<T> Function() task) async {
    await _waitForTurn();

    try {
      return await task();
    } finally {
      _endTurn();
    }
  }

  Future<void> _waitForTurn() {
    if (_runningTaskCount < maxConcurrentTasks) {
      _runningTaskCount++;
      return Future.value();
    }

    final turn = Completer<void>();
    _waitingTasks.add(turn);

    return turn.future;
  }

  void _endTurn() {
    if (_waitingTasks.isEmpty) {
      _runningTaskCount--;
      return;
    }

    /* The place goes straight to the next waiting task: the count does not change */
    _waitingTasks.removeFirst().complete();
  }
}
