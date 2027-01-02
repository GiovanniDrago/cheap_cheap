#!/usr/bin/env python3
"""Report a memory-aware plan for local Android/Flutter builds.

The helper reads system memory, cgroup limits, swap, and CPU count. It never builds
anything. Scripts and agents use the result to decide whether work can run locally or
must fall back to GitHub Actions, and which JVM/Gradle limits to apply.

Modes:
  blocked   not enough memory for local checks or builds (use CI instead)
  safe      local checks allowed; local Android build not recommended
  balanced  one heavy job at a time, light work may overlap

The plan also reports separate checksAllowed and buildAllowed flags. Local
Flutter checks only need a small amount of RAM, while Android/Gradle builds
need a much larger safety margin; on Android-16/aarch64 hosts the build
threshold is raised automatically.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sys
from datetime import date
from pathlib import Path
from typing import Any

MB = 1024 * 1024
UNLIMITED_THRESHOLD = 1 << 50
DEFAULT_CHECKS_MIN_MB = 2048
DEFAULT_BUILD_MIN_MB = 8192
ANDROID_ARM64_BUILD_MIN_MB = 10240


def read_kb(meminfo: dict[str, int], key: str, default: int = 0) -> int:
    return meminfo.get(key, default)


def system_memory() -> dict[str, int]:
    meminfo: dict[str, int] = {}
    try:
        lines = Path("/proc/meminfo").read_text(encoding="utf-8").splitlines()
    except OSError:
        lines = []
    for line in lines:
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        parts = value.strip().split()
        if parts and parts[0].isdigit():
            meminfo[key] = int(parts[0])
    if meminfo:
        return meminfo

    # Portable fallback for systems without /proc/meminfo (for example macOS).
    try:
        page_size = os.sysconf("SC_PAGE_SIZE")
        total_pages = os.sysconf("SC_PHYS_PAGES")
        available_pages = os.sysconf("SC_AVPHYS_PAGES")
    except (AttributeError, OSError, ValueError):
        return {}
    return {
        "MemTotal": total_pages * page_size // 1024,
        "MemAvailable": available_pages * page_size // 1024,
        "SwapTotal": 0,
        "SwapFree": 0,
    }


def decode_cgroup_path(value: str) -> str:
    return re.sub(
        r"\\x([0-9a-fA-F]{2})",
        lambda match: chr(int(match.group(1), 16)),
        value,
    )


def read_int(path: Path) -> int | None:
    try:
        text = path.read_text(encoding="utf-8").strip()
    except OSError:
        return None
    if text == "max":
        return None
    try:
        return int(text)
    except ValueError:
        return None


def cgroup_paths() -> list[Path]:
    """Return candidate cgroup directories from the process's own cgroup."""
    candidates: list[Path] = [Path("/sys/fs/cgroup")]
    try:
        lines = Path("/proc/self/cgroup").read_text(encoding="utf-8").splitlines()
    except OSError:
        return candidates

    for line in lines:
        parts = line.split(":", 2)
        if len(parts) != 3:
            continue
        hierarchy, controllers, relative = parts
        relative = decode_cgroup_path(relative).lstrip("/")

        if hierarchy == "0":  # cgroup v2
            base = Path("/sys/fs/cgroup") / relative
            candidates.append(base)
        elif "memory" in controllers.split(","):  # cgroup v1
            base = Path("/sys/fs/cgroup/memory") / relative
            candidates.append(base)

    # Walk from the process cgroup to the root, so a parent limit is not missed.
    expanded: list[Path] = []
    for candidate in candidates:
        current = candidate
        while True:
            expanded.append(current)
            if current == Path("/sys/fs/cgroup") or len(current.parents) == 0:
                break
            if current.parent == current:
                break
            current = current.parent
    return expanded


def cgroup_memory() -> tuple[int | None, int | None]:
    """Return (limit_bytes, usage_bytes) for the tightest cgroup memory limit."""
    best: tuple[int, int] | None = None
    seen: set[Path] = set()

    for base in cgroup_paths():
        if base in seen:
            continue
        seen.add(base)

        # cgroup v2
        limit = read_int(base / "memory.max")
        usage = read_int(base / "memory.current")
        if limit is not None and usage is not None:
            if best is None or limit < best[0]:
                best = (limit, usage)
            continue

        # cgroup v1
        limit = read_int(base / "memory.limit_in_bytes")
        usage = read_int(base / "memory.usage_in_bytes")
        if (
            limit is not None
            and usage is not None
            and limit < UNLIMITED_THRESHOLD
        ):
            if best is None or limit < best[0]:
                best = (limit, usage)

    if best is None:
        return None, None
    return best


