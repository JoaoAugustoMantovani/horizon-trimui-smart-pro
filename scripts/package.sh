#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/toolchain.sh"
src="$WORK/horizon-r36h"
kind=${1:-game}
case "$kind" in
    game) name=horizon-trimui-arm64 ;;
    probe) name=horizon-trimui-diagnostico-arm64 ;;
    *) exit 64 ;;
esac
bash "$ROOT/scripts/build-probe.sh"
if [[ $kind == game ]]; then
    test -s "$ROOT/build/horizon-official"
    bash "$ROOT/scripts/verify.sh"
fi
mkdir -p "$ROOT/dist"
stage=$(mktemp -d "$WORK/package.XXXXXXXX")
trap 'rm -r -- "$stage"' EXIT
roms="$stage/Roms/PORTS"
payload="$stage/Data/ports/horizon-trimui"
mkdir -p "$roms" "$payload/defaults" "$payload/resources"
install -m 755 "$ROOT/port/Horizon Diagnostico.sh" "$roms/"
install -m 755 "$ROOT/port/run.sh" "$ROOT/build/horizon-probe" "$payload/"
if [[ $kind == game ]]; then
    install -m 755 "$ROOT/port/Horizon TrimUI.sh" "$roms/"
    install -m 755 "$ROOT/build/horizon-official" "$payload/"
    mkdir -p "$payload/lib" "$payload/licenses"
    cp "$src/LICENSE" "$src/THIRD_PARTY_NOTICES.md" "$payload/licenses/"
    cp -r "$src/LICENSES" "$payload/licenses/Horizon"
    sysroot="$WORK/sysroot"
    for library in libasound.so.2 libudev.so.1; do
        candidate="$sysroot/lib/aarch64-linux-gnu/$library"
        [[ -f "$candidate" ]] || candidate="$sysroot/usr/lib/aarch64-linux-gnu/$library"
        install -m 644 "$candidate" "$payload/lib/$library"
    done
    for package in libasound2 libudev1; do
        cp -L "$sysroot/usr/share/doc/$package/copyright" "$payload/licenses/$package.txt"
    done
    mkdir -p "$stage/source/horizon-trimui"
    git -C "$src" archive --format=tar --prefix=horizon-r36h/ "$HORIZON_REV" |
        tar -xf - -C "$stage/source"
    cp -r "$ROOT"/{native,patches,port,scripts} "$stage/source/horizon-trimui/"
    cp "$ROOT"/{README,BUILD,PROGRESS,TODO}.md "$stage/source/horizon-trimui/"
    tar -C "$stage/source" -czf "$stage/$name-source.tar.gz" horizon-r36h horizon-trimui
    cp "$ROOT"/patches/*.patch "$payload/licenses/"
    printf '%s\n' \
        "Horizon R36H $HORIZON_REV" \
        'Código correspondente: horizon-trimui-arm64-source.tar.gz + patches deste port.' \
        'Código ALSA: https://deb.debian.org/debian/pool/main/a/alsa-lib/alsa-lib_1.2.4-1.1.dsc' \
        'Código libudev: https://deb.debian.org/debian/pool/main/s/systemd/systemd_247.3-7+deb11u5.dsc' > "$payload/licenses/SOURCES.txt"
fi
cp "$ROOT/port/defaults/"*.txt "$payload/defaults/"
cp "$ROOT/README.md" "$stage/LEIA-ME.md"
cp "$ROOT"/{BUILD,PROGRESS}.md "$stage/"
printf 'Cole nesta pasta os recursos preparados da sua cópia de Minecraft 26.3.\n' > "$payload/resources/LEIA-ME.txt"
(cd "$stage" && zip -X -q -r "$stage/$name.zip" Roms Data LEIA-ME.md BUILD.md PROGRESS.md)
unzip -tq "$stage/$name.zip"
mv -f "$stage/$name.zip" "$ROOT/dist/"
(cd "$ROOT/dist" && sha256sum "$name.zip" > "$name.zip.sha256")
if [[ $kind == game ]]; then
    mv -f "$stage/$name-source.tar.gz" "$ROOT/dist/"
    (cd "$ROOT/dist" && sha256sum "$name-source.tar.gz" > "$name-source.tar.gz.sha256")
fi
