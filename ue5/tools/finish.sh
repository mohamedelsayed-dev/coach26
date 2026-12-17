#!/bin/bash
while pgrep -f "wget -c" >/dev/null; do sleep 10; done
echo "download done $(date) size=$(du -h /root/ue5.zip)" >> /root/unzip.log
mkdir -p /root/UnrealEngine
cd /root/UnrealEngine
unzip -q -o /root/ue5.zip
echo "unzip rc=$? $(date)" >> /root/unzip.log
ls -d /root/UnrealEngine/*/ >> /root/unzip.log
