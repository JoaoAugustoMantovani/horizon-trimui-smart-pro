# Minecraft Horizon for TrimUI Smart Pro

An experimental port of Horizon R36H for the TrimUI Smart Pro (TG5040) running CrossMix OS. The game runs locally on Linux AArch64 using the firmware's EGL/OpenGL ES driver. Preparing game resources requires your own copy of Minecraft Java Edition 26.3.

## Downloads and porting guide

Download the ARM64 game, diagnostics, and optional Momawd add-on from the [v0.1.0 release](https://github.com/JoaoAugustoMantovani/horizon-trimui-smart-pro/releases/tag/v0.1.0). For a build from source, follow the [step-by-step porting guide](PORTING.md) or run `python3 port_builder.py` on Linux or Ubuntu on WSL2.

## Install on CrossMix

1. Extract the game ZIP from the release or `dist/` to the root of the microSD card. Merge it with the existing `Roms/PORTS` and `Data/ports` folders.
2. From the CrossMix game tab, press **MENU → Refresh Roms**, then open **PORTS → Horizon Diagnostics**. The screen should show red, green, and blue in that order. Move both analog sticks and press the D-pad, A/B/X/Y, L1/L2/R1/R2, Start, and Select during the input test. [CrossMix game list instructions](https://github.com/cizia64/CrossMix-OS/wiki/emulators)
3. Check `Data/ports/horizon-trimui/logs/probe.log`. The expected result is `EGL=0 controls=0`. Check the events for each physical control as well.
4. If you installed the game ZIP, open **Horizon TrimUI**. With an empty resource folder, the launcher requests that the preview exit after 45 seconds. Then prepare your resources and create a test world to check the menu, world loading, movement, camera, and saving.

The diagnostics ZIP installs **Horizon Diagnostics**. The game ZIP installs both menu entries. Use TrimUI firmware with glibc 2.33 or later. The launcher uses `/usr/lib/libEGL.so.1` or `/usr/lib/libEGL.so` and writes logs to the port folder.

## Prepare game resources

Launch Minecraft Java Edition **26.3** and let it reach the main menu so your launcher has the installation files. Use Java 25 on Linux or WSL and follow the build instructions. The converter reads the local installation. If conversion of the official installation asks for the server JAR, pass your local 26.3 server JAR with `--server-jar`. [Build instructions](BUILD.md)

~~~bash
bash scripts/prepare-resources.sh --minecraft-dir /path/to/.minecraft /path/to/resources
~~~

Use `--prism-dir` for a Prism Launcher installation or compatible instance. Use `--java-home` to select the JDK. Copy the **contents** of the output folder to `Data/ports/horizon-trimui/resources/`. Keep your game resources and worlds on your card. World saves are in `Data/ports/horizon-trimui/game/saves/`.

## Default controls

The port inherits evdev input and controller mappings from Horizon R36H through gilrs. On CrossMix, the launcher discovers devices directly through inotify. On-screen button labels follow Xbox button positions. Use the diagnostics to identify the physical buttons.

| Control | Action |
| --- | --- |
| Left / right stick | Move / look |
| A/B/X/Y by position | South jumps or confirms, east goes back, west swaps the off-hand item, and north opens the inventory |
| D-pad | Navigate menus. Up opens chat, down drops an item, left picks the targeted block, and right opens the radial menu |
| L1 / R1 | Previous / next hotbar slot |
| L2 / R2 | Use / attack |
| Start / Select | Pause / change perspective |

To quit, save and close the world from the pause menu, then choose the option to quit Horizon. The launcher copies the initial settings on first launch. The profile uses a render distance of 2 chunks, a simulation distance of 2 chunks, an internal resolution of 640 × 360 on the 1280 × 720 panel, a 30 FPS cap, and audio disabled. Logs record RSS, peak RSS, swap usage, startup, and errors.

## Build and status

The CrossMix baseline has launched, opened a world, and responded to the built-in controller on a TrimUI Smart Pro. The optional mod was validated in an ARM64 development smoke test. [Build instructions](BUILD.md) · [Progress and test results](PROGRESS.md)
