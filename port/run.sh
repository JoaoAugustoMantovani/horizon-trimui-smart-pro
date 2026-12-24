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
    echo 'Este pacote requer Linux AArch64.'
    exit 65
fi

# CrossMix puts its GL4ES wrapper in System/lib. Use the firmware's EGL and GLES first.
export LD_LIBRARY_PATH="/usr/lib:/lib:$base/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export HORIZON_PVR_EGL="${HORIZON_PVR_EGL:-/usr/lib/libEGL.so.1}"
if [ ! -r "$HORIZON_PVR_EGL" ] && [ -r /usr/lib/libEGL.so ]; then
    export HORIZON_PVR_EGL=/usr/lib/libEGL.so
fi
printf 'EGL=%s\n' "$HORIZON_PVR_EGL"

if [ "$mode" = probe ]; then
    chmod u+x ./horizon-probe
    video=0
    input=0
    ./horizon-probe --egl "$HORIZON_PVR_EGL" || video=$?
    ./horizon-probe --input || input=$?
    printf 'Resultado: EGL=%s controles=%s\n' "$video" "$input"
    [ "$video" -eq 0 ] && [ "$input" -eq 0 ]
    exit $?
fi
if [ ! -f ./horizon-official ]; then
    echo 'Build do Horizon ausente. Abra Horizon Diagnostico para testar EGL e controles.'
    exit 66
fi

mkdir -p game home resources || exit 1
for file in options.txt horizon-graphics.txt horizon-controller.txt; do
    if [ ! -e "game/$file" ]; then
        cp "defaults/$file" "game/$file" || exit 1
    fi
done
export HORIZON_HOME="$base/home"
export HORIZON_GRAPHICS_API=opengl WINIT_KMS=pvr WINIT_KMS_SIZE=${WINIT_KMS_SIZE:-1280x720}
export HORIZON_WORKER_THREADS=2 HORIZON_ATLAS_MAX=4096 HORIZON_PANORAMA_MAX=512
export HORIZON_QUICK_START=1 HORIZON_SUBMIT_THREAD=0 HORIZON_HUD_ANIMATE=off
export HORIZON_NO_HEARTBEAT=1 HORIZON_TELEMETRY_URL=off
export GILRS_DISABLE_UDEV=1
export HORIZON_CONTROLLER_LOG=1 HORIZON_FRAME_LOG=10 RUST_BACKTRACE=1
export HORIZON_STARTUP_TRACE="$base/logs/startup.json"
export HORIZON_NO_AUDIO=1
if ! find resources -type f ! -name LEIA-ME.txt -print -quit | grep -q .; then
    echo 'resources/ está vazio. Espera-se apenas a tela de recursos ausentes.'
fi

chmod u+x ./horizon-official
./horizon-official --resources "$base/resources" --game-dir "$base/game" --fullscreen &
game_pid=$!
(
    while kill -0 "$game_pid" 2>/dev/null; do
        awk '/^(VmRSS|VmHWM|VmSwap):/ { printf "%s %s %s; ", $1, $2, $3 } END { print "" }' \
            "/proc/$game_pid/status" 2>/dev/null
        sleep 5
    done
) &
monitor_pid=$!
trap 'kill "$game_pid" "$monitor_pid" 2>/dev/null || true' HUP INT TERM
wait "$game_pid"
result=$?
kill "$monitor_pid" 2>/dev/null || true
printf 'Horizon saiu com código %s\n' "$result"
if [ "$result" -eq 137 ]; then
    dmesg 2>/dev/null | grep -iE 'out of memory|oom-kill|killed process' | tail -n 12
fi
exit "$result"
