#!/usr/bin/env python3
"""Inspect and close manual validation tasks in a Spec Kit tasks.md file."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import sys
from pathlib import Path

TASK_RE = re.compile(r"^(\s*- \[ \] )(T\d{3,})\b(.*)$")
MANUAL_RE = re.compile(
    r"\b(manual|quickstart|pixel\s*11|test\s+apk|device|validate|validation|verify|re-?test)\b",
    re.IGNORECASE,
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Inspect and close manual validation tasks in tasks.md."
    )
    parser.add_argument("--tasks", required=True, type=Path, help="Path to tasks.md")
    parser.add_argument(
        "--except",
        dest="except_ids",
        default="",
        help="Comma-separated task IDs to leave open (for example T045,T051)",
    )
    parser.add_argument("--reason", default="", help="Reason recorded for exceptions")
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Modify tasks.md; without this flag the command is read-only",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Do not modify tasks.md even if --apply is supplied",
    )
    parser.add_argument(
        "--date",
        default=dt.date.today().isoformat(),
        help="Date recorded in release-close notes (YYYY-MM-DD)",
    )
    return parser.parse_args()


def normalize_exceptions(raw: str) -> list[str]:
    values = [item.strip().upper() for item in re.split(r"[,\s]+", raw) if item.strip()]
    if len(values) != len(set(values)):
        raise ValueError("Duplicate task IDs in --except")
    for value in values:
        if not re.fullmatch(r"T\d{3,}", value):
            raise ValueError(f"Invalid task ID in --except: {value}")
    return values


def main() -> int:
    args = parse_args()
    if not args.tasks.is_file():
        print(f"Tasks file not found: {args.tasks}", file=sys.stderr)
        return 1

    try:
        exceptions = normalize_exceptions(args.except_ids)
    except ValueError as error:
        print(str(error), file=sys.stderr)
        return 1

    content = args.tasks.read_text(encoding="utf-8")
    lines = content.splitlines(keepends=True)
    open_tasks: list[dict[str, object]] = []

    for line in lines:
        match = TASK_RE.match(line.rstrip("\r\n"))
        if not match:
            continue
        task_id = match.group(2)
        description = match.group(3).strip()
        manual = bool(MANUAL_RE.search(description))
        open_tasks.append(
            {
                "id": task_id,
                "manual": manual,
                "description": description,
            }
        )

    open_ids = {task["id"] for task in open_tasks}
    unknown_exceptions = [task_id for task_id in exceptions if task_id not in open_ids]
    non_manual_exceptions = [
        task["id"]
        for task in open_tasks
        if task["id"] in exceptions and not task["manual"]
    ]
    invalid_exceptions = sorted(set(unknown_exceptions + non_manual_exceptions))
    manual_open = [task["id"] for task in open_tasks if task["manual"]]
    non_manual_open = [task["id"] for task in open_tasks if not task["manual"]]
    to_check = [task_id for task_id in manual_open if task_id not in exceptions]

    notes: list[str] = []
    if to_check:
        notes.append(
            f"- {args.date}: Marked manual validation tasks complete: "
            f"{', '.join(to_check)}."
        )
    if exceptions:
        reason_suffix = f" (reason: {args.reason})" if args.reason else ""
        notes.append(
            f"- {args.date}: Exceptions left open: "
            f"{', '.join(exceptions)}{reason_suffix}."
        )

    result: dict[str, object] = {
        "tasks_file": str(args.tasks),
        "open_tasks": open_tasks,
        "manual_open": manual_open,
        "non_manual_open": non_manual_open,
        "exceptions": exceptions,
        "unknown_exceptions": unknown_exceptions,
        "non_manual_exceptions": non_manual_exceptions,
        "to_check": to_check,
        "apply": bool(args.apply and not args.dry_run),
        "changed": False,
        "notes": notes,
    }

    if args.apply and not args.dry_run:
        if invalid_exceptions:
            result["error"] = (
                "Exceptions must reference open manual validation tasks: "
                + ", ".join(invalid_exceptions)
            )
            print(json.dumps(result, indent=2))
            return 2
        if non_manual_open:
            result["error"] = (
                "Open non-manual tasks remain: " + ", ".join(non_manual_open)
            )
            print(json.dumps(result, indent=2))
            return 2

        expected_ids = set(to_check)
        updated_lines: list[str] = []
        for line in lines:
            match = TASK_RE.match(line.rstrip("\r\n"))
            if match and match.group(2) in expected_ids:
                updated_lines.append(line.replace("- [ ]", "- [X]", 1))
            else:
                updated_lines.append(line)
        updated_content = "".join(updated_lines)
        new_notes = [note for note in notes if note not in updated_content.splitlines()]

        if new_notes:
            if "## Release Close Notes" in updated_content:
                updated_content = (
                    updated_content.rstrip("\n")
                    + "\n"
                    + "\n".join(new_notes)
                    + "\n"
                )
            else:
                updated_content = (
                    updated_content.rstrip("\n")
                    + "\n\n## Release Close Notes\n\n"
                    + "\n".join(new_notes)
                    + "\n"
                )

        if updated_content != content:
            args.tasks.write_text(updated_content, encoding="utf-8")
            result["changed"] = True

    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
