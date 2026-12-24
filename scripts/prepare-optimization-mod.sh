#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"

output="$ROOT/build/momawd"
mod=momawds_optimization-1.0.0.hmod
sha256=0801390cd888c89cf0f0f392f881ac96cd500c7d5dc3d8dcd4fb3dd49a13e90a
release=https://github.com/horizon-rust/horizon-mods/releases/download/momawds_optimization-1.0.0
mkdir -p "$output"

if [[ ! -f "$output/$mod" ]]; then
    download=$(mktemp "$output/download.XXXXXXXX")
    trap 'rm -f -- "$download"' EXIT
    curl -fsSL --retry 3 "$release/$mod" -o "$download"
    sha256sum -c <<< "$sha256  $download"
    mv -- "$download" "$output/$mod"
fi
(cd "$output" && sha256sum -c <<< "$sha256  $mod")

for step in source rust; do
    bash "$ROOT/scripts/toolchain.sh" "$step"
done

cd "$WORK/horizon-r36h"
wasm_rust=$(cat tools/ci/rust-version)
rustup toolchain install "$wasm_rust" --profile minimal --component rust-src --target wasm32-unknown-unknown
cargo "+$RUST_VERSION" run --locked --profile fast -p cargo-horizon-mod -- \
    wasm-std "$output/horizon-wasm-std.wasm"
test -s "$output/horizon-wasm-std.wasm"

mkdir -p target
mod_source=$(mktemp -d "$PWD/target/momawd-source.XXXXXXXX")
trap 'rm -rf -- "$mod_source"' EXIT
unzip -q "$output/$mod" -d "$mod_source"
cd "$mod_source"
sed -i -e 's#\.horizon/sdk/api/crates/horizon-mod-api#../../crates/horizon-mod-api#' \
    -e "s/^sdk = .*/sdk = \"$HORIZON_REV\"/" Cargo.toml
printf '\n[workspace]\n' >> Cargo.toml

mod_tool="$CARGO_TARGET_DIR/fast/cargo-horizon-mod"
"$mod_tool" build --wasm
rebuilt=target/horizon-mod/momawds_optimization.hmod
"$mod_tool" check "$rebuilt" --kind mod
install -m 644 "$rebuilt" "$output/momawds_optimization-trimui.hmod"
