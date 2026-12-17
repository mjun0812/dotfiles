"""通常プロファイルのツール前後のhookをイベントごとに計測する。

リポジトリ直下で次を実行する。末尾の30は計測回数。
zsh -c 'source config/dot_config/zsh/agents.zsh; _run_mise_agent python3 script/tools/benchmark_hooks.py 30'

起動時のPATHはエージェントと揃える。各hookが内部で追加するパスは表示に含まない。
PREとPOSTは各イベントの開始から完了まで、TOTALは両者の合計。ツール本体やCLIは含まない。
Claude CodeとCodexでは同じイベントのhookを並列実行する。Antigravityは並列と仮定する。
OpenCodeはshared-hooksとRTKを順番に呼び、workerの更新は待ち時間から除く。
--serialで全エージェントの同期hookを直列実行する。
"""

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import tempfile
from collections import defaultdict
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from math import ceil
from pathlib import Path
from statistics import median
from time import perf_counter_ns

Step = tuple[str, list[str], bytes]
AGENTS = Path(__file__).resolve().parents[2] / "config/ai-agents"
HOOKS = AGENTS / "hooks"
COMMAND = "git status"
OUTPUT = "On branch main\nnothing to commit, working tree clean\n"


def main() -> None:
    """各ケースを交互に実行し、個別と合計の分布を表示する。"""
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("runs", type=int, nargs="?", default=30)
    parser.add_argument(
        "--serial", action="store_true", help="同期hookを1本ずつ実行する"
    )
    args = parser.parse_args()
    runs = args.runs
    if runs < 1:
        parser.error("回数には正の整数を指定してください")
    for tool in ("jq", "shfmt", "rtk", "jafix"):
        path = shutil.which(tool)
        if not path:
            parser.error(f"{tool} が必要です")
        print(tool, path)

    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor() as pool:
        cwd = Path(tmp).resolve()
        subprocess.run(["git", "init", "-q"], cwd=cwd, check=True)
        env = dict(
            os.environ,
            TMPDIR=str(cwd),
            ZSHRC_LOCAL_VARS="BENCH_TOKEN",
            BENCH_TOKEN="dummy-benchmark-token",
        )
        cases = {}
        for case, body in [
            ("shell", ""),
            ("py", "print(1)"),
            ("md", "設定を確認します。"),
        ]:
            file = cwd / f"example.{case}"
            if body:
                file.write_text(body + "\n")
            for agent in ("claude", "codex", "opencode", "gemini"):
                phases = {"pre": [], "post": []}
                for label, argv, payload in commands(agent, case, file, body):
                    phases[label.split()[0]].append((label, argv, payload))
                cases[agent, case] = phases

        mode = (
            "serial"
            if args.serial
            else "event (gemini: assumed parallel, opencode: sequential)"
        )
        print(f"mode={mode} warmup=3 runs={runs} ms (median / p95)", flush=True)
        samples = defaultdict(list)
        for i in range(-3, runs):
            for key, phases in cases.items():
                parallel = not args.serial and key[0] != "opencode"
                timings = {}
                total = 0
                for phase, steps in phases.items():
                    if not steps:
                        continue
                    start = perf_counter_ns()
                    if parallel and len(steps) > 1:
                        jobs = [pool.submit(measure, item, cwd, env) for item in steps]
                        results = [job.result() for job in jobs]
                    else:
                        results = [measure(item, cwd, env) for item in steps]
                    elapsed = (perf_counter_ns() - start) / 1e6
                    timings.update(results)
                    timings[phase.upper()] = elapsed
                    total += elapsed
                timings["TOTAL"] = total
                if i >= 0:
                    for label, duration in timings.items():
                        samples[key, label].append(duration)
        for ((agent, case), label), times in samples.items():
            p95 = sorted(times)[ceil(0.95 * runs) - 1]
            print(f"{agent:10} {case:5} {label:40} {median(times):7.2f} {p95:7.2f}")


