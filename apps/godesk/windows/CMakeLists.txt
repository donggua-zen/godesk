# SPDX-License-Identifier: GPL-3.0-only
# Based on OpenRemote original portions. Copyright (c) 2026 pepedd864. Modified for GoDesk 2026-12-30.
# See LICENSE and NOTICE (GPLv3 section 7(b) attribution). No warranty.
# Third-party materials retain their own licenses. See THIRD_PARTY.md.

# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(godesk_app LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "GoDesk")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd4100)
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# VS 2026 (MSVC 14.52) turns the C++/WinRT <experimental/coroutine> deprecation
# into a hard error; webview_windows still builds with /await. Silence STL1011.
add_compile_definitions(_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
  set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)
endif()

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# LGPL 2.1+ FFmpeg DLLs (avcodec-62.dll, avutil-60.dll) + licenses/ built via
# scripts/build-windows-ffmpeg.sh, loaded dynamically at runtime for Intel QSV
# and hardware encoder fallback. Builds without the SDK use
# direct vendor SDKs or Media Foundation.
if(DEFINED ENV{GODESK_FFMPEG_SDK_DIR} AND NOT "$ENV{GODESK_FFMPEG_SDK_DIR}" STREQUAL "")
  file(TO_CMAKE_PATH "$ENV{GODESK_FFMPEG_SDK_DIR}" GODESK_FFMPEG_SDK)
  if(NOT EXISTS "${GODESK_FFMPEG_SDK}/bin/avcodec-62.dll" OR
     NOT EXISTS "${GODESK_FFMPEG_SDK}/bin/avutil-60.dll" OR
     NOT EXISTS "${GODESK_FFMPEG_SDK}/licenses/COPYING.LGPLv2.1")
    message(FATAL_ERROR "GODESK_FFMPEG_SDK_DIR is incomplete: ${GODESK_FFMPEG_SDK}")
  endif()
  install(FILES "${GODESK_FFMPEG_SDK}/bin/avcodec-62.dll"
    "${GODESK_FFMPEG_SDK}/bin/avutil-60.dll"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/ffmpeg" COMPONENT Runtime)
  install(DIRECTORY "${GODESK_FFMPEG_SDK}/licenses"
    DESTINATION "${CMAKE_INSTALL_PREFIX}/ffmpeg" COMPONENT Runtime)
endif()

# The Go `godesk` helper (WebRTC transport for remote sessions), built with
# `GOOS=windows go build -o .build/godesk-windows.exe ./cmd/godesk` at the
# repository root, or named by GODESK_HELPER_EXE.
set(GODESK_HELPER "$ENV{GODESK_HELPER_EXE}")
if(NOT GODESK_HELPER)
  set(GODESK_HELPER "${CMAKE_CURRENT_SOURCE_DIR}/../../../.build/godesk-windows.exe")
endif()
if(EXISTS "${GODESK_HELPER}")
  install(FILES "${GODESK_HELPER}" DESTINATION "${CMAKE_INSTALL_PREFIX}" RENAME "godesk-agent.exe"
    COMPONENT Runtime)
else()
  message(WARNING "godesk helper not found at ${GODESK_HELPER}: remote sessions will be unavailable")
endif()

# The virtual display driver, installed from Settings (`godesk service
# vdd-install` reads vdd\MttVDD.inf next to it).
set(GODESK_VDD_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../packages/godesk_native/windows/vdd")
install(FILES "${GODESK_VDD_DIR}/MttVDD.inf" "${GODESK_VDD_DIR}/mttvdd.cat" "${GODESK_VDD_DIR}/MttVDD.dll"
  "${GODESK_VDD_DIR}/LICENSE.txt" DESTINATION "${CMAKE_INSTALL_PREFIX}/vdd" COMPONENT Runtime)

# The signed ViGEmBus installer for the virtual controller (`godesk service
# gamepad-install`), downloaded once and checked. GODESK_VIGEMBUS_EXE names a
# local copy for builds without network access.
set(GODESK_VIGEMBUS_NAME "ViGEmBus_1.22.0_x64_x86_arm64.exe")
set(GODESK_VIGEMBUS_SHA256 "89220a7865076b342892f98865f3499fb7c4cfd673159e89d352c360fd014c6a")
set(GODESK_VIGEMBUS "${CMAKE_BINARY_DIR}/vigembus/${GODESK_VIGEMBUS_NAME}")
if(DEFINED ENV{GODESK_VIGEMBUS_EXE} AND NOT "$ENV{GODESK_VIGEMBUS_EXE}" STREQUAL "")
  file(TO_CMAKE_PATH "$ENV{GODESK_VIGEMBUS_EXE}" GODESK_VIGEMBUS_SOURCE)
  configure_file("${GODESK_VIGEMBUS_SOURCE}" "${GODESK_VIGEMBUS}" COPYONLY)
  file(SHA256 "${GODESK_VIGEMBUS}" GODESK_VIGEMBUS_ACTUAL)
  if(NOT GODESK_VIGEMBUS_ACTUAL STREQUAL GODESK_VIGEMBUS_SHA256)
    message(FATAL_ERROR "GODESK_VIGEMBUS_EXE is not ViGEmBus 1.22.0")
  endif()
else()
  # Skips the download when the file is already there with this hash.
  file(DOWNLOAD "https://github.com/nefarius/ViGEmBus/releases/download/v1.22.0/${GODESK_VIGEMBUS_NAME}"
    "${GODESK_VIGEMBUS}" EXPECTED_HASH SHA256=${GODESK_VIGEMBUS_SHA256} TLS_VERIFY ON)
endif()
install(FILES "${GODESK_VIGEMBUS}"
  "${CMAKE_CURRENT_SOURCE_DIR}/../../../packages/godesk_native/windows/vigem/LICENSE-ViGEmBus.txt"
  DESTINATION "${CMAKE_INSTALL_PREFIX}/vigembus" COMPONENT Runtime)

# Copy the native assets provided by the hook/build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
