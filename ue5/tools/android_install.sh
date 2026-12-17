#!/bin/bash
set -x
export JAVA_HOME=/root/android-studio/jbr
export PATH=$JAVA_HOME/bin:$PATH
SDK=/root/Android/Sdk
mkdir -p $SDK/cmdline-tools
cd /tmp
curl -sSL -o cmdline.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
unzip -q -o cmdline.zip -d $SDK/cmdline-tools
rm -rf $SDK/cmdline-tools/latest
mv $SDK/cmdline-tools/cmdline-tools $SDK/cmdline-tools/latest
SM=$SDK/cmdline-tools/latest/bin/sdkmanager
yes | $SM --sdk_root=$SDK --licenses > /dev/null 2>&1
$SM --sdk_root=$SDK "platform-tools" "platforms;android-36" "build-tools;36.1.0" "cmake;3.22.1" "ndk;27.2.12479018" 2>&1 | tail -20
echo "SDK_INSTALL_RC=$?"
ls $SDK
