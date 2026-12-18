# CHECKPOINT - RematchLike UE5 project

Everything needed to rebuild this project on a fresh Linux box with a GPU.
Written 2026-12-18 while the build box was still alive.

## 1. Engine

- Unreal Engine 5.9 source build at `/opt/UnrealEngine` (version string `5.9.0-61469031+++UE5+Release-5.9`).
- Built editor target: `/opt/UnrealEngine/Engine/Binaries/Linux/UnrealEditor` (editor) and `UnrealEditor-Cmd` (commandlet).
- Project: `/opt/rematch/RematchLike.uproject` (engine association 5.9).
- The engine build must include the Android platform support and the Linux Vulkan RHI.

## 2. Android toolchain (installed by hand, NOT in this repo)

- Android Studio + JDK: `/root/android-studio`, JDK at `/root/android-studio/jbr`.
- Android SDK: `/root/Android/Sdk`, build tools for API 34.
- NDK: `/root/Android/Sdk/ndk/27.2.12479018`.
- These live under `/root` and are read by the non-root build user, so they must be world readable:
  `chmod -R o+rX /root/Android /root/android-studio`
- Project Android settings live in `Config/DefaultEngine.ini` under
  `[/Script/AndroidRuntimeSettings.AndroidRuntimeSettings]`:
  PackageName `com.instinct.coach26`, MinSDK 26, TargetSDK 34, arm64 only, ES3.1, Landscape.
- Launcher icons: `Build/Android/res/mipmap-*/ic_launcher.png` at 48/72/96/144/192 px
  (generated from the supplied app icon). That folder is the Android icon mechanism.

## 3. Plugins

`RematchLike.uproject` ships with MetaHuman plugins present but DISABLED:
MetaHumanCharacter, MetaHuman, MetaHumanSDK all `"Enabled": false`.
Keep them disabled for packaging: with them enabled UnrealBuildTool fails with
"MetaHuman.uplugin is referenced via RematchLike.uproject with a mismatched
'SupportedTargetPlatforms' field" and the Android build stops with ExitCode 6.

If MetaHuman content is wanted later: enable the three plugins, and note that the
engine's MetaHuman plugin content (`/MetaHumanCharacter`) is only visible to the
asset registry after an explicit `scan_paths_synchronous(["/MetaHumanCharacter"])`
in the editor / a python commandlet. It contains SKM_Body on `metahuman_base_skel`
and a real locomotion set under `/MetaHumanCharacter/Optional/Animation/UEFNAnimPreset/Locomotion`
(AS_MH_Neutral_Stand_Idle_Loop, AS_MH_Neutral_Walk_Loop_F, AS_MH_Neutral_Run_Loop_F).

## 4. Building

Headless editor build (as the non-root user):

```
runuser -u user -- env HOME=/home/user \
  /opt/UnrealEngine/Engine/Build/BatchFiles/Linux/Build.sh RematchLikeEditor Linux Development \
  -project=/opt/rematch/RematchLike.uproject -waitmutex
```

Cook + package: `bash /home/user/make_apk3.sh` (copy in `ue5/tools/make_apk3.sh`).
It runs, as the non-root user:

1. `UnrealEditor-Cmd <uproject> -run=Cook -TargetPlatform=Android -unattended -unversioned -fileopenlog -stdout -abslog=/home/user/cook_manual.log`
   The cook is expected to exit non-zero on a harmless `FBodyInstance::GetSimplePhysicalMaterial`
   CDO warning; the cook itself completes.
2. `RunUAT.sh BuildCookRun -platform=Android -skipcook -build -package -stage -clientconfig=Development -archivedirectory=/home/user/apk -allmaps -nocompileeditor`
3. The APK lands under `/home/user/apk`.

Rules learned the hard way:

- Never run the cook as root: the engine prints "Refusing to run with the root privileges"
  and aborts (exit 134). Run everything as the `user` account.
- The build user needs `HOME=/home/user` and the Android env vars (JAVA_HOME, ANDROID_HOME,
  ANDROID_SDK_ROOT, NDKROOT) exported.
- `-skipcook` is required because the cook step always exits non-zero.

## 5. Content pipeline (how the art got in)

- Image imports: headless python commandlet
  `UnrealEditor-Cmd <uproject> -run=pythonscript -script=<file.py> -unattended -nosplash -nullrhi`
  with `unreal.AssetImportTask` per file. Textures land in `/Game/Art`, `/Game/UI`, audio in `/Game/Audio`.
