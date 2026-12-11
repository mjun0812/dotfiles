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
  idle: { mark: "■", label: "idle" },
  unknown: { mark: "■", label: "idle" },
  "no-pane": { mark: "■", label: "idle" },
  pending: { mark: "·", label: "pending" },
};
const WORKERS_REFRESH_MS = 3_000;
// コマと間隔は、subagent-statusのスピナーに合わせる
const SPINNER_FRAMES = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];
const SPINNER_INTERVAL_MS = 80;

function Workers(props: { context: Plugin.Context }) {
  const { theme } = props.context;
  // 同じ一覧が返るたびに描き直さないよう、中身で比べる
  const [tasks, setTasks] = createSignal<Task[]>([], {
    equals: (a, b) => JSON.stringify(a) === JSON.stringify(b),
  });
  const [now, setNow] = createSignal(Date.now());

  // TUI pluginは端末のプロセスで動くので、paneの環境変数が読める。HerdrとRexのどちらの外でもorchestratorは動いていない。
  // orchestratorがboardに書くpane IDは、HerdrではpaneのID、RexではblockのIDである
  const pane = process.env.HERDR_PANE_ID ?? process.env.REX_BLOCK;
  if (pane) {
    // orchestratorがboardを書くのに使ったskillと同じ版で読むため、OpenCodeに展開されたskillのscriptを呼ぶ
    const script = `${homedir()}/.config/opencode/skills/mjun-orchestrate/scripts/status.sh`;
    const refresh = () =>
      execFile(
        "zsh",
        [script, "--json", "--pane", pane],
        { timeout: WORKERS_REFRESH_MS },
        (error, stdout) => {
          let next: Task[] = [];
          try {
            if (!error) next = JSON.parse(stdout).tasks;
          } catch {
            // 読めない出力は、taskが無いものとして扱う
          }
          setNow(Date.now());
          setTasks(next.filter((task) => Object.hasOwn(WORKER_STATES, task.state)));
        },
      );
    refresh();
    const timer = setInterval(refresh, WORKERS_REFRESH_MS);
    onCleanup(() => clearInterval(timer));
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
        const minutes = Math.max(0, Math.floor((now() / 1000 - task.started) / 60));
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
    <Show when={tasks().length > 0}>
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
        rows={tasks()}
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
  rows: Task[];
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
                <For each={props.rows}>
                  {(row) => (
                    <text fg={column.fg(row)} wrapMode="none" truncate>
                      {/* 空の文字列だと行の高さが無くなり、下の行がずれる。 */}
                      {column.value(row) || " "}
                    </text>
                  )}
                </For>
              </box>
            )}
          </For>
        </box>
      </box>
    </box>
  );
}
