#!/bin/bash
while pgrep -f "wget -c" >/dev/null; do sleep 10; done
echo "download done $(date) $(du -h /root/ue5.zip)" >> /root/unzip.log
mkdir -p /root/UnrealEngine
cd /root/UnrealEngine
unzip -q -o /root/ue5.zip
echo "unzip rc=$? $(date)" >> /root/unzip.log
ls /root/UnrealEngine >> /root/unzip.log
bash /root/build_game.sh > /root/build.log 2>&1
echo "build done rc=$? $(date)" >> /root/unzip.log
