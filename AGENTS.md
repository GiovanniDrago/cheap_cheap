# AGENTS.md

Guidance for AI coding agents working in this repository.

## Language Policy (NON-NEGOTIABLE)

All repository content MUST be written in English, including:

- source code, identifiers, comments, and doc comments
- tests, scripts, and configuration files
- commit messages and pull request descriptions
- documentation and Spec Kit artifacts (constitution, specifications, plans, tasks,
  checklists)

User-facing strings MUST NOT be hardcoded. They MUST live in the ARB localization files and be
provided in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`. Languages other than English
are allowed only inside localized user-facing resources.

Existing non-English content MUST be migrated to English when it is next modified.

## Source of Truth

`.specify/memory/constitution.md` defines the project principles. Read it before planning or
implementing any change. When this file and the constitution disagree, the constitution wins.

## Spec-Driven Development

Features follow the Spec Kit workflow:

1. `/speckit.specify`
2. `/speckit.plan`
3. `/speckit.tasks`
4. `/speckit.implement`

Use `/speckit.clarify` and `/speckit.analyze` when requirements or artifacts need validation.

## Release Policy

- Automated builds, generic release requests, and the Spec Kit `after_implement` hook MUST publish
  or update the rolling GitHub pre-release (`test-latest`) only.
- Pre-releases MUST NOT be marked latest, MUST NOT create `v*` tags, MUST NOT edit `pubspec.yaml`,
  and MUST NOT use the stable release script.
- Official stable `vX.Y.Z` releases MUST be published only on explicit maintainer request through
  `/speckit.flutter-github-release.publish` or `/speckit.flutter-github-release.close-release`
  (or the explicit release script request), after the stable release confirmation.
- Pre-release assets MUST NOT be used for F-Droid metadata or app update checks; both consume the
  latest stable release only.
- Pre-release gates and builds are local-first when the machine is suitable, with separate limits:
  `check_resources.py` must report `checksAllowed=true` for local `flutter analyze`/`flutter test`
  and `buildAllowed=true` for a local Android build (8 GB available by default, 10 GB on
  Android-kernel/aarch64 hosts). When only checks are allowed, run checks locally and use GitHub
  Actions for the build. Never start a local Android build when `buildAllowed=false` or signing is
  missing, and always cap Gradle/JVM memory for local builds.

## Quality Gates

- `flutter analyze` MUST pass without errors.
- `flutter test` MUST pass.
- Changes to financial calculations, statistics, migrations, or sync MUST include tests.
- Never commit secrets. Public or publishable client keys are allowed; private credentials are
  not.
