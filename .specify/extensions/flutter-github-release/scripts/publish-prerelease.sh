#!/usr/bin/env bash
# Publishes or updates the rolling GitHub pre-release for the current branch.
#
# Default mode is auto: local-first when the machine has enough memory and the
# required Android signing/Flutter toolchain; otherwise it falls back to GitHub
# Actions. Local builds always use capped Gradle/JVM memory. This script never
# creates stable tags or edits pubspec.yaml.
set -euo pipefail

fail() {
	printf '[publish-prerelease] %s\n' "$*" >&2
	exit 1
}

warn() {
	printf '[publish-prerelease] warning: %s\n' "$*" >&2
}

usage() {
	cat <<'EOF'
Usage: publish-prerelease.sh [options]

Options:
  --mode <mode>       Execution mode: auto (default), local, or actions.
                      auto: run tests locally when possible and build locally when
                      memory, Flutter, Android SDK, and release signing are available;
                      otherwise fall back to GitHub Actions.
                      local: require local checks/build (fail instead of falling back).
                      actions: skip local work and use GitHub Actions for checks/build.
  --abi <name>        ABI to build (default: arm64-v8a).
                      Accepted: arm64-v8a, armeabi-v7a, x86_64, all.
  --tag <tag>         Rolling pre-release tag (default: test-latest).
  --workflow <file>   Workflow file name or path (default: auto-detect).
  --input key=value   Extra workflow_dispatch input for Actions mode (repeatable).
  --flavor <name>     Android flavor for local builds (default: read from workflow).
  --target <path>     Dart entrypoint for local builds (default: read from workflow).
  --skip-checks       Skip flutter analyze/test locally and in Actions.
                      Use only when the exact commit was already validated.
  --no-push           Do not push the branch; fail if origin is not up to date.
  --help              Show this help.

Local signing is detected from android/key.properties (with its storeFile) or from
KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, and KEY_ALIAS environment variables.
The rolling pre-release tag must not start with "v".
EOF
}

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
resource_script="$script_dir/check_resources.py"

mode="auto"
skip_checks=false
push_branch=true
abi="arm64-v8a"
release_tag="test-latest"
workflow_arg=""
flavor_override=""
target_override=""
declare -a extra_inputs=()

