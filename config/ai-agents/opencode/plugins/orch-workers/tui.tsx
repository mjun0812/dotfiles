// orchestratorの入力欄のすぐ上に、mjun-orchestrateのworkerを1つ1行で並べる。
// workerはHerdrかRexの別のpaneで動くので、何をしているかはそのpaneへ移動するまで分からない。
import { Plugin } from "@opencode/plugin/tui";
import { execFile } from "node:child_process";
import { homedir } from "node:os";
import { For, type JSX, Show, createEffect, createMemo, createSignal, onCleanup } from "solid-js";

export default Plugin.define({
  id: "mjun.orch-workers",
  setup(context) {
    // subagent-statusのサブエージェント一覧より下に出す。同じ枠にappendすると、上下はpluginの読み込み順で決まる
    return context.ui.slot({
      after: "session.composer.top",
      render: () => <Workers context={context} />,
    });
  },
});

// 入力欄と同じ、左の縦線だけの枠
const LEFT_BAR = {
  topLeft: "",
  bottomLeft: "",
  vertical: "┃",
  topRight: "",
  bottomRight: "",
  horizontal: " ",
  bottomT: "",
  topT: "",
  cross: "",
  leftT: "",
  rightT: "",
};

// mjun-orchestrateの `status.sh --json` が返すtask。値の無い項目はnull
interface Task {
  slug: string;
  agent: string | null;
  model: string | null;
  state: string;
  started: number | null;
  activity: string | null;
  note: string | null;
}

// status.shのstateを、表示の分類 (作業中・判断待ち・待機中・未起動) に分ける。doneは並べない。
// markの無い分類は、スピナーを回す
const WORKER_STATES: Record<string, { mark?: string; label: string; waiting?: boolean }> = {
  working: { label: "working" },
  "needs-user": { mark: "!", label: "needs you", waiting: true },
  blocked: { mark: "!", label: "needs you", waiting: true },
  idle: { mark: "󰏤", label: "idle" },
  unknown: { mark: "󰏤", label: "idle" },
  "no-pane": { mark: "󰏤", label: "idle" },
  pending: { mark: "", label: "pending" },
};
const WORKERS_REFRESH_MS = 3_000;
const WORKERS_TIMEOUT_MS = 10_000;
// コマと間隔は、subagent-statusのスピナーに合わせる
const SPINNER_FRAMES = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];
const SPINNER_INTERVAL_MS = 80;

// status.shが呼ぶjqやrexのmise shim経由の遅延を避けるため、実バイナリを優先する
const SCRIPT_ENV = (() => {
  const path = process.env.PATH;
  if (!path) return process.env;
  const parts = path.split(":");
  parts.sort((a, b) => Number(a.endsWith("/mise/shims")) - Number(b.endsWith("/mise/shims")));
  return { ...process.env, PATH: parts.join(":") };
})();

