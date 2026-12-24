# Local logs

`build.log` contains Cargo output. `horizon-elf.log` and `probe-elf.log` contain the ARM64 ELF headers, library dependencies, and symbol versions. Resource preparation has its own log because it may contain local installation paths.

On the console, collect `probe.log`, `game.log`, and `startup.json` from `Data/ports/horizon-trimui/logs/`. Include `Data/ports/horizon-trimui/home/logs/latest.log` if it exists.
