# hash-wasm (vendored copy)

`hash-wasm-argon2.umd.min.js` is the file `dist/argon2.umd.min.js` of the npm package
hash-wasm 4.13.0, copied unchanged on 2026-12-17. It is a WebAssembly build of Argon2
(Argon2d, Argon2i and Argon2id, version 1.3) that defines the global `hashwasm`.

- Package: https://registry.npmjs.org/hash-wasm/-/hash-wasm-4.13.0.tgz
- Integrity of the package, as published by npm and checked on download:
  `sha512-GrWl7wsV46fKIXQZB5ebskLZLAmKL6d9RS0fspCxDeQyjoNu1AfTJTMLPOJyfzaQm0ldFiwFN21/w+sE/kgEFQ==`
- SHA-256 of the copied file:
  `acfe11b015852f593aaddc51116f71dc7850e4551e6b34d42c1f88cf39635f03`
- Project: https://github.com/Daninet/hash-wasm
- Licence: MIT, see `hash-wasm-LICENSE.txt` (the `LICENSE` file of the package).

The web version of SubRosa runs it in a Web Worker (`argon2_worker.js`), and only trusts it
after it derived the same Argon2d and Argon2id hashes as the pure Dart implementation of
the application (`lib/data/services/kdbx/web_argon2.dart`).

The file is served by the application itself: the Content-Security-Policy of `nginx.conf`
allows no script from elsewhere, and `'wasm-unsafe-eval'` lets it compile its WebAssembly
module. It makes no network request.

## Update

1. Download the new version of the package from the npm registry and check its
   integrity against the `dist.integrity` field of `https://registry.npmjs.org/hash-wasm/<version>`.
2. Copy its `dist/argon2.umd.min.js` over `hash-wasm-argon2.umd.min.js`, and its `LICENSE`
   over `hash-wasm-LICENSE.txt`.
3. Update the version, the integrity and the SHA-256 above.
