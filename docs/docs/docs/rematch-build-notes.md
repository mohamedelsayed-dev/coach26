# Build notes: engine, models and asset pipeline

Decisions taken while building the Rematch-style 5v5 arcade football game.
Recorded here so they are not re-litigated later. Each entry names the licence.

## Engine and target

- Unreal Engine 5.9 (Linux binary install) on a rented RTX 3090, 24 GB VRAM.
- Shipping target is an Android APK (arm64). Desktop is a preview path only.

## Rendering

- APK path: baked lighting, Sky Atmosphere, ordinary mesh LODs.
- Lumen and Nanite are NOT in the shipping path. Epic documents Lumen on Android
  as experimental, limited to high-end Vulkan SM5 desktop-class rendering, with a
  significant performance cost, and explicitly not recommended for shipping.
  Nanite does not run in the standard mobile renderers.
- Lumen may be enabled in a desktop preview for screenshots only, never for the APK.
- A saturated arcade look with baked lighting and colour grading gets closer to the
  reference than realtime GI would on a phone.

## Players

- MetaHuman (free, Epic) for the characters, not generated meshes: a generated mesh
  has no usable skeleton, no blend shapes and no consistent face, and will not
  survive running and turning.
- Mobile limits from Epic's own tables: MetaHuman tops out at LOD 3 on iOS/Android,
  hair cards, maximum 2048 textures. Start there from the gameplay camera and spend
  detail only where a close-up needs it.
- Locomotion: Epic's Game Animation Sample with Motion Matching, under the engine's
  Animation Budget Allocator and Android device profiles rather than external crowd
  plugins.

## Static props and stadium dressing

Pipeline: Wan 2.2 generates the 2D image, TRELLIS.2 turns it into a textured mesh,
the GLB is imported into Unreal.

- Wan 2.2 (Wan-AI), Apache 2.0, runs locally. Used for 2D only: kit and shirt
  textures, advertising boards, crowd banners and flags, skyboxes and backdrops,
  grass and mowing-stripe textures.
- TRELLIS.2 (Microsoft), MIT, 4B parameters, needs 24 GB VRAM, outputs full PBR
  materials including opacity. Used for static props only: ball, corner flags,
  trophy, benches, dugouts, boards, cones, goal frames, signage, crowd props.
- Chosen over Hunyuan3D deliberately: its community licence carries carve-outs and
  is not licensed in some regions. Do not revisit.
- Do not generate players this way. See above.

## Audio

- MOSS-SoundEffect v2.0 (OpenMOSS), Apache 2.0 on weights and code, up to 30 s at
  48 kHz, generated locally and baked to WAV shipped inside the game. Peak VRAM is
  not published by the authors, so it is measured on the box before use.
- Not TangoFlux or AudioLDM2: noncommercial weights.

## Dialogue and career flow

- NotYetGames DlgSystem, MIT, supports 5.9. Used for career conversations, team
  selection and transfer talks. Its docs whitelist Android but there is no confirmed
  5.9 arm64 package, so packaging is smoke-tested first; if it breaks the APK, it is
  dropped for a plain data-driven conversation table.

## Materials and meshes

- Material Maker 1.8, MIT, for tileable grass with mowing stripes and kit fabric, as
  aligned colour, normal and roughness maps. Maps are exported offline and consumed
  by a simple mobile material in Unreal; its UE5 export is not assumed mobile-safe.
- Blender 5.2 LTS for cleaning TRELLIS meshes, generating ordinary mesh LODs and
  simple colliders, and rendering a fixed sky panorama if Sky Atmosphere is not enough.

## Performance QA

- Perfetto (Apache-2.0) against the real APK on a real device: frame-time spread,
  thermal slowdown, GPU counters where the handset exposes them. A crowded match
  segment cold is compared against sustained play before any visual setting is raised.
- A screenshot from the 3090 is not phone performance and is never treated as proof.

## Optional pilot

- OpenVAT (baked only) for one stand section: low-poly instanced fans with a few
  phase-offset loops near camera and cheaper tiers far away. It ships only if it wins
  frame time against static crowd cards on a device.

## Explicitly not used

- Unreal Canvas: generates concept art and images but supplies no models and needs a
  paid API key. Out of scope.
- A local language model to write code: a capable one does not fit in 24 GB and the
  card is worth more rendering.
- Kimodo, MediaPipe faces, TurboSequence, DLL Mass Units, Jolt, the archived ADPF
  plugin, and full Steam Audio acoustic simulation.
