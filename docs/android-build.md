# Free Android APK pipeline

The APK is built by GitHub Actions on GitHub's own free runners. No Android SDK on
anybody's machine, no Mac, no rented GPU box, no Google Play account.

Workflow: `.github/workflows/android.yml`. Run history:
https://github.com/mohamedelsayed-dev/coach26/actions/workflows/android.yml

## What it does on every push to `main`

1. Ubuntu runner, JDK 17 (temurin) and the Android SDK (`android-actions/setup-android`,
   platform-tools, android-35 platform, build-tools 35).
2. Downloads Godot 4.8-stable and its Android export templates into the runner.
3. Creates a signing key: the release keystore if the secrets below exist, otherwise a
   throwaway debug key generated inside the run.
4. Points Godot's editor settings at the SDK, the JDK and the key, imports the project,
   then exports `build/coach26.apk` (arm64, package `com.mohamed.coach26`).
5. Verifies the file with `apksigner verify --print-certs` and `aapt2 dump badging`.
6. Uploads the APK as the `coach26-apk` workflow artifact (30 days), and if the push was
   a tag `v*` also attaches it to that GitHub release.

## What it needs from Mohamed

- Nothing, to start: a debug-signed APK that installs by side-loading is produced today.
- For a release-signed APK that can be updated in place, two repository secrets under
  Settings > Secrets and variables > Actions:
  - `ANDROID_KEYSTORE_BASE64` - a keystore file, base64 encoded
  - `ANDROID_KEYSTORE_PASSWORD` - that keystore's password
  The keystore can be generated without any store account; it only has to be kept, because
  Android refuses an update signed with a different key.

## Getting the file

- Push to `main`, or run the workflow by hand (Actions > Build Android APK > Run workflow).
- Open the run, download the `coach26-apk` artifact, unzip it, copy the APK to the phone
  and install it (Android will ask to allow installing from that source).

## Free limits

Public repositories get unlimited GitHub Actions minutes, so this costs nothing and does
not consume a quota. Private repositories would draw on the account's included minutes.
