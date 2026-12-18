/*
 * Argon2 key derivation of the web version of SubRosa, run in a Web Worker so that the
 * page stays responsive while a vault is opened or saved: with the settings of a vault,
 * a derivation takes about a second on purpose.
 *
 * The derivation itself comes from hash-wasm, a WebAssembly build of Argon2 vendored next
 * to this file (see VENDORED.md). The application only trusts it after it derived the
 * same hashes as its own implementation (lib/data/services/kdbx/web_argon2.dart).
 *
 * Request:  { id, password, salt, memoryKibibytes, iterations, parallelism, hashLength, type }
 * Response: { id, hash } once derived, { id, error } otherwise.
 */
importScripts('hash-wasm-argon2.umd.min.js');

/* The Argon2 variants, numbered as in the reference implementation and in KeePass */
const ARGON2_FUNCTION_BY_TYPE = {
  0: hashwasm.argon2d,
  1: hashwasm.argon2i,
  2: hashwasm.argon2id,
};

self.onmessage = async (event) => {
  const request = event.data;

  try {
    const hash = await deriveKey(request);
    self.postMessage({ id: request.id, hash: hash });
  } catch (error) {
    self.postMessage({ id: request.id, error: describeError(error) });
  } finally {
    /* The password is the composite key of the vault: this copy does not outlive the derivation */
    request.password.fill(0);
  }
};

/**
 * Derives the key asked by the request, as raw bytes.
 */
async function deriveKey(request) {
  const argon2 = ARGON2_FUNCTION_BY_TYPE[request.type];
  if (argon2 === undefined) {
    throw new Error('Unknown Argon2 type: ' + request.type);
  }

  return argon2({
    password: request.password,
    salt: request.salt,
    iterations: request.iterations,
    parallelism: request.parallelism,
    memorySize: request.memoryKibibytes,
    hashLength: request.hashLength,
    outputType: 'binary',
  });
}

/**
 * The message of an error, whatever was thrown.
 */
function describeError(error) {
  if (error instanceof Error) {
    return error.message;
  }

  return String(error);
}
