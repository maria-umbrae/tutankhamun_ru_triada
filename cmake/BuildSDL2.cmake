# Based on Akhenaten cmake/BuildSDL2.cmake (https://github.com/dalerank/Akhenaten, commit
# 3978bfeea6d4e3ce5cd02220636d3e5985197f1d, 2026-10-12; the file last changed there in cf7ac941, 2025-12-02;
# written by dalerank). Licence: GNU Affero General Public License v3.0 (LICENSES/AGPL-3.0.txt).
# The upstream file has no copyright line of its own (copyright: the Akhenaten authors).
# Copied with additions here: the static MSVC runtime (SDL_FORCE_STATIC_VCRT, CMAKE_MSVC_RUNTIME_LIBRARY), the
# pass-through of the parent's generator / platform / toolset (SDL2_GENERATOR*) and the additional arguments passed
# as one value. The rest is unchanged.

# This file is used to build SDL2 as a standalone project.
# It should be called from the main CMakeLists.txt with: cmake -P BuildSDL2.cmake
# Required variables: SDL2_SOURCE_DIR, SDL2_BUILD_DIR, SDL2_INSTALL_DIR,
# SDL2_ADDITIONAL_CMAKE_ARGS, SDL2_IS_MSVC

# Validate the paths before creating directories or invoking nested CMake.
foreach(_required_var SDL2_SOURCE_DIR SDL2_BUILD_DIR SDL2_INSTALL_DIR)
    if(NOT DEFINED ${_required_var} OR "${${_required_var}}" STREQUAL "")
        message(FATAL_ERROR "SDL2: Required variable ${_required_var} is not set")
    endif()
endforeach()

if(NOT EXISTS "${SDL2_SOURCE_DIR}/CMakeLists.txt")
    message(FATAL_ERROR
        "SDL2: Source directory does not contain CMakeLists.txt: ${SDL2_SOURCE_DIR}"
    )
endif()

# The parent passes additional arguments as one value, separated by | (TutankhamunBuildSDL.cmake).
if(DEFINED SDL2_ADDITIONAL_CMAKE_ARGS AND NOT "${SDL2_ADDITIONAL_CMAKE_ARGS}" STREQUAL "")
    string(REPLACE "|" ";" SDL2_ADDITIONAL_CMAKE_ARGS "${SDL2_ADDITIONAL_CMAKE_ARGS}")
else()
    set(SDL2_ADDITIONAL_CMAKE_ARGS)
endif()

# Create build and install directories. Quote paths because Haiku and other systems may use paths with spaces.
file(MAKE_DIRECTORY "${SDL2_BUILD_DIR}")
file(MAKE_DIRECTORY "${SDL2_INSTALL_DIR}")
file(MAKE_DIRECTORY "${SDL2_INSTALL_DIR}/include")

set(SDL2_CMAKE_ARGS
    "-DCMAKE_INSTALL_PREFIX=${SDL2_INSTALL_DIR}"
    -DSDL_SHARED=OFF
    -DSDL_STATIC=ON
    -DSDL_STATIC_PIC=ON
    -DSDL_TEST=OFF
    -DSDL_FORCE_STATIC_VCRT=ON
    # Match Tutankhamun's MultiThreaded CRT (the generator expression is evaluated by nested multi-config CMake).
    "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>"
)

# The parent may pass a generator/platform/toolset (needed for Win32 Visual Studio builds).
if(DEFINED SDL2_GENERATOR AND NOT "${SDL2_GENERATOR}" STREQUAL "")
    list(APPEND SDL2_CMAKE_ARGS -G "${SDL2_GENERATOR}")
endif()
if(DEFINED SDL2_GENERATOR_PLATFORM AND NOT "${SDL2_GENERATOR_PLATFORM}" STREQUAL "")
    list(APPEND SDL2_CMAKE_ARGS -A "${SDL2_GENERATOR_PLATFORM}")
endif()
if(DEFINED SDL2_GENERATOR_TOOLSET AND NOT "${SDL2_GENERATOR_TOOLSET}" STREQUAL "")
    list(APPEND SDL2_CMAKE_ARGS -T "${SDL2_GENERATOR_TOOLSET}")
