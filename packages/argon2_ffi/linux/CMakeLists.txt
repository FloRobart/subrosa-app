cmake_minimum_required(VERSION 3.10)
set(PROJECT_NAME "argon2_ffi")
project(${PROJECT_NAME} LANGUAGES C CXX)

set(PLUGIN_NAME "${PROJECT_NAME}_plugin")

# Reference implementation of Argon2 (C) and its glue, shared with the Android, iOS and
# Windows builds. Every file includes its headers relative to its own folder.
set(ARGON2_SOURCES
  ../ios/Classes/argon2_ffi.c

  ../ios/Classes/argon2src/argon2.c
  ../ios/Classes/argon2src/core.c
  ../ios/Classes/argon2src/encoding.c
  ../ios/Classes/argon2src/genkat.c
  ../ios/Classes/argon2src/ref.c
  ../ios/Classes/argon2src/thread.c
  ../ios/Classes/argon2src/blake2/blake2b.c
)

add_library(${PLUGIN_NAME} SHARED
  "${PLUGIN_NAME}.cc"
  ${ARGON2_SOURCES}
)
apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter)
target_link_libraries(${PLUGIN_NAME} PRIVATE PkgConfig::GTK)

# SubRosa: thread.c runs the Argon2 lanes with pthreads. Recent glibc (2.34+) keeps
# pthread inside libc, older ones need libpthread: Threads::Threads picks whatever the
# system has, so that the library never has an unresolved pthread_create at load time.
find_package(Threads REQUIRED)
target_link_libraries(${PLUGIN_NAME} PRIVATE Threads::Threads)

# List of absolute paths to libraries that should be bundled with the plugin
set(argon2_ffi_bundled_libraries
  ""
  PARENT_SCOPE
)
