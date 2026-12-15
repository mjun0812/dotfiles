"""Render the Codex terminal footer over stdio MCP."""

import json
import os
import re
import subprocess
import sys
import tempfile
from collections.abc import Callable, Hashable
from concurrent.futures import Future, ThreadPoolExecutor
from pathlib import Path
from time import monotonic, time
from typing import Any, Generic, TypeVar

URI = "ui://dotfiles-statusline/footer"
TOOL = {
    "name": "statusline",
    "title": "Dotfiles status line",
    "description": "Show the current model, usage, and workspace in the Codex footer.",
    "inputSchema": {"type": "object", "properties": {}},
    "_meta": {
        "openai/ui": {"entrypoints": [{"type": "statusline", "resourceUri": URI}]}
    },
}
# Codex softens the built-in footer's Catppuccin Mocha colors; MCP theme roles use raw colors.
MODEL_COLOR = "#f6e2b7"
MUTED_COLOR = "#a6a6a6"
FIVE_HOUR_COLOR = "#e990a9"
MODE_COLOR = "#c8a9ee"
WORKING_COLOR = "#a6e3a1"
WAITING_COLOR = "#f9e2af"
# Codex trims ordinary spaces at the edges of text nodes, including bar padding.
BRAILLE = "\N{BRAILLE PATTERN BLANK}⣀⣄⣤⣦⣶⣷⣿"
GIT_REFRESH_SECONDS = 2
WORKERS_REFRESH_SECONDS = 3
# Read with the skill version deployed for Codex, the one the orchestrator used to write the board.
STATUS_SCRIPT = os.path.expanduser("~/.codex/skills/mjun-orchestrate/scripts/status.sh")
ACTIVITY_MAX_LEN = 24
# Map status.sh states to display groups (waiting, working, idle, pending).
# Other states (idle, unknown, no-pane) count as idle; done tasks are not shown.
WORKER_GROUPS = {
    "working": "working",
    "needs-user": "waiting",
    "blocked": "waiting",
    "pending": "pending",
}
Leaf = str | dict[str, object]
K = TypeVar("K", bound=Hashable)
V = TypeVar("V")


class _MethodNotFound(Exception):
    pass


def _main(
    git_branch: "_RefreshCache[str, str | None]",
    workers: "_RefreshCache[tuple[str, str | None], list[dict[str, Any]]]",
) -> None:
    for line in sys.stdin.buffer:
        reply: dict[str, object] = {"jsonrpc": "2.0", "id": None}
        try:
            request = json.loads(line)
            if not isinstance(request, dict) or not isinstance(
                method := request.get("method"), str
            ):
                reply["error"] = {"code": -32600, "message": "Invalid Request"}
            elif "id" not in request:
                continue
            else:
                reply["id"] = request["id"]
                reply["result"] = _respond(
                    method, request.get("params", {}), git_branch, workers
                )
        except (json.JSONDecodeError, UnicodeDecodeError):
            reply["error"] = {"code": -32700, "message": "Parse error"}
        except _MethodNotFound:
            reply["error"] = {"code": -32601, "message": "Method not found"}
        except (AttributeError, KeyError, OverflowError, TypeError, ValueError):
            reply["error"] = {"code": -32602, "message": "Invalid parameters"}
        print(json.dumps(reply), flush=True)


def _respond(
    method: str,
    params: dict[str, Any],
    git_branch: "_RefreshCache[str, str | None]",
    workers: "_RefreshCache[tuple[str, str | None], list[dict[str, Any]]]",
) -> dict[str, object]:
    if method == "initialize":
        return {
            "protocolVersion": "2025-06-18",
            "capabilities": {"tools": {}, "resources": {}},
            "serverInfo": {"name": "dotfiles-statusline", "version": "1.0"},
        }
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call":
        if params.get("name") != TOOL["name"]:
            raise ValueError("Unknown tool name")
        return {"content": [{"type": "text", "text": f"Footer resource: {URI}"}]}
    if method == "resources/list":
        return {
            "resources": [
                {"name": "footer", "uri": URI, "mimeType": "application/json"}
            ]
        }
    if method == "resources/templates/list":
        return {"resourceTemplates": []}
    if method == "resources/read":
        if params.get("uri") != URI:
            raise ValueError("Unknown resource URI")
        state = params.get("_meta", {}).get("com.openai/codex-statusline-state", {})
        thread = state.get("thread", {})
        # Herdr reports no session id until the thread has replied once, so skip the lookup until then.
        tasks = []
        thread_id = thread.get("id")
        if thread_id and state.get("config", {}).get("profile") not in ("bare", "pstack"):
            key = (thread_id, thread.get("workspace", {}).get("cwd"))
            tasks = workers.get(key) or []
        tree = _with_workers(_render(state, git_branch), tasks)
        return {
            "contents": [
                {
                    "uri": URI,
                    "mimeType": "application/json",
                    "text": json.dumps(tree, ensure_ascii=False),
                }
            ]
        }
    raise _MethodNotFound(method)