function Workers(props: { context: Plugin.Context }) {
  const { theme } = props.context;
  const currentMinute = () => Math.floor(Date.now() / 60_000) * 60;
  // 同じ一覧が返るたびに描き直さないよう、中身で比べる
  const [tasks, setTasks] = createSignal<Task[]>([], {
    equals: (a, b) => JSON.stringify(a) === JSON.stringify(b),
  });
  // 経過時間は分の単位なので、時刻も分で切り捨てて3秒ごとの無駄な再計算を避ける
  const [now, setNow] = createSignal(currentMinute());

  // TUI pluginは端末のプロセスで動くので、paneの環境変数が読める。HerdrとRexのどちらの外でもorchestratorは動いていない。
  // orchestratorがboardに書くpane IDは、HerdrではpaneのID、RexではblockのIDである
  const pane = process.env.HERDR_PANE_ID ?? process.env.REX_BLOCK;
  if (pane) {
    // orchestratorがboardを書くのに使ったskillと同じ版で読むため、OpenCodeに展開されたskillのscriptを呼ぶ
    const script = `${homedir()}/.config/opencode/skills/mjun-orchestrate/scripts/status.sh`;
    let disposed = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    let child: ReturnType<typeof execFile> | undefined;
    const refresh = () => {
      child = execFile(
        "zsh",
        ["-f", script, "--json", "--pane", pane],
        { timeout: WORKERS_TIMEOUT_MS, env: SCRIPT_ENV },
        (error, stdout) => {
          child = undefined;
          if (disposed) return;
          if (!error) {
            try {
              const parsed = JSON.parse(stdout);
              if (Array.isArray(parsed?.tasks)) {
                setNow(currentMinute());
                setTasks(
                  parsed.tasks.filter((task: Task) => Object.hasOwn(WORKER_STATES, task.state)),
                );
              }
            } catch {
              // 一時的な失敗や壊れた出力で表示が途切れないよう、前回の状態を保つ
            }
          }
          timer = setTimeout(refresh, WORKERS_REFRESH_MS);
        },
      );
    };
    refresh();
    onCleanup(() => {
      disposed = true;
      if (timer) clearTimeout(timer);
      child?.kill();
    });
  }

  // スピナーは、作業中のworkerがいる間だけ進める
  const [frame, setFrame] = createSignal(0);
  const spinning = createMemo(() => tasks().some((task) => task.state === "working"));
  createEffect(() => {
    if (!spinning()) return;
    const timer = setInterval(
      () => setFrame((value) => (value + 1) % SPINNER_FRAMES.length),
      SPINNER_INTERVAL_MS,
    );
    onCleanup(() => clearInterval(timer));
  });

  // slug配列をキーにして描画し、activityの更新だけで全行のノードを作り直さない
  const slugs = createMemo(() => tasks().map((task) => task.slug), [], {
    equals: (a, b) => a.length === b.length && a.every((slug, i) => slug === b[i]),
  });
  const taskBySlug = createMemo(() => new Map(tasks().map((task) => [task.slug, task])));

  const state = (task: Task) => WORKER_STATES[task.state]!;
  // 判断待ちの行は、行全体を黄色にする
  const fg = (task: Task, color: Color) =>
    state(task).waiting ? theme.text.feedback.warning.base : color;
  const pending = () => tasks().filter((task) => task.state === "pending").length;
  const waiting = () => tasks().filter((task) => state(task).waiting).length;

  const columns: Column[] = [
    {
      shrink: 0,
      fg: (task) =>
        fg(task, task.state === "working" ? theme.text.feedback.success.base : theme.text.muted),
      value: (task) => state(task).mark ?? SPINNER_FRAMES[frame()],
    },
    { shrink: 0, fg: (task) => fg(task, theme.text.base), value: (task) => task.slug },
    { shrink: 0, fg: (task) => fg(task, theme.text.muted), value: (task) => task.agent },
    { shrink: 0, fg: (task) => fg(task, theme.text.muted), value: (task) => task.model },
    {
      shrink: 0,
      fg: (task) => fg(task, theme.text.muted),
      // boardの起動時刻は分までなので、経過時間も分の単位で出す
      value: (task) => {
        if (task.started === null) return;
        const minutes = Math.max(0, Math.floor((now() - task.started) / 60));
        return minutes < 60 ? `${minutes}m` : `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
      },
    },
    { shrink: 0, fg: (task) => fg(task, theme.text.muted), value: (task) => state(task).label },
    {
      shrink: 100,
      fg: (task) => fg(task, theme.text.muted),
      value: (task) => (task.state === "working" ? task.activity : task.note),
    },
  ];

  return (
    <Show when={slugs().length > 0}>
      <Panel
        context={props.context}
        color={theme.text.feedback.info.base}
        title={
          <text fg={theme.text.base}>
            {tasks().length - pending()} workers
            <Show when={waiting() > 0}>
              <span style={{ fg: theme.text.feedback.warning.base }}>
                {" "}
                · {waiting()} waiting for you
              </span>
            </Show>
            <Show when={pending() > 0}>
              <span style={{ fg: theme.text.muted }}> · {pending()} pending</span>
            </Show>
          </text>
        }
        slugs={slugs()}
        taskOf={(slug) => taskBySlug().get(slug)}
        columns={columns}
      />
    </Show>
  );
}

type Color = Plugin.Context["theme"]["text"]["base"];

interface Column {
  fg: (task: Task) => Color;
  shrink: number;
  value: (task: Task) => string | false | null | undefined;
}

// 入力欄と同じ左の線の枠に、見出しと行を並べる。
// 列ごとに先頭を揃えるため、行ではなく列を単位に並べる。幅が足りないときは、shrinkが大きい列から省略する。
function Panel(props: {
  context: Plugin.Context;
  color: Color;
  title: JSX.Element;
  slugs: string[];
  taskOf: (slug: string) => Task | undefined;
  columns: Column[];
}) {
  const { theme } = props.context;
  return (
    <box marginBottom={1} border={["left"]} borderColor={props.color} customBorderChars={LEFT_BAR}>
      <box
        width="100%"
        paddingTop={1}
        paddingBottom={1}
        paddingLeft={2}
        paddingRight={2}
        backgroundColor={theme.background.raised.base}
      >
        {props.title}
        <box flexDirection="row" gap={2}>
          <For each={props.columns}>
            {(column) => (
              <box flexShrink={column.shrink} minWidth={0}>
                <For each={props.slugs}>
                  {(slug) => {
                    const row = () => props.taskOf(slug);
                    return (
                      <text
                        fg={row() ? column.fg(row()!) : theme.text.muted}
                        wrapMode="none"
                        truncate
                      >
                        {/* 空の文字列だと行の高さが無くなり、下の行がずれる。 */}
                        {(row() && column.value(row()!)) || " "}
                      </text>
                    );
                  }}
                </For>
              </box>
            )}
          </For>
        </box>
      </box>
    </box>
  );
}
