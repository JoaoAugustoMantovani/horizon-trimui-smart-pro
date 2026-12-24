#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"

output="$ROOT/build/momawd"
name=horizon-trimui-momawd-crossmix
archive="$ROOT/dist/$name.zip"
mkdir -p "$ROOT/dist"
stage=$(mktemp -d "$ROOT/dist/.momawd.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT

port="$stage/Data/ports/horizon-trimui"
mkdir -p "$port/game/horizon-mods"
install -m 755 "$ROOT/build/horizon-official" "$port/"
install -m 755 "$ROOT/port/run.sh" "$port/"
install -m 644 "$output/horizon-wasm-std.wasm" "$port/"
install -m 644 "$output/momawds_optimization-trimui.hmod" "$port/game/horizon-mods/"
install -m 644 "$ROOT/port/MOMAWD-TEST.md" "$stage/"
(cd "$stage" && zip -X -q -r "$stage/$name.zip" Data MOMAWD-TEST.md)
unzip -tq "$stage/$name.zip"
mv -- "$stage/$name.zip" "$archive"
(cd "$ROOT/dist" && sha256sum "$name.zip" > "$name.zip.sha256")