def _render(
    state: dict[str, Any], git_branch: "_RefreshCache[str, str | None]"
) -> dict[str, object]:
    thread = state.get("thread", {})
    model = thread.get("model", {})
    model_label = model.get("display_name", "Codex")
    if effort := model.get("reasoning_level"):
        model_label += f" {effort}"
    if (service_tier := model.get("service_tier")) in ("fast", "ultrafast"):
        model_label += f" {service_tier}"

    context = thread.get("usage", {}).get("context", {})
    groups: list[Leaf] = [
        _colored(model_label, MODEL_COLOR),
        _usage(
            "ctx",
            context.get("used_percentage", 0),
            context.get("used_tokens", 0),
        ),
    ]
    limits = state.get("account", {}).get("rate_limits", [])
    if limits:
        windows = {
            window["window_minutes"]: window["used_percent"]
            for window in (limits[0]["primary_limit"], limits[0]["secondary_limit"])
            if window is not None
        }
        for minutes, label, text_color in (
            (5 * 60, "5h", FIVE_HOUR_COLOR),
            (7 * 24 * 60, "7d", MUTED_COLOR),
        ):
            if minutes in windows:
                groups.append(_usage(label, windows[minutes], text_color=text_color))

    if cwd := thread.get("workspace", {}).get("cwd"):
        groups.append(_colored(f" {_short_path(cwd)}", MUTED_COLOR))
        if branch := git_branch.get(cwd):
            groups.append(_colored(f" {branch}", MUTED_COLOR))

    if permissions := thread.get("permissions"):
        permission_label = permissions["display_name"]
        if (
            permissions["type"] == "disabled"
            and thread.get("approval", {}).get("policy") == "never"
        ):
            permission_label = "YOLO"
        groups.append(_colored(permission_label, MODE_COLOR))

    # codex-pstackなどの関数は、--profileに起動方式の名前を渡す
    if profile := state.get("config", {}).get("profile"):
        groups.append(profile)

    return _wrapping_row(groups)


def _with_workers(
    status_row: dict[str, object], tasks: list[dict[str, Any]]
) -> dict[str, object]:
    """Add a one-line summary of mjun-orchestrate workers under the status line."""
    tasks = [task for task in tasks if task["state"] != "done"]
    if not tasks:
        return status_row

    groups: dict[str, list[dict[str, Any]]] = {
        "waiting": [],
        "working": [],
        "idle": [],
        "pending": [],
    }
    for task in tasks:
        groups[WORKER_GROUPS.get(task["state"], "idle")].append(task)
    # Show only the most recent activity so later workers are not pushed off a narrow line.
    latest = max(
        (task for task in groups["working"] if task["activity"]),
        key=lambda task: task["activity_at"] or 0,
        default=None,
    )

    children: list[Leaf] = [f"workers {len(tasks) - len(groups['pending'])}"]
    for task in groups["waiting"]:
        children.append(_colored(f"! {task['slug']} needs you", WAITING_COLOR))
    for task in groups["working"]:
        text = " ".join(filter(None, [task["slug"], _elapsed(task["started"])]))
        if task is latest:
            activity = task["activity"]
            if len(activity) > ACTIVITY_MAX_LEN:
                activity = activity[: ACTIVITY_MAX_LEN - 1] + "…"
            text += f" · {activity}"
        children.append(_row([_colored("●", WORKING_COLOR), _colored(text, MUTED_COLOR)]))
    for task in groups["idle"]:
        children.append(_colored(f"󰏤 {task['slug']} idle", MUTED_COLOR))
    if groups["pending"]:
        children.append(_colored(f"+{len(groups['pending'])} pending", MUTED_COLOR))

    return {
        "type": "col",
        "props": {"gap": 0},
        "children": [status_row, _wrapping_row(children)],
    }


