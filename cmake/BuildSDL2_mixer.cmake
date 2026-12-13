# Based on Akhenaten cmake/BuildSDL2_mixer.cmake
# (https://github.com/dalerank/Akhenaten, commit
# 3978bfeea6d4e3ce5cd02220636d3e5985197f1d, 2026-10-12; the file last changed there in cf7ac941, 2025-12-02;
# written by dalerank). Licence: GNU Affero General Public License v3.0 (LICENSES/AGPL-3.0.txt).
# The upstream file has no copyright line of its own (copyright: the Akhenaten authors).
# Local additions: codec selection (WAVE and MP3 through minimp3 only, every other codec off), the static MSVC
# runtime (CMAKE_MSVC_RUNTIME_LIBRARY), pass-through of the parent's generator / platform / toolset
# (SDL2_MIXER_GENERATOR*) and additional arguments passed as one value.
# Local fixes: check every configure/build/install/copy result, fail when required headers or libraries are missing,
# and normalise library names and paths for single- and multi-config generators.
#
# This file is used to build SDL2_mixer as a standalone project.
# It should be called from the main CMakeLists.txt with: cmake -P BuildSDL2_mixer.cmake
# Required variables: SDL2_MIXER_SOURCE_DIR, SDL2_MIXER_BUILD_DIR, SDL2_MIXER_INSTALL_DIR, SDL2_ROOT,
# SDL2_MIXER_ADDITIONAL_CMAKE_ARGS

# Check required inputs before creating directories or invoking CMake.
foreach(_required_var
        SDL2_MIXER_SOURCE_DIR
        SDL2_MIXER_BUILD_DIR
        SDL2_MIXER_INSTALL_DIR
        SDL2_ROOT)
    if(NOT DEFINED ${_required_var} OR "${${_required_var}}" STREQUAL "")
        message(FATAL_ERROR "SDL2_mixer: Required variable ${_required_var} is not set")
    endif()
endforeach()

if(NOT IS_DIRECTORY "${SDL2_MIXER_SOURCE_DIR}")
    message(FATAL_ERROR "SDL2_mixer: Source directory does not exist: ${SDL2_MIXER_SOURCE_DIR}")
endif()

if(NOT IS_DIRECTORY "${SDL2_ROOT}")
    message(FATAL_ERROR "SDL2_mixer: SDL2 root directory does not exist: ${SDL2_ROOT}")
endif()

# The parent passes additional arguments as one value, separated by | (TutankhamunBuildSDL.cmake).
if(DEFINED SDL2_MIXER_ADDITIONAL_CMAKE_ARGS AND NOT "${SDL2_MIXER_ADDITIONAL_CMAKE_ARGS}" STREQUAL "")
    string(REPLACE "|" ";" SDL2_MIXER_ADDITIONAL_CMAKE_ARGS "${SDL2_MIXER_ADDITIONAL_CMAKE_ARGS}")
else()
    set(SDL2_MIXER_ADDITIONAL_CMAKE_ARGS)
endif()

# Create build and install directories.
file(MAKE_DIRECTORY "${SDL2_MIXER_BUILD_DIR}")
file(MAKE_DIRECTORY "${SDL2_MIXER_INSTALL_DIR}")
file(MAKE_DIRECTORY "${SDL2_MIXER_INSTALL_DIR}/include")

# Run one command and stop immediately if it fails. Captured output is included in the fatal error so that
# compiler and linker diagnostics are not lost on platforms where the build is run by cmake -P.
function(_sdl2_mixer_check_result _step _result _stdout _stderr)
    if(NOT "${_result}" STREQUAL "0")
        message(FATAL_ERROR
            "SDL2_mixer: ${_step} failed (result: ${_result}).\n"
            "--- stdout ---\n${_stdout}\n"
            "--- stderr ---\n${_stderr}\n")
    endif()
endfunction()