endif()

message(STATUS "SDL2: Source directory: ${SDL2_SOURCE_DIR}")
message(STATUS "SDL2: Build directory: ${SDL2_BUILD_DIR}")
message(STATUS "SDL2: Install directory: ${SDL2_INSTALL_DIR}")
message(STATUS "SDL2: Additional CMake arguments: ${SDL2_ADDITIONAL_CMAKE_ARGS}")

if(SDL2_IS_MSVC)
    # Multi-config generator (Visual Studio): build and install both configurations.
    message(STATUS "SDL2: Configuring for MSVC...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" ${SDL2_CMAKE_ARGS} ${SDL2_ADDITIONAL_CMAKE_ARGS}
                -S "${SDL2_SOURCE_DIR}" -B "${SDL2_BUILD_DIR}"
        WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
        RESULT_VARIABLE CONFIGURE_RESULT
    )
    if(NOT "${CONFIGURE_RESULT}" STREQUAL "0")
        message(FATAL_ERROR "SDL2: Configuration failed (result: ${CONFIGURE_RESULT})")
    endif()

    foreach(_config Debug Release)
        string(TOUPPER "${_config}" _config_upper)

        message(STATUS "SDL2: Building ${_config}...")
        execute_process(
            COMMAND "${CMAKE_COMMAND}" --build "${SDL2_BUILD_DIR}" --config "${_config}" --parallel
            WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
            RESULT_VARIABLE BUILD_RESULT
        )
        if(NOT "${BUILD_RESULT}" STREQUAL "0")
            message(FATAL_ERROR "SDL2: ${_config} build failed (result: ${BUILD_RESULT})")
        endif()

        message(STATUS "SDL2: Installing ${_config}...")
        execute_process(
            COMMAND "${CMAKE_COMMAND}" --install "${SDL2_BUILD_DIR}" --config "${_config}" --prefix "${SDL2_INSTALL_DIR}"
            WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
            RESULT_VARIABLE INSTALL_RESULT
        )
        if(NOT "${INSTALL_RESULT}" STREQUAL "0")
            message(FATAL_ERROR "SDL2: ${_config} installation failed (result: ${INSTALL_RESULT})")
        endif()
    endforeach()

    # Locate and copy the configuration-specific static libraries to the names expected by the parent project.
    set(_SDL2_RELEASE_LIBRARY_CANDIDATES
        "${SDL2_BUILD_DIR}/Release/SDL2-static.lib"
        "${SDL2_BUILD_DIR}/Release/SDL2.lib"
        "${SDL2_BUILD_DIR}/SDL2-static.lib"
        "${SDL2_INSTALL_DIR}/SDL2-static.lib"
        "${SDL2_INSTALL_DIR}/lib/SDL2-static.lib"
    )
    set(_SDL2_DEBUG_LIBRARY_CANDIDATES
        "${SDL2_BUILD_DIR}/Debug/SDL2-staticd.lib"
        "${SDL2_BUILD_DIR}/Debug/SDL2-static.lib"
        "${SDL2_BUILD_DIR}/Debug/SDL2d.lib"
        "${SDL2_BUILD_DIR}/Debug/SDL2.lib"
        "${SDL2_INSTALL_DIR}/SDL2-staticd.lib"
        "${SDL2_INSTALL_DIR}/SDL2-static.lib"
        "${SDL2_INSTALL_DIR}/lib/SDL2-staticd.lib"
        "${SDL2_INSTALL_DIR}/lib/SDL2-static.lib"
    )

    set(_SDL2_RELEASE_FOUND FALSE)
    foreach(_candidate IN LISTS _SDL2_RELEASE_LIBRARY_CANDIDATES)
        if(EXISTS "${_candidate}")
            if(NOT "${_candidate}" STREQUAL "${SDL2_INSTALL_DIR}/SDL2-static.lib")
                file(COPY_FILE "${_candidate}" "${SDL2_INSTALL_DIR}/SDL2-static.lib" ONLY_IF_DIFFERENT)
            endif()
            set(_SDL2_RELEASE_FOUND TRUE)
            message(STATUS "SDL2: Release library: ${_candidate}")
            break()
        endif()
    endforeach()

    set(_SDL2_DEBUG_FOUND FALSE)
    foreach(_candidate IN LISTS _SDL2_DEBUG_LIBRARY_CANDIDATES)
        if(EXISTS "${_candidate}")
            if(NOT "${_candidate}" STREQUAL "${SDL2_INSTALL_DIR}/SDL2-staticd.lib")
                file(COPY_FILE "${_candidate}" "${SDL2_INSTALL_DIR}/SDL2-staticd.lib" ONLY_IF_DIFFERENT)
            endif()
            set(_SDL2_DEBUG_FOUND TRUE)
            message(STATUS "SDL2: Debug library: ${_candidate}")
            break()
        endif()
    endforeach()

    if(NOT _SDL2_RELEASE_FOUND)
        message(FATAL_ERROR
            "SDL2: Release static library was not found. Checked build and install locations under:\n"
            "  ${SDL2_BUILD_DIR}\n  ${SDL2_INSTALL_DIR}"
        )
    endif()
    if(NOT _SDL2_DEBUG_FOUND)
        message(FATAL_ERROR
            "SDL2: Debug static library was not found. Checked build and install locations under:\n"
            "  ${SDL2_BUILD_DIR}\n  ${SDL2_INSTALL_DIR}"
        )
    endif()

    # SDL2main is optional for the game, but copy it when the SDL2 build provides it.
    set(_SDL2_MAIN_RELEASE_CANDIDATES
        "${SDL2_BUILD_DIR}/Release/SDL2main.lib"
        "${SDL2_BUILD_DIR}/SDL2main.lib"
        "${SDL2_INSTALL_DIR}/SDL2main.lib"
        "${SDL2_INSTALL_DIR}/lib/SDL2main.lib"
    )
    foreach(_candidate IN LISTS _SDL2_MAIN_RELEASE_CANDIDATES)
        if(EXISTS "${_candidate}")
            if(NOT "${_candidate}" STREQUAL "${SDL2_INSTALL_DIR}/SDL2main.lib")
                file(COPY_FILE "${_candidate}" "${SDL2_INSTALL_DIR}/SDL2main.lib" ONLY_IF_DIFFERENT)
            endif()
            break()
        endif()
    endforeach()

    set(_SDL2_MAIN_DEBUG_CANDIDATES
        "${SDL2_BUILD_DIR}/Debug/SDL2maind.lib"
        "${SDL2_BUILD_DIR}/Debug/SDL2main.lib"
        "${SDL2_BUILD_DIR}/SDL2maind.lib"
        "${SDL2_INSTALL_DIR}/SDL2maind.lib"
        "${SDL2_INSTALL_DIR}/lib/SDL2maind.lib"
    )
    foreach(_candidate IN LISTS _SDL2_MAIN_DEBUG_CANDIDATES)
        if(EXISTS "${_candidate}")
            if(NOT "${_candidate}" STREQUAL "${SDL2_INSTALL_DIR}/SDL2maind.lib")
                file(COPY_FILE "${_candidate}" "${SDL2_INSTALL_DIR}/SDL2maind.lib" ONLY_IF_DIFFERENT)
            endif()
            break()
        endif()
    endforeach()