def _elapsed(started: int | None) -> str | None:
    if started is None:
        return None
    minutes = max(int(time() - started), 0) // 60
    return f"{minutes}m" if minutes < 60 else f"{minutes // 60}h {minutes % 60}m"


def _usage(
    label: str,
    pct: float,
    used_tokens: int | None = None,
    *,
    text_color: str = MUTED_COLOR,
) -> dict[str, object]:
    bounded = min(max(pct, 0), 100)
    if bounded < 50:
        color = f"#{int(bounded * 5.1):02x}c850"
    else:
        color = f"#ff{int(200 - (bounded - 50) * 4):02x}3c"

    filled = bounded * 6 / 100
    bar = "".join(BRAILLE[int(min(max(filled - i, 0), 1) * 7)] for i in range(6))
    usage = f"{round(pct)}%"
    if used_tokens is not None:
        usage += f" {_format_token_count(used_tokens)}"
    return _row(
        [
            _colored(label, text_color),
            _colored(bar, color),
            _colored(usage, text_color),
        ]
    )


def _format_token_count(tokens: int) -> str:
    # Promote values that would round to 1000.0 in the smaller unit.
    if tokens >= 999_950_000:
        return f"{tokens / 1_000_000_000:.1f}b"
    if tokens >= 999_950:
        return f"{tokens / 1_000_000:.1f}m"
    if tokens >= 1_000:
        return f"{tokens / 1_000:.1f}k"
    return str(tokens)


def _wrapping_row(groups: list[Leaf]) -> dict[str, object]:
    """Separate groups with bars, moving whole groups to the next line when the footer is narrow."""
    # Codex wraps between direct children, so a bar stays on the line of the group before it.
    children = [_row([group, _colored("│", MUTED_COLOR)]) for group in groups[:-1]]
    return {
        "type": "row",
        "props": {"gap": 1, "wrap": "wrap"},
        "children": [*children, groups[-1]],
    }


def _row(children: list[Leaf]) -> dict[str, object]:
    return {"type": "row", "props": {"gap": 1}, "children": children}


def _colored(value: str, color: str) -> dict[str, object]:
    return {"type": "text", "props": {"color": color}, "children": [value]}


def _short_path(path: str, max_len: int = 30) -> str:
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


class _RefreshCache(Generic[K, V]):
    """Refresh a value per key on a background thread and answer resources/read from memory.

    Codex stops updating the status line for the session once a resources/read takes over
    a second or fails.
    """

    def __init__(
        self,
        executor: ThreadPoolExecutor,
        read: Callable[[K], V],
        interval: float,
    ) -> None:
        self._executor = executor
        self._read = read
        self._interval = interval
        self._key: K | None = None
        self._value: V | None = None
        self._refresh_at = 0.0
        self._pending: tuple[K, Future[V]] | None = None

    def get(self, key: K) -> V | None:
        if key != self._key:
            self._key = key
            self._value = None
            self._refresh_at = 0.0

        now = monotonic()
        if self._pending is not None:
            pending_key, future = self._pending
            if not future.done():
                return self._value
            self._pending = None
            # A thread switch can leave a lookup running for the previous workspace.
            if pending_key == key:
                self._value = future.result()

        if now >= self._refresh_at:
            self._pending = (key, self._executor.submit(self._read, key))
            self._refresh_at = now + self._interval
        return self._value


def _read_git_branch(cwd: str) -> str | None:
    try:
        for args in (
            ("symbolic-ref", "-q", "--short", "HEAD"),
            ("rev-parse", "--short", "HEAD"),
        ):
            result = subprocess.run(
                ["git", *args],
                cwd=cwd,
                capture_output=True,
                # Git permits ref names containing bytes that are not valid UTF-8.
                encoding="utf-8",
                errors="replace",
                timeout=0.25,
                check=False,
            )
            if result.returncode == 0:
                return result.stdout.strip()
            if result.returncode != 1:
                break
    except (OSError, subprocess.TimeoutExpired):
        pass
    return None