# Copy the first existing candidate to the canonical destination. file(COPY_FILE) is available since CMake 3.21.
function(_sdl2_mixer_copy_first_existing _destination _description)
    set(_source "")
    foreach(_candidate IN LISTS ARGN)
        if(EXISTS "${_candidate}" AND NOT IS_DIRECTORY "${_candidate}")
            set(_source "${_candidate}")
            break()
        endif()
    endforeach()

    if(_source STREQUAL "")
        message(FATAL_ERROR
            "SDL2_mixer: ${_description} library was not found. Checked:\n  ${ARGN}")
    endif()

    file(COPY_FILE "${_source}" "${_destination}" RESULT _copy_result ONLY_IF_DIFFERENT)
    if(NOT "${_copy_result}" STREQUAL "0")
        message(FATAL_ERROR
            "SDL2_mixer: Could not copy ${_description} library from '${_source}' to '${_destination}': ${_copy_result}")
    endif()

    message(STATUS "SDL2_mixer: ${_description} library copied from ${_source} to ${_destination}")
endfunction()

set(SDL2_MIXER_CMAKE_ARGS
    "-DCMAKE_INSTALL_PREFIX=${SDL2_MIXER_INSTALL_DIR}"
    -DBUILD_SHARED_LIBS=OFF
    -DSDL2MIXER_SHARED=OFF
    -DSDL2MIXER_STATIC=ON
    -DSDL2MIXER_SAMPLES=OFF
    -DSDL2MIXER_VENDORED=ON
    # The game's audio is WAV and MP3 only (AUDIO: 645 .wav, 193 .mp3); MP3 through minimp3. Every other codec is
    # off: fewer third-party licences in the build and a smaller library.
    -DSDL2MIXER_WAVE=ON
    -DSDL2MIXER_MP3=ON
    -DSDL2MIXER_MP3_MINIMP3=ON
    -DSDL2MIXER_MP3_MPG123=OFF
    -DSDL2MIXER_FLAC=OFF
    -DSDL2MIXER_MOD=OFF
    -DSDL2MIXER_MIDI=OFF
    -DSDL2MIXER_OPUS=OFF
    -DSDL2MIXER_VORBIS=OFF
    -DSDL2MIXER_WAVPACK=OFF
    -DSDL2MIXER_GME=OFF
    -DSDL2MIXER_CMD=OFF
    -DSDL2_SHARED=OFF
    -DSDL2_STATIC=ON
    "-DSDL2_DIR=${SDL2_ROOT}/lib/cmake/SDL2"
    "-DSDL2_ROOT=${SDL2_ROOT}"
    "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>"
)

# Parent may pass generator/platform/toolset (needed for Win32 Visual Studio builds).
if(DEFINED SDL2_MIXER_GENERATOR AND NOT "${SDL2_MIXER_GENERATOR}" STREQUAL "")
    list(APPEND SDL2_MIXER_CMAKE_ARGS -G "${SDL2_MIXER_GENERATOR}")
endif()
if(DEFINED SDL2_MIXER_GENERATOR_PLATFORM AND NOT "${SDL2_MIXER_GENERATOR_PLATFORM}" STREQUAL "")
    list(APPEND SDL2_MIXER_CMAKE_ARGS -A "${SDL2_MIXER_GENERATOR_PLATFORM}")
endif()
if(DEFINED SDL2_MIXER_GENERATOR_TOOLSET AND NOT "${SDL2_MIXER_GENERATOR_TOOLSET}" STREQUAL "")
    list(APPEND SDL2_MIXER_CMAKE_ARGS -T "${SDL2_MIXER_GENERATOR_TOOLSET}")
endif()

message(STATUS "SDL2_mixer: Configuring...")
message(STATUS "SDL2_mixer: Main options: ${SDL2_MIXER_CMAKE_ARGS}")
message(STATUS "SDL2_mixer: Additional options: ${SDL2_MIXER_ADDITIONAL_CMAKE_ARGS}")
execute_process(
    COMMAND "${CMAKE_COMMAND}" ${SDL2_MIXER_CMAKE_ARGS} ${SDL2_MIXER_ADDITIONAL_CMAKE_ARGS}
            -S "${SDL2_MIXER_SOURCE_DIR}" -B "${SDL2_MIXER_BUILD_DIR}"
    WORKING_DIRECTORY "${SDL2_MIXER_BUILD_DIR}"
    RESULT_VARIABLE CONFIGURE_RESULT
    OUTPUT_VARIABLE CONFIGURE_OUTPUT
    ERROR_VARIABLE CONFIGURE_ERROR
)
_sdl2_mixer_check_result("configuration" "${CONFIGURE_RESULT}" "${CONFIGURE_OUTPUT}" "${CONFIGURE_ERROR}")

