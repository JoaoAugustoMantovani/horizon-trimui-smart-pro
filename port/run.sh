#!/bin/sh
set -u
cd -- "$(dirname -- "$0")" || exit 1
base=$(pwd)
mode=${1:-game}
case "$mode" in game|probe) ;; *) exit 64 ;; esac
mkdir -p logs || exit 1
log="$base/logs/$mode.log"
[ ! -f "$log" ] || mv -f "$log" "$log.previous"
exec > "$log" 2>&1

printf 'Horizon TrimUI (%s)\n' "$mode"
date
uname -a
getconf GNU_LIBC_VERSION 2>/dev/null || true
head -n 8 /proc/meminfo
cat /proc/swaps
ls -ld /dev/fb0 /dev/dri /dev/input /dev/pvrsrvkm 2>/dev/null || true
cat /proc/bus/input/devices 2>/dev/null || true
if [ "$(uname -m)" != aarch64 ]; then
    echo 'This package requires AArch64 Linux.'
    exit 65
fi

# CrossMix puts its GL4ES wrapper in System/lib. Use the firmware's EGL and GLES first.
export LD_LIBRARY_PATH="$base/lib:/usr/lib:/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
if [ -z "${HORIZON_PVR_EGL:-}" ]; then
    HORIZON_PVR_EGL=/usr/lib/libEGL.so.1
    if [ ! -r "$HORIZON_PVR_EGL" ] && [ -r /usr/lib/libEGL.so ]; then
        HORIZON_PVR_EGL=/usr/lib/libEGL.so
    fi
fi
export HORIZON_PVR_EGL
printf 'EGL=%s\n' "$HORIZON_PVR_EGL"

if [ "$mode" = probe ]; then
    printf 'Firmware graphics libraries:\n'
    ls -l /usr/lib/libEGL.so* /usr/lib/libGLESv2.so* /usr/trimui/lib/libGLESv2.so* 2>/dev/null || true
    chmod u+x ./horizon-probe
    video=0
    input=0
    ./horizon-probe --egl "$HORIZON_PVR_EGL" || video=$?
    ./horizon-probe --input || input=$?
    printf 'Result: EGL=%s controls=%s\n' "$video" "$input"
    [ "$video" -eq 0 ] && [ "$input" -eq 0 ]
    exit $?
fi
if [ ! -f ./horizon-official ]; then
    echo 'The Horizon executable is missing. Open Horizon Diagnostics to test EGL and controls.'
    exit 66
fi

mkdir -p game home resources || exit 1
for file in options.txt horizon-graphics.txt horizon-controller.txt; do
    if [ ! -e "game/$file" ]; then
        cp "defaults/$file" "game/$file" || exit 1
    fi
done
. ./low-memory.sh || exit 1
export HORIZON_HOME="$base/home"
export HORIZON_GRAPHICS_API=opengl WINIT_KMS=pvr WINIT_KMS_SIZE=${WINIT_KMS_SIZE:-1280x720}
export WGPU_BACKEND=gles
export HORIZON_WORKER_THREADS=2 HORIZON_PANORAMA_MAX=256
export HORIZON_QUICK_START=1 HORIZON_SUBMIT_THREAD=0 HORIZON_HUD_ANIMATE=off
export HORIZON_NO_HEARTBEAT=1 HORIZON_TELEMETRY_URL=off
export GILRS_DISABLE_UDEV=1
export HORIZON_CONTROLLER_LOG=1 HORIZON_FRAME_LOG=10 RUST_BACKTRACE=1
export HORIZON_STARTUP_TRACE="$base/logs/startup.json"
export HORIZON_NO_AUDIO=1
# The upstream guest runtime needs 136 MiB of virtual stack address space.
ulimit -S -s 147456 || echo 'Horizon will check the process stack limit.'

# SD card mounts can lack the permission checks the Wasm compiler requires.
if [ -d game/horizon-mods ] && [ -z "${HORIZON_WASM_CACHE_ROOT:-}" ]; then
    if wasm_cache=$(mktemp -d /tmp/horizon-wasm.XXXXXXXX); then
        export HORIZON_WASM_CACHE_ROOT="$wasm_cache"
        printf 'Wasm cache: %s\n' "$wasm_cache"
        trap 'rm -rf -- "$wasm_cache"' 0
    else
        echo 'Horizon could not create its private WebAssembly cache in /tmp.'
    fi
fi

chmod u+x ./horizon-official
./horizon-official --resources "$base/resources" --game-dir "$base/game" --fullscreen &
game_pid=$!
preview_pid=
if [ ! -f resources/horizon-resources.json ]; then
    echo 'The preview is running without a resource manifest and will be asked to exit in 45 seconds.'
    (sleep 45; kill -TERM "$game_pid" 2>/dev/null || true) &
    preview_pid=$!
fi
(
    while kill -0 "$game_pid" 2>/dev/null; do
        awk '/^(VmRSS|VmHWM|VmSwap|MemAvailable|SwapFree):/ { printf "%s %s %s; ", $1, $2, $3 }
            END { print "" }' "/proc/$game_pid/status" /proc/meminfo 2>/dev/null
        sleep 5
    done
) &
monitor_pid=$!
trap 'kill "$game_pid" 2>/dev/null || true' HUP INT TERM
wait "$game_pid"
result=$?
kill "$monitor_pid" 2>/dev/null || true
if [ -n "$preview_pid" ]; then
    kill "$preview_pid" 2>/dev/null || true
fi
printf 'Horizon exited with code %s\n' "$result"
if [ "$result" -eq 137 ]; then
    dmesg 2>/dev/null | grep -iE 'out of memory|oom-kill|killed process' | tail -n 12
fi
exit "$result"
