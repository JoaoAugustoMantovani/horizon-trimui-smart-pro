#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
export CARGO_TARGET_DIR="${HORIZON_PREPARE_TARGET_DIR:-$WORK/target-prepare}"
build_only=false
if [[ ${1:-} == --build-only && $# -eq 1 ]]; then
    build_only=true
elif [[ $# -lt 3 || ( $1 != --minecraft-dir && $1 != --prism-dir ) ]]; then
    echo "Usage: $0 {--minecraft-dir|--prism-dir} GAME_DIR OUTPUT_DIR [horizon-prepare arguments]" >&2
    exit 2
else
    kind=$1
    game=$(realpath "$2")
    out=$(realpath -m "$3")
    shift 3
fi
bash "$ROOT/scripts/toolchain.sh" source
bash "$ROOT/scripts/toolchain.sh" rust
src="$WORK/horizon-r36h"
mkdir -p "$ROOT/logs"
cd "$src"
RUSTFLAGS='' CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-4} \
    cargo "+$RUST_VERSION" build --locked --profile fast -p horizon-prepare 2>&1 | tee "$ROOT/logs/converter-build.log"
converter="$CARGO_TARGET_DIR/fast/horizon-prepare"
if "$build_only"; then
    exec "$converter" --help
fi
"$converter" --prepare --complete "$kind" "$game" \
    --root "$src" --output "$out" "$@" 2>&1 | tee "$ROOT/logs/prepare-local.log"