- Materials CANNOT be compiled with `-nullrhi` ("this editor has no renderer"); build the graph,
  skip `recompile_material`, save, and let the material compile when the game loads it.
  `-AllowCommandletRendering` did not help.
- Procedural audio: generated with ffmpeg (`aevalsrc` / `anoisesrc` + filters), 44.1 kHz stereo WAV,
  imported as SoundWave; `amb` has `looping = true` set via python.
- Sky: `M_SkyTex` unlit, opaque, two-sided, equirect texture sampled with `(u, 1-v)`
  (the engine sphere's V runs bottom-to-top), applied to a scaled sphere dome.

## 6. Running the game for a screenshot (headless box + Xvfb)

- `bash /root/run_game.sh` starts the game on `DISPLAY=:20` (Xvfb), windowed 1280x792.
- `bash /root/grab.sh <out.png>` raises the window and grabs 1066x600.
- Kill stale instances with `pgrep -f "Remat[c]hLike"` (the bracket avoids matching the kill command itself).

## 7. Repo layout

- `ue5/Source/RematchLike` - all C++ (pitch, stands, crowd spawner, characters, ball, game mode, HUD, camera).
- `ue5/Content` - all imported art, materials, audio, UI textures.
- `ue5/Config` - DefaultEngine.ini, DefaultGame.ini, scalability.
- `ue5/Build/Android/res` - launcher icons.
- `ue5/tools` - build/run/grab/package helper scripts and the generated sfx wavs.
- `ue5/BUILD.md` - earlier build notes.

The APK is deliberately NOT in git: the repo rejects binaries (pre-receive hook).
Build it from this checkpoint with the steps in section 4.

## 8. Faces (how the heads get a face without a face mesh)

The mannequin head is part of the single body material slot, so faces are painted by the body
material itself, not by a second material or a component.

- `M_KitRegions` (`Content/Materials`) samples `FaceTexture` (a Texture Object Parameter) and
  linearly interpolates it over the base colour, masked to the front of the head band.
- Mapping, in the material's local-position graph: u = (X + C24) * C25 with C24 = 8.5 and
  C25 = 1/17 (head is about 17 cm wide); v comes from the head Z band with C26 = 180 and
  C27 = -1/24. C30 = 156 and C32 = 182 bound the head band, C28/C29/C31/C33 shape the mask.
- Six face cards live at `Content/Art/face_0*` and are flat vector art in the kit palette:
  hair mass at the temples, thick brows, large eyes, a smile. Thin features disappear at the
  20-40 px a head actually occupies on screen, so the cards are deliberately bold.
- `ARLCharacter::ApplyTeamColour()` assigns one card per player with
  `SetTextureParameterValue("FaceTexture", ...)`.
- Debug: `-facecloseup` and `-faceprobe` command-line flags exist (probe swaps in a banded
  calibration texture). Note the close-up camera path does not currently take over the view -
  judge the face from the normal gameplay camera instead.

Constants that were tried and look wrong: C26 = 176 with C27 = -1/22 pushes the mouth onto the
neck, and C26 = 182 with C27 = -1/16 pulls the hair band over the whole face. 180 / -1/24 is the
framing that reads.

## 9. HUD layout constants (all in `RLHUD.cpp`, 1280x720 reference units)

- Buttons: BtnR 40, ring radius 76, ring centre (1128, 512); Shoot at +ring on X, Sprint at
  +ring on Y, Pass at -ring X, Tackle at -ring Y.
- Radar: centre (1181, 152), radius 59. The y value matters: at 99 the disc sat directly under
  the stadium roof beam and read as sliced. 152 keeps the whole disc plus margin inside the
  safe area at 16:9 and 20:9.
- Thumb stick: centre (152, 566), radius 92, dark fill with a light inner hairline and a solid
  dark knob with a light rim.

## 10. The APK

- Built from `characters` (commit 66529c5 or later) and published on the orphan branch `apk`
  through Git LFS, so the download survives the build box:
  https://github.com/mohamedelsayed-dev/coach26/raw/apk/RematchLike-arm64.apk
- A full rebuild with a warm DDC takes about 35 s to cook and about 50 s to package; the LFS
  push of the 179 MB APK is the slow part at roughly a minute.
