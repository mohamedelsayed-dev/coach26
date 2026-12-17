#!/bin/bash
export JAVA_HOME=/root/android-studio/jbr
export ANDROID_HOME=/root/Android/Sdk
export NDKROOT=/root/Android/Sdk/ndk/27.2.12479018
export PATH=$JAVA_HOME/bin:$PATH
cd /opt/rematch
/opt/UnrealEngine/Engine/Build/BatchFiles/Linux/Build.sh RematchLike Android Development -project=/opt/rematch/RematchLike.uproject -waitmutex 2>&1 | tail -40
echo "ANDROID_BUILD_DONE"
