// mjun-orchestrateのorchestratorの画面で、workerごとの状態と直近の動作を入力欄の上の帯に並べる。
// workerはHerdrかRexの別のpaneで動くので、何をしているかはそのpaneへ移動するまで分からない。
import { atom, read, update } from "claude-code";
import type { Register } from "claude-code";

import type { ShownTask, Snapshot, Task } from "../types";

const REFRESH_MS = 3000;
const TIMEOUT_MS = 10_000;
const snapshot = atom({ plugin: "orch-workers", key: "snapshot" } as const, null);

// status.shのstateを、表示の分類 (作業中・判断待ち・待機中・未起動) に分ける
const NEEDS_YOU = "needs you";
const STYLES: Record<ShownTask["state"], { mark: string; label: string }> = {
  working: { mark: "●", label: "working" },
  "needs-user": { mark: "!", label: NEEDS_YOU },
  blocked: { mark: "!", label: NEEDS_YOU },
  idle: { mark: "󰏤", label: "idle" },
  unknown: { mark: "󰏤", label: "idle" },
  "no-pane": { mark: "󰏤", label: "idle" },
  pending: { mark: "", label: "pending" },
};

export const register: Register = (on) => {
  on("session.start", async ($, e, next) => {
    // HerdrとRexのどちらの外でもorchestratorは動いていないので、何も読まない。
    // orchestratorがboardに書くpane IDは、HerdrではpaneのID、RexではblockのIDである
    const pane = (await $.env.get("HERDR_PANE_ID")) ?? (await $.env.get("REX_BLOCK"));
    if (!pane) return next(e);
    // orchestratorがboardを書くのに使ったskillと同じ版で読むため、Claude Codeに展開されたskillのscriptを呼ぶ
    const script = `${await $.env.get("HOME")}/.claude/skills/mjun-orchestrate/scripts/status.sh`;
    let shown = "null";
    let inFlight = false;
    $.clock.every(REFRESH_MS, async () => {
      if (inFlight) return;
      inFlight = true;
      try {
        const ran = await $.process
          .run(["zsh", "-f", script, "--json", "--pane", pane], { timeoutMs: TIMEOUT_MS })
          .catch(() => undefined);
        if (ran?.exitCode !== 0) return;
        let tasks: Task[];
        try {
          const parsed = JSON.parse(ran.stdout);
          if (!Array.isArray(parsed?.tasks)) return;
          tasks = parsed.tasks;
        } catch {
          // 一時的な失敗や壊れた出力で表示が途切れないよう、前回の状態を保つ
          return;
        }
        // doneと、知らないstateのtaskは並べない
        const shownTasks = tasks.filter((task): task is ShownTask =>
          Object.hasOwn(STYLES, task.state),
        );
        // 経過時間は分の単位なので、時刻も分で切り捨てる。一覧か分が変わったときだけ書き、帯の描き直しを減らす
        const now = Math.floor((await $.clock.now()) / 60_000) * 60;
        const value: Snapshot | null = shownTasks.length ? { tasks: shownTasks, now } : null;
        const json = JSON.stringify(value);
        if (json === shown) return;
        shown = json;
        await update($, snapshot, () => value);
      } finally {
        inFlight = false;
      }
    });
    return next(e);
  });

  on("ui.render", { component: "AbovePrompt" }, async ($, e, next) => {
    const value = await read($, snapshot);
    if (e.props.hasSurvey || value === null) return next(e);
    const { Box, Text } = $.ui.resolve(e);
    // スピナーを回せるのは、Clientを持つ面だけである。持たない面の表にもClientの名前はあり、描くと何も出ない
    const Client =
      e.surface === "terminal" || e.surface === "desktop" ? $.ui.resolve(e).Client : undefined;

    const { tasks, now } = value;
    const pending = tasks.filter((task) => task.state === "pending").length;
    const waiting = tasks.filter((task) => STYLES[task.state].label === NEEDS_YOU).length;
    const rows = tasks.map((task) => ({
      task,
      models: `[${[task.agent, task.model].filter(Boolean).join(" · ")}]`,
    }));
    const slugWidth = Math.max(...rows.map(({ task }) => task.slug.length));
    const modelsWidth = Math.max(...rows.map(({ models }) => models.length));

    const divider = "┄".repeat(Math.max(e.props.bodyColumns ?? 40, 1));

    return (
      <Box flexDirection="column">
        <Text wrap="truncate-end">
          <Text dimColor>{tasks.length - pending} workers</Text>
          {waiting > 0 && <Text color="warning"> · {waiting} waiting for you</Text>}
          {pending > 0 && <Text dimColor> · {pending} pending</Text>}
        </Text>
        <Text dimColor wrap="clip">
          {divider}
        </Text>
        {rows.map(({ task, models }) => {
          const { mark, label } = STYLES[task.state];
          const isWaiting = label === NEEDS_YOU;
          const isWorking = task.state === "working";
          const color = isWaiting ? "warning" : undefined;
          const statusColor = isWorking ? "success" : color;
          const isMuted = !isWaiting && !isWorking;
          const note = isWorking ? task.activity : task.note;
          const elapsed = formatElapsed(task.started, now);
          return (
            <Box gap={1}>
              <Text color={statusColor} dimColor={isMuted}>
                ▎
              </Text>
              {Client && isWorking ? (
                <Client key={task.slug} module="./spinner.tsx" props={mark} width={1} />
              ) : (
                <Text color={statusColor} dimColor={isMuted}>
                  {mark}
                </Text>
              )}
              <Text wrap="truncate-end" color={color} dimColor={!isWaiting}>
                {task.slug.padEnd(slugWidth)} {models.padEnd(modelsWidth)} │{" "}
                {label.padEnd(NEEDS_YOU.length)} │ {note ?? ""}
                {elapsed && `  ${elapsed}`}
              </Text>
            </Box>
          );
        })}
      </Box>
    );
  });
};

function formatElapsed(started: number | null, now: number) {
  if (started === null) return "";
  const minutes = Math.max(Math.floor((now - started) / 60), 0);
  return minutes < 60 ? `${minutes}m` : `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
}