def _read_workers(key: tuple[str, str | None]) -> list[dict[str, Any]]:
    """Read the workers of the mjun-orchestrate run in the thread's pane, if any.

    The provider runs under a shared daemon, so the pane's environment variables do not reach it.
    """
    thread_id, cwd = key
    try:
        # Avoid polling Herdr and scanning all Codex processes in every idle TUI.
        if not _has_active_board(Path(cwd or ".").resolve()):
            return []
        for pane in _herdr_panes(thread_id) or _rex_blocks(thread_id, cwd):
            # status.sh looks for the board in the repository of its working directory.
            result = subprocess.run(
                ["zsh", "-f", STATUS_SCRIPT, "--json", "--pane", pane],
                cwd=cwd,
                capture_output=True,
                text=True,
                timeout=2,
                check=True,
            )
            if tasks := json.loads(result.stdout)["tasks"]:
                return tasks
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        pass
    return []


def _has_active_board(directory: Path) -> bool:
    for root in (directory, *directory.parents):
        if (root / ".git").exists():
            return any(
                not re.search(r"^- Ended: ", board.read_text(), re.MULTILINE)
                for board in (root / ".mjun/orchestrate").glob("*/board.md")
            )
    return False


def _herdr_panes(thread_id: str) -> list[str]:
    """Find the thread's Herdr pane by thread id. Empty outside Herdr."""
    try:
        listed = subprocess.run(
            ["herdr", "agent", "list"],
            capture_output=True,
            text=True,
            timeout=2,
            check=True,
        )
    except (OSError, subprocess.SubprocessError):
        return []
    agents = json.loads(listed.stdout).get("result", {}).get("agents", [])
    return [
        agent["pane_id"]
        for agent in agents
        if (agent.get("agent_session") or {}).get("value") == thread_id
    ]


def _rex_blocks(thread_id: str, cwd: str | None) -> list[str]:
    """List the Rex blocks of the Codex TUIs running in the thread's working directory.

    Rex has no lookup from a thread id to its block. Only the orchestrator's block has a board,
    so other TUIs in the same directory yield no tasks.
    """
    # A worker in the orchestrator's directory would otherwise show the orchestrator's workers.
    # orch-worker-report.sh leaves this mark when a thread receives a worker's request.
    if os.path.exists(os.path.join(tempfile.gettempdir(), f"mjun-orch-worker-{thread_id}")):
        return []
    processes = subprocess.run(
        ["ps", "-axo", "pid=,tty=,ucomm="],
        capture_output=True,
        text=True,
        timeout=2,
        check=True,
    )
    blocks = []
    for line in processes.stdout.splitlines():
        pid, tty, *name = line.split()
        # The daemon is also named codex, but has no terminal.
        if name != ["codex"] or tty.startswith("?"):
            continue
        opened = subprocess.run(
            ["lsof", "-a", "-d", "cwd", "-p", pid, "-Fn"],
            capture_output=True,
            text=True,
            timeout=2,
            check=False,
        )
        if f"n{cwd}" not in opened.stdout.splitlines():
            continue
        environment = subprocess.run(
            ["ps", "eww", "-o", "command=", "-p", pid],
            capture_output=True,
            text=True,
            timeout=2,
            check=False,
        )
        if block := re.search(r" REX_BLOCK=(\S+)", environment.stdout):
            blocks.append(block[1])
    return blocks


if __name__ == "__main__":
    # Prefer installed binaries over mise shims for both the pane lookup and status.sh.
    paths = os.environ["PATH"].split(os.pathsep)
    paths.sort(key=lambda path: path.endswith("/mise/shims"))
    os.environ["PATH"] = os.pathsep.join(paths)
    # Two workers keep the branch and worker lookups from waiting on each other.
    with ThreadPoolExecutor(max_workers=2) as executor:
        _main(
            _RefreshCache(executor, _read_git_branch, GIT_REFRESH_SECONDS),
            _RefreshCache(executor, _read_workers, WORKERS_REFRESH_SECONDS),
        )
