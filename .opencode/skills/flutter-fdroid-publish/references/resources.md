# Resource-aware publication

An F-Droid publication can run a Flutter/Gradle build, `fdroid` validation commands, APK
downloads, and two subagents. Start every heavy operation with the resource plan, not with
a blind parallel launch.

## 1. Check the machine before Phase 1

```bash
scripts/check_resources.py
```

The helper reads `/proc/meminfo`, cgroup v1/v2 limits, swap, and CPU count. It never
builds anything. It prints:

| Field | Meaning |
|---|---|
| `mode` | `blocked`, `safe`, or `balanced` |
| `availableMb` | Memory available to the publication |
| `heavyJobs` | Number of concurrent builds allowed (always 0 or 1) |
| `gradleWorkers` | Value for Gradle `--max-workers` (always 1) |
| `jvmHeapMb` | Heap cap for the Gradle/JVM build |
| `allowParallelLight` | Whether metadata Stage 1 may overlap the build |
| `reasons` | Why the mode was chosen |

Record `mode`, `availableMb`, `heavyJobs`, `gradleWorkers`, `jvmHeapMb`, and
`allowParallelLight` in the `resources` block of `fdroid-context.json`. Copy only those
fields; keep the full JSON as evidence. Re-run the check immediately before Phase 1 if
the interview took a long time.

After the work directory exists, save the evidence:

```bash
scripts/check_resources.py --json <workDir>/handoff/resources.json
```

Add `--strict` when you want a non-zero exit code for `blocked`; otherwise inspect the
`mode` field.

## 2. Modes

The default is automatic: the helper selects `safe` or `balanced` from the current memory,
and returns `blocked` when a build should not start.

| Mode | Condition | Scheduling |
|---|---|---|
| `blocked` | less than 2 GB available | Do not start a build. Ask the user to free RAM, then re-run the check. |
| `safe` | 2–6 GB available | `repo-prep` runs alone; metadata Stage 1 starts only after the build finishes. |
| `balanced` | at least 6 GB available and enough CPU | `repo-prep` and metadata Stage 1 may overlap; the build is still the only heavy job. |

`allowParallelLight` can be `false` even in `balanced` when swap is exhausted or the
machine has too few CPUs. Respect it.

## 3. One heavy job at a time

Never run these together, and never run two of them at once:

- `flutter build apk` / `./gradlew assembleRelease`;
- `flutter pub get` together with a build;
- `fdroid readmeta`, `rewritemeta`, `lint`, `checkupdates`;
- `validate_metadata.py --check-apks` or any APK download/verification;
- two publication runs from different OpenCode sessions.

`rewritemeta` writes the metadata file, so it must never race another validation.

Wrap every heavy command with the lock:

```bash
scripts/with_resource_lock.sh <command> [args...]
```

The lock is per user (`$XDG_RUNTIME_DIR/opencode/fdroid-resource.lock`) and waits up to
30 minutes by default. Override with `FDROID_RESOURCE_LOCK_TIMEOUT` if needed. If the lock
times out, stop and report it; do not retry with more parallelism.

## 4. Flutter build limits

Use the values from the resource plan:

```bash
export JVM_HEAP_MB="<jvmHeapMb>"
export GRADLE_OPTS="-Dorg.gradle.daemon=false \
  -Dorg.gradle.parallel=false \
  -Dorg.gradle.workers.max=1 \
  -Dorg.gradle.jvmargs=-Xmx${JVM_HEAP_MB}m -XX:MaxMetaspaceSize=512m"

scripts/with_resource_lock.sh flutter build apk --release --split-per-abi \
  --build-name "<versionName>" --build-number "<baseVersionCode>" ...
```

`flutter pub get` may run before the build; it is light, but do not run it concurrently
with another build. After the build, release the JVM memory:

```bash
(cd android && ./gradlew --stop) 2>/dev/null || true
```

If the build exits with code 137 or reports an OOM:

1. stop;
2. run `scripts/check_resources.py` again;
3. ask the user to close memory-heavy applications or move to a machine with more RAM;
4. retry with the same single-job settings, not with more workers.

## 5. Metadata and validation

Metadata Stage 1 (fork, categories, skeleton, MR body) is light. It may overlap the build
only when `allowParallelLight` is `true`.

Metadata Stage 2 runs `fdroid` validation. It must start only after the build has
finished. Wrap each heavy validation command:

```bash
scripts/with_resource_lock.sh "$FDROID_BIN" readmeta
scripts/with_resource_lock.sh "$FDROID_BIN" rewritemeta <packageId>
scripts/with_resource_lock.sh "$FDROID_BIN" lint -f <packageId>
scripts/with_resource_lock.sh "$FDROID_BIN" checkupdates --allow-dirty <packageId>
```

The parent runs `validate_metadata.py --check-apks` only after the metadata subagent has
finished, and wraps it the same way.

## 6. Optional hard cap

When `systemd-run` is available and the user wants a strict limit, run the build inside a
memory scope:

```bash
systemd-run --user --scope -p MemoryMax=4G -- \
  scripts/with_resource_lock.sh <build command>
```

A build that exceeds the cap fails cleanly instead of triggering the system OOM killer.
Use it only when the user accepts that a legitimate build may need a higher cap.

## 7. Stop conditions

Stop and ask the user when:

- `mode` is `blocked`;
- a build is killed with exit code 137 or reports OOM;
- the resource lock cannot be acquired within the timeout;
- the metadata subagent and the parent would need to run validation at the same time;
- `allowParallelLight` is false and the only way to continue would be to overlap work.
