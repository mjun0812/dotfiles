#!/usr/bin/env python3
"""ユーザーのLaunchAgentsの起動状態とplistの更新日時、起動条件を表示する。"""

import plistlib
import subprocess
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo


def main() -> None:
    """plistのLabelでlaunchctlの実行状態を照合する。"""
    jobs = subprocess.check_output(["launchctl", "list"], text=True)
    pids = {}
    for line in jobs.splitlines()[1:]:
        pid, _, label = line.split("\t", 2)
        pids[label] = pid

    print(f"{'STATE':10} {'PID':>7}  {'UPDATED (JST)':16}  {'LABEL':36}  TRIGGERS")
    for path in sorted(Path.home().glob("Library/LaunchAgents/*.plist")):
        try:
            with path.open("rb") as file:
                agent = plistlib.load(file)
        except plistlib.InvalidFileException:
            continue
        if not (label := agent.get("Label")):
            continue
        pid = pids.get(label)
        state = "unloaded" if pid is None else "idle" if pid == "-" else "running"
        updated = datetime.fromtimestamp(path.stat().st_mtime, ZoneInfo("Asia/Tokyo"))
        print(
            f"{state:10} {pid or '-':>7}  {updated:%Y-%m-%d %H:%M}  {label:36}  {triggers(agent)}"
        )


def triggers(agent: dict) -> str:
    """併用できる起動条件を列挙する。"""
    items = []
    if agent.get("RunAtLoad"):
        items.append("at load")
    keep = agent.get("KeepAlive")
    if keep is True:
        items.append("keep alive")
    elif keep == {"SuccessfulExit": False}:
        items.append("restart on failure")
    elif keep == {"SuccessfulExit": True}:
        items.append("restart on success")
    elif keep:
        items.append(f"KeepAlive={keep}")

    if seconds := agent.get("StartInterval"):
        items.append(
            f"every {seconds // 60} min" if seconds % 60 == 0 else f"every {seconds} s"
        )
    calendar = agent.get("StartCalendarInterval", [])
    for entry in [calendar] if isinstance(calendar, dict) else calendar:
        items.append(calendar_time(entry))
    for key in (
        "WatchPaths",
        "QueueDirectories",
        "StartOnMount",
        "MachServices",
        "Sockets",
    ):
        if agent.get(key):
            items.append(key)
    return ", ".join(items) or "on demand"


def calendar_time(entry: dict[str, int]) -> str:
    """日と曜日を両方指定した場合は、どちらかに一致すれば起動する。"""
    parts = []
    if "Month" in entry:
        parts.append(f"month {entry['Month']}")
    if "Day" in entry:
        parts.append(f"day {entry['Day']}")
    if "Weekday" in entry:
        if "Day" in entry:
            parts.append("or")
        parts.append(
            ("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")[entry["Weekday"]]
        )
    hour = f"{entry['Hour']:02}" if "Hour" in entry else "*"
    minute = f"{entry['Minute']:02}" if "Minute" in entry else "*"
    return " ".join([*parts, f"{hour}:{minute}"])


if __name__ == "__main__":
    main()
