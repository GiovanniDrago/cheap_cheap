## Release Policy

- Automated builds, generic release requests, and the Spec Kit `after_implement` hook publish or
  update the rolling GitHub pre-release (`test-latest`) only.
- Pre-releases MUST NOT be marked latest, MUST NOT create `v*` tags, MUST NOT edit `pubspec.yaml`,
  and MUST NOT use the stable release script.
- Official stable `vX.Y.Z` releases MUST be published only on explicit maintainer request through
  the documented stable release command or script.
- Pre-release assets MUST NOT be used for F-Droid metadata or app update checks; both consume the
  latest stable release only.
- Pre-release gates and builds are local-first when the machine has enough resources; checks use
  `checksAllowed` (~2 GB available), while Android builds use `buildAllowed` (8 GB default, 10 GB
  on Android-kernel/aarch64 hosts). When Flutter/Android SDK/signing are unavailable or the
  relevant flag is false, fall back to GitHub Actions instead of risking an out-of-memory crash.
- Local Gradle builds MUST use capped JVM/Gradle memory and never run parallel heavy jobs; never
  build locally when `buildAllowed=false`, even if `checksAllowed=true`.