while [[ $# -gt 0 ]]; do
	case "$1" in
		--mode)
			[[ $# -ge 2 ]] || fail "Missing value for --mode"
			mode="$2"
			shift 2
			;;
		--abi)
			[[ $# -ge 2 ]] || fail "Missing value for --abi"
			abi="$2"
			shift 2
			;;
		--tag)
			[[ $# -ge 2 ]] || fail "Missing value for --tag"
			release_tag="$2"
			shift 2
			;;
		--workflow)
			[[ $# -ge 2 ]] || fail "Missing value for --workflow"
			workflow_arg="$2"
			shift 2
			;;
		--input)
			[[ $# -ge 2 ]] || fail "Missing value for --input"
			[[ "$2" == *=* ]] || fail "--input expects key=value"
			extra_inputs+=("$2")
			shift 2
			;;
		--flavor)
			[[ $# -ge 2 ]] || fail "Missing value for --flavor"
			flavor_override="$2"
			shift 2
			;;
		--target)
			[[ $# -ge 2 ]] || fail "Missing value for --target"
			target_override="$2"
			shift 2
			;;
		--skip-checks)
			skip_checks=true
			shift
			;;
		--no-push)
			push_branch=false
			shift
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
	auto|local|actions) ;;
	*) fail "Invalid --mode '${mode}'. Expected auto, local, or actions." ;;
esac

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	fail "Not a Git repository. Run this command from the Flutter project root."
fi

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

if [[ ! -f pubspec.yaml ]]; then
	fail "pubspec.yaml not found. This command only supports Flutter projects."
fi

if ! grep -Eq '^[[:space:]]*version:[[:space:]]*' pubspec.yaml; then
	fail "No version: field in pubspec.yaml. This command only supports Flutter projects."
fi

if [[ -z "$release_tag" || "$release_tag" == v* ]]; then
	fail "The rolling pre-release tag must not start with 'v' (got '${release_tag}'). Stable releases use vX.Y.Z tags."
fi

if ! git remote get-url origin >/dev/null 2>&1; then
	fail "No 'origin' remote. Configure the GitHub remote before publishing a pre-release."
fi

branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$branch" == "HEAD" || -z "$branch" ]]; then
	fail "Detached HEAD. Check out a branch before publishing a pre-release."
fi

status="$(git status --porcelain)"
if [[ -n "$status" ]]; then
	tracked_dirty="$(printf '%s\n' "$status" | grep -vE '^\?\?' || true)"
	untracked="$(printf '%s\n' "$status" | grep -E '^\?\?' || true)"
else
	tracked_dirty=""
	untracked=""
fi

if [[ -n "$tracked_dirty" ]]; then
	printf '%s\n' "$tracked_dirty" >&2
	fail "The working tree has uncommitted tracked changes. Commit them before publishing a pre-release."
fi

if [[ -n "$untracked" ]]; then
	untracked_count="$(printf '%s\n' "$untracked" | wc -l | tr -d ' ')"
	warn "${untracked_count} untracked file(s) are present and will not be included in the pre-release build."
fi

workflow_matches() {
	local file="$1"
	grep -Eq '^[[:space:]]*workflow_dispatch:' "$file" || return 1
	grep -Eq -- '--prerelease|prerelease:[[:space:]]*true' "$file" || return 1
}

workflow_file=""
if [[ -n "$workflow_arg" ]]; then
	if [[ -f "$workflow_arg" ]]; then
		workflow_file="$workflow_arg"
	elif [[ -f "$repo_root/$workflow_arg" ]]; then
		workflow_file="$repo_root/$workflow_arg"
	elif [[ -f "$repo_root/.github/workflows/$(basename "$workflow_arg")" ]]; then
		workflow_file="$repo_root/.github/workflows/$(basename "$workflow_arg")"
	else
		fail "Workflow not found: ${workflow_arg}"
	fi
	workflow_matches "$workflow_file" || fail "Workflow ${workflow_file} must use workflow_dispatch and publish a GitHub pre-release (--prerelease or prerelease: true)."
else
	preferred=".github/workflows/android-test-build.yml"
	if [[ -f "$preferred" ]] && workflow_matches "$preferred"; then
		workflow_file="$preferred"
	else
		while IFS= read -r candidate; do
			if workflow_matches "$candidate"; then
				workflow_file="$candidate"
				break
			fi
		done < <(find .github/workflows -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) -print 2>/dev/null | sort)
	fi
fi

if [[ -z "$workflow_file" ]]; then
	fail "No pre-release workflow found. Apply/update the \`flutter-github-deploy\` skill first (expected .github/workflows/android-test-build.yml using workflow_dispatch and --prerelease). No files were changed."
fi

workflow_name="$(basename "$workflow_file")"
workflow_has_skip_input=false
if grep -Eq '^[[:space:]]+skip_checks:' "$workflow_file"; then
	workflow_has_skip_input=true
fi

flavor="$flavor_override"
if [[ -z "$flavor" ]]; then
	flavor="$(grep -oE -- '--flavor[ =][^ ]+' "$workflow_file" | head -n1 | sed -E 's/^--flavor[ =]//' | tr -d "\"'" || true)"
fi
target="$target_override"
if [[ -z "$target" ]]; then
	target="$(grep -oE -- '--target[ =][^ ]+' "$workflow_file" | head -n1 | sed -E 's/^--target[ =]//' | tr -d "\"'" || true)"
fi

# --- Resource preflight -----------------------------------------------------
resource_json="$(mktemp)"
resource_output=""
if [[ -f "$resource_script" ]] && command -v python3 >/dev/null 2>&1; then
	if ! resource_output="$(python3 "$resource_script" --json "$resource_json" 2>&1)"; then
		warn "Resource preflight failed; treating the machine as unsuitable for local work."
	fi
fi

resource_mode="unknown"
available_mb="0"
jvm_heap_mb="1024"
checks_allowed=false
build_allowed=false
build_min_mb="0"
if [[ -s "$resource_json" ]]; then
	eval "$(python3 - "$resource_json" <<'PY'
import json, shlex, sys
try:
    data = json.load(open(sys.argv[1]))
except Exception:
    data = {}
print("resource_mode=" + shlex.quote(str(data.get("mode", "unknown"))))
print("available_mb=" + shlex.quote(str(data.get("availableMb", 0))))
print("jvm_heap_mb=" + shlex.quote(str(data.get("jvmHeapMb", 1024))))
print("checks_allowed=" + shlex.quote(str(bool(data.get("checksAllowed", False))).lower()))
print("build_allowed=" + shlex.quote(str(bool(data.get("buildAllowed", False))).lower()))
print("build_min_mb=" + shlex.quote(str(data.get("buildMinAvailableMb", 0))))
PY
)"
fi
rm -f "$resource_json"

printf '[publish-prerelease] Resource plan: mode=%s available=%sMB checksAllowed=%s buildAllowed=%s (buildMin=%sMB) jvmHeap=%sMB\n' \
	"$resource_mode" "$available_mb" "$checks_allowed" "$build_allowed" "$build_min_mb" "$jvm_heap_mb"
if [[ -n "$resource_output" && ( "$resource_mode" == "blocked" || "$build_allowed" != "true" ) ]]; then
	printf '%s\n' "$resource_output" >&2
fi

# --- Local capability detection --------------------------------------------
has_flutter=false
command -v flutter >/dev/null 2>&1 && has_flutter=true

has_android=false
if [[ -d android/app && ( -f android/app/build.gradle || -f android/app/build.gradle.kts ) ]]; then
	has_android=true
fi

signing_source="none"
store_file=""
local_store_file=""
if [[ -n "${KEYSTORE_BASE64:-}" && -n "${KEYSTORE_PASSWORD:-}" && -n "${KEY_PASSWORD:-}" && -n "${KEY_ALIAS:-}" ]]; then
	store_file="$(grep -oE 'storeFile=[A-Za-z0-9._-]+' "$workflow_file" | head -n1 | cut -d= -f2 || true)"
	keystore_name="$(grep -oE '> android/app/[A-Za-z0-9._-]+\.keystore' "$workflow_file" | head -n1 | awk '{print $NF}' | xargs -r basename || true)"
	if [[ -n "$keystore_name" ]]; then
		store_file="$keystore_name"
	fi
	if [[ -z "$store_file" ]]; then
		store_file="release.keystore"
	fi
	signing_source="env"
fi

if [[ "$signing_source" == "none" && -f android/key.properties ]]; then
	local_store_file="$(sed -nE 's/^[[:space:]]*storeFile[[:space:]]*=[[:space:]]*//p' android/key.properties | head -n1 | tr -d '\r"')"
	if [[ -n "$local_store_file" && -f "android/app/${local_store_file}" ]]; then
		signing_source="existing"
		store_file="$local_store_file"
	fi
fi

local_build_ready=false
if [[ "$build_allowed" == true && "$has_flutter" == true && "$has_android" == true && "$signing_source" != "none" ]]; then
	local_build_ready=true
fi

if [[ "$mode" == "local" ]]; then
	[[ "$checks_allowed" == true ]] || fail "Local mode requested but the machine is not suitable (resource mode: ${resource_mode}). Free memory or use --mode actions."
	[[ "$build_allowed" == true ]] || fail "Local build requested but this machine is not suitable for an Android build (available ${available_mb} MB, requires ${build_min_mb} MB; resource mode: ${resource_mode}). Local checks may still work; use --mode actions for the build."
	[[ "$has_flutter" == true ]] || fail "Local mode requested but flutter is not available in PATH."
	[[ "$has_android" == true ]] || fail "Local mode requested but no Android project was found under android/app."
	[[ "$signing_source" != "none" ]] || fail "Local mode requested but no release signing is available. Set android/key.properties or KEYSTORE_BASE64/KEYSTORE_PASSWORD/KEY_PASSWORD/KEY_ALIAS."
fi

# --- Decide path and checks -------------------------------------------------
execution="actions"
if [[ "$mode" != "actions" && "$local_build_ready" == true ]]; then
	execution="local"
fi

checks_label="skipped"
ci_skip_checks=false
if [[ "$skip_checks" == true ]]; then
	checks_label="skipped"
	if [[ "$execution" == "actions" ]]; then
		ci_skip_checks=true
	fi
elif [[ "$mode" == "actions" ]]; then
	checks_label="actions"
	ci_skip_checks=false
elif [[ "$checks_allowed" == true && "$has_flutter" == true ]]; then
	printf '[publish-prerelease] Running local flutter analyze...\n'
	flutter analyze || fail "flutter analyze failed. No pre-release was published."
	printf '[publish-prerelease] Running local flutter test...\n'
	flutter test || fail "flutter test failed. No pre-release was published."
	checks_label="local"
	if [[ "$execution" == "actions" ]]; then
		ci_skip_checks=true
	fi
else
	# Cannot run local checks (low memory or missing flutter): Actions runs them.
	checks_label="actions"
	ci_skip_checks=false
fi

# --- GitHub CLI prerequisite ------------------------------------------------
if ! command -v gh >/dev/null 2>&1; then
	fail "gh is required to publish or monitor the pre-release."
fi
if ! gh auth status >/dev/null 2>&1; then
	fail "gh is not authenticated. Run 'gh auth login' first."
fi

commit="$(git rev-parse HEAD)"

push_current_branch() {
	local remote_sha
	if [[ "$push_branch" == true ]]; then
		remote_sha="$(git ls-remote --heads origin "refs/heads/${branch}" 2>/dev/null | awk '{print $1}' | head -n1)"
		if [[ "$remote_sha" != "$commit" ]]; then
			printf '[publish-prerelease] Pushing %s (%s) to origin...\n' "$branch" "${commit:0:12}"
			git push -u origin "$branch"
		else
			printf '[publish-prerelease] Branch %s is up to date on origin.\n' "$branch"
		fi
	else
		remote_sha="$(git ls-remote --heads origin "refs/heads/${branch}" 2>/dev/null | awk '{print $1}' | head -n1)"
		if [[ "$remote_sha" != "$commit" ]]; then
			fail "--no-push was supplied but origin/${branch} is not at ${commit:0:12}."
		fi
	fi
}

report_release() {
	local release_url assets latest_stable is_prerelease
	if ! gh release view "$release_tag" >/dev/null 2>&1; then
		fail "Pre-release '${release_tag}' was not found after publishing."
	fi
	is_prerelease="$(gh release view "$release_tag" --json isPrerelease --jq '.isPrerelease')"
	if [[ "$is_prerelease" != "true" ]]; then
		fail "Release '${release_tag}' is not marked as a pre-release."
	fi
	release_url="$(gh release view "$release_tag" --json url --jq '.url')"
	assets="$(gh release view "$release_tag" --json assets --jq '[.assets[].name] | join(",")')"
	latest_stable="$(gh release view --json tagName --jq .tagName 2>/dev/null || true)"

	printf 'EXECUTION=%s\n' "$execution"
	printf 'RESOURCE_MODE=%s\n' "$resource_mode"
	printf 'CHECKS_ALLOWED=%s\n' "$checks_allowed"
	printf 'BUILD_ALLOWED=%s\n' "$build_allowed"
	printf 'LOCAL_CHECKS=%s\n' "$checks_label"
	printf 'BRANCH=%s\n' "$branch"
	printf 'COMMIT=%s\n' "$commit"
	printf 'PRE_RELEASE_TAG=%s\n' "$release_tag"
	printf 'PRE_RELEASE_IS_PRERELEASE=true\n'
	printf 'RELEASE_URL=%s\n' "$release_url"
	printf 'ASSETS=%s\n' "$assets"
	printf 'LATEST_STABLE=%s\n' "${latest_stable:-none}"
}

# --- Local path -------------------------------------------------------------
if [[ "$execution" == "local" ]]; then
	latest_tag="$(git tag --list 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n1 || true)"
	if [[ -n "$latest_tag" ]]; then
		version="${latest_tag#v}"
		IFS='.' read -r vmajor vminor vpatch <<< "$version"
		next_patch=$((10#$vpatch + 1))
		base_version="${vmajor}.${vminor}.${next_patch}"
		base_build=$((10#$vmajor * 10000 + 10#$vminor * 100 + next_patch))
	else
		raw_version="$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml | head -n1)"
		raw_build="$(sed -n 's/^version: [^+]*+\([0-9]*\).*/\1/p' pubspec.yaml | head -n1)"
		base_version="${raw_version:-0.0.1}"
		base_build=$((10#${raw_build:-1}))
	fi
	build_id="${LOCAL_BUILD_ID:-$(date -u +%Y%m%d%H%M%S)}"
	app_version="${base_version}-test.${build_id}"
	app_name="${PRE_RELEASE_APP_NAME:-$(sed -nE 's/^name:[[:space:]]*//p' pubspec.yaml | head -n1 | tr -d '\r"')}"
	app_name="${app_name:-app}"

	build_dir="$(mktemp -d)"
	signing_tmp_backup="$(mktemp -d)"
	created_key_properties=false
	created_keystore=false

	cleanup_local() {
		(cd "$repo_root/android" && ./gradlew --stop >/dev/null 2>&1) || true
		if [[ "$created_key_properties" == true ]]; then
			rm -f "$repo_root/android/key.properties"
			if [[ -f "$signing_tmp_backup/key.properties" ]]; then
				cp -p "$signing_tmp_backup/key.properties" "$repo_root/android/key.properties"
			fi
		fi
		if [[ "$created_keystore" == true ]]; then
			rm -f "$repo_root/android/app/${store_file}"
			if [[ -f "$signing_tmp_backup/${store_file}" ]]; then
				cp -p "$signing_tmp_backup/${store_file}" "$repo_root/android/app/${store_file}"
			fi
		fi
		rm -rf "$build_dir" "$signing_tmp_backup"
	}
	trap cleanup_local EXIT

	if [[ "$signing_source" == "env" ]]; then
		if [[ -f "$repo_root/android/key.properties" ]]; then
			cp -p "$repo_root/android/key.properties" "$signing_tmp_backup/key.properties"
		fi
		if [[ -f "$repo_root/android/app/${store_file}" ]]; then
			cp -p "$repo_root/android/app/${store_file}" "$signing_tmp_backup/${store_file}"
		fi
		printf '%s' "$KEYSTORE_BASE64" | base64 --decode > "$repo_root/android/app/${store_file}" || fail "Could not decode KEYSTORE_BASE64."
		{
			printf 'storePassword=%s\n' "$KEYSTORE_PASSWORD"
			printf 'keyPassword=%s\n' "$KEY_PASSWORD"
			printf 'keyAlias=%s\n' "$KEY_ALIAS"
			printf 'storeFile=%s\n' "$store_file"
		} > "$repo_root/android/key.properties"
		created_key_properties=true
		created_keystore=true
	fi

	if [[ "$abi" == "all" ]]; then
		specs=("armeabi-v7a:android-arm" "arm64-v8a:android-arm64" "x86_64:android-x64")
	else
		case "$abi" in
			armeabi-v7a) specs=("armeabi-v7a:android-arm") ;;
			arm64-v8a) specs=("arm64-v8a:android-arm64") ;;
			x86_64) specs=("x86_64:android-x64") ;;
			*) fail "Unsupported ABI: ${abi}" ;;
		esac
	fi

	export GRADLE_OPTS="-Dorg.gradle.daemon=false -Dorg.gradle.parallel=false -Dorg.gradle.workers.max=1 -Dorg.gradle.jvmargs=-Xmx${jvm_heap_mb}m -XX:MaxMetaspaceSize=512m"

	printf '[publish-prerelease] Building pre-release locally (%s, ABI %s, JVM heap %sMB)...\n' \
		"$app_version" "$abi" "$jvm_heap_mb"
	for spec in "${specs[@]}"; do
		abi_name="${spec%%:*}"
		platform="${spec#*:}"
		if [[ -n "$flavor" ]]; then
			apk_path="build/app/outputs/flutter-apk/app-${abi_name}-${flavor}-release.apk"
		else
			apk_path="build/app/outputs/flutter-apk/app-${abi_name}-release.apk"
		fi
		build_args=(flutter build apk --release)
		if [[ -n "$flavor" ]]; then
			build_args+=(--flavor "$flavor")
		fi
		if [[ -n "$target" ]]; then
			build_args+=(--target "$target")
		fi
		build_args+=(--split-per-abi --target-platform="$platform" \
			--build-name "$app_version" --build-number "$base_build")
		if ! "${build_args[@]}"; then
			fail "Local pre-release build failed. No pre-release was published. If the machine ran out of memory, re-run with --mode actions."
		fi
		case "$abi_name" in
			armeabi-v7a) label="arm" ;;
			arm64-v8a) label="arm64" ;;
			x86_64) label="x86_64" ;;
		esac
		cp "$apk_path" "$build_dir/${app_name}-${app_version}-${label}.apk"
	done
	(cd "$repo_root/android" && ./gradlew --stop >/dev/null 2>&1) || true
	(cd "$build_dir" && sha256sum *.apk > SHA256SUMS)

	push_current_branch

	title="${app_name} test build ${app_version}"
	notes="Rolling pre-release for testing builds. Not an official release. Commit: ${commit}. Local build: ${app_version}."
	if gh release view "$release_tag" >/dev/null 2>&1; then
		gh release edit "$release_tag" --title "$title" --notes "$notes" --prerelease --latest=false
		gh release view "$release_tag" --json assets --jq '.assets[].name' | while read -r asset; do
			gh release delete-asset "$release_tag" "$asset" --yes
		done
	else
		gh release create "$release_tag" --target "$commit" --title "$title" --notes "$notes" --prerelease --latest=false
	fi
	gh release upload "$release_tag" --clobber "$build_dir"/*

	report_release
	printf 'WORKFLOW=none\n'
	printf 'RUN_ID=none\n'
	printf 'RUN_URL=none\n'
	exit 0
fi

# --- GitHub Actions path ----------------------------------------------------
push_current_branch

declare -a dispatch_args=()
if grep -Eq '^[[:space:]]+abi:' "$workflow_file"; then
	dispatch_args+=(-f "abi=${abi}")
fi
if [[ "$ci_skip_checks" == true ]]; then
	if [[ "$workflow_has_skip_input" == true ]]; then
		dispatch_args+=(-f "skip_checks=true")
	else
		warn "Local checks passed but ${workflow_name} has no skip_checks input; CI will rerun them."
	fi
fi
for input in "${extra_inputs[@]}"; do
	dispatch_args+=(-f "$input")
done

printf '[publish-prerelease] Dispatching %s on %s...\n' "$workflow_name" "$branch"
gh workflow run "$workflow_name" --ref "$branch" "${dispatch_args[@]}"

run_id=""
run_url=""
for _ in $(seq 1 15); do
	result="$(gh run list --workflow "$workflow_name" --branch "$branch" --limit 20 \
		--json databaseId,headSha,createdAt,url \
		--jq '[.[] | select(.headSha == "'"${commit}"'")] | sort_by(.createdAt) | reverse | .[0] | "\(.databaseId) \(.url)"' 2>/dev/null || true)"
	if [[ -n "$result" && "$result" != "null null" ]]; then
		run_id="${result%% *}"
		run_url="${result#* }"
		break
	fi
	sleep 2
done

if [[ -z "$run_id" ]]; then
	fail "Workflow was dispatched but no run for commit ${commit:0:12} appeared. Check GitHub Actions manually; no stable release was changed."
fi

printf '[publish-prerelease] Watching run %s (%s)...\n' "$run_id" "$run_url"
if ! gh run watch "$run_id" --exit-status; then
	run_state="$(gh run view "$run_id" --json conclusion,status,url --jq '"\(.status)/\(.conclusion // "unknown") \(.url)"' 2>/dev/null || true)"
	fail "Pre-release workflow failed (${run_state:-run ${run_id}}). No stable release was changed."
fi

report_release
printf 'WORKFLOW=%s\n' "$workflow_name"
printf 'RUN_ID=%s\n' "$run_id"
printf 'RUN_URL=%s\n' "$run_url"
printf 'CI_SKIP_CHECKS=%s\n' "$ci_skip_checks"
