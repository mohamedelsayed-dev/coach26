#!/bin/bash
export HOME=/home/user
export JAVA_HOME=/root/android-studio/jbr
export ANDROID_HOME=/root/Android/Sdk
export ANDROID_SDK_ROOT=/root/Android/Sdk
export NDKROOT=/root/Android/Sdk/ndk/27.2.12479018
export PATH=$JAVA_HOME/bin:/usr/local/bin:/usr/bin:/bin
cd /opt/rematch
/opt/UnrealEngine/Engine/Build/BatchFiles/RunUAT.sh BuildCookRun -project=/opt/rematch/RematchLike.uproject -platform=Android -skipcook -build -package -stage -clientconfig=Development -archivedirectory=/home/user/apk -nop4 -utf8output -allmaps -nocompileeditor > /home/user/pkg.log 2>&1
echo "pkg exit=$?" >> /home/user/pkg.log
