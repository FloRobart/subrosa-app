import 'package:subrosa_app/config/constantes.dart';

const int _bytesPerMebibyte = 1024 * 1024;

const int _maxCostByteIterations =
    Constantes.maxKdfCostMebibyteIterations * _bytesPerMebibyte;

/// The most Argon2 iterations allowed with [memoryBytes] of memory, so that the memory
/// times the iterations stays within [Constantes.maxKdfCostMebibyteIterations].
/// [memoryBytes] must be positive.
///
/// The limit is a division rather than a multiplication of the iterations: an enormous
/// number of iterations read from a crafted file cannot overflow the computation.
int maxArgon2IterationsFor({required int memoryBytes}) {
  return _maxCostByteIterations ~/ memoryBytes;
}

/// [maxArgon2IterationsFor] with a memory given in mebibytes, as in the settings.
int maxArgon2IterationsForMebibytes(int memoryMebibytes) {
  return maxArgon2IterationsFor(
    memoryBytes: memoryMebibytes * _bytesPerMebibyte,
  );
}
