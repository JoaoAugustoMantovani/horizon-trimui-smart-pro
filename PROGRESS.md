# Progress

- All six public repositories were cloned and reviewed for licenses, revisions, and relevant components. The port uses Horizon R36H 26.3 for its ARM64 input, memory settings, GLES client, and resource converter. The build runs from a Linux checkout in WSL2.
- The R36H port uses DRM/KMS and GBM on Mali. The PowerVR backend retains the fullscreen window and evdev input, and presents through `eglGetDisplay(EGL_DEFAULT_DISPLAY)`, a null native window, and `eglSwapBuffers`. Handkit documents this combination on a related A133P device. TrimUI firmware advertises Vulkan support. Presentation and wgpu compatibility depend on the driver. This build uses GLES. [Handkit](https://github.com/code-beans/handkit/blob/main/docs/platforms.md) · [TrimUI firmware](https://github.com/trimui/firmware_smartpro/releases)
- The diagnostics swap three EGL buffers and log gamepad events, the ABI, devices, and memory. The game launcher records memory every five seconds and captures engine output. The game and diagnostics have separate logs.
- Cargo rejected Rust 1.95 because of Wasmtime's minimum version. Rust 1.97 resolved the error. The Zig wrapper removes the Rust-format target triple added by cc-rs and keeps the AArch64/glibc 2.33 target. Building hidapi required the udev header from the ARM64 sysroot.

## Test results

- **Ubuntu WSL2/QEMU** — The diagnostics compiled for ARM64. `readelf` identified AArch64 and GLIBC_2.27 as the highest versioned glibc symbol the diagnostic binary requires. QEMU displayed its help and verified its response to a missing EGL library.
- **Ubuntu WSL2/x86-64** — `horizon-prepare` compiled and correctly reported missing resources. The diagnostic ZIP's launcher found its payload relative to the menu entry and rejected x86-64. The ZIP and its SHA-256 checksum passed verification.
- **ARM64 client** — `horizon-official` compiled with the optimized profile. `readelf` confirmed AArch64 and GLIBC_2.33 as its highest versioned glibc symbol. In QEMU, `--help` displayed and offscreen mode correctly reported an empty resource folder. The framebuffer path returned the expected graphics driver error when tested with a missing EGL library. The test reserved 144 MiB of virtual stack address space for Horizon's guest runtime.
- **Distribution** — `dist/` contains the CrossMix game and diagnostic ZIPs, the corresponding source archive, and SHA-256 checksums. Both launchers install into `Roms/PORTS`, and the port data goes in `Data/ports/horizon-trimui`.
- **TrimUI Smart Pro** — This round had no physical or remote access to the console. Launching from the menu, panel output, physical controls, and loading a world with the user's 26.3 resources still need device testing.
