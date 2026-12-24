#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
mkdir -p "$ROOT/logs" "$ROOT/build" "$WORK/bin"
exec > >(tee "$ROOT/logs/build.log") 2>&1

for step in source rust zig sysroot; do
    bash "$ROOT/scripts/toolchain.sh" "$step"
done

install -m 755 "$ROOT/scripts/zig-aarch64" "$WORK/bin/zig-aarch64"
ln -sfn zig-aarch64 "$WORK/bin/zig-aarch64-cxx"
export HORIZON_ZIG="$WORK/$ZIG_PLATFORM/zig"
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER="$WORK/bin/zig-aarch64"
export CC_aarch64_unknown_linux_gnu="$WORK/bin/zig-aarch64"
export CXX_aarch64_unknown_linux_gnu="$WORK/bin/zig-aarch64-cxx"
export AR_aarch64_unknown_linux_gnu=aarch64-linux-gnu-ar
export CFLAGS_aarch64_unknown_linux_gnu="-isystem $WORK/sysroot/usr/include"
export PKG_CONFIG_ALLOW_CROSS=1
export PKG_CONFIG_SYSROOT_DIR_aarch64_unknown_linux_gnu="$WORK/sysroot"
export PKG_CONFIG_LIBDIR_aarch64_unknown_linux_gnu="$WORK/sysroot/usr/lib/aarch64-linux-gnu/pkgconfig"
export RUSTFLAGS="-C target-cpu=cortex-a53 -L native=$WORK/sysroot/lib/aarch64-linux-gnu"
export CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-6}
export CARGO_PROFILE_FAST_INCREMENTAL=false
export CARGO_PROFILE_FAST_CODEGEN_UNITS=${CARGO_PROFILE_FAST_CODEGEN_UNITS:-32}
export CARGO_PROFILE_FAST_DEBUG=0

cd "$WORK/horizon-r36h"
printf 'Horizon %s\n' "$(git rev-parse HEAD)"
rustc "+$RUST_VERSION" --version
"$HORIZON_ZIG" version

shopt -s nullglob
for patch in "$ROOT"/patches/*.patch; do
    if ! git apply --reverse --check "$patch" 2>/dev/null; then
        git apply "$patch"
    fi
done

cargo "+$RUST_VERSION" rustc --locked --profile fast --target "$TARGET" \
    -p horizon-official --bin horizon-official "$@" -- '-Clink-arg=-Wl,-rpath,$ORIGIN/lib'
aarch64-linux-gnu-strip -o "$ROOT/build/horizon-official" \
    "$CARGO_TARGET_DIR/$TARGET/fast/horizon-official"
readelf -h -l -d -V "$ROOT/build/horizon-official" > "$ROOT/logs/horizon-elf.log"
