#!/usr/bin/env bash
# Runs Flutter quality gates locally when the machine is suitable; otherwise
# reports that CI must run them. Never starts an Android build.
set -euo pipefail

fail() {
	printf '[local-checks] %s\n' "$*" >&2
	exit 1
}

usage() {
	cat <<'EOF'
Usage: run-local-checks.sh [--mode auto|local|skip]

Modes:
  auto   run local flutter analyze/test when resources and Flutter allow it,
         otherwise print QUALITY_GATE=deferred-to-ci and exit 0
  local  require local checks; fail if the machine is not suitable
  skip   do not run any check; print QUALITY_GATE=skipped

Output lines:
  QUALITY_GATE=local-pass|deferred-to-ci|skipped
  RESOURCE_MODE=<safe|balanced|blocked|unknown>
EOF
}

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
resource_script="$script_dir/check_resources.py"
mode="auto"

while [[ $# -gt 0 ]]; do
	case "$1" in
		--mode)
			[[ $# -ge 2 ]] || fail "Missing value for --mode"
			mode="$2"
			shift 2
			;;
		--help|-h)
			usage
			exit 0
			;;
		*)
			fail "Unknown argument: $1"
			;;
	esac
done

case "$mode" in
	auto|local|skip) ;;
	*) fail "Invalid --mode '${mode}'. Expected auto, local, or skip." ;;
esac

if [[ "$mode" == "skip" ]]; then
	printf 'QUALITY_GATE=skipped\n'
	printf 'RESOURCE_MODE=unknown\n'
	exit 0
fi

resource_mode="unknown"
available_mb="0"
checks_allowed=false
build_allowed=false
resource_json="$(mktemp)"
trap 'rm -f "$resource_json"' EXIT
if [[ -f "$resource_script" ]] && command -v python3 >/dev/null 2>&1; then
	if ! python3 "$resource_script" --json "$resource_json" >/dev/null 2>&1; then
		:
	fi
fi
if [[ -s "$resource_json" ]]; then
	eval "$(python3 - "$resource_json" <<'PY'
import json, shlex, sys
try:
    data = json.load(open(sys.argv[1]))
except Exception:
    data = {}
print("resource_mode=" + shlex.quote(str(data.get("mode", "unknown"))))
print("available_mb=" + shlex.quote(str(data.get("availableMb", 0))))
print("checks_allowed=" + shlex.quote(str(bool(data.get("checksAllowed", False))).lower()))
print("build_allowed=" + shlex.quote(str(bool(data.get("buildAllowed", False))).lower()))
PY
)"
fi

printf '[local-checks] Resource plan: mode=%s available=%sMB checksAllowed=%s buildAllowed=%s\n' \
	"$resource_mode" "$available_mb" "$checks_allowed" "$build_allowed"

if [[ "$checks_allowed" != "true" ]]; then
	if [[ "$mode" == "local" ]]; then
		fail "Local checks requested but the machine is not suitable (resource mode: ${resource_mode})."
	fi
	printf 'QUALITY_GATE=deferred-to-ci\n'
	printf 'RESOURCE_MODE=%s\n' "$resource_mode"
	printf 'CHECKS_ALLOWED=%s\n' "$checks_allowed"
	exit 0
fi

if ! command -v flutter >/dev/null 2>&1; then
	if [[ "$mode" == "local" ]]; then
		fail "Local checks requested but flutter is not available in PATH."
	fi
	printf 'QUALITY_GATE=deferred-to-ci\n'
	printf 'RESOURCE_MODE=%s\n' "$resource_mode"
	printf 'CHECKS_ALLOWED=%s\n' "$checks_allowed"
	exit 0
fi

printf '[local-checks] Running flutter analyze...\n'
flutter analyze || fail "flutter analyze failed."
printf '[local-checks] Running flutter test...\n'
flutter test || fail "flutter test failed."

printf 'QUALITY_GATE=local-pass\n'
printf 'RESOURCE_MODE=%s\n' "$resource_mode"
printf 'CHECKS_ALLOWED=%s\n' "$checks_allowed"