else()
    # Single-config generators (Ninja/Makefiles and the native Haiku toolchain).
    message(STATUS "SDL2: Configuring for the current platform...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" ${SDL2_CMAKE_ARGS} ${SDL2_ADDITIONAL_CMAKE_ARGS}
                -S "${SDL2_SOURCE_DIR}" -B "${SDL2_BUILD_DIR}"
        WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
        RESULT_VARIABLE CONFIGURE_RESULT
    )
    if(NOT "${CONFIGURE_RESULT}" STREQUAL "0")
        message(FATAL_ERROR "SDL2: Configuration failed (result: ${CONFIGURE_RESULT})")
    endif()

    message(STATUS "SDL2: Building...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --build "${SDL2_BUILD_DIR}" --parallel
        WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
        RESULT_VARIABLE BUILD_RESULT
        OUTPUT_VARIABLE BUILD_OUTPUT
        ERROR_VARIABLE BUILD_ERROR
    )
    if(NOT "${BUILD_RESULT}" STREQUAL "0")
        message(FATAL_ERROR
            "SDL2: Build failed (result: ${BUILD_RESULT}).\n"
            "----- stdout -----\n${BUILD_OUTPUT}\n"
            "----- stderr -----\n${BUILD_ERROR}"
        )
    endif()

    message(STATUS "SDL2: Installing...")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --install "${SDL2_BUILD_DIR}" --prefix "${SDL2_INSTALL_DIR}"
        WORKING_DIRECTORY "${SDL2_BUILD_DIR}"
        RESULT_VARIABLE INSTALL_RESULT
    )
    if(NOT "${INSTALL_RESULT}" STREQUAL "0")
        message(FATAL_ERROR "SDL2: Installation failed (result: ${INSTALL_RESULT})")
    endif()

    # SDL2 2.32.x may install libSDL2.a or libSDL2-static.a, depending on platform/configuration.
    # The parent project uses the stable name libSDL2-static.a.
    set(_SDL2_LIBRARY_CANDIDATES
        "${SDL2_INSTALL_DIR}/libSDL2-static.a"
        "${SDL2_INSTALL_DIR}/lib/libSDL2-static.a"
        "${SDL2_INSTALL_DIR}/lib/libSDL2.a"
        "${SDL2_INSTALL_DIR}/lib64/libSDL2-static.a"
        "${SDL2_INSTALL_DIR}/lib64/libSDL2.a"
        "${SDL2_INSTALL_DIR}/libSDL2.a"
        "${SDL2_BUILD_DIR}/libSDL2-static.a"
        "${SDL2_BUILD_DIR}/libSDL2.a"
        "${SDL2_BUILD_DIR}/lib/libSDL2-static.a"
        "${SDL2_BUILD_DIR}/lib/libSDL2.a"
        "${SDL2_BUILD_DIR}/SDL2/libSDL2-static.a"
        "${SDL2_BUILD_DIR}/SDL2/libSDL2.a"
    )

    set(_SDL2_LIBRARY_SOURCE "")
    foreach(_candidate IN LISTS _SDL2_LIBRARY_CANDIDATES)
        if(EXISTS "${_candidate}")
            set(_SDL2_LIBRARY_SOURCE "${_candidate}")
            break()
        endif()
    endforeach()

    # Also search recursively: SDL's exact archive location differs between generators and platforms.
    if(_SDL2_LIBRARY_SOURCE STREQUAL "")
        file(GLOB_RECURSE _SDL2_INSTALL_ARCHIVES LIST_DIRECTORIES FALSE
            "${SDL2_INSTALL_DIR}/*.a"
        )
        foreach(_candidate IN LISTS _SDL2_INSTALL_ARCHIVES)
            get_filename_component(_name "${_candidate}" NAME)
            if(_name STREQUAL "libSDL2.a" OR _name STREQUAL "libSDL2-static.a")
                set(_SDL2_LIBRARY_SOURCE "${_candidate}")
                break()
            endif()
        endforeach()
    endif()

    if(_SDL2_LIBRARY_SOURCE STREQUAL "")
        file(GLOB_RECURSE _SDL2_BUILD_ARCHIVES LIST_DIRECTORIES FALSE
            "${SDL2_BUILD_DIR}/*.a"
        )
        foreach(_candidate IN LISTS _SDL2_BUILD_ARCHIVES)
            get_filename_component(_name "${_candidate}" NAME)
            if(_name STREQUAL "libSDL2.a" OR _name STREQUAL "libSDL2-static.a")
                set(_SDL2_LIBRARY_SOURCE "${_candidate}")
                break()
            endif()
        endforeach()
    endif()

    if(_SDL2_LIBRARY_SOURCE STREQUAL "")
        message(FATAL_ERROR
            "SDL2: Static library was not found after a successful build and installation.\n"
            "Searched the install directory: ${SDL2_INSTALL_DIR}\n"
            "and the build directory: ${SDL2_BUILD_DIR}\n"
            "Expected libSDL2.a or libSDL2-static.a."
        )
    endif()

    set(SDL2_LIB_FINAL_PATH "${SDL2_INSTALL_DIR}/libSDL2-static.a")
    if(NOT "${_SDL2_LIBRARY_SOURCE}" STREQUAL "${SDL2_LIB_FINAL_PATH}")
        file(COPY_FILE "${_SDL2_LIBRARY_SOURCE}" "${SDL2_LIB_FINAL_PATH}" ONLY_IF_DIFFERENT)
    endif()
    message(STATUS "SDL2: Static library ready: ${SDL2_LIB_FINAL_PATH} (source: ${_SDL2_LIBRARY_SOURCE})")