if(SDL2_MIXER_IS_MSVC)
    # Visual Studio is a multi-config generator: build and install both configurations.
    foreach(_config Debug Release)
        message(STATUS "SDL2_mixer: Building ${_config}...")
        execute_process(
            COMMAND "${CMAKE_COMMAND}" --build "${SDL2_MIXER_BUILD_DIR}" --config "${_config}" --parallel
            RESULT_VARIABLE BUILD_RESULT
            OUTPUT_VARIABLE BUILD_OUTPUT
            ERROR_VARIABLE BUILD_ERROR
        )
        _sdl2_mixer_check_result("${_config} build" "${BUILD_RESULT}" "${BUILD_OUTPUT}" "${BUILD_ERROR}")

        message(STATUS "SDL2_mixer: Installing ${_config}...")
        execute_process(
            COMMAND "${CMAKE_COMMAND}" --install "${SDL2_MIXER_BUILD_DIR}" --config "${_config}"
                    --prefix "${SDL2_MIXER_INSTALL_DIR}"
            RESULT_VARIABLE INSTALL_RESULT
            OUTPUT_VARIABLE INSTALL_OUTPUT
            ERROR_VARIABLE INSTALL_ERROR
        )
        _sdl2_mixer_check_result("${_config} installation" "${INSTALL_RESULT}" "${INSTALL_OUTPUT}" "${INSTALL_ERROR}")
    endforeach()

    # Normalise Visual Studio library names and locations for the parent project.
    # Remove old canonical files first, so a stale library cannot make verification pass after a failed build.
    file(REMOVE
        "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-static.lib"
        "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-staticd.lib")

    _sdl2_mixer_copy_first_existing(
        "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-static.lib"
        "Release"
        "${SDL2_MIXER_BUILD_DIR}/Release/SDL2_mixer-static.lib"
        "${SDL2_MIXER_BUILD_DIR}/Release/SDL2_mixer.lib"
        "${SDL2_MIXER_INSTALL_DIR}/lib/SDL2_mixer-static.lib"
        "${SDL2_MIXER_INSTALL_DIR}/lib/SDL2_mixer.lib"
    )

    _sdl2_mixer_copy_first_existing(
        "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-staticd.lib"
        "Debug"
        "${SDL2_MIXER_BUILD_DIR}/Debug/SDL2_mixer-staticd.lib"
        "${SDL2_MIXER_BUILD_DIR}/Debug/SDL2_mixer-static.lib"
        "${SDL2_MIXER_BUILD_DIR}/Debug/SDL2_mixer.lib"
        "${SDL2_MIXER_INSTALL_DIR}/lib/SDL2_mixer-staticd.lib"
        "${SDL2_MIXER_INSTALL_DIR}/lib/SDL2_mixer-static.lib"
        "${SDL2_MIXER_INSTALL_DIR}/lib/SDL2_mixer.lib"
    )
else()
    message(STATUS "SDL2_mixer: Building...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --build "${SDL2_MIXER_BUILD_DIR}" --parallel
        RESULT_VARIABLE BUILD_RESULT
        OUTPUT_VARIABLE BUILD_OUTPUT
        ERROR_VARIABLE BUILD_ERROR
    )
    _sdl2_mixer_check_result("build" "${BUILD_RESULT}" "${BUILD_OUTPUT}" "${BUILD_ERROR}")

    message(STATUS "SDL2_mixer: Installing...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --install "${SDL2_MIXER_BUILD_DIR}" --prefix "${SDL2_MIXER_INSTALL_DIR}"
        RESULT_VARIABLE INSTALL_RESULT
        OUTPUT_VARIABLE INSTALL_OUTPUT
        ERROR_VARIABLE INSTALL_ERROR
    )
    _sdl2_mixer_check_result("installation" "${INSTALL_RESULT}" "${INSTALL_OUTPUT}" "${INSTALL_ERROR}")

    # SDL2_mixer may use different library names and install locations on Unix-like systems.
    # Normalise the result to the filename expected by the parent project.
    set(SDL2_MIXER_LIB_CANDIDATES
        "${SDL2_MIXER_INSTALL_DIR}/lib/libSDL2_mixer.a"
        "${SDL2_MIXER_INSTALL_DIR}/lib/libSDL2_mixer-static.a"
        "${SDL2_MIXER_INSTALL_DIR}/lib64/libSDL2_mixer.a"
        "${SDL2_MIXER_INSTALL_DIR}/lib64/libSDL2_mixer-static.a"
        "${SDL2_MIXER_BUILD_DIR}/libSDL2_mixer.a"
        "${SDL2_MIXER_BUILD_DIR}/libSDL2_mixer-static.a"
        "${SDL2_MIXER_BUILD_DIR}/SDL2_mixer/libSDL2_mixer.a"
        "${SDL2_MIXER_BUILD_DIR}/SDL2_mixer/libSDL2_mixer-static.a"
    )

    file(REMOVE "${SDL2_MIXER_INSTALL_DIR}/libSDL2_mixer-static.a")
    _sdl2_mixer_copy_first_existing(
        "${SDL2_MIXER_INSTALL_DIR}/libSDL2_mixer-static.a"
        "static"
        ${SDL2_MIXER_LIB_CANDIDATES}
    )
