# Flutter GitHub Release

Project-scoped Spec Kit extension for Flutter Android apps that already use the release automation
created by the `flutter-github-deploy` skill.

It enforces this release policy:

- **Pre-release is the default.** A generic release request or the `after_implement` hook publishes
  or updates the rolling GitHub pre-release only.
- **Stable releases are explicit.** Only `speckit.flutter-github-release.publish` or
  `speckit.flutter-github-release.close-release`, invoked on explicit user request, create a stable
  `vX.Y.Z` tag and release.

It adds three commands:

- `speckit.flutter-github-release.prerelease`
- `speckit.flutter-github-release.publish`
- `speckit.flutter-github-release.close-release`

## Pre-release command

`speckit.flutter-github-release.prerelease` is **local-first with a safe GitHub Actions fallback**
(`--mode auto`, the default):

1. validates the project and finds the `workflow_dispatch` pre-release workflow;
2. rejects uncommitted tracked changes and rolling tags that start with `v`;
3. runs a resource preflight (`check_resources.py`) using available RAM, cgroup limits, swap,
   CPU count, and platform (Android 16/aarch64 is recognized);
4. runs `flutter analyze` and `flutter test` locally when `checksAllowed=true` (at least 2 GB
   available) and Flutter is available; otherwise GitHub Actions runs them;
5. builds and publishes the rolling pre-release locally only when `buildAllowed=true` (at least
   8 GB available by default, 10 GB on Android-kernel/aarch64 hosts, configurable with
   `ANDROID_BUILD_MIN_AVAILABLE_MB`), Flutter + Android SDK, and release signing
   (`android/key.properties` or `KEYSTORE_BASE64`/`KEYSTORE_PASSWORD`/`KEY_PASSWORD`/`KEY_ALIAS`)
   are available;
6. otherwise pushes the branch, dispatches the workflow (with `skip_checks=true` when local checks
   already passed), waits for it, and verifies the rolling tag is a pre-release;
7. reports the execution path, resource mode, checks/build permission flags, run/pre-release URLs,
   assets, and latest stable tag.

Local builds always use capped Gradle/JVM memory (`-Xmx` from the resource plan, one worker, no
daemon) and never run when `buildAllowed=false` (including when checks are still allowed).
`--mode local` refuses to fall back; `--mode actions` forces GitHub Actions. `--skip-checks` skips
checks in both local and CI paths only when the exact commit was already validated.

The extension registers this command as an automatic `after_implement` hook, so a completed Spec
Kit implementation publishes a pre-release after its quality gates pass. It never creates a stable
tag, edits `pubspec.yaml`, or changes the latest stable release.

## Stable release commands

`speckit.flutter-github-release.publish`:

1. validates that `scripts/tag-release.sh` and a tag-triggered GitHub Actions release workflow exist;
2. computes the next semantic version from the latest `vX.Y.Z` tag and the commits since it;
3. shows the proposal and asks the user to confirm it or enter a different tag;
4. validates the chosen tag;
5. runs `./scripts/tag-release.sh <tag>`, which owns the version bump, commit, push, and tag;
6. monitors the GitHub Actions run when `gh` is available and reports the release URL and assets.

`speckit.flutter-github-release.close-release` marks remaining manual validation tasks complete (or
records explicit exceptions), merges the feature branch into `main`, and then runs the explicit
stable release workflow above.

If the release script or the stable workflow is missing, the stable commands stop with exit code
`10` and recommend installing/applying the `flutter-github-deploy` skill. They do not create the
release setup themselves.

## Version rules

The base stable version is the higher of the `pubspec.yaml` version and the latest `vX.Y.Z` tag.
The bump is derived from the commit subjects and bodies since the latest tag:

| Commit | Bump |
|---|---|
| `BREAKING CHANGE` or `!:` | `major` (`minor` when the current major is `0`) |
| `feat:` | `minor` |
| anything else | `patch` |

The build number is `major * 10000 + minor * 100 + patch`, matching `scripts/tag-release.sh`.

Pre-release builds use the next patch version with a `-test.<run>` suffix and a rolling tag such as
`test-latest`; they never create a `v*` tag and never count as the latest stable release.

If the latest tag is not available locally, or the current branch is behind or diverged from it, the
stable command cannot reliably read the commits since that release. In that case it warns and
defaults to a patch bump; the user can still type a different tag during confirmation.

## Install

From the `opencode-skills` repository, for one project:

```bash
./install.sh --extensions flutter-github-release --project /path/to/flutter_app
```

Or directly from the target project:

```bash
specify extension add --dev /path/to/opencode-skills/speckit/flutter-github-release --force
```

The target must be a Spec Kit project (it must contain `.specify/`). Extensions are project-scoped;
there is no global install location.

After updating the extension, review `.specify/extensions.yml` to confirm the `after_implement`
hook is enabled.

## Usage

```text
/speckit.flutter-github-release.prerelease
/speckit.flutter-github-release.prerelease --mode actions
/speckit.flutter-github-release.prerelease --mode local --abi all
/speckit.flutter-github-release.publish
/speckit.flutter-github-release.publish v1.4.0
/speckit.flutter-github-release.close-release
```

Stable commands still ask for confirmation when a tag is passed as an argument. `prerelease`
accepts `--mode auto|local|actions`, `--abi`, `--tag`, `--workflow`, `--input key=value`,
`--flavor`, `--target`, `--skip-checks`, and `--no-push`.

## Requirements

- `git`
- `bash` 4+ and GNU coreutils (`sort -V`, `seq`)
- Python 3.9+ for the resource preflight and `close-release-tasks.py`
- `gh` for dispatching and monitoring workflows or publishing local builds
- the release setup produced by `flutter-github-deploy`:
  - `scripts/tag-release.sh`
  - `.github/workflows/android-release-build.yml` (or another tag-triggered workflow that publishes
    a stable GitHub Release)
  - `.github/workflows/android-test-build.yml` (or another `workflow_dispatch` workflow that
    publishes a rolling pre-release with `--prerelease` / `prerelease: true`)
- local builds additionally require Flutter, the Android SDK, and release signing; otherwise the
  auto mode falls back to GitHub Actions

## Notes

- `plan-release.sh` and `publish-prerelease.sh` perform a best-effort `git fetch --tags origin` or
  remote branch check where needed. Set `PLAN_RELEASE_NO_FETCH=1` to skip the stable planning fetch.
- `publish-prerelease.sh` blocks on uncommitted tracked changes. Untracked files only produce a
  warning because they are not included in the build.
- `run-local-checks.sh` is used by `close-release`: it runs checks locally when the machine is
  suitable, otherwise returns `QUALITY_GATE=deferred-to-ci`; it never builds an APK.
- `close-release-tasks.py` only closes manual validation tasks and records release-close notes in
  `tasks.md`.