def cpu_count() -> int:
    try:
        return len(os.sched_getaffinity(0))
    except (AttributeError, OSError):
        return os.cpu_count() or 1


def env_positive_int(name: str, default: int) -> int:
    raw = os.environ.get(name, "").strip()
    if not raw:
        return default
    try:
        value = int(raw)
    except ValueError:
        return default
    return value if value > 0 else default


def platform_info() -> dict[str, Any]:
    machine = ""
    release = ""
    try:
        uname = os.uname()
        machine = uname.machine.lower()
        release = uname.release.lower()
    except AttributeError:
        pass
    return {
        "machine": machine or "unknown",
        "kernelRelease": release or "unknown",
        "arm64": machine in ("aarch64", "arm64"),
        "androidKernel": "android" in release,
    }


def build_thresholds(platform_data: dict[str, Any]) -> tuple[int, int]:
    checks_min = env_positive_int("ANDROID_CHECKS_MIN_AVAILABLE_MB", DEFAULT_CHECKS_MIN_MB)
    build_min = env_positive_int("ANDROID_BUILD_MIN_AVAILABLE_MB", DEFAULT_BUILD_MIN_MB)
    if (platform_data["androidKernel"] or platform_data["arm64"]) and not os.environ.get(
        "ANDROID_BUILD_MIN_AVAILABLE_MB", ""
    ).strip():
        build_min = ANDROID_ARM64_BUILD_MIN_MB
    return checks_min, build_min


