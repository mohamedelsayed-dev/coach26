#!/bin/bash
set -x
UE=/root/UnrealEngine/Engine
cd /root/rematch
$UE/Build/BatchFiles/Linux/GenerateProjectFiles.sh -project=/root/rematch/RematchLike.uproject -game -engine 2>&1 | tail -20
$UE/Build/BatchFiles/Linux/Build.sh RematchLikeEditor Linux Development -project=/root/rematch/RematchLike.uproject -waitmutex 2>&1 | tail -60
