#!/usr/bin/env bash
# Serialize F-Droid heavy commands across agents and sessions.
#
# Usage:
#   with_resource_lock.sh <command> [args...]
#
# The lock is per user (XDG_RUNTIME_DIR). It prevents a build from running together with
# another build, a validation, or an APK download/verification.

set -euo pipefail

if [[ $# -eq 0 ]]; then
  echo "usage: $0 <command> [args...]" >&2
  exit 64
fi

runtime_dir="${XDG_RUNTIME_DIR:-/tmp}"
lock_dir="$runtime_dir/opencode"
lock_file="$lock_dir/fdroid-resource.lock"
timeout="${FDROID_RESOURCE_LOCK_TIMEOUT:-1800}"

mkdir -p "$lock_dir"

if command -v flock >/dev/null 2>&1; then
  exec flock -w "$timeout" "$lock_file" "$@"
fi

echo "warning: flock not found; running without the F-Droid resource lock" >&2
exec "$@"
