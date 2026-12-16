# Build notes

## Live
- Web preview: https://mohamedelsayed-dev.github.io/coach26/ (Compatibility renderer, preview only)
- Android APK: built locally, uploaded as a GitHub release asset
  https://github.com/mohamedelsayed-dev/coach26/releases/download/v0.1-android/coach26.apk
- Push: git push "https://x-access-token:$(cat /tmp/ghtoken)@github.com/mohamedelsayed-dev/coach26.git" HEAD:refs/heads/main

## Toolchain (workspace box)
- Godot: /downloads/godot/Godot_v4.8-stable_linux.x86_64
- Blender 4.2.3: /downloads/blender-4.2.3-linux-x64/blender
- JDK 17: ~/.local/share/godot/java-sdk-17
- Android SDK: ~/.local/share/godot/android-sdk (build-tools 34.0.0 + 36.1.0, platforms 34 + 36)
- Debug keystore: ~/.local/share/godot/keystores/debug.keystore (storepass android, alias androiddebugkey)

## Android export
    export JAVA_HOME=$HOME/.local/share/godot/java-sdk-17
    export PATH=$JAVA_HOME/bin:$PATH
    godot --headless --path . --export-debug "Android" build/coach26.apk
Then upload the APK as a release asset (see /tmp/rel.json pattern) - never commit build/.

## MakeHuman characters via MPFB2 (CC0)
- MPFB2 installed as a Blender extension from /tmp/mpfb_ext.zip:
    blender -b --command extension install-file /tmp/mpfb_ext.zip --repo user_default --enable
- Headless generation script (/tmp/mk4.py):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    HumanService.create_human()
    HumanService.add_builtin_rig(bpy.context.scene.objects["Human"], "default")   # 163 bones
    bpy.ops.export_scene.gltf(filepath=".../assets/players/mh_human.glb", export_format='GLB', export_skins=True)
- Output: assets/players/mh_human.glb, 19k verts, 163-bone rig.

## Animation library (CC0)
- Quaternius Universal Animation Library on itch.io. The download_url POST works:
    POST https://quaternius.itch.io/universal-animation-library/download_url with csrf_token -> {"url": ...}
- The file endpoint needs more work: the standard zip upload_id is 17958403, the /file/ POST returned HTML.
- Next: either finish the itch flow (csrf from the download page, follow redirects) or find a mirror.

## Renderer
- Web: gl_compatibility (project.godot renderer/rendering_method.web)
- Android: forward_plus (renderer/rendering_method and .mobile)
- Compatibility supports: SSAO, glow, ACES, adjustments, depth fog, baked lightmap *rendering*.
  Not supported: SDFGI, VoxelGI, SSIL, volumetric fog, DOF, SSR.
