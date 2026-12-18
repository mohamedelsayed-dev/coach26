#!/bin/bash
export JAVA_HOME=/root/android-studio/jbr
export ANDROID_HOME=/root/Android/Sdk
export ANDROID_SDK_ROOT=/root/Android/Sdk
export NDKROOT=/root/Android/Sdk/ndk/27.2.12479018
export HOME=/home/user
export PATH=$JAVA_HOME/bin:$PATH
cd /opt/rematch
echo "=== COOK (manual, tolerate exit code) ==="
/opt/UnrealEngine/Engine/Binaries/Linux/UnrealEditor-Cmd /opt/rematch/RematchLike.uproject -run=Cook -TargetPlatform=Android -unattended -unversioned -fileopenlog -stdout -abslog=/home/user/cook_manual.log > /home/user/cook_manual_stdout.log 2>&1
echo "cook exit=$?"
echo "=== PACKAGE (skipcook) ==="
/opt/UnrealEngine/Engine/Build/BatchFiles/RunUAT.sh BuildCookRun -project=/opt/rematch/RematchLike.uproject -platform=Android -skipcook -build -package -stage -clientconfig=Development -archivedirectory=/home/user/apk -nop4 -utf8output -allmaps -nocompileeditor 2>&1 | tail -30
echo "=== APK ==="
find /home/user/apk -name "*.apk" -exec ls -l {} \;
echo "APK_DONE"
