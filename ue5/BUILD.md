# Building RematchLike (UE5 5.9, Linux)

Everything below is what actually produced the Android APK on the Vast box.

## Toolchain
- Unreal Engine 5.9 at `/opt/UnrealEngine`.
- Android: SDK `/root/Android/Sdk`, NDK `27.2.12479018`, JDK `/root/android-studio/jbr`.
- The cook refuses to run as root. Run cook and package as a normal user and make sure that
  user can read the SDK and JDK paths above (`chmod -R o+rX`).

## Layout
- `ue5/Source/RematchLike` - C++ (pitch, ball, character, HUD, camera, crowd spawner).
- `ue5/Config` - DefaultEngine.ini (Android settings, `[Core.Log] LogPhysics=Warning`).
- `ue5/Content` - materials and imported assets.
- `ue5/tools` - build, run and capture helper scripts.

## Editor build
/opt/UnrealEngine/Engine/Build/BatchFiles/Linux/Build.sh RematchLikeEditor Linux Development -project=<abs>/ue5/RematchLike.uproject -waitmutex

## Run windowed on the box (X on :20)
bash ue5/tools/run_game.sh
bash ue5/tools/grab.sh /tmp/frame.png

## Cook + package Android APK
export JAVA_HOME=/root/android-studio/jbr
export ANDROID_HOME=/root/Android/Sdk
export NDKROOT=/root/Android/Sdk/ndk/27.2.12479018
cd <abs>/ue5
# cook (the commandlet exits 1 on a harmless physics CDO warning; the cook itself completes)
UnrealEditor-Cmd RematchLike.uproject -run=Cook -TargetPlatform=Android -unattended -unversioned -fileopenlog -stdout -abslog=/tmp/cook.log
# package from the cooked data
/opt/UnrealEngine/Engine/Build/BatchFiles/RunUAT.sh BuildCookRun -project=$PWD/RematchLike.uproject -platform=Android -skipcook -build -package -stage -clientconfig=Development -archivedirectory=/tmp/apk -nop4 -utf8output -allmaps -nocompileeditor

Result: `Binaries/Android/RematchLike-arm64.apk` (arm64, Development, debug-keystore signed).

## Editor Python without the editor UI
The interactive editor shuts down before running scripts on this box. Use the commandlet:
UnrealEditor-Cmd RematchLike.uproject -run=pythonscript -script=/path/script.py -unattended -nosplash -nullrhi
Materials cannot compile under `-nullrhi`; they compile on first load in game or at cook.
