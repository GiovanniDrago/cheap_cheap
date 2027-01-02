---
description: Close manual validation tasks, merge the feature branch to main, and explicitly publish a stable Flutter GitHub release
---


<!-- Extension: flutter-github-release -->
<!-- Config: .specify/extensions/flutter-github-release/ -->
# Close Feature and Publish Stable Release

Use this command only on explicit user request after the feature's automated tests and manual
validation are complete. It marks the remaining manual validation tasks in `tasks.md` complete (or
leaves explicit exceptions open), merges the feature branch into `main`, and runs the explicit
stable release pipeline from `speckit.flutter-github-release.publish`.

Generic or automatic release requests must use `speckit.flutter-github-release.prerelease` instead.

## Arguments

The user input is:

```text
$ARGUMENTS
```

Supported options:

- `--except T045,T051` — comma-separated task IDs to leave unchecked. Exceptions must reference open manual validation tasks.
- `--reason TEXT` — reason recorded in `tasks.md` for the exceptions.
- `--dry-run` — print the planned task changes, branch/merge plan, and release plan without modifying files, merging, tagging, or pushing.
- `--tag vX.Y.Z` — optional candidate release tag passed to the release planning step; the release command still requires tag confirmation.
- `--direct` — merge locally into `main` instead of creating/merging a GitHub PR.
- `--skip-checks` — skip the quality gates before closing (use only when CI has already validated the exact commit). By default the gates run locally when the machine is suitable, otherwise they are deferred to CI; local APK builds are never run here.

Parse all options from `$ARGUMENTS`; reject unknown options or malformed values with a clear message and stop.

## Execution Steps

1. **Preflight**
   - Verify the current directory is the repository root and a clean git worktree (fail on uncommitted tracked changes; warn about untracked files).
   - Run `.specify/scripts/bash/check-prerequisites.sh --json --require-spec --require-tasks --include-tasks` and parse `FEATURE_DIR`.
   - Verify the current branch is a feature branch (`^[0-9]{3,}-` or timestamp `^[0-9]{8}-[0-9]{6}-`). Store the branch name.
   - Derive `TASKS="$FEATURE_DIR/tasks.md"`; fail if it does not exist.

2. **Inspect open tasks (read-only)**
   - Run:
     ```bash
     python3 .specify/extensions/flutter-github-release/scripts/close-release-tasks.py --tasks "$TASKS" \
       --except "<comma-separated exceptions, or empty>" \
       --reason "<reason, or empty>"
     ```
   - Parse the JSON output.
   - If `non_manual_open` is non-empty, stop and list those tasks: this command only closes manual validation tasks; implement or resolve code tasks first.
   - If `unknown_exceptions` or `non_manual_exceptions` is non-empty, stop and report the invalid `--except` IDs.
   - Show the detected manual tasks, the tasks that would be checked, and the exceptions that would remain open.

3. **Run automated quality gates**
   - If `--skip-checks` was provided, skip this step.
   - Otherwise run:
     ```bash
     .specify/extensions/flutter-github-release/scripts/run-local-checks.sh --mode auto
     ```
     This runs `flutter analyze` and `flutter test` locally only when the machine has enough
     resources and Flutter is available; on low-memory machines it prints
     `QUALITY_GATE=deferred-to-ci` and exits 0 instead of risking an out-of-memory crash. Stop on
     any non-zero exit. If the result is `deferred-to-ci`, rely on the PR/CI checks in step 6 and,
     for `--direct`, require the user to confirm CI already passed the exact commit.
   - Do not start a local APK build in this command; releases are built by GitHub Actions.
   - If `--dry-run` was provided, also run the read-only release planning step if available, show the candidate tag and warnings, and stop without editing, merging, pushing, tagging, or publishing.

4. **Confirm before mutation**
   - Show a concise summary:
     - feature directory and branch;
     - manual tasks that will be marked `[X]`;
     - exceptions that will remain `[ ]` and their reason;
     - whether merge will use a PR or `--direct`;
     - target branch `main` and that this will publish a **stable** release and trigger the stable release workflow after merge.
   - Ask for explicit confirmation (use the question tool when available). If the user declines, stop without changing anything.

5. **Mark tasks and commit**
   - Run the helper with `--apply`:
     ```bash
     python3 .specify/extensions/flutter-github-release/scripts/close-release-tasks.py --tasks "$TASKS" \
       --except "<comma-separated exceptions, or empty>" \
       --reason "<reason, or empty>" --apply
     ```
   - Stop if the helper exits non-zero or reports `changed: false` unexpectedly.
   - Review `git diff -- "$TASKS"`.
   - Commit with Conventional Commits, for example:
     `docs: close manual validation tasks for <feature-name>`

6. **Merge feature branch into main**
   - Push the feature branch.
   - If `--direct`:
     - `git checkout main`
     - `git pull --ff-only origin main`
     - merge the feature branch with a fast-forward or merge commit; if the merge fails, stop and report the exact state without force-pushing.
     - push `main` (`git push origin main`).
   - Otherwise use GitHub PRs when `gh` is authenticated and `origin` is a GitHub repository:
     - reuse an existing open PR for this branch if present, otherwise create one with `gh pr create --base main --head <branch>` and a concise title/body;
     - wait for checks when available, then merge with `gh pr merge --merge`; do not enable auto-merge or bypass branch protection;
     - switch back to `main`, pull `--ff-only origin main`, and verify the feature commit is on `main`.
   - If PR creation/merge is unavailable, stop and report the exact branch/PR state; do not fall back silently to direct merge unless `--direct` was requested.
   - Verify `git status --short` is clean and the current branch is `main`.

7. **Publish the stable release**
   - Execute the full explicit stable release workflow from `.specify/extensions/flutter-github-release/commands/speckit.flutter-github-release.publish.md` using the candidate `--tag` if supplied (otherwise no candidate):
     - run `.specify/extensions/flutter-github-release/scripts/plan-release.sh` from the repository root;
     - show the version proposal, bump reason, build number, and warnings;
     - ask the user to confirm or provide a different tag (never bypass confirmation, even when `--tag` was supplied);
     - validate a changed tag with `.specify/extensions/flutter-github-release/scripts/validate-tag.sh <tag> "<LATEST_VERSION>"`;
     - run `<repo-root>/scripts/tag-release.sh <tag>`; let that script own the `pubspec.yaml` bump, commit, push, and annotated tag;
     - monitor the tag-triggered stable release workflow with `gh run watch` when `gh` is available;
     - on success report the GitHub Release URL and asset names.
   - If the release fails after merge or tag creation, report exactly what was committed, pushed, and tagged; do not roll back automatically.

8. **Final report**
   - Report: feature branch merged, tasks checked, exceptions left open (if any), merge commit/PR URL, release tag, release URL, published assets, and any warnings.
   - Note that exceptions left open remain unchecked in `tasks.md` and in the release-close notes.
   - Reply in the user's language.