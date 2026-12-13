# Tutankhamun on FreeBSD

[← README](../README.md)

## Running

After building the game, copy the configuration files into your user configuration directory:

```sh
mkdir -p ~/.config/tutankhamun
cp -R config ~/.config/tutankhamun/
```

This creates `~/.config/tutankhamun/config/`. The game uses these configuration files in preference to the ones distributed alongside the executable.

Copy the compiled executable into the directory containing your Pharaoh + Cleopatra game data:

```sh
cp build/bin/tutankhamun "/path/to/game/tutankhamun"
```

The game directory must contain the original Pharaoh + Cleopatra data, including the `Data/` directory, `campaign.txt`, `Pharaoh_Text.eng`, `Pharaoh_MM.eng` and at least one of the Cleopatra expansion files (`Data/Expansion.sg3` or `Data/SprMain2.sg3`).

Run the game from that directory:

```sh
cd "/path/to/game"
./tutankhamun
```

The executable looks for the game data in its own directory and the current working directory. You can also specify the game directory and save file using command-line arguments (see [the command line](command-line.md)).

The game data are not included in this repository. You must obtain them from an installed copy of Pharaoh + Cleopatra.

## Building

Install the required build tools and SDL2 libraries:

```sh
pkg install cmake ninja git wget sdl2 sdl2_mixer
```

Run `pkg install` as root, or use `sudo` if it is installed and configured.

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

The executable is written to `build/bin/tutankhamun` and the `config/` directory is copied alongside it automatically.

### Tested configuration

The FreeBSD build has been tested on **FreeBSD 15.1** with the following tools and libraries:

- CMake 3.31.12
- Ninja 1.13.2,4
- SDL2 2.32.10_3
- SDL2_mixer 2.8.2
