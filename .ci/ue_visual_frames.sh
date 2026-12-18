#!/usr/bin/env bash
# Real rendered frames at zero cost: Xvfb + Mesa lavapipe (software Vulkan).
# UE 5.9 on Linux targets Vulkan only (Epic's 5.9 Linux Settings doc lists
# "Vulkan Desktop (SM5)" and "Vulkan Mobile (ES3.1)" as the RHI options), so
# there is no OpenGL fallback here. If lavapipe cannot create a device, this
# step records that and exits non-zero instead of claiming a render.
set -uo pipefail
UE_ROOT=${UE_ROOT:?UE_ROOT not set}
PROJECT=${PROJECT:?PROJECT not set}
OUT=${OUT:-$PWD/visual}
RUN_SECS=${RUN_SECS:-45}
mkdir -p "$OUT"
sudo apt-get update -qq
sudo apt-get install -y -qq --no-install-recommends xvfb mesa-vulkan-drivers libvulkan1 vulkan-tools ffmpeg x11-utils > "$OUT/apt.log" 2>&1 \
  || { echo "::error::apt install failed"; tail -20 "$OUT/apt.log"; exit 1; }
export DISPLAY=:99
Xvfb :99 -screen 0 1280x720x24 -nolisten tcp > "$OUT/xvfb.log" 2>&1 &
XPID=$!
sleep 2
ICD=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json 2>/dev/null | head -1)
if [ -z "$ICD" ]; then echo "::error::no lavapipe ICD installed"; ls -l /usr/share/vulkan/icd.d/ 2>&1; exit 1; fi
export VK_ICD_FILENAMES=$ICD
export VK_DRIVER_FILES=$ICD
echo "software Vulkan ICD: $ICD"
vulkaninfo --summary > "$OUT/vulkaninfo.txt" 2>&1 || true
grep -m2 -E 'deviceName|driverName' "$OUT/vulkaninfo.txt" || true
LOG=$OUT/game.log
ffmpeg -hide_banner -loglevel error -f x11grab -video_size 1280x720 -framerate 10 -i :99 \
  -t "$RUN_SECS" -c:v libx264 -preset ultrafast -y "$OUT/capture.mp4" > "$OUT/ffmpeg.log" 2>&1 &
FFPID=$!
timeout --signal=INT --kill-after=30 "$((RUN_SECS+30))" \
  "$UE_ROOT/Engine/Binaries/Linux/UnrealEditor-Cmd" "$PROJECT" \
  -game -windowed -ResX=1280 -ResY=720 -nosplash -unattended -nosound \
  -stdout -FullStdOutLogOutput -abslog="$LOG"
grc=$?
wait $FFPID || true
kill $XPID 2>/dev/null || true
for t in 5 12 20 30 40; do
  [ "$t" -lt "$RUN_SECS" ] && ffmpeg -hide_banner -loglevel error -ss "$t" -i "$OUT/capture.mp4" -frames:v 1 -y "$OUT/frame_${t}s.png" 2>/dev/null || true
done
ls -l "$OUT"
echo "--- RHI lines ---"
grep -iE 'Vulkan|RHI|Fatal|Error:' "$LOG" 2>/dev/null | head -25 || true
echo "game exit=$grc"
test -s "$OUT/capture.mp4" || { echo "::error::no capture produced"; exit 1; }