def measure(item: Step, cwd: Path, env: dict[str, str]) -> tuple[str, float]:
    """個別のhookはプロセスの起動から終了までを測る。"""
    label, argv, payload = item
    start = perf_counter_ns()
    result = subprocess.run(
        argv,
        input=payload,
        capture_output=True,
        cwd=cwd,
        env=env,
        check=True,
        timeout=45,
    )
    elapsed = (perf_counter_ns() - start) / 1e6
    if result.stderr:
        raise RuntimeError(f"{label}: {result.stderr.decode()}")
    return label, elapsed


def commands(agent: str, case: str, file: Path, body: str) -> Iterator[Step]:
    """ツールに対応するコマンドと標準入力を計測前に組み立てる。"""
    base = {"session_id": f"bench-{agent}-{case}", "cwd": str(file.parent)}
    shell = case == "shell"
    patch = f"*** Begin Patch\n*** Add File: {file.name}\n+{body}\n*** End Patch"
    if agent == "opencode":
        if shell:
            pre = dict(
                **base,
                hook_event_name="PreToolUse",
                tool_name="Bash",
                tool_input={"command": COMMAND},
            )
            yield step("pre", "shell-path-guard-hook.sh", pre)
            yield step("pre", "gh-body-hook.sh", pre)
            yield step("pre", "rtk hook opencode", {})
            yield step(
                "post",
                "mask-env-hook.sh",
                {"tool_name": "Bash", "tool_response": OUTPUT},
            )
        else:
            yield step(
                "post",
                "report-hook.sh",
                dict(
                    **base,
                    hook_event_name="PostToolUse",
                    tool_input={"file_path": str(file)},
                ),
            )
            yield step(
                "post",
                "codex-rules-hook.sh",
                dict(
                    **base,
                    hook_event_name="PreToolUse",
                    tool_input={"command": f"*** Update File: {file}"},
                ),
            )
        return

    if agent == "gemini":
        groups = json.loads((AGENTS / "gemini/hooks.json").read_text()).values()
        tool = "run_command" if shell else "edit_file"
        args = {"CommandLine": COMMAND} if shell else {"Path": str(file)}
        payload = {
            "conversationId": base["session_id"],
            "cwd": base["cwd"],
            "toolCall": {"name": tool, "args": args},
        }
    else:
        config = "claude/settings.json" if agent == "claude" else "codex/hooks.json"
        groups = [json.loads((AGENTS / config).read_text())["hooks"]]
        tool = "Bash" if shell else ("Edit" if agent == "claude" else "apply_patch")
        data = (
            {"file_path": str(file)}
            if tool == "Edit"
            else {"command": COMMAND if shell else patch}
        )
        payload = dict(**base, tool_name=tool, tool_input=data)

    for phase, event in [("pre", "PreToolUse"), ("post", "PostToolUse")]:
        if agent != "gemini":
            payload["hook_event_name"] = event
            if phase == "post":
                payload["tool_response"] = OUTPUT if shell else "OK"
        for group in groups:
            for entry in group.get(event, []):
                matcher = entry.get("matcher", "")
                if matcher not in ("", "*") and not re.fullmatch(matcher, tool):
                    continue
                for hook in entry["hooks"]:
                    yield step(
                        phase,
                        hook["command"].removeprefix(
                            "~/.dotfiles/config/ai-agents/hooks/"
                        ),
                        payload,
                    )


def step(phase: str, command: str, payload: dict) -> Step:
    """手元のworktreeのhookを直接起動する引数に変換する。"""
    argv = shlex.split(command)
    if argv[0] != "rtk":
        argv[0] = str(HOOKS / argv[0])
    if command == "rtk hook opencode":
        return f"{phase} {command}", [*argv, COMMAND], b""
    return f"{phase} {command}", argv, json.dumps(payload, ensure_ascii=False).encode()


if __name__ == "__main__":
    main()
