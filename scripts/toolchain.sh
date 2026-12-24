#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
WORK=${HORIZON_BUILD_DIR:-"${XDG_CACHE_HOME:-$HOME/.cache}/horizon-trimui-smart-pro"}
RUST_VERSION=1.97.0
ZIG_VERSION=0.14.1
ZIG_PLATFORM=zig-x86_64-linux-$ZIG_VERSION
HORIZON_REV=8f3e9911e8b87f6fa4f602aeca2be8ebc0e74f83
HANDKIT_REV=75d0e6825005f86356afb581b178b69d17173098
TARGET=aarch64-unknown-linux-gnu

export RUSTUP_HOME=${RUSTUP_HOME:-"$WORK/rustup"}
export CARGO_HOME=${CARGO_HOME:-"$WORK/cargo"}
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-"$WORK/target"}
export PATH="$CARGO_HOME/bin:$PATH"

fetch_checkout() {
    local name=$1 url=$2 revision=$3
    if [[ ! -d "$WORK/$name/.git" ]]; then
        git init -q "$WORK/$name"
        git -C "$WORK/$name" remote add origin "$url"
    fi
    if ! git -C "$WORK/$name" cat-file -e "$revision^{commit}" 2>/dev/null; then
        git -C "$WORK/$name" fetch --depth 1 origin "$revision"
    fi
    if [[ $(git -C "$WORK/$name" rev-parse HEAD 2>/dev/null || true) != "$revision" ]]; then
        git -C "$WORK/$name" checkout --detach "$revision"
    fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    mkdir -p "$WORK"
    case ${1:-} in
        source)
            fetch_checkout horizon-r36h https://github.com/Herbeth-LKS/horizon-r36h.git "$HORIZON_REV"
            fetch_checkout handkit https://github.com/code-beans/handkit.git "$HANDKIT_REV"
            ;;
        rust)
            if [[ ! -x "$CARGO_HOME/bin/rustup" ]]; then
                curl -fsSL --retry 3 https://static.rust-lang.org/rustup/dist/x86_64-unknown-linux-gnu/rustup-init -o "$WORK/rustup-init"
                chmod +x "$WORK/rustup-init"
                "$WORK/rustup-init" -y --no-modify-path --profile minimal --default-toolchain "$RUST_VERSION"
            fi
            if ! rustup target list --toolchain "$RUST_VERSION" --installed 2>/dev/null |
                    grep -qx "$TARGET"; then
                rustup toolchain install "$RUST_VERSION" --profile minimal --target "$TARGET"
            fi
            ;;
        zig)
            if [[ ! -x "$WORK/$ZIG_PLATFORM/zig" ]]; then
                archive=$ZIG_PLATFORM.tar.xz
                curl -fsSL --retry 3 "https://ziglang.org/download/$ZIG_VERSION/$archive" -o "$WORK/$archive"
                (cd "$WORK" && sha256sum -c <<< "24aeeec8af16c381934a6cd7d95c807a8cb2cf7df9fa40d359aa884195c4716c  $archive")
                tar -C "$WORK" -xJf "$WORK/$archive"
            fi
            ;;
        sysroot)
            mkdir -p "$WORK/debs" "$WORK/sysroot/lib"
            for package in \
                a/alsa-lib/libasound2_1.2.4-1.1_arm64.deb \
                a/alsa-lib/libasound2-dev_1.2.4-1.1_arm64.deb \
                s/systemd/libudev1_247.3-7+deb11u5_arm64.deb \
                s/systemd/libudev-dev_247.3-7+deb11u5_arm64.deb; do
                archive="$WORK/debs/${package##*/}"
                if [[ ! -f "$archive" ]]; then
                    curl -fsSL --retry 3 "https://deb.debian.org/debian/pool/main/$package" -o "$archive.part"
                    mv "$archive.part" "$archive"
                fi
                dpkg-deb -x "$archive" "$WORK/sysroot"
            done
            ln -sfn libudev.so.1 "$WORK/sysroot/usr/lib/aarch64-linux-gnu/libudev.so"
            if [[ ! -e "$WORK/sysroot/lib/aarch64-linux-gnu" ]]; then
                ln -sfn ../usr/lib/aarch64-linux-gnu "$WORK/sysroot/lib/aarch64-linux-gnu"
            fi
            ;;
        *)
            printf 'Usage: %s {source|rust|zig|sysroot}\n' "$0" >&2
            exit 2
            ;;
    esac
fi
