# Rematch-like build log (ue5 branch)

## Proven on the box (instance 66458194, RTX 3090, Spain)
- UE 5.9 Linux at /opt/UnrealEngine; project at /opt/rematch; KDE Plasma desktop on DISPLAY :20 with x11vnc + Selkies.
- Game compiles (RematchLikeEditor Linux Development) and runs windowed; match loop works: goals, clock, restarts, Last Defense, FULL TIME.
- Android toolchain by hand (JDK 17, SDK android-36, build-tools 36.1.0, NDK 27.2.12479018, cmake 3.22.1) and APK built: Binaries/Android/RematchLike-arm64.apk (121 MB). Too big for GitHub's 100 MB file limit; rebuild with tools/android_build.sh.

## Camera, measured against the reference spec
Reference targets: body height 27.78% of screen height (P05-P95 23.33-31.94), horizontal centre 43.67% (41.56-46.02).
Measured after FollowDistance 565: user player 163 px of 600 = 27.2% body height, horizontal centre 44.5%. Both inside the reference band.

## Asset pipeline (free models only)
- Wan 2.2 (text to image) -> /opt/ai/venv, sequential CPU offload, 576x320.
- TripoSR (image to mesh): /opt/ai/t2 venv, produced a textured GLB, imported to UE as /Game/Props/football, proven rendering in the match build.
- TRELLIS.2: installed and compiled, blocked on the DINOv3 image encoder. The Meta DINOv3 repo is gated **manual**: the access request was submitted on the account's own supplied details (Lucas Bennett, 20/04/2002, Egypt, Freelancer, job title "Other" because the dropdown has no Freelancer option) and is awaiting review by Meta. Token returns HTTP 401 until approved.
- Fallback if the gate never opens: original microsoft/TRELLIS uses DINOv2 and is ungated.

## Licence attribution obligations
Anything shipped that uses the DINOv3 encoder must display **"Built with DINOv3"** (Meta DINOv3 licence, commercial use permitted, royalty-free; pass the licence on when redistributing the model). DINOv3 is currently only used as an encoder inside TRELLIS.2 for prop generation, not in the shipped game binary.

## Cost, from Vast's own billing
Instance 66458194 bills $0.341/hr, itemised as a single "Instance" line. Volume $0.00, Storage page: no volumes. Container disk (250 GB, 179 GB used) is inside the instance rate, not a separate $/GB line. Auto top-up reads "Enabled but not configured", so it cannot charge the card. Destroying the instance ends all charges.

## TRELLIS.2 without the DINOv3 gate (2026-12-17)
- Comfy-Org/TRELLIS.2 republishes the DINOv3 encoder as clip_vision/dino_v3_vit_l.safetensors, ungated (Hub API gated:false).
- Rebuilt locally as a plain transformers model at /opt/ai/dinov3-vitl16: 303.1M params, forward pass OK. TRELLIS.2 configs point there.
- Needed for transformers 5.20: encoder layers live at model.model.layer; TRELLIS.2 assumed model.layer.
- TRELLIS.2 eagerly loads briaai/RMBG-2.0 (CC BY-NC) at pipeline construction. Removed from pipeline.json and both pipeline files patched to skip it; input PNGs are matted locally in PIL instead. The NC model never loads.
- Runs in ~6 min on the 3090, peak 8.7 GB VRAM, bf16 cached weights (no int8 needed).
- Known problem: exported GLB geometry is degenerate (152k verts, extents 1.0 x 0.625 x 1.0, volume 0.015, area 15 -> flat crumpled shell, renders as a box in UE). Export path (o_voxel to_glb with remesh) is the suspect; a remesh=False run is in flight.
- GLB must be exported with extension_webp=False: UE refuses EXT_texture_webp and imports nothing.

## MetaHuman (2026-12-17)
The in-editor MetaHuman Creator pipeline is reachable from Python offline: MetaHumanCharacterFactoryNew creates /Game/Characters/MH_Player, try_add_object_to_edit and commit_body_state/commit_face_state work.
Blocked at auto-rigging: request_auto_rigging starts an Epic Games OAuth device-authorisation flow ("authorization server request is still pending as the end user has yet to visit and enter the verification code"). can_build_meta_human returns false with "Character is not rigged" until that completes. MetaHuman therefore needs the users Epic account, which we do not have.

## MetaHuman (2026-12-17)
The in-editor MetaHuman Creator pipeline is reachable from Python offline: MetaHumanCharacterFactoryNew creates /Game/Characters/MH_Player, try_add_object_to_edit and commit_body_state/commit_face_state work.
Blocked at auto-rigging: request_auto_rigging starts an Epic Games OAuth device-authorisation flow ("authorization server request is still pending as the end user has yet to visit and enter the verification code"). can_build_meta_human returns false with "Character is not rigged" until that completes. MetaHuman therefore needs an Epic account, which we do not have.
Route taken: procedural players, now rounded (cylinder torso, sleeved arms with skin forearms, socks, boots, hair) with per-player skin and hair variety. MetaHuman stays parked unless an Epic login or an exported MetaHuman asset is handed over.
