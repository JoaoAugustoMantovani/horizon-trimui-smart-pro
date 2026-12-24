#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
bash "$ROOT/scripts/toolchain.sh" zig
mkdir -p "$ROOT/build" "$ROOT/logs"
"$WORK/$ZIG_PLATFORM/zig" cc -target aarch64-linux-gnu.2.33 -O2 \
    -Wall -Wextra -Werror "$ROOT/native/probe.c" -ldl -o "$ROOT/build/horizon-probe"
readelf -h -l -d -V "$ROOT/build/horizon-probe" > "$ROOT/logs/probe-elf.log"
if command -v qemu-aarch64 >/dev/null && [[ -d /usr/aarch64-linux-gnu ]]; then
    qemu-aarch64 -L /usr/aarch64-linux-gnu "$ROOT/build/horizon-probe" --help
    if qemu-aarch64 -L /usr/aarch64-linux-gnu "$ROOT/build/horizon-probe" --egl /nonexistent/libEGL.so.1; then
        echo 'The diagnostic unexpectedly accepted a missing EGL library.' >&2
        exit 1
    else
        [[ $? == 1 ]]
    fi
fi
