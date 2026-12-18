import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:web/web.dart' as web;

final _logger = Logger('Argon2WorkerClient');

/// A derivation sent to the worker, as the JavaScript object it reads.
extension type _DerivationRequest._(JSObject _) implements JSObject {
  external factory _DerivationRequest({
    int id,
    JSUint8Array password,
    JSUint8Array salt,
    int memoryKibibytes,
    int iterations,
    int parallelism,
    int hashLength,
    int type,
  });
}

/// The answer of the worker: the derived key, or the message of its error.
extension type _DerivationResponse._(JSObject _) implements JSObject {
  external int get id;
  external JSUint8Array? get hash;
  external String? get error;
}

/// Hands the Argon2 derivations of the web version to the Web Worker of
/// `web/argon2/argon2_worker.js`, and their results back. The worker starts with the
/// first derivation and stays for the next ones: its WebAssembly module compiles once.
class Argon2WorkerClient {
  /// The script of the worker, served next to index.html.
  static const String _workerScriptUrl = 'argon2/argon2_worker.js';

  web.Worker? _worker;
  int _lastRequestId = 0;

  /// The derivations sent to the worker and not answered yet, by request id.
  final Map<int, Completer<Uint8List>> _waitingDerivations = {};

  /// Derives the key described by [arguments] in the worker.
  /// Throws [Argon2UnavailableException] when the browser cannot derive it.
  Future<Uint8List> derive(Argon2Arguments arguments) {
    final requestId = ++_lastRequestId;
    final derivation = Completer<Uint8List>();
    _waitingDerivations[requestId] = derivation;

    _runningWorker().postMessage(_requestOf(requestId, arguments));
    return derivation.future;
  }

  web.Worker _runningWorker() {
    final runningWorker = _worker;
    if (runningWorker != null) {
      return runningWorker;
    }

    final worker = web.Worker(_workerScriptUrl.toJS);
    worker.onmessage = _onMessage.toJS;
    worker.onerror = _onError.toJS;
    _worker = worker;

    return worker;
  }

  static _DerivationRequest _requestOf(
    int requestId,
    Argon2Arguments arguments,
  ) {
    return _DerivationRequest(
      id: requestId,
      password: arguments.key.toJS,
      salt: arguments.salt.toJS,
      memoryKibibytes: arguments.memory,
      iterations: arguments.iterations,
      parallelism: arguments.parallelism,
      hashLength: arguments.length,
      type: arguments.type,
    );
  }

  void _onMessage(web.MessageEvent event) {
    final response = event.data as _DerivationResponse;
    final derivation = _waitingDerivations.remove(response.id);
    if (derivation == null) {
      return;
    }

    final hash = response.hash;
    if (hash == null) {
      /* Most often a memory the browser refuses to give: the message stays in the logs */
      _logger.warning('Argon2 failed in the worker: ${response.error}');
      derivation.completeError(const Argon2UnavailableException());
      return;
    }

    derivation.complete(hash.toDart);
  }

  /// The worker could not start (script missing, refused by the Content-Security-Policy,
  /// browser without WebAssembly) or stopped: the waiting derivations fail, and the next
  /// one starts a new worker.
  void _onError(web.Event event) {
    _logger.warning('Argon2 worker stopped: ${event.type}');
    _worker?.terminate();
    _worker = null;

    final waitingDerivations = _waitingDerivations.values.toList();
    _waitingDerivations.clear();
    for (final derivation in waitingDerivations) {
      derivation.completeError(const Argon2UnavailableException());
    }
  }
}
