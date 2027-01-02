---
description: Run quality gates and publish or update the rolling GitHub pre-release (local-first with GitHub Actions fallback)
---


<!-- Extension: flutter-github-release -->
<!-- Config: .specify/extensions/flutter-github-release/ -->
# Publish a Flutter GitHub pre-release

Use this command as the **default release action** after implementation or when the user asks to
release, deploy, or publish a test build. It publishes a rolling GitHub pre-release only. It must
never create a stable `vX.Y.Z` tag or release, edit `pubspec.yaml`, or mark a release as latest.

The command is **local-first by default**, with separate limits for checks and Android builds:
`checksAllowed` (about 2 GB available) enables local `flutter analyze`/`flutter test`, while
`buildAllowed` needs a much larger margin (8 GB available by default, 10 GB on Android
16/aarch64 hosts) plus Flutter, Android SDK, and release signing. When only checks are allowed it
runs checks locally and sends the build to GitHub Actions instead of risking an out-of-memory
crash.

## User Input

```text
$ARGUMENTS
```

Supported options passed through to the script:

- `--mode auto|local|actions` — `auto` (default) uses local work when safe and falls back to
  Actions; `local` requires local processing and fails if unsafe; `actions` forces GitHub Actions
- `--abi <name>` — target ABI (`arm64-v8a` default, `armeabi-v7a`, `x86_64`, or `all`)
- `--tag <tag>` — rolling pre-release tag (default `test-latest`; must not start with `v`)
- `--workflow <file>` — override the pre-release workflow file
- `--input key=value` — extra `workflow_dispatch` input for Actions mode (repeatable)
- `--flavor <name>` / `--target <path>` — optional local build overrides
- `--skip-checks` — skip local/CI `flutter analyze` and `flutter test` only when the exact commit
  was already validated
- `--no-push` — fail unless the current branch is already pushed

## Preconditions

Do not create or repair release automation here. The project must already contain:

- `pubspec.yaml` with a `version:` field;
- a `workflow_dispatch` workflow (default `.github/workflows/android-test-build.yml`) that creates
  or updates a rolling pre-release with `--prerelease` / `prerelease: true` and never touches
  stable `v*` tags.

If the workflow is missing, stop and recommend applying/updating the `flutter-github-deploy`
skill first. Never fall back to a stable release.

## Steps

1. From the repository root, run:

   ```bash
   .specify/extensions/flutter-github-release/scripts/publish-prerelease.sh $ARGUMENTS
   ```

   The script:
   - checks resources with `check_resources.py`, reporting `checksAllowed` and `buildAllowed`
     separately (blocked machines never run local work; machines with enough RAM for checks but
     not for an Android build run checks locally and build in Actions);
   - rejects uncommitted tracked changes and rolling tags starting with `v`;
   - runs `flutter analyze` and `flutter test` locally when `checksAllowed=true` and Flutter is
     available; otherwise lets GitHub Actions run them;
   - only when `buildAllowed=true` and Flutter, Android SDK, and release signing
     (`android/key.properties` or `KEYSTORE_BASE64`/`KEYSTORE_PASSWORD`/`KEY_PASSWORD`/
     `KEY_ALIAS`) are available, builds signed APK(s) locally with capped Gradle/JVM memory and
     publishes the rolling pre-release directly with `gh`;
   - otherwise pushes the branch, dispatches the workflow (with `skip_checks=true` when local
     checks already passed), waits for it, and verifies the rolling tag is a pre-release;
   - stops without publishing if local checks or the local build fail.

2. Summarize for the user:
   - execution path (`local` or `actions`) and resource mode;
   - local checks status (`local`, `actions`, or `skipped`);
   - branch and commit;
   - workflow run URL (Actions path) or local build version (local path);
   - rolling pre-release tag and URL;
   - published assets;
   - the current latest stable release tag (if any) to prove it did not change.

3. If quality gates, build, dispatch, or monitoring fail, report the exact failure and stop. Do
   not retry a failing local build automatically; recommend `--mode actions` if the machine ran
   out of memory. Do not create a stable tag or edit/delete stable releases.

## Rules

- This command is pre-release only. Never create a `v*` tag, never run `<repo-root>/scripts/tag-release.sh`,
  never edit `pubspec.yaml`, and never publish or mark a stable release.
- Never build locally when `buildAllowed=false`, even if `checksAllowed=true`; use GitHub Actions for the build.
- Never run local Android builds without capped Gradle/JVM memory settings.
- Never promote a pre-release to stable. A stable release requires an explicit user request and
  the `speckit.flutter-github-release.publish` or `speckit.flutter-github-release.close-release`
  command.
- Reply in the user's language.