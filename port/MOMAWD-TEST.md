# Momawd's Optimization Mod test

This add-on pairs Momawd's Optimization Mod 1.0.0 with the WebAssembly standard library built for Horizon R36H `8f3e991`. Install the Horizon TrimUI game first and complete a baseline run with the low-memory profile.

## Install and enable

1. Close Horizon. If you previously installed the original Momawd package, remove it from `Data/ports/horizon-trimui/game/horizon-mods/` so that only one package provides `momawds_optimization`.
2. Extract the add-on to the same card root as the existing game. The standard library goes beside `Data/ports/horizon-trimui/horizon-official`, and the `.hmod` goes under `Data/ports/horizon-trimui/game/horizon-mods/`.
3. Start **Horizon TrimUI**, turn on **Options → Mods → Momawd's Optimization Mod**, and restart the game. If you use a text editor instead, set `mod.momawds_optimization:true` in `Data/ports/horizon-trimui/game/horizon-mods.txt` while Horizon is closed. Keep existing mod settings in that file.
4. Check `Data/ports/horizon-trimui/logs/game.log` for `Horizon: wasm mods loaded (1)` when testing this mod by itself. Copy the log if it reports a cache, compiler, or mod loading error.

The first enabled launch compiles the WebAssembly module. The cache needs a directory on a filesystem that can enforce its ownership and write permissions. The test on ARM64 ran on a Linux filesystem in WSL/QEMU. CrossMix compatibility and performance still need a device test.

## Compare performance

Use a disposable test world. Run the same route with the same graphics settings and compare FPS, visible freezes, and peak memory in `game.log`. Leave the world simulation options in the mod at their defaults for this comparison.

The mod targets background FPS, visible item frames, name tags, and some particles. Its optional server tweaks are off by default. The experiment has yet to measure a benefit for terrain rendering, chunk loading, or memory pressure.

To return to the baseline, turn off the mod in **Options → Mods** and restart. You can remove the add-on's `.hmod` while Horizon is closed. Other WebAssembly mods also use `horizon-wasm-std.wasm`.

## Source

The `.hmod` includes the mod's corresponding Rust source and license notices. The [mod's upstream source](https://github.com/mikolajlabuda17-lang/momawds-optimization), [pinned Horizon checkout](https://github.com/Herbeth-LKS/horizon-r36h/tree/8f3e9911e8b87f6fa4f602aeca2be8ebc0e74f83), and [pinned Rust source](https://github.com/rust-lang/rust/tree/58cf8f9c35b355199727627d07ae34a4e2846d67) are the inputs for the experimental rebuild. From the TrimUI port checkout, run `bash scripts/prepare-optimization-mod.sh`, then `bash scripts/package-optimization-mod.sh` to make the ZIP.
