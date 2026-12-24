# Build and port Horizon to TrimUI Smart Pro

This guide reproduces the Linux AArch64 port on an x86-64 computer and installs it on a TrimUI Smart Pro (TG5040) running CrossMix. The game uses the console's PowerVR EGL/GLES driver. Build and resource preparation happen on the computer. The port runs locally on the console.

## 1. Set up the build computer

Use Ubuntu on x86-64 Linux or Ubuntu in WSL2. On Windows, install WSL2 with `wsl --install -d Ubuntu` in elevated PowerShell, then open Ubuntu and finish setting up your Linux account. The Python interface uses Tk on Linux and WSLg on Windows. Use the terminal commands below on a machine without a graphical session. [Install WSL](https://learn.microsoft.com/windows/wsl/install) · [Run Linux GUI apps on WSL](https://learn.microsoft.com/windows/wsl/tutorials/gui-apps)

In Ubuntu, install the host tools:

~~~bash
sudo apt update
sudo apt install build-essential curl ca-certificates git pkg-config cmake \
  binutils-aarch64-linux-gnu python3 python3-tk xdg-utils xz-utils unzip zip \
  libasound2-dev libudev-dev
# Optional ARM64 smoke-test runtime
sudo apt install qemu-user libc6-dev-arm64-cross
~~~

Install an x86-64 Linux Java 25 JDK for resource preparation. Run `java -version` to confirm it. If it is installed alongside another JDK, pass `--java-home /path/to/jdk-25` during resource preparation.

## 2. Get the source

From Ubuntu, clone the project. Use the release tag to reproduce the published build. You can also extract the builder ZIP from the release and open its top-level folder in Ubuntu to start at step 3.

~~~bash
git clone https://github.com/JoaoAugustoMantovani/horizon-trimui-smart-pro.git
cd horizon-trimui-smart-pro
git switch --detach v0.1.0
~~~

Keep the build cache, which includes several gigabytes of Rust build files, on the Linux filesystem. `HORIZON_BUILD_DIR` overrides its default at `~/.cache/horizon-trimui-smart-pro`. Under WSL, the repository can live in Ubuntu's home directory or under `/mnt/c`.

## 3. Build and package

Start the Python interface from the checkout:

~~~bash
python3 port_builder.py
~~~

Choose **Build and package** and follow the output panel. It runs the same shell scripts as the terminal workflow:

~~~bash
bash scripts/build.sh
bash scripts/verify.sh
bash scripts/package.sh game
bash scripts/package.sh probe
~~~

The game package also runs verification. The ARM64 executable is `build/horizon-official`; the ZIPs, source archive and checksums go into `dist/`. Check `logs/build.log` if Cargo fails. On a build computer low on RAM, retry with `CARGO_BUILD_JOBS=2 bash scripts/build.sh`.

### How the port is assembled

1. `scripts/toolchain.sh` checks out the pinned Horizon R36H revision and installs Rust 1.97.0, Zig 0.14.1, and an ARM64 sysroot. `scripts/build.sh` uses the fork's locked dependencies and targets Cortex-A53 AArch64 with glibc 2.33.
2. `patches/0001-powervr-framebuffer.patch` adapts the R36H presentation path to the TrimUI's EGL framebuffer and OpenGL ES libraries. It connects evdev controls to menus and gameplay through the fork's input path.
3. `port/run.sh` selects the firmware's graphics libraries, starts the game, and captures memory and startup diagnostics. The files under `port/defaults/` and `port/low-memory.sh` set the initial console profile. These include two render chunks, two simulation chunks, 50% internal resolution, 30 FPS, and a 4096-pixel HUD atlas limit.
4. `patches/0002-wasm-cache-location.patch` lets the launcher put the optional Wasm mod cache in a private temporary directory. The mod loader retains its permissions checks.
5. `scripts/package.sh` installs the CrossMix menu scripts under `Roms/PORTS` and the executable, defaults and runtime libraries under `Data/ports/horizon-trimui`. The corresponding source archive includes the pinned fork, patches and build tooling. [Build inputs and verification](BUILD.md)

## 4. Prepare your game resources

Start Minecraft Java Edition **26.3** with your own account and wait until the title screen opens so the launcher downloads its local files. In the Python interface, choose **Choose Minecraft folder**. Select the installation folder, or the Prism Launcher root if using Prism.

In the terminal, choose the command that matches your launcher. On WSL, a standard Windows installation is under `/mnt/c/Users/<your Windows user>/AppData/Roaming/.minecraft`.

~~~bash
bash scripts/prepare-resources.sh --minecraft-dir "/path/to/.minecraft" build/minecraft-resources
# Prism Launcher
bash scripts/prepare-resources.sh --prism-dir "/path/to/PrismLauncher" build/minecraft-resources
~~~

If the import asks for a server JAR, rerun with `--server-jar /path/to/your/local/26.3-server.jar`. If a Windows game installation lacks the Linux native libraries named by the converter, use a local Linux 26.3 installation with those files available, or run Horizon's upstream **Download and prepare** flow with your own account. The converter error lists the missing file. Copy your prepared files separately and keep them out of Git and release archives.

## 5. Install on CrossMix

1. With the device off, connect its microSD card to your computer. Back up any worlds under `Data/ports/horizon-trimui/game/saves/` before manual updates.
2. Extract `horizon-trimui-arm64.zip`. Merge its `Data` and `Roms` directories into the card root.
3. Copy the contents of `build/minecraft-resources/` into `Data/ports/horizon-trimui/resources/`. Confirm `horizon-resources.json` is directly inside that destination.
4. Eject the card, boot CrossMix, and use **MENU → Refresh Roms** if the entries are missing. Open **PORTS → Horizon Diagnostics** once after installation to verify display and controls. Open **Horizon TrimUI** from the same menu to play.
5. Create a test world. Check movement, camera, menus, saving and reopening before trying optional mods. [Default controls and installation notes](README.md)

Existing installations can use the smaller low-memory update for launcher and profile changes. It expects the game and its libraries to be installed.

## 6. Test the optional Momawd add-on

Use the baseline without the mod first. To rebuild the add-on, run:

~~~bash
bash scripts/prepare-optimization-mod.sh
bash scripts/package-optimization-mod.sh
~~~

Extract `horizon-trimui-momawd-crossmix.zip` over the working installation, then enable the mod under **Options → Mods** and restart Horizon. Each enabled launch compiles the mod into a private cache in `/tmp`. Compare the same route with the same settings in both runs. The mod and resource loading passed an ARM64 QEMU test. Performance with the mod requires a console test. [Enable, disable and diagnose Momawd](port/MOMAWD-TEST.md)

## 7. Diagnose a failed launch

| Symptom | What to check |
| --- | --- |
| Menu entry missing | Confirm the scripts are in `Roms/PORTS/` at the card root and refresh the game list. |
| Loading screen returns to the menu | Copy `Data/ports/horizon-trimui/logs/game.log`, `startup.json`, and `home/logs/latest.log` from the port folder. Look for the first error before exit. |
| Resources missing | Check the manifest location and keep the prepared directory layout intact. |
| Mod absent from Options | Check for its `.hmod` in `Data/ports/horizon-trimui/game/horizon-mods/`. The base game archive installs no optional mod. |
| Mod refused or startup stalls | Check the private cache message, `wasm mods loaded`, and any compiler timeout in `game.log`. |
| EGL/GLES or control problem | Run the standalone diagnostics and copy `probe.log` along with `game.log`. |

The hardware baseline has opened worlds on CrossMix with the built-in controls. The development smoke tests cover AArch64 startup and resource loading, including the mod. [Test results and known limits](PROGRESS.md)
