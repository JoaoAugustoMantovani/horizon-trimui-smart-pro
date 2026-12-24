# Build instructions

For a first build, follow the [step-by-step porting guide](PORTING.md). The guide includes the Python builder and the terminal workflow.

Use x86-64 Linux or Ubuntu on WSL2. The toolchain script installs Rust 1.97.0 and Zig 0.14.1 in your user cache. The build pins the Horizon R36H commit and uses Cargo.lock with `--locked`. The target is Cortex-A53 AArch64 with glibc 2.33. The locked Wasmtime and Cranelift dependencies require Rust 1.97.

On Ubuntu, install the host tools below. Install a Java 25 JDK to prepare game resources.

~~~bash
sudo apt-get install build-essential curl ca-certificates git pkg-config cmake \
  binutils-aarch64-linux-gnu python3 xz-utils unzip zip libasound2-dev libudev-dev
# Optional QEMU smoke-test dependencies
sudo apt-get install qemu-user libc6-dev-arm64-cross

bash scripts/build.sh
bash scripts/verify.sh
bash scripts/package.sh game
# Standalone diagnostics package
bash scripts/package.sh probe
~~~

On Windows, run the Bash commands from the project root in WSL. Set `HORIZON_BUILD_DIR` to choose a cache location and `CARGO_BUILD_JOBS` to limit parallel compilation. Keep the Cargo cache on a Linux filesystem. The build writes `build/horizon-official` and records its output in `logs/build.log`. Verification checks the versioned symbols in each ELF binary. With QEMU and a local sysroot available, it also runs the client with `--help` and checks its response to an empty resource folder.

ALSA 1.2.4 and udev 247.3 come from pinned Debian Bullseye ARM64 packages. The firmware supplies glibc and the PowerVR driver and its libraries. The launcher loads the firmware's EGL library by absolute path because CrossMix also ships a GL4ES EGL library. The companion source archive contains the corresponding fork source, patches, build scripts, and port files.

On PowerVR, the client and the diagnostics look for core OpenGL ES functions in the firmware's GLES client library and fall back to EGL symbol lookup. Set `HORIZON_PVR_GLES` to the path of a specific firmware library when testing a different driver layout.

To prepare game resources, `scripts/prepare-resources.sh` builds `horizon-prepare` for the development machine and passes your local installation paths to it. The fork stores intermediate files in `.local` inside the Linux cache. Keep that directory and the prepared resources local.

## Optional optimization mod

Build the experimental Momawd add-on on Linux or WSL with:

~~~bash
bash scripts/prepare-optimization-mod.sh
bash scripts/package-optimization-mod.sh
~~~

The preparation script checks the upstream package's SHA-256, builds the shared WebAssembly standard library, and rebuilds the mod's source using the pinned Horizon R36H API. The packaging script writes a separate ZIP and SHA-256 to `dist/`. It requires `curl`, `zip`, and `unzip`. [Installation and A/B test](port/MOMAWD-TEST.md)

## Pinned references

| Project | Version examined | License and dependencies |
| --- | --- | --- |
| [Horizon](https://github.com/horizon-rust/horizon/tree/2dd2ce611ffd200a048304989ec4a3bf6107fdd9) | `2dd2ce6`, 26.4 line | LGPL-3.0-or-later, with older contributions under MIT. Rust, wgpu, winit, and user-supplied resources |
| [Horizon R36H](https://github.com/Herbeth-LKS/horizon-r36h/tree/8f3e9911e8b87f6fa4f602aeca2be8ebc0e74f83) | `8f3e991`, Java 26.3 | LGPL-3.0-or-later. wgpu 31.0.1, winit 0.30.13, gilrs 0.11.2, ALSA, and udev. Its published binary targets a newer glibc |
| [Bedrock Handheld Port](https://github.com/DankMiimer/minecraft-bedrock-handheld-port/tree/f50c11923ac07188f52d1acbe09fb4e88ffdf680) | 2.2.0, `f50c119` | GPL-3.0 at the repository root, with separate component licenses. The Java 26.3 Horizon add-on demonstrates presentation on the Mali H700. The main launcher depends on Android Bedrock |
| [Handkit](https://github.com/code-beans/handkit/tree/75d0e6825005f86356afb581b178b69d17173098) | SDK 0.4.0, `75d0e68` | MIT. SDL 3.2.10, Conan, and Zig 0.14.1. Reference for the PowerVR framebuffer and ABI |
| [CrossMix OS](https://github.com/cizia64/CrossMix-OS/tree/206d612fdef83972ed54a17de955125d0c0b3528) | `206d612`, 1.3 series | GPL-3.0 at the repository root. Uses TrimUI firmware, BusyBox, and PortMaster |
| [PortMaster-New](https://github.com/PortsMaster/PortMaster-New/tree/094f31cd702356084e84bc07a8dba9af72bf70a7) | Catalog commit `094f31c` | MIT at the repository root. Runtimes and ports have their own licenses. Reference for packaging and installation |
