#!/bin/bash
export DISPLAY=:20
OUT=${1:-/tmp/frame.png}
WIN=$(xdotool search --name "RematchLike" | head -1)
if [ -n "$WIN" ]; then
  xdotool windowactivate --sync $WIN 2>/dev/null
  xdotool windowraise $WIN 2>/dev/null
  sleep 1
  eval $(xwininfo -id $WIN | awk "/Absolute upper-left X/{print \"X=\"\$4} /Absolute upper-left Y/{print \"Y=\"\$4} /Width:/{print \"W=\"\$2} /Height:/{print \"H=\"\$2}")
  ffmpeg -y -loglevel error -f x11grab -video_size ${W}x${H} -i :20+${X},${Y} -frames:v 1 "$OUT"
  echo "client ${W}x${H} at ${X},${Y}"
else
  echo "no window"
fi
ls -l "$OUT" 2>/dev/null
