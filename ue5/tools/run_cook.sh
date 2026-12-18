#!/bin/bash
export HOME=/home/user
export JAVA_HOME=/root/android-studio/jbr
export ANDROID_HOME=/root/Android/Sdk
export ANDROID_SDK_ROOT=/root/Android/Sdk
export NDKROOT=/root/Android/Sdk/ndk/27.2.12479018
export PATH=$JAVA_HOME/bin:/usr/local/bin:/usr/bin:/bin
cd /opt/rematch
/opt/UnrealEngine/Engine/Binaries/Linux/UnrealEditor-Cmd /opt/rematch/RematchLike.uproject -run=Cook -TargetPlatform=Android -unattended -unversioned -fileopenlog -stdout -abslog=/home/user/cook_manual.log > /home/user/cook_manual_stdout.log 2>&1
echo "cook exit=$?" >> /home/user/cook_manual_stdout.log
