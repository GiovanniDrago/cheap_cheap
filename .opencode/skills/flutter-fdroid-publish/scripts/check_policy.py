#!/usr/bin/env python3
"""Collect F-Droid inclusion-policy evidence from a local Git checkout.

This helper does not decide whether an app is eligible. It gathers the facts needed by
references/policies.md: development history, license files, obvious proprietary SDK
references, fastlane metadata, and release tags. The agent must still read the live
F-Droid policy and make the decision with the user.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any

LICENSE_FILE = re.compile(
    r"(^|/)(LICEN[CS]E|COPYING|NOTICE)(\..*)?$", re.IGNORECASE
)
BUILD_FILE = re.compile(
    r"(^|/)(build\.gradle(\.kts)?|settings\.gradle(\.kts)?|"
    r"libs\.versions\.toml|pubspec\.yaml)$"
)

PROPRIETARY_PATTERNS = [
    ("firebase", re.compile(r"com\.google\.firebase")),
    ("google-play-services", re.compile(r"com\.google\.android\.gms")),
    ("google-play-core", re.compile(r"com\.google\.android\.play")),
    ("crashlytics", re.compile(r"com\.(google\.firebase\.crashlytics|crashlytics)")),
    ("facebook-sdk", re.compile(r"com\.facebook\.(android|ads|appevents)")),
    ("applovin", re.compile(r"com\.applovin")),
    ("unity-ads", re.compile(r"com\.unity3d\.ads")),
    ("google-ads", re.compile(r"com\.google\.android\.gms\.ads")),
    ("mixpanel", re.compile(r"com\.mixpanel")),
    ("amplitude", re.compile(r"com\.amplitude")),
    ("segment", re.compile(r"com\.segment")),
]

FASTLANE_ROOT = "fastlane/metadata/android/en-US"
FASTLANE_REQUIRED = [
    "title.txt",
    "short_description.txt",
    "full_description.txt",
    "images/icon.png",
]


def git(repo: Path, *args: str) -> str | None:
    """Run git and return stdout, or None when the command fails."""
    proc = subprocess.run(
        ["git", "-C", str(repo), *args],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        return None
    return proc.stdout.strip()


def parse_date(value: str) -> date | None:
    try:
        return datetime.fromisoformat(value).date()
    except ValueError:
        return None


def first_existing_license(repo: Path, tracked: list[str]) -> tuple[str | None, str]:
    candidates = [name for name in tracked if LICENSE_FILE.search(name)]
    if not candidates:
        try:
            for path in repo.iterdir():
                if path.is_file() and LICENSE_FILE.search(path.name):
                    candidates.append(path.name)
        except OSError:
            pass
    candidates.sort(key=lambda name: (0 if "license" in name.lower() else 1, name))

    for name in candidates:
        try:
            text = (repo / name).read_text(encoding="utf-8", errors="replace")[:20000]
        except OSError:
            continue
        return name, text
    return None, ""


def guess_license(text: str) -> str:
    low = text.lower()
    if "gnu affero general public license" in low:
        return "AGPL"
    if "gnu lesser general public license" in low:
        return "LGPL"
    if "gnu general public license" in low:
        if "version 3" in low:
            return "GPL-3.0"
        if "version 2" in low:
            return "GPL-2.0"
        return "GPL"
    if "apache license" in low and "2.0" in low:
        return "Apache-2.0"
    if "mit license" in low or "permission is hereby granted, free of charge" in low:
        return "MIT"
    if "mozilla public license" in low and "2.0" in low:
        return "MPL-2.0"
    if "bsd" in low:
        return "BSD"
    if "the unlicense" in low:
        return "Unlicense"
    if "creative commons" in low:
        return "CC"
    return "unknown"


def scan_proprietary(repo: Path, tracked: list[str]) -> list[dict[str, Any]]:
    hits: list[dict[str, Any]] = []
    for name in tracked:
        if not BUILD_FILE.search(name):
            continue
        try:
            text = (repo / name).read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            low = line.lower()
            for sdk, pattern in PROPRIETARY_PATTERNS:
                if pattern.search(low):
                    hits.append(
                        {
                            "sdk": sdk,
                            "file": name,
                            "line": lineno,
                            "text": line.strip()[:200],
                        }
                    )
                    if len(hits) >= 25:
                        return hits
    return hits


def collect(repo: Path) -> dict[str, Any]:
    inside = git(repo, "rev-parse", "--is-inside-work-tree")
    if inside != "true":
        raise RuntimeError(f"{repo} is not a Git work tree")

    tracked = (git(repo, "ls-files") or "").splitlines()
    commit_dates_raw = (git(repo, "log", "--format=%aI") or "").splitlines()
    commit_dates = [value for value in commit_dates_raw if value]

    first_date = None
    last_date = None
    history_days = None
    history_months = None
    if commit_dates:
        last_date = parse_date(commit_dates[0])
        first_date = parse_date(commit_dates[-1])
        if first_date and last_date:
            history_days = (last_date - first_date).days
            history_months = round(history_days / 30.44, 1)

    cutoff = date.today() - timedelta(days=90)
    recent_dates = [parse_date(value) for value in commit_dates]
    recent_commits = sum(
        1 for value in recent_dates if value is not None and value >= cutoff
    )

    last_commit_days_ago = None
    if last_date is not None:
        last_commit_days_ago = (date.today() - last_date).days

    license_file, license_text = first_existing_license(repo, tracked)
    license_guess = guess_license(license_text) if license_text else None

    fastlane_files = [
        name for name in tracked if name.startswith(FASTLANE_ROOT + "/")
    ]
    missing_fastlane = [
        f"{FASTLANE_ROOT}/{name}"
        for name in FASTLANE_REQUIRED
        if f"{FASTLANE_ROOT}/{name}" not in tracked
    ]
    has_screenshots = any(
        name.startswith(f"{FASTLANE_ROOT}/images/phoneScreenshots/")
        for name in tracked
    )
    has_changelog = any(
        name.startswith(f"{FASTLANE_ROOT}/changelogs/") for name in tracked
    )

    tags = (git(repo, "tag", "--sort=-creatordate") or "").splitlines()[:10]
    proprietary = scan_proprietary(repo, tracked)

    flags: list[str] = []
    if not commit_dates:
        flags.append("git-history-unavailable")
    if history_days is None or history_days < 90:
        flags.append("development-history-under-3-months")
    if last_commit_days_ago is not None and last_commit_days_ago > 365:
        flags.append("last-commit-older-than-12-months")
    if not license_file:
        flags.append("license-not-found")
    if proprietary:
        flags.append("proprietary-sdk-references")
    if missing_fastlane:
        flags.append("fastlane-metadata-incomplete")
    if not tags:
        flags.append("no-release-tags")

    return {
        "generatedOn": date.today().isoformat(),
        "repo": str(repo.resolve()),
        "history": {
            "firstCommit": first_date.isoformat() if first_date else None,
            "lastCommit": last_date.isoformat() if last_date else None,
            "days": history_days,
            "months": history_months,
            "commitCount": len(commit_dates),
            "commitsLast90Days": recent_commits,
            "lastCommitDaysAgo": last_commit_days_ago,
            "underThreeMonths": history_days is None or history_days < 90,
        },
        "license": {
            "file": license_file,
            "guess": license_guess,
            "needsReview": license_guess in (None, "unknown"),
        },
        "proprietaryDependencyReferences": proprietary,
        "fastlane": {
            "present": bool(fastlane_files),
            "fileCount": len(fastlane_files),
            "missingRequired": missing_fastlane,
            "hasScreenshots": has_screenshots,
            "hasChangelog": has_changelog,
        },
        "tags": tags,
        "flags": flags,
    }


def print_summary(result: dict[str, Any]) -> None:
    history = result["history"]
    license_info = result["license"]
    fastlane = result["fastlane"]

    print(f"F-Droid policy evidence: {result['repo']}")
    print()
    print("Development history")
    print(f"  first commit:       {history['firstCommit'] or 'unknown'}")
    print(f"  last commit:        {history['lastCommit'] or 'unknown'}")
    print(f"  elapsed:            {history['days']} days ({history['months']} months)")
    print(f"  commits:            {history['commitCount']}")
    print(f"  commits last 90d:   {history['commitsLast90Days']}")
    print(f"  last commit age:    {history['lastCommitDaysAgo']} days")
    if history["underThreeMonths"]:
        print("  ATTENTION: less than 3 months of history; check the allowed exemptions.")
    print()
    print("License")
    print(f"  file:               {license_info['file'] or 'not found'}")
    print(f"  best-effort guess:  {license_info['guess'] or 'unknown'}")
    print()
    print("Fastlane metadata")
    print(f"  present:            {fastlane['present']}")
    print(f"  files:              {fastlane['fileCount']}")
    print(f"  screenshots:        {fastlane['hasScreenshots']}")
    print(f"  changelog:          {fastlane['hasChangelog']}")
    if fastlane["missingRequired"]:
        print(f"  missing:            {', '.join(fastlane['missingRequired'])}")
    print()
    print("Tags")
    print(f"  recent:             {', '.join(result['tags']) or 'none'}")
    print()
    print("Proprietary SDK references")
    references = result["proprietaryDependencyReferences"]
    if references:
        for item in references:
            print(f"  {item['file']}:{item['line']} {item['sdk']}: {item['text']}")
    else:
        print("  none detected in the scanned build files")
    print()
    print("Flags")
    for flag in result["flags"]:
        print(f"  - {flag}")
    print()
    print("This is evidence, not a decision. Read the live inclusion policy and ask the user.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", default=".", help="path to the app Git checkout")
    parser.add_argument(
        "--json",
        metavar="PATH",
        help="also write the evidence as JSON to this path",
    )
    args = parser.parse_args()

    repo = Path(args.repo).expanduser()
    try:
        result = collect(repo)
    except (OSError, RuntimeError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    print_summary(result)

    if args.json:
        output = Path(args.json).expanduser()
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(
            json.dumps(result, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        print(f"\nJSON written to {output}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
