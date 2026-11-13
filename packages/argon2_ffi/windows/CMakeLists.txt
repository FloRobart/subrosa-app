cmake_minimum_required(VERSION 3.15)
set(PROJECT_NAME "argon2_ffi")
project(${PROJECT_NAME} LANGUAGES C CXX)

set(PLUGIN_NAME "${PROJECT_NAME}_plugin")

# Reference implementation of Argon2 (C) and its glue, shared with the Android, iOS and
# Linux builds. Every file includes its headers relative to its own folder.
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
  "${PLUGIN_NAME}.cpp"
  ${ARGON2_SOURCES}
)
apply_standard_settings(${PLUGIN_NAME})
set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)
target_compile_options(${PLUGIN_NAME} PRIVATE /W4 /WX /wd"4100" /wd"4267" /wd"4204" /wd"4996")

# SubRosa: the Argon2 C sources are third party code that is not meant to be edited. They
# are still compiled at /W4, but their warnings are not errors: /WX- is set on the source
# files, so it comes after the /WX of the target on the command line and wins. A warning
# of a newer MSVC in these files must never break the build of the application. The C++
# glue of the plugin keeps /W4 /WX.
set_source_files_properties(${ARGON2_SOURCES} PROPERTIES COMPILE_OPTIONS "/WX-")

target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter flutter_wrapper_plugin)

# List of absolute paths to libraries that should be bundled with the plugin
set(argon2_ffi_bundled_libraries
  ""
  PARENT_SCOPE
)
