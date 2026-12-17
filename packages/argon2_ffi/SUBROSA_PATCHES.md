# argon2_ffi (vendored copy)

This folder is a copy of the `argon2_ffi` Flutter plugin of AuthPass, version 1.0.0+2,
taken from pub.dev (https://pub.dev/packages/argon2_ffi, sources at
https://github.com/authpass/argon2_ffi) on 2026-11-10.
The plugin is distributed under the MIT licence (see `LICENSE`). The reference
implementation of Argon2 bundled in `ios/Classes/argon2src/` (and its copy in
`macos/Classes/argon2src/`) is a copy of https://github.com/P-H-C/phc-winner-argon2
(commit named in `ios/Classes/argon2src/README.txt`), released under CC0 1.0 or
Apache 2.0 at the user's choice.

The copy lives inside the SubRosa repository because the published plugin derives a
**wrong key for Argon2id**: its C glue (`hp_argon2_hash` in `ios/Classes/argon2_ffi.c`,
compiled for Android, iOS, Linux and Windows) only dispatched Argon2d (type 0) and
Argon2i (type 1) and ignored the requested version. For Argon2id (type 2, the default of
SubRosa, KeePassXC 2.7+ and KeePassDX) it returned the content of an uninitialised buffer,
so a vault saved with the native library on a real device could not be opened by any other
KeePass client, nor by SubRosa with the pure Dart implementation.

The Dart side of the plugin (`argon2_ffi_base`) is unchanged and still comes from pub.dev.
The plugin name and the native library name (`libargon2_ffi.so`, `argon2_ffi_plugin`) are
unchanged too, so that `argon2_ffi_base` keeps loading it.

## Removed files

- `example/` (demo application)
- `argon2_ffi.iml` (IDE file)
- `test/argon2_ffi_test.dart` (empty placeholder test)

## Patches

1. `ios/Classes/argon2_ffi.c` and its macOS copy `macos/Classes/argon2_ffi.c`:
   `hp_argon2_hash` calls `argon2_hash` of the reference implementation with the
   requested type and version instead of the `if (type == 0) ... else if (type == 1) ...`
   dispatch. The return code is checked: on any error (unknown type, bad parameters,
   allocation failure) the buffer is freed and `NULL` is returned, so that the Dart side
   (`toDartString()` of `package:ffi`) raises an exception instead of using garbage.
   The debug prints are kept as they were (they are compiled out).
2. `pubspec.yaml`: `publish_to: none`, version `1.0.0+2-subrosa.1` (`1.0.0+2-subrosa.2` since
   the patches 3 to 5 below).
3. `ios/Classes/argon2_ffi.c`: the commented-out Android variant of the `PRINT_DEBUG` macro
   was a `//` comment ending with a backslash. GCC's `-Wall -Werror`, the flags that the
   Flutter Linux build applies to every plugin, rejects it as a multi-line comment (clang
   tolerates it because the next line is a comment too). It is now a block comment, with
   no change to the compiled code. The macOS copy is not touched: it is an older variant
   of the file and macOS is out of the scope of SubRosa.
4. `linux/CMakeLists.txt`: `thread.c` runs the Argon2 lanes with pthreads. The plugin now
   links with `Threads::Threads` (`find_package(Threads REQUIRED)`): a no-op on glibc 2.34+,
   where pthread lives in libc, and `-lpthread` on older systems, so that the shared library
   never has an unresolved `pthread_create` when the application loads it. The Argon2
   sources are also listed once in a variable.
5. `windows/CMakeLists.txt`: the Argon2 C sources are third party code that is not meant to
   be edited. They are still compiled at `/W4`, but with `/WX-` (set as a source file
   property, which comes after the `/W4 /WX` of the target on the command line): a warning
   of a newer MSVC in these files no longer fails the build of the application. The C++
   glue of the plugin (`argon2_ffi_plugin.cpp`) keeps `/W4 /WX`. The suppressions already
   present upstream (`/wd4100 /wd4267 /wd4204 /wd4996`) are kept.

6. `ios/Classes/argon2_ffi.c` (audit of 2026-11-20): memory of the derived key. Upstream
   returned the base64 of every derived key in a `malloc`'d string that the Dart side
   (`argon2_ffi_base`, `toDartString()`) copies and never frees, and freed the raw key
   without erasing it.
   - The raw key lives on the stack and is erased with `secure_wipe_memory` (Argon2
     reference implementation) before returning, on success and on failure.
   - The base64 result is written into a thread-local buffer (`result_buffer`), erased at the
     start of the next call of the same thread: nothing leaks any more, and at most one
     result per thread stays in memory. The Dart side reads the string right after the call,
     on the same thread. A `hashlen` of 0 or above 64 bytes returns `NULL` (KeePass and the
     envelope of SubRosa derive 32 bytes).
   - The input key (the composite key of the vault) is erased after the derivation: the Dart
     side frees its native copy without erasing it.
   - `b64_encode` now allocates and calls `b64_encode_into`, which writes into a buffer of the
     caller; the encoding itself is unchanged.
   - Checked with a small C program comparing `hp_argon2_hash` with `argon2_hash` for Argon2d
     and Argon2id. The macOS copy is not touched (out of the scope of SubRosa, see patch 3).
   - The prebuilt `libargon2_ffi_plugin.so` of `packages/kdbx` (used by its tests only) was not
     rebuilt: it still has the upstream memory behaviour.

Defence in depth: independently of this patch, SubRosa only uses the native library after
a self-test comparing its Argon2d and Argon2id hashes with the pure Dart implementation
(`lib/data/services/kdbx/native_argon2_self_test.dart`); on a mismatch it falls back to
the Dart implementation.

7. `android/build.gradle`: the Android build asks for CMake `3.22.1`, the version that the
   Android Gradle plugin installs by default, instead of `3.10.2`. The Android Gradle plugin
   requires the exact version it is given, and a CI runner no longer has 3.10.2, so
   the build failed with `[CXX1300] CMake '3.10.2' was not found in SDK, PATH, or by
   cmake.dir property`. The upstream comment about the CMake of F-Droid (3.7) is removed: it
   no longer applies. `CMakeLists.txt` (`cmake_minimum_required(VERSION 3.4.1)`) is
   unchanged and accepted by CMake 3.22.
8. `android/build.gradle`: the native library is compiled with the NDK of the application
   (`flutter.ndkVersion`, read from the `:app` project, which the root project of SubRosa
   evaluates before the plugins), instead of the NDK `27.0.12077973` of upstream. The CI and
   the F-Droid recipe (`fdroid/fr.subrosa.app.yml`, `ndk:`) install this single NDK: with
   upstream's own NDK, the build needed a second one, missing on the F-Droid build server,
   and the library of the release would not match the one described by the recipe.
   `-Ddesign.codeux.ndkVersion=...` still overrides it, as upstream; `27.0.12077973` remains
   the fallback when the plugin is built on its own, outside of an application.
9. `android/build.gradle`: Java 17 bytecode (`compileOptions` and the Kotlin `jvmTarget`),
   compiled by the JDK that runs Gradle, like the application and the other plugins, instead
   of upstream's `kotlin { jvmToolchain(17) }`. A toolchain makes Gradle look for a JDK 17
   installed on the machine: the image of the F-Droid build server, where the CI builds the
   release, has another JDK, and Gradle may not download one, so the build failed with
   `Cannot find a Java installation on your machine ... matching: {languageVersion=17 ...}`.

## Upgrading

Download the new upstream version, apply the patches above again (unless upstream has
fixed `hp_argon2_hash`), keep `ios/Classes/` and `macos/Classes/` in sync, rebuild the
native library and check it against the pure Dart implementation for Argon2d and Argon2id
(the tests of `lib/data/services/kdbx/` and of `packages/kdbx` exercise both), then run
the tests of SubRosa.