endif()

# Verify installed headers. SDL's install step normally supplies generated SDL_config.h as well.
set(_SDL2_HEADERS_FOUND FALSE)
if(EXISTS "${SDL2_INSTALL_DIR}/include/SDL2/SDL.h")
    set(_SDL2_HEADERS_FOUND TRUE)
    message(STATUS "SDL2: Headers found in ${SDL2_INSTALL_DIR}/include/SDL2")
elseif(EXISTS "${SDL2_INSTALL_DIR}/include/SDL.h")
    set(_SDL2_HEADERS_FOUND TRUE)
    message(STATUS "SDL2: Headers found in ${SDL2_INSTALL_DIR}/include")
endif()

# If installation did not provide the public headers, copy the source headers as a fallback.
if(NOT _SDL2_HEADERS_FOUND)
    if(EXISTS "${SDL2_SOURCE_DIR}/include/SDL2/SDL.h")
        file(COPY "${SDL2_SOURCE_DIR}/include/SDL2" DESTINATION "${SDL2_INSTALL_DIR}/include")
        message(STATUS "SDL2: Copied headers from ${SDL2_SOURCE_DIR}/include/SDL2")
    elseif(EXISTS "${SDL2_SOURCE_DIR}/include/SDL.h")
        file(COPY "${SDL2_SOURCE_DIR}/include" DESTINATION "${SDL2_INSTALL_DIR}")
        message(STATUS "SDL2: Copied headers from ${SDL2_SOURCE_DIR}/include")
    endif()
