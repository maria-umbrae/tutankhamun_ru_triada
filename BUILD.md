# Building tutankhamun

## Linux

A 64-bit Linux system with GCC 9+ or Clang 10+, CMake 3.22 or newer, Ninja (or make), Git and the development headers for the libraries SDL builds against, so that the game can use them at run time (SDL loads them when it starts; they are not linked).

On Debian and Ubuntu, install the required dependencies:

```bash
sudo apt install build-essential cmake ninja-build git wget libgl1-mesa-dev libx11-dev libxext-dev libxrandr-dev \
    libxcursor-dev libxi-dev libxss-dev libxfixes-dev libwayland-dev libxkbcommon-dev wayland-protocols \
    libdecor-0-dev libasound2-dev libpulse-dev libdbus-1-dev libudev-dev
```

`update-workspace-linux.sh [Debug|Release]` configures the `linux-dev` or `linux-release` preset (with `compile_commands.json`). Then build the Release version:

```bash
cmake --build --preset linux-release
```

This writes `out/build/linux-release/bin/tutankhamun` with `config/` beside it.

SDL2 and SDL2_mixer are built and linked statically, as on Windows, and the C++ run time of the Bink decoder is also linked statically. The program therefore needs only the C library.

`cmake --install <build dir> --prefix <dir>` writes an installed tree containing `bin/tutankhamun`, the configuration files in `share/tutankhamun/config`, the desktop entry, the icons and the AppStream metadata.

### The AppImage

```bash
packaging/linux/build_appimage.sh [build dir]
```

Builds Release in `build/appimage` (or the specified folder), installs it into an AppDir and packs it with linuxdeploy (downloaded on the first run; `LINUXDEPLOY=<path>` can be used to specify an existing copy) into `Tutankhamun-x86_64.AppImage`.

The AppImage requires a glibc version at least as new as the one it was built against. Build it on the oldest distribution it should support. The CI (`.github/workflows/tutankhamun_linux.yml`) builds on Ubuntu 22.04 (glibc 2.34).

## FreeBSD

Install the required build tools and SDL2 libraries:

```sh
pkg install cmake ninja git wget sdl2 sdl2_mixer
```

Run `pkg install` as root, or use `sudo` if it is configured.

Clone the repository:

```sh
git clone https://github.com/maria-umbrae/tutankhamun_ru_triada.git
cd tutankhamun_ru_triada
```

Configure and build the game using CMake and Ninja:

```sh
mkdir build
cd build
cmake -G Ninja -DCMAKE_EXE_LINKER_FLAGS="-lexecinfo -lusbhid" ..
ninja
```

## Windows

### What you need

- Windows 10 or 11.
- Visual Studio 2022 with the "Desktop development with C++" workload (MSVC x86 tools and the Windows SDK).
- CMake 3.22 or newer (the one included with Visual Studio is sufficient) and Git on `PATH`. The first configuration of a build folder fetches SDL2 2.32.10 and SDL2_mixer 2.8.0 from GitHub and builds them as static libraries.
- Ninja, only for the Ninja presets.

The Windows presets build a 32-bit program (Win32) or, with `-x64` in their name, a 64-bit one (x64). Linux builds are 64-bit (see [Linux](#linux)).

### build.bat

```bat
build.bat [release|debug] [vs|ninja] [x86|x64]
```

Configures and builds one preset (default: `release vs x86`; `x64` builds the 64-bit program), installs the game folder (`tutankhamun.exe` and `config\`) into `out\install\<preset>` and prints both paths.

With `ninja`, it sets up the `vcvars32` environment itself. `TUTANKHAMUN_JOBS` limits the number of parallel jobs.

`update-workspace.bat [Debug|Release] [x86|x64]` configures the Visual Studio preset and opens its solution.

### Presets

| Configuration | Visual Studio 2022 (Win32) | Visual Studio 2022 (x64) | Ninja (vcvars32 environment) | Ninja (vcvars64 environment) | Linux (Ninja) |
|---|---|---|---|---|---|
| Debug | `win-msvc-dev-vs2022` | `win-msvc-dev-x64-vs2022` | `win-msvc-dev-ninja` | `win-msvc-dev-x64-ninja` | `linux-dev` |
| Release | `win-msvc-release-vs2022` | `win-msvc-release-x64-vs2022` | `win-msvc-release-ninja` | `win-msvc-release-x64-ninja` | `linux-release` |

For example:

```bash
cmake --preset win-msvc-release-vs2022
cmake --build --preset win-msvc-release-vs2022
```

### Plain CMake

Alternatively, configure and build without using the presets:

```bat
cmake -S . -B build -G "Visual Studio 17 2022" -A Win32
cmake --build build --config Release
```

The program is written to `build\bin\Release\tutankhamun.exe`, with `config\` beside it (copied on every build).

`cmake --install build --config Release --prefix <folder>` installs only those two.

SDL2, SDL2_mixer and the C run time are linked statically, so no DLLs need to be copied.

| CMake option | Default | Effect |
|---|---|---|
| `TUTANKHAMUN_SDL_LIBS_DIR` | `<build folder>\libs` | Where the static SDL2 and SDL2_mixer libraries are built and installed. An existing folder containing these libraries is used as it is, allowing build folders to share the same libraries. |

To build offline, use `-DFETCHCONTENT_SOURCE_DIR_SDL2=<dir>` and `-DFETCHCONTENT_SOURCE_DIR_SDL2_MIXER=<dir>` to specify SDL source folders you already have.

## The browser

Requires the Emscripten SDK (4.0.1, as used by the CI) and Ninja.

In the Emscripten environment (`emsdk_env.sh`, or `emsdk_env.ps1` on Windows), run:

```bash
emcmake cmake -S . -B out/build/web -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build out/build/web
```

This writes `out/build/web/bin/tutankhamun.html` together with its `.js` and `.wasm` files.

SDL2 and SDL2_mixer are Emscripten's own ports. The configuration files are built into the program, and Discord presence is not available.

Serve the folder over HTTP (a `file://` page cannot load the `.wasm` file). For example:

```bash
python -m http.server -d out/build/web/bin
```

Then open `tutankhamun.html`.

The page (`res/web/shell.html`) asks once for the folder containing the player's own game files. These files are copied into the browser's IndexedDB. Save files and `tutankhamun.ini` are written back there while the game runs.

The CI (`.github/workflows/tutankhamun_web.yml`) puts `web_build.zip` (`index.html`, `.js` and `.wasm`) in the `nightly` release and publishes the page on the repository's GitHub Pages, in `play/`.

## Checking the configs

`tutankhamun --check-configs config` loads every file in the `config` folder and compares it with the tables built into the program. It exits with code 0 when all files are identical.

`tutankhamun --export-configs <dir>` writes a fresh set of configuration files.
