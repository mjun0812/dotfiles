#!/usr/bin/env python3
"""Pattern 5: Braille dots - dotted progress bar using braille characters"""

import json
import os
import subprocess
import sys

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

data = json.load(sys.stdin)

BRAILLE = " ⣀⣄⣤⣦⣶⣷⣿"
R = "\033[0m"
DIM = "\033[2m"


def gradient(pct):
    if pct < 50:
        r = int(pct * 5.1)
        return f"\033[38;2;{r};200;80m"
    else:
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
    # Promote values that would round to 1000.0 in the smaller unit.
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


# Fields may be null (e.g. before the first API response), so coalesce with `or`.
model_name = (data.get("model") or {}).get("display_name")
model = model_name or "Claude"
effort = (data.get("effort") or {}).get("level")

# herdrのagentsタブに出すモデル名 ($model token) を報告する。hookでは/modelでの
# 切り替えを拾えないため、毎回呼ばれるstatuslineから送る。1回4ms程度なので
# 変化の有無は見ない。--agentを付けると、claudeが終わった時点で表示が消える。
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
                "claude",
                "--token",
                f"model={model_name}",
            ],
            capture_output=True,
            timeout=1,
        )
    except (subprocess.SubprocessError, OSError):
        pass
parts = [f"{model} {effort}" if effort else model]

context = data.get("context_window") or {}
ctx = fmt("ctx", context.get("used_percentage") or 0)
usage = context.get("current_usage") or {}
# The reported context percentage counts cached and uncached input only.
used_tokens = sum(
    usage.get(field, 0)
    for field in (
        "input_tokens",
        "cache_creation_input_tokens",
        "cache_read_input_tokens",
    )
)
parts.append(f"{ctx} {_format_token_count(used_tokens)}")

rate_limits = data.get("rate_limits") or {}
five = (rate_limits.get("five_hour") or {}).get("used_percentage")
if five is not None:
    parts.append(fmt("5h", five))

week = (rate_limits.get("seven_day") or {}).get("used_percentage")
if week is not None:
    parts.append(fmt("7d", week))

# current_dirはClaudeがBashでcdするたびに変わるため、起動時や/cd、worktreeへの移動で
# 決まるディレクトリを表示する。
directory = (data.get("worktree") or {}).get("path") or (
    data.get("workspace") or {}
).get("project_dir")
if directory:
    parts.append(f"{DIM}{R} {short_path(directory)}")
    branch = git_branch(directory)
    if branch:
        parts.append(f"{DIM}{R} {branch}")

# claude-bareなどの関数は、CLAUDE_CONFIG_DIRを~/.claude-<name>にして起動する
config_dir = os.path.basename(os.environ.get("CLAUDE_CONFIG_DIR", ""))
if config_dir.startswith(".claude-"):
    parts.append(config_dir.removeprefix(".claude-"))

print(f" {DIM}│{R} ".join(parts), end="")