endif()

if(NOT EXISTS "${SDL2_INSTALL_DIR}/include/SDL2/SDL.h" AND
   NOT EXISTS "${SDL2_INSTALL_DIR}/include/SDL.h")
    message(FATAL_ERROR
        "SDL2: Header verification failed; SDL.h was not found in:\n"
        "  ${SDL2_INSTALL_DIR}/include/SDL2/SDL.h\n"
        "  ${SDL2_INSTALL_DIR}/include/SDL.h\n"
        "or in the SDL2 source include directory ${SDL2_SOURCE_DIR}/include"
    )
endif()

# Final verification: fail here rather than letting the parent Ninja build reference a missing archive.
if(SDL2_IS_MSVC)
    if(NOT EXISTS "${SDL2_INSTALL_DIR}/SDL2-static.lib")
        message(FATAL_ERROR "SDL2: Release library verification failed: ${SDL2_INSTALL_DIR}/SDL2-static.lib")
    endif()
    if(NOT EXISTS "${SDL2_INSTALL_DIR}/SDL2-staticd.lib")
        message(FATAL_ERROR "SDL2: Debug library verification failed: ${SDL2_INSTALL_DIR}/SDL2-staticd.lib")
    endif()
else()
    if(NOT EXISTS "${SDL2_INSTALL_DIR}/libSDL2-static.a")
        message(FATAL_ERROR "SDL2: Static library verification failed: ${SDL2_INSTALL_DIR}/libSDL2-static.a")
    endif()
endif()

message(STATUS "SDL2: Build and installation completed and verified successfully")
