#!/usr/bin/env python3
"""Validate the in-repo F-Droid metadata against release assets and fastlane data."""

from __future__ import annotations

import argparse
import fnmatch
import hashlib
import logging
import os
import re
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import yaml

logging.disable(logging.CRITICAL)
try:
    from loguru import logger

    logger.remove()
except Exception:
    pass

from androguard.core.apk import APK  # noqa: E402

REQUIRED_APP_FIELDS = (
    "Categories",
    "License",
    "AuthorName",
    "SourceCode",
    "IssueTracker",
    "Changelog",
    "RepoType",
    "Repo",
    "Builds",
    "AllowedAPKSigningKeys",
    "AutoUpdateMode",
    "UpdateCheckMode",
    "VercodeOperation",
    "UpdateCheckData",
    "CurrentVersion",
    "CurrentVersionCode",
)


def fail(message: str) -> None:
    raise SystemExit(f"[fdroid-metadata] ERROR: {message}")


def run(command: list[str], cwd: Path | None = None) -> str:
    result = subprocess.run(
        command,
        cwd=cwd,
        text=True,
        capture_output=True,
        check=False,
    )
    if result.returncode != 0:
        fail(f"Command failed: {' '.join(command)}\n{result.stderr.strip()}")
    return result.stdout.strip()


def download(url: str, destination: Path) -> None:
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "cheapcheap-fdroid-validator/1.0"},
    )
    with urllib.request.urlopen(request, timeout=120) as response:
        if response.status != 200:
            fail(f"GET {url} returned HTTP {response.status}")
        with destination.open("wb") as output:
            while chunk := response.read(1024 * 1024):
                output.write(chunk)


def git_file_exists(repo_root: Path, commit: str, path: str) -> bool:
    result = subprocess.run(
        ["git", "-C", str(repo_root), "cat-file", "-e", f"{commit}:{path}"],
        capture_output=True,
        check=False,
    )
    return result.returncode == 0


def git_file_text(repo_root: Path, commit: str, path: str) -> str:
    return run(["git", "-C", str(repo_root), "show", f"{commit}:{path}"])


def check_fastlane(repo_root: Path, commit: str, current_version_code: int) -> None:
    locale = "fastlane/metadata/android/en-US"
    for required in (
        f"{locale}/title.txt",
        f"{locale}/short_description.txt",
        f"{locale}/full_description.txt",
        f"{locale}/images/icon.png",
    ):
        if not git_file_exists(repo_root, commit, required):
            fail(f"Missing fastlane metadata at {commit[:12]}: {required}")

    title = git_file_text(repo_root, commit, f"{locale}/title.txt").strip()
    if not title:
        fail("Fastlane title.txt is empty")
    short = git_file_text(repo_root, commit, f"{locale}/short_description.txt").strip()
    if not short or len(short) > 80:
        fail(f"Fastlane short_description.txt must be 1..80 characters, got {len(short)}")
    full = git_file_text(repo_root, commit, f"{locale}/full_description.txt").strip()
    if not full:
        fail("Fastlane full_description.txt is empty")

    screenshots = run(
        [
            "git",
            "-C",
            str(repo_root),
            "ls-tree",
            "-r",
            "--name-only",
            commit,
            f"{locale}/images/phoneScreenshots",
        ]
    )
    if not screenshots.strip():
        fail("No phone screenshots found in fastlane metadata")

    changelog_path = f"{locale}/changelogs/{current_version_code}.txt"
    default_changelog_path = f"{locale}/changelogs/default.txt"
    if not git_file_exists(repo_root, commit, changelog_path) and not git_file_exists(
        repo_root, commit, default_changelog_path
    ):
        print(
            f"[fdroid-metadata] WARNING: missing changelog at {commit[:12]}: "
            f"{changelog_path} (and no default.txt)",
            file=sys.stderr,
        )