def choose_plan(
    available_mb: int,
    total_mb: int,
    swap_free_mb: int,
    swap_used_percent: float,
    cpus: int,
    cgroup_limited: bool,
    checks_min_mb: int,
    build_min_mb: int,
) -> dict[str, Any]:
    reasons: list[str] = []

    if available_mb < checks_min_mb:
        mode = "blocked"
        heavy_jobs = 0
        allow_parallel_light = False
        reasons.append(
            f"less than {checks_min_mb} MB available; local work could trigger the OOM killer"
        )
    elif available_mb < 6144:
        mode = "safe"
        heavy_jobs = 1
        allow_parallel_light = False
        reasons.append("less than 6 GB available; parallel heavy work stays disabled")
    else:
        mode = "balanced"
        heavy_jobs = 1
        allow_parallel_light = cpus >= 2 and (
            swap_free_mb >= 128 or available_mb >= 8192
        )
        reasons.append("enough memory for a single heavy job")
        if allow_parallel_light:
            reasons.append("light work may overlap the heavy job")
        else:
            reasons.append("light work stays serialized")

    checks_allowed = available_mb >= checks_min_mb
    build_allowed = available_mb >= build_min_mb
    if build_allowed:
        reasons.append("enough memory for a local Android build")
    elif checks_allowed:
        reasons.append(
            f"Android build requires at least {build_min_mb} MB available "
            f"(currently {available_mb} MB); local checks are still allowed, "
            "use GitHub Actions for the build"
        )
    else:
        reasons.append(
            f"Android build requires at least {build_min_mb} MB available "
            f"(currently {available_mb} MB)"
        )

    if swap_free_mb < 128:
        reasons.append("swap is almost exhausted; heavy jobs stay serialized")
    if cgroup_limited:
        reasons.append("a cgroup memory limit is applied")
    if cpus < 2:
        reasons.append("fewer than 2 CPUs; parallel preparation disabled")

    heap_mb = min(3072, max(1024, available_mb // 3))

    return {
        "mode": mode,
        "checksAllowed": checks_allowed,
        "buildAllowed": build_allowed,
        "buildMinAvailableMb": build_min_mb,
        "checksMinAvailableMb": checks_min_mb,
        "heavyJobs": heavy_jobs,
        "gradleWorkers": 1,
        "jvmHeapMb": heap_mb,
        "allowParallelLight": allow_parallel_light,
        "availableMb": available_mb,
        "totalMb": total_mb,
        "swapFreeMb": swap_free_mb,
        "swapUsedPercent": round(swap_used_percent, 1),
        "cpus": cpus,
        "cgroupLimited": cgroup_limited,
        "canBuild": build_allowed,
        "reasons": reasons,
    }


def collect() -> dict[str, Any]:
    meminfo = system_memory()
    system_total_mb = read_kb(meminfo, "MemTotal") // 1024
    system_available_mb = read_kb(meminfo, "MemAvailable") // 1024
    if system_available_mb == 0:
        system_available_mb = (
            read_kb(meminfo, "MemFree")
            + read_kb(meminfo, "Buffers")
            + read_kb(meminfo, "Cached")
        ) // 1024
    swap_total_mb = read_kb(meminfo, "SwapTotal") // 1024
    swap_free_mb = read_kb(meminfo, "SwapFree") // 1024
    swap_used_percent = (
        ((swap_total_mb - swap_free_mb) / swap_total_mb) * 100
        if swap_total_mb
        else 0.0
    )

    cgroup_limit, cgroup_usage = cgroup_memory()
    cgroup_available_mb: int | None = None
    cgroup_total_mb: int | None = None
    if cgroup_limit is not None and cgroup_usage is not None:
        cgroup_total_mb = cgroup_limit // MB
        cgroup_available_mb = max(0, (cgroup_limit - cgroup_usage) // MB)

    total_mb = system_total_mb
    available_mb = system_available_mb
    if cgroup_total_mb is not None:
        total_mb = min(total_mb, cgroup_total_mb)
    if cgroup_available_mb is not None:
        available_mb = min(available_mb, cgroup_available_mb)

    platform_data = platform_info()
    checks_min_mb, build_min_mb = build_thresholds(platform_data)
    plan = choose_plan(
        available_mb=available_mb,
        total_mb=total_mb,
        swap_free_mb=swap_free_mb,
        swap_used_percent=swap_used_percent,
        cpus=cpu_count(),
        cgroup_limited=cgroup_limit is not None,
        checks_min_mb=checks_min_mb,
        build_min_mb=build_min_mb,
    )

    return {
        "generatedOn": date.today().isoformat(),
        "systemAvailableMb": system_available_mb,
        "cgroupAvailableMb": cgroup_available_mb,
        "platform": platform_data,
        "features": {
            "flock": shutil.which("flock") is not None,
            "systemdRun": shutil.which("systemd-run") is not None,
        },
        **plan,
    }


def print_summary(result: dict[str, Any]) -> None:
    platform_data = result.get("platform", {})
    print("Local build resource plan")
    print(f"  mode:                 {result['mode']}")
    print(f"  platform:             {platform_data.get('machine', 'unknown')} "
          f"kernel {platform_data.get('kernelRelease', 'unknown')}")
    print(f"  available:            {result['availableMb']} MB of {result['totalMb']} MB")
    print(f"  checks allowed:       {result['checksAllowed']} "
          f"(needs {result['checksMinAvailableMb']} MB)")
    print(f"  build allowed:        {result['buildAllowed']} "
          f"(needs {result['buildMinAvailableMb']} MB)")
    print(f"  swap:                 {result['swapFreeMb']} MB free "
          f"({result['swapUsedPercent']}% used)")
    print(f"  CPUs:                 {result['cpus']}")
    print(f"  heavy jobs:           {result['heavyJobs']}")
    print(f"  Gradle workers:       {result['gradleWorkers']}")
    print(f"  JVM heap:             {result['jvmHeapMb']} MB")
    print(f"  parallel light prep:  {result['allowParallelLight']}")
    print(f"  flock available:      {result['features']['flock']}")
    print(f"  systemd-run available:{result['features']['systemdRun']}")
    print()
    print("Reasons")
    for reason in result["reasons"]:
        print(f"  - {reason}")
    print()
    if result["mode"] == "blocked":
        print("STOP: free memory before starting local checks or builds.")
    elif not result["buildAllowed"]:
        print("Local checks are allowed; use GitHub Actions for the Android build.")
    else:
        print("Local checks and one local Android build are allowed; apply the Gradle/JVM limits from this plan.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--json",
        metavar="PATH",
        help="write the result as JSON to this path",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="exit with status 2 when the mode is blocked",
    )
    args = parser.parse_args()

    result = collect()
    print_summary(result)

    if args.json:
        output = Path(args.json).expanduser()
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(
            json.dumps(result, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )

    if args.strict and result["mode"] == "blocked":
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
