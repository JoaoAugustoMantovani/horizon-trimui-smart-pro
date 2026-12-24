#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
cd "$ROOT"
for script in scripts/*.sh; do bash -n "$script"; done
for script in port/*.sh; do sh -n "$script"; done
for binary in build/horizon-probe build/horizon-official; do
    [[ -f "$binary" ]] || continue
    readelf -h "$binary" | grep 'Machine:.*AArch64'
    version=$(readelf -V "$binary" | sed -n 's/.*Name: GLIBC_\([0-9.]*\).*/\1/p' | sort -Vu | tail -1)
    printf '%s requires glibc %s\n' "$binary" "$version"
    [[ -n "$version" && $(printf '%s\n' "$version" 2.33 | sort -V | tail -1) == 2.33 ]]
done

if [[ -x build/horizon-official ]] && command -v qemu-aarch64 >/dev/null &&
   [[ -d /usr/aarch64-linux-gnu ]]; then
    scratch=$(mktemp -d)
    trap 'rm -r -- "$scratch"' EXIT
    export HORIZON_HOME="$scratch/home" XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config"
    export HORIZON_NO_AUDIO=1 HORIZON_NO_HEARTBEAT=1
    ulimit -Ss 147456
    runner=(qemu-aarch64 -s 150994944 -L /usr/aarch64-linux-gnu
        -E "LD_LIBRARY_PATH=$WORK/sysroot/usr/lib/aarch64-linux-gnu"
        "$ROOT/build/horizon-official")
    mkdir -p "$scratch/game" "$scratch/resources"
    cd "$scratch"
    "${runner[@]}" --help > "$ROOT/logs/qemu-help.log" 2>&1
    grep -m1 -- '--resources PATH' "$ROOT/logs/qemu-help.log"
    if "${runner[@]}" --offscreen --game-dir "$scratch/game" --resources "$scratch/resources" \
            > "$ROOT/logs/qemu-empty-resources.log" 2>&1; then
        echo 'Horizon should have reported missing resources.' >&2
        exit 1
    fi
    grep -F 'no horizon-resources.json' "$ROOT/logs/qemu-empty-resources.log"
fi