def check_release_tag(repo_url: str, version_name: str, expected_commit: str) -> None:
    tag = f"v{version_name}"
    output = run(["git", "ls-remote", "--tags", repo_url, f"refs/tags/{tag}*"])
    if not output:
        fail(f"Release tag {tag} not found at {repo_url}")
    peeled = None
    direct = None
    for line in output.splitlines():
        sha, ref = line.split("\t", 1)
        if ref == f"refs/tags/{tag}^{{}}":
            peeled = sha
        elif ref == f"refs/tags/{tag}":
            direct = sha
    actual = peeled or direct
    if actual != expected_commit:
        fail(
            f"Tag {tag} points to {actual}, expected metadata commit {expected_commit}"
        )


def git_tree_entries(repo_root: Path, commit: str) -> set[str]:
    output = run(
        ["git", "-C", str(repo_root), "ls-tree", "-r", "--name-only", commit]
    )
    entries: set[str] = set()
    for line in output.splitlines():
        if not line:
            continue
        parts = line.split("/")
        for index in range(1, len(parts)):
            entries.add("/".join(parts[:index]))
        entries.add(line)
    return entries


def check_rm_paths(repo_root: Path, commit: str, builds: list[dict]) -> None:
    tree = git_tree_entries(repo_root, commit)
    for build in builds:
        rm_paths = build.get("rm") or []
        if not isinstance(rm_paths, list):
            fail("rm must be a list of paths")
        for raw_entry in rm_paths:
            entry = str(raw_entry).rstrip("/")
            if any(character in entry for character in "*?["):
                matched = any(
                    fnmatch.fnmatchcase(path, entry) for path in tree
                )
            else:
                matched = entry in tree or any(
                    path.startswith(f"{entry}/") for path in tree
                )
            if not matched:
                fail(
                    f"rm path does not exist at {commit[:12]} "
                    f"(build {build.get('versionCode')}): {entry}"
                )


