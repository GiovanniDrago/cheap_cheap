# Pre-release workflow and release policy

Read this before creating release automation or publishing any build.

## Policy

- **Local-first with safe CI fallback**: run quality gates and pre-release builds locally when the
  machine has enough memory and the needed Flutter/Android/signing tooling; otherwise use GitHub
  Actions. Never risk an OOM on a constrained machine.
- Automated builds, generic release requests, and the Spec Kit `after_implement` hook publish a
  **rolling pre-release** only.
- Rolling pre-releases use a tag that does not start with `v` (default `test-latest`), are created
  with `gh release create/edit --prerelease --latest=false`, and never change the latest stable
  release.
- Pre-releases never edit `pubspec.yaml`, never create a `v*` tag, and never run
  `scripts/tag-release.sh`.
- A stable release requires an explicit user request or an explicit Spec Kit command
  (`speckit.flutter-github-release.publish` / `speckit.flutter-github-release.close-release`).
- Never promote a pre-release to stable automatically. Never use pre-release assets for F-Droid
  metadata.
- `flutter-update-checker` uses `/releases/latest`, which excludes draft and pre-release releases,
  so users only receive stable releases.

## Workflow pattern

Create `.github/workflows/android-test-build.yml` alongside the stable
`.github/workflows/android-release-build.yml`. Adapt placeholders to the project.

```yaml
name: Android Test Build

on:
  workflow_dispatch:
    inputs:
      abi:
        description: 'ABI to build (or all)'
        type: choice
        options:
          - arm64-v8a
          - armeabi-v7a
          - x86_64
          - all
        default: arm64-v8a
      skip_checks:
        description: 'Skip flutter analyze/test (already passed locally)'
        type: boolean
        default: false

concurrency:
  group: android-test-build-${{ github.ref }}
  cancel-in-progress: false

env:
  PRE_RELEASE_TAG: test-latest

jobs:
  build-android-test:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    outputs:
      app_version: ${{ steps.version.outputs.app_version }}
      abi_label: ${{ steps.version.outputs.abi_label }}
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4
        with:
          fetch-depth: 0
          fetch-tags: true

      - name: Set up Java
        uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'

      - name: Set up Flutter
        uses: subosito/flutter-action@v2
        with:
          channel: 'stable'
          cache: true

      - name: Install dependencies
        run: flutter pub get --enforce-lockfile

      - name: Analyze
        if: ${{ github.event.inputs.skip_checks != 'true' }}
        run: flutter analyze

      - name: Run tests
        if: ${{ github.event.inputs.skip_checks != 'true' }}
        run: flutter test

      - name: Compute test version
        id: version
        run: |
          latest_tag="$(git tag --list 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1 || true)"
          if [[ -n "$latest_tag" ]]; then
            version="${latest_tag#v}"
            IFS='.' read -r major minor patch <<< "$version"
            next_patch=$((10#$patch + 1))
            base_version="${major}.${minor}.${next_patch}"
            base_build=$((10#$major * 10000 + 10#$minor * 100 + next_patch))
          else
            raw_version="$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml | head -n 1)"
            raw_build="$(sed -n 's/^version: [^+]*+\([0-9]*\).*/\1/p' pubspec.yaml | head -n 1)"
            base_version="${raw_version:-0.0.1}"
            base_build=$((10#${raw_build:-1}))
          fi
          app_version="${base_version}-test.${GITHUB_RUN_NUMBER}"
          echo "app_version=${app_version}" >> "$GITHUB_OUTPUT"
          echo "build_number=${base_build}" >> "$GITHUB_OUTPUT"
          echo "abi=${INPUT_ABI}" >> "$GITHUB_OUTPUT"
        env:
          INPUT_ABI: ${{ github.event.inputs.abi || 'arm64-v8a' }}

      - name: Decode keystore
        run: |
          echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 --decode > android/app/release.keystore

      - name: Create key.properties
        run: |
          echo "storePassword=${{ secrets.KEYSTORE_PASSWORD }}" > android/key.properties
          echo "keyPassword=${{ secrets.KEY_PASSWORD }}" >> android/key.properties
          echo "keyAlias=${{ secrets.KEY_ALIAS }}" >> android/key.properties
          echo "storeFile=release.keystore" >> android/key.properties

      - name: Build test APKs
        env:
          APP_VERSION: ${{ steps.version.outputs.app_version }}
          BUILD_NUMBER: ${{ steps.version.outputs.build_number }}
        run: |
          abi_input="${{ steps.version.outputs.abi }}"
          if [[ "$abi_input" == "all" ]]; then
            specs=("armeabi-v7a:android-arm" "arm64-v8a:android-arm64" "x86_64:android-x64")
          else
            case "$abi_input" in
              armeabi-v7a) specs=("armeabi-v7a:android-arm") ;;
              arm64-v8a) specs=("arm64-v8a:android-arm64") ;;
              x86_64) specs=("x86_64:android-x64") ;;
              *) echo "Unsupported ABI: $abi_input" >&2; exit 1 ;;
            esac
          fi
          mkdir -p dist
          for spec in "${specs[@]}"; do
            abi="${spec%%:*}"
            platform="${spec#*:}"
            flutter build apk --release --split-per-abi \
              --target-platform="$platform" \
              --build-name "$APP_VERSION" \
              --build-number "$BUILD_NUMBER"
            cp "build/app/outputs/flutter-apk/app-${abi}-release.apk" \
              "dist/<AppName>-${APP_VERSION}-${abi}.apk"
          done
          (cd dist && sha256sum *.apk > SHA256SUMS)

      - name: Upload test APK artifact
        uses: actions/upload-artifact@v4
        with:
          name: android-test-${{ github.run_number }}
          path: |
            dist/*.apk
            dist/SHA256SUMS
          if-no-files-found: error
          retention-days: 14

  publish-prerelease:
    needs: build-android-test
    runs-on: ubuntu-latest
    permissions:
      contents: write
    steps:
      - name: Download test APK artifact
        uses: actions/download-artifact@v4
        with:
          name: android-test-${{ github.run_number }}
          path: dist

      - name: Publish rolling pre-release
        env:
          GH_TOKEN: ${{ github.token }}
          APP_VERSION: ${{ needs.build-android-test.outputs.app_version }}
        run: |
          tag="${PRE_RELEASE_TAG}"
          if [[ "$tag" == v* || "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            echo "Rolling pre-release tag must not be a stable v* tag" >&2
            exit 1
          fi
          title="<AppName> test build ${APP_VERSION}"
          notes="Rolling pre-release for testing builds. Not an official release. Commit: ${GITHUB_SHA}. Workflow run: ${GITHUB_RUN_ID}."
          if gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
            gh release edit "$tag" --repo "$GITHUB_REPOSITORY" --title "$title" --notes "$notes" --prerelease --latest=false
            gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json assets --jq '.assets[].name' | while read -r asset; do
              gh release delete-asset "$tag" "$asset" --repo "$GITHUB_REPOSITORY" --yes
            done
          else
            gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" --title "$title" --notes "$notes" --prerelease --latest=false
          fi
          gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber dist/*
```

