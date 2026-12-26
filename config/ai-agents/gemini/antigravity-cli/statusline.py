#!/usr/bin/env python3
"""Antigravity CLI (agy) custom status line matching Claude Code's braille style."""

import json
import os
import re
import subprocess
import sys

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

data = json.load(sys.stdin)

BRAILLE = " ⣀⣄⣤⣦⣶⣷⣿"
# Claude Codeがstatus lineの文字に使う灰色。agyは色を付けずに描くので、
# 自分で付けて見た目を揃える。リセットのたびにこの色へ戻す。
GRAY = "\033[38;2;153;153;153m"
R = f"\033[0m{GRAY}"
DIM = "\033[2m"
SEP = f" {DIM}│{R} "


def gradient(pct):
    if pct < 50:
        r = int(pct * 5.1)
        return f"\033[38;2;{r};200;80m"
    g = int(200 - (pct - 50) * 4)
    return f"\033[38;2;255;{max(g, 0)};60m"


def braille_bar(pct, width=6):
    pct = min(max(pct, 0), 100)
    level = pct / 100
    bar = ""
    for i in range(width):
        seg_start = i / width
        seg_end = (i + 1) / width
        if level >= seg_end:
            bar += BRAILLE[7]
        elif level <= seg_start:
            bar += BRAILLE[0]
        else:
            frac = (level - seg_start) / (seg_end - seg_start)
            bar += BRAILLE[min(int(frac * 7), 7)]
    return bar


def fmt(label, pct):
    p = round(pct)
    return f"{DIM}{label}{R} {gradient(pct)}{braille_bar(pct)}{R} {p}%"


def _format_token_count(tokens: int) -> str:
    if tokens >= 999_950_000:
        return f"{tokens / 1_000_000_000:.1f}b"
    if tokens >= 999_950:
        return f"{tokens / 1_000_000:.1f}m"
    if tokens >= 1_000:
        return f"{tokens / 1_000:.1f}k"
    return str(tokens)


def short_path(path, max_len=30):
    home = os.path.expanduser("~")
    if path == home:
        return "~"
    if path.startswith(home + os.sep):
        path = "~" + path[len(home) :]
    if len(path) <= max_len:
        return path
    parts = path.split(os.sep)
    if len(parts) <= 2:
        return os.path.basename(path) or path
    head, tail = parts[0], parts[-1]
    shortened = os.sep.join([head] + [p[:1] for p in parts[1:-1] if p] + [tail])
    if len(shortened) <= max_len:
        return shortened
    return tail or path


def git_branch(cwd):
    try:
        result = subprocess.run(
            ["git", "symbolic-ref", "--short", "HEAD"],
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=1,
        )
        if result.returncode == 0:
            return result.stdout.strip()
        result = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=cwd,
            capture_output=True,
            text=True,
            timeout=1,
        )
        if result.returncode == 0:
            return result.stdout.strip()
    except (subprocess.SubprocessError, OSError):
        pass
    return None


model_info = data.get("model") or {}
model_name = model_info.get("display_name") or model_info.get("id")
model = model_name or "Antigravity"
effort = model_info.get("effort")

# herdrのagentsタブに出すモデル名 ($model token) を報告する。
herdr_pane = os.environ.get("HERDR_PANE_ID")
if os.environ.get("HERDR_ENV") == "1" and herdr_pane and model_name:
    try:
        subprocess.run(
            [
                os.environ.get("HERDR_BIN_PATH", "herdr"),
                "pane",
                "report-metadata",
                herdr_pane,
                "--source",
                "agent-model",
                "--agent",
                "agy",
                "--token",
                f"model={model_name}",
            ],
            capture_output=True,
            timeout=1,
        )
    except (subprocess.SubprocessError, OSError):
        pass

if effort and f"({effort})" not in model.lower():
    parts = [f"{model} {effort}"]
else:
    parts = [model]

context = data.get("context_window") or {}
ctx = fmt("ctx", context.get("used_percentage") or 0)
usage = context.get("current_usage") or {}
used_tokens = sum(
    usage.get(field, 0)
    for field in (
        "input_tokens",
        "cache_creation_input_tokens",
        "cache_read_input_tokens",
    )
)
parts.append(f"{ctx} {_format_token_count(used_tokens)}")

excluded_quota_prefix = None
if model_name:
    model_key = f"{model_info.get('id') or ''} {model_info.get('display_name') or ''}"
    excluded_quota_prefix = "3p-" if "gemini" in model_key.lower() else "gemini-"

for bucket_name, bucket in (data.get("quota") or {}).items():
    if not isinstance(bucket, dict) or bucket.get("disabled"):
        continue
    if excluded_quota_prefix and bucket_name.startswith(excluded_quota_prefix):
        continue
    remaining = bucket.get("remaining_fraction")
    if remaining is None:
        continue
    label = bucket_name.removeprefix("gemini-") or bucket_name
    parts.append(fmt(label, (1.0 - float(remaining)) * 100))

directory = (data.get("workspace") or {}).get("project_dir")
if directory:
    parts.append(f"{DIM}{R} {short_path(directory)}")
    branch = git_branch(directory)
    if branch:
        parts.append(f"{DIM}{R} {branch}")

cycle_mode = data.get("cycle_mode")
if cycle_mode:
    parts.append(cycle_mode)

# agyは幅を超えた行を切り捨てるので、収まらない項目は次の行へ送る。
width = data.get("terminal_width") or float("inf")
lines = [[]]
for part in parts:
    line = SEP.join([*lines[-1], part])
    if lines[-1] and len(re.sub(r"\033\[[0-9;]*m", "", line)) > width:
        lines.append([])
    lines[-1].append(part)

print("\n".join(GRAY + SEP.join(line) for line in lines), end="")