def validate_metadata(metadata_path: Path, repo_root: Path, check_downloads: bool) -> None:
    try:
        data = yaml.safe_load(metadata_path.read_text(encoding="utf-8"))
    except Exception as error:
        fail(f"Invalid YAML in {metadata_path}: {error}")
    if not isinstance(data, dict):
        fail("Metadata file must contain a YAML mapping")

    for field in REQUIRED_APP_FIELDS:
        if field not in data or data[field] in (None, "", []):
            fail(f"Missing required metadata field: {field}")

    categories = data["Categories"]
    if not isinstance(categories, list) or not categories:
        fail("Categories must be a non-empty list")

    anti_features = data.get("AntiFeatures", [])
    if isinstance(anti_features, dict):
        anti_features = list(anti_features)
    if not isinstance(anti_features, list):
        fail("AntiFeatures must be a list when present")
    if any(name in anti_features for name in ("NonFreeNet", "TetheredNet")):
        fail(
            "F-Droid variant is offline and must not declare "
            "NonFreeNet or TetheredNet"
        )

    package_id = metadata_path.stem
    builds = data["Builds"]
    if not isinstance(builds, list) or len(builds) != 3:
        fail("Expected three ABI build blocks")

    operations = data["VercodeOperation"]
    if not isinstance(operations, list) or len(operations) != len(builds):
        fail("VercodeOperation must have one entry per build block")

    allowed_keys_raw = data["AllowedAPKSigningKeys"]
    if isinstance(allowed_keys_raw, list):
        allowed_keys = [str(item).lower() for item in allowed_keys_raw]
    else:
        allowed_keys = [
            item.strip().lower()
            for item in str(allowed_keys_raw).split(",")
            if item.strip()
        ]
    if not allowed_keys or any(not re.fullmatch(r"[0-9a-f]{64}", key) for key in allowed_keys):
        fail("AllowedAPKSigningKeys must contain lowercase SHA-256 certificate hashes")

    max_version_code = max(int(build["versionCode"]) for build in builds)
    if int(data["CurrentVersionCode"]) != max_version_code:
        fail(
            f"CurrentVersionCode {data['CurrentVersionCode']} != max build "
            f"versionCode {max_version_code}"
        )

    expected_abi = {
        1: ("armeabi-v7a", "android-arm"),
        2: ("arm64-v8a", "android-arm64"),
        3: ("x86_64", "android-x64"),
    }
    commits = {str(build["commit"]) for build in builds}
    if len(commits) != 1:
        fail("All build blocks must reference the same commit")
    commit = next(iter(commits))
    if not re.fullmatch(r"[0-9a-f]{40}", commit):
        fail(f"Commit must be a full 40-character lowercase hash: {commit}")

    check_rm_paths(repo_root, commit, builds)
    check_release_tag(str(data["Repo"]), str(data["CurrentVersion"]), commit)
    check_fastlane(repo_root, commit, int(data["CurrentVersionCode"]))

    downloaded_checks = 0
    with tempfile.TemporaryDirectory(prefix="fdroid-metadata-") as temp_dir:
        for build in builds:
            version_code = int(build["versionCode"])
            if version_code // 10 * 10 != int(data["CurrentVersionCode"]) // 10 * 10:
                fail(f"Unexpected versionCode base in build {version_code}")
            abi_code = version_code % 10
            if abi_code not in expected_abi:
                fail(f"Unknown ABI code suffix in versionCode {version_code}")
            abi, target_platform = expected_abi[abi_code]
            expected_output = (
                f"build/app/outputs/flutter-apk/app-{abi}-fdroid-release.apk"
            )
            if build.get("output") != expected_output:
                fail(f"Unexpected output path for {abi}: {build.get('output')}")
            build_command = " ".join(str(item) for item in build.get("build", []))
            if f'--target-platform="{target_platform}"' not in build_command:
                fail(f"Missing target platform {target_platform} for {abi}")
            if "--flavor fdroid" not in build_command:
                fail(f"F-Droid build must use --flavor fdroid for {abi}")
            if "--target lib/main_fdroid.dart" not in build_command:
                fail(f"F-Droid build must use offline target lib/main_fdroid.dart for {abi}")
            if build.get("submodules") is not True:
                fail("Build blocks must enable the .flutter git submodule")

            expected_binary_asset = f"cheapcheap-offline-{abi}-release.apk"
            binary_url = str(build["binary"]).replace("%v", str(build["versionName"]))
            if not binary_url.startswith("https://"):
                fail(f"Binary URL must be HTTPS: {binary_url}")
            if not binary_url.endswith(f"/{expected_binary_asset}"):
                fail(
                    f"Binary URL for {abi} must point to the offline asset "
                    f"{expected_binary_asset}: {binary_url}"
                )

            if not check_downloads:
                continue

            apk_path = Path(temp_dir) / f"{abi}.apk"
            download(binary_url, apk_path)
            digest = hashlib.sha256(apk_path.read_bytes()).hexdigest()
            apk = APK(str(apk_path))
            if apk.get_package() != package_id:
                fail(f"APK package mismatch: {apk.get_package()} != {package_id}")
            if apk.get_androidversion_name() != str(build["versionName"]):
                fail(f"APK versionName mismatch for {abi}")
            if apk.get_androidversion_code() != str(version_code):
                fail(f"APK versionCode mismatch for {abi}")
            permissions = set(apk.get_permissions() or [])
            if "android.permission.INTERNET" in permissions:
                fail(f"Offline F-Droid APK for {abi} must not request INTERNET")
            certificates = apk.get_certificates()
            if len(certificates) != 1:
                fail(f"Expected exactly one signing certificate in {abi} APK")
            fingerprint = hashlib.sha256(certificates[0].dump()).hexdigest()
            if fingerprint not in allowed_keys:
                fail(
                    f"APK signing certificate mismatch for {abi}: {fingerprint}"
                )
            downloaded_checks += 1
            print(
                f"[fdroid-metadata] {abi}: version {build['versionName']} "
                f"({version_code}) sha256={digest} cert={fingerprint}"
            )

    print(
        "[fdroid-metadata] OK: metadata, tag, fastlane metadata and "
        f"{downloaded_checks} APK asset(s) validated"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--metadata",
        type=Path,
        default=Path("fdroid/metadata/com.takasu.cheapcheap.yml"),
        help="Path to the F-Droid metadata YAML",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path("."),
        help="Repository root used for git/fastlane checks",
    )
    parser.add_argument(
        "--skip-download",
        action="store_true",
        help="Skip downloading and inspecting release APK assets",
    )
    args = parser.parse_args()
    validate_metadata(args.metadata, args.repo_root.resolve(), not args.skip_download)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