endif()

# Verify header installation. CMake normally installs the public headers; copy them from the source tree only
# as a fallback for SDL2_mixer versions or platform configurations that omit them from the install step.
if(NOT EXISTS "${SDL2_MIXER_INSTALL_DIR}/include/SDL2/SDL_mixer.h"
   AND NOT EXISTS "${SDL2_MIXER_INSTALL_DIR}/include/SDL_mixer.h")
    if(EXISTS "${SDL2_MIXER_SOURCE_DIR}/include/SDL2/SDL_mixer.h")
        file(COPY "${SDL2_MIXER_SOURCE_DIR}/include/SDL2" DESTINATION "${SDL2_MIXER_INSTALL_DIR}/include")
        message(STATUS "SDL2_mixer: Copied headers from ${SDL2_MIXER_SOURCE_DIR}/include/SDL2")
    elseif(EXISTS "${SDL2_MIXER_SOURCE_DIR}/include/SDL_mixer.h")
        file(COPY "${SDL2_MIXER_SOURCE_DIR}/include" DESTINATION "${SDL2_MIXER_INSTALL_DIR}")
        message(STATUS "SDL2_mixer: Copied headers from ${SDL2_MIXER_SOURCE_DIR}/include")
    else()
        message(FATAL_ERROR
            "SDL2_mixer: Public headers were not found in the install tree or source directory.\n"
            "Expected SDL_mixer.h under '${SDL2_MIXER_INSTALL_DIR}/include' or '${SDL2_MIXER_SOURCE_DIR}/include'.")
    endif()
endif()

if(EXISTS "${SDL2_MIXER_INSTALL_DIR}/include/SDL2/SDL_mixer.h")
    message(STATUS "SDL2_mixer: Headers verified at ${SDL2_MIXER_INSTALL_DIR}/include/SDL2/SDL_mixer.h")
elseif(EXISTS "${SDL2_MIXER_INSTALL_DIR}/include/SDL_mixer.h")
    message(STATUS "SDL2_mixer: Headers verified at ${SDL2_MIXER_INSTALL_DIR}/include/SDL_mixer.h")
else()
    message(FATAL_ERROR "SDL2_mixer: Header verification failed; SDL_mixer.h is missing from ${SDL2_MIXER_INSTALL_DIR}/include")
endif()

# Final verification: fail here rather than letting the main build generate a Ninja rule for a missing library.
if(SDL2_MIXER_IS_MSVC)
    if(NOT EXISTS "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-static.lib")
        message(FATAL_ERROR "SDL2_mixer: Release library is missing: ${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-static.lib")
    endif()
    if(NOT EXISTS "${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-staticd.lib")
        message(FATAL_ERROR "SDL2_mixer: Debug library is missing: ${SDL2_MIXER_INSTALL_DIR}/SDL2_mixer-staticd.lib")
    endif()
else()
    if(NOT EXISTS "${SDL2_MIXER_INSTALL_DIR}/libSDL2_mixer-static.a")
        message(FATAL_ERROR "SDL2_mixer: Static library is missing: ${SDL2_MIXER_INSTALL_DIR}/libSDL2_mixer-static.a")
    endif()
endif()

message(STATUS "SDL2_mixer: Build and installation completed successfully")