## Local-first execution and memory safety

Before running local quality gates or builds:

1. Run `scripts/check_resources.py` (or the copy bundled with the Spec Kit extension). It reports
   `checksAllowed` and `buildAllowed` separately:
   - `checksAllowed=true` requires roughly 2 GB available (`ANDROID_CHECKS_MIN_AVAILABLE_MB`);
   - `buildAllowed=true` requires 8 GB available by default and **10 GB on Android-kernel/aarch64
     hosts** (`ANDROID_BUILD_MIN_AVAILABLE_MB` overrides both);
   - on hosts such as Android 16 kernel aarch64 VMs, Android/Gradle builds need much more RAM than
     checks: do **not** build locally when `buildAllowed=false`, even if `checksAllowed=true`.
2. Local checks: `flutter analyze` and `flutter test` may run locally when `checksAllowed=true`;
   if they pass, dispatch the workflow with `skip_checks=true` when only the APK still needs to be
   built.
3. Local signed pre-release build: allowed only when `buildAllowed=true`, Flutter + Android SDK are
   installed, and release signing is available either via `android/key.properties` or environment
   variables `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS`.
   - Apply memory caps from `check_resources.py`: single Gradle worker, daemon off, and
     `GRADLE_OPTS="-Dorg.gradle.daemon=false -Dorg.gradle.parallel=false -Dorg.gradle.workers.max=1 -Dorg.gradle.jvmargs=-Xmx<heap_mb>m -XX:MaxMetaspaceSize=512m"`.
   - Stop the Gradle daemon after the build and restore/delete any temporary signing files.
   - If the build fails or is killed with exit 137/OOM, stop and retry only through
     `--mode actions`; never retry locally with more memory/workers.
4. GitHub Actions fallback: push the branch, dispatch `android-test-build.yml` (with
   `skip_checks=true` only if local checks already passed), watch the run, and verify the rolling
   release is a pre-release and not latest.

When the project uses flavors (for example `github`), pass `--flavor <name>` and the matching
`--target` in local builds; the extension script can also infer them from the workflow.

## Adaptation rules

- Keep the pre-release workflow signed with the same release secrets and Gradle signing config as
  the stable workflow.
- Keep the build job read-only (`contents: read`) and isolate the write permission in the
  pre-release publish job.
- Default the `abi` input to `arm64-v8a` for fast test builds; accept all ABIs as an explicit input.
- Keep the `skip_checks` input so repeated checks can be skipped after successful local gates.
- Preserve the stable workflow trigger on `v*` tags. Pre-release tags must not match `v*`.
- If the project uses flavors, add `--flavor <name>` and adjust APK paths to
  `app-<abi>-<flavor>-release.apk`.
- Ensure ABI version codes stay above the latest stable version code (the `N * 10 + 1/2/3` scheme);
  the test APK must be upgradeable over the installed stable build.
- For shell triggers, dispatch the workflow with `gh workflow run android-test-build.yml --ref <branch>`.
- Verify after a pre-release that:
  - the rolling release is marked Pre-release and is not Latest;
  - `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name` still returns the last stable tag;
  - no new `v*` tag was created.
