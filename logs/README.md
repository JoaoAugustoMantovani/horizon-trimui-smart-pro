# Local logs

`build.log` contains Cargo output. `horizon-elf.log` and `probe-elf.log` contain the ARM64 ELF headers, library dependencies, and symbol versions. Resource preparation has its own log because it may contain local installation paths.

On the console, collect `probe.log`, `game.log`, and `startup.json` from `Data/ports/horizon-trimui/logs/`. Include `Data/ports/horizon-trimui/home/logs/latest.log` if it exists.

`momawd-build.log` and `momawd-rebuild.log` cover the WebAssembly build. `momawd-wsl-binfmt.log` records the refusal of the published package, and `momawd-arm64-rebuilt.log` records the rebuilt mod's ARM64 startup in QEMU.

`momawd-crossmix-qemu.log` records the ARM64 mod load using a private cache while the game-directory Wasm cache is group-writable.
