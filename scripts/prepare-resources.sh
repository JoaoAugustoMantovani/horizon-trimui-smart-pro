#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
if [[ $# -lt 3 || ( $1 != --minecraft-dir && $1 != --prism-dir ) ]]; then
    echo "Uso: $0 --minecraft-dir PASTA_MINECRAFT PASTA_DE_SAÍDA [argumentos do horizon-prepare]" >&2
    exit 2
fi
kind=$1
game=$(realpath "$2")
out=$(realpath -m "$3")
shift 3
bash "$ROOT/scripts/toolchain.sh" source
bash "$ROOT/scripts/toolchain.sh" rust
src="$WORK/horizon-r36h"
mkdir -p "$ROOT/logs"
cd "$src"
RUSTFLAGS='' cargo "+$RUST_VERSION" build --locked --profile fast -p horizon-prepare
"$CARGO_TARGET_DIR/fast/horizon-prepare" --prepare --complete "$kind" "$game" \
    --root "$src" --output "$out" "$@" 2>&1 | tee "$ROOT/logs/prepare-local.log"
