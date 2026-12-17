#!/bin/bash
export DISPLAY=:20
export XDG_RUNTIME_DIR=/run/user/1001
pkill -f "UnrealEditor.*RematchLike" 2>/dev/null
sleep 1
cd /opt/rematch
nohup runuser -u user -- env DISPLAY=:20 HOME=/home/user XDG_RUNTIME_DIR=/run/user/1001 /opt/UnrealEngine/Engine/Binaries/Linux/UnrealEditor /opt/rematch/RematchLike.uproject -game -windowed -ResX=1280 -ResY=792 -nosplash -vulkan -log -stdout > /root/game.log 2>&1 &
echo launched
