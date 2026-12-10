// 実行中と終わった直後のサブエージェントと、mjun-orchestrateのworkerを、入力欄のすぐ上に1つ1行で並べる。
// 標準の表示は入力欄の下の「↓ N subagents」だけで、何が動いているかは一覧を開くまで分からない。
// workerは別のHerdr paneで動くので、何をしているかはそのpaneへ移動するまで分からない。
import { Plugin } from "@opencode/plugin/tui";
import { execFile } from "node:child_process";
import { homedir } from "node:os";
import { For, type JSX, Show, createEffect, createMemo, createSignal, onCleanup } from "solid-js";

export default Plugin.define({
  id: "mjun.subagent-status",
  setup(context) {
    return context.ui.slot({
      append: "session.composer.top",
      render: (props) => (
        <>
          <RunningAgents context={context} sessionID={props.sessionID} />
          <Workers context={context} />
        </>
      ),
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

const SPINNER_FRAMES = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];
const SPINNER_INTERVAL_MS = 80;
// 終わったサブエージェントを、結果が読めるよう一覧に残す時間
const FINISHED_LINGER_MS = 3_000;
const OUTCOMES = {
  succeeded: { mark: "✓", label: "done" },
  failed: { mark: "✗", label: "failed" },
  interrupted: { mark: "✗", label: "interrupted" },
};

function RunningAgents(props: { context: Plugin.Context; sessionID: string }) {
  const { data, theme } = props.context;
  const [now, setNow] = createSignal(Date.now());
  const [frame, setFrame] = createSignal(0);

  // familyは親と兄弟も含むので、サブエージェントの画面を開いているときに親を並べないよう、配下だけに絞る。
  const isUnder = (id: string) => {
    for (
      let parent = data.session.get(id)?.parentID;
      parent;
      parent = data.session.get(parent)?.parentID
    ) {
      if (parent === props.sessionID) return true;
    }
    return false;
  };
  const running = (id: string) => data.session.status(id) === "running";
  // 実行が終わると、結果を持つidleのメッセージが末尾に入る。sessionの情報は遅れて更新されるので使わない。
  const finished = (id: string) => {
    const last = data.session.message.list(id).at(-1);
    return last?.type === "idle" ? last : undefined;
  };
  const agents = createMemo(() =>
    data.session.family(props.sessionID).filter((id) => {
      if (!isUnder(id)) return false;
      if (running(id)) return true;
      const idle = finished(id);
      return idle !== undefined && now() - idle.time.created < FINISHED_LINGER_MS;
    }),
  );
  const runningCount = () => agents().filter(running).length;

  // 経過時間とスピナーは、行が出ている間だけ進める。
  // agentsは時刻が進むたびに作り直されるので、行の有無だけを見てtimerを張り直さないようにする。
  const visible = createMemo(() => agents().length > 0);
  createEffect(() => {
    if (!visible()) return;
    setNow(Date.now());
    const clock = setInterval(() => setNow(Date.now()), 1_000);
    const spinner = setInterval(
      () => setFrame((value) => (value + 1) % SPINNER_FRAMES.length),
      SPINNER_INTERVAL_MS,
    );
    onCleanup(() => {
      clearInterval(clock);
      clearInterval(spinner);
    });
  });

  const assistant = (id: string) =>
    data.session.message.list(id).filter((message) => message.type === "assistant");

  const columns: Column<string>[] = [
    {
      fg: (id) =>
        !running(id) && finished(id)?.outcome !== "succeeded"
          ? theme.text.feedback.error.base
          : theme.text.feedback.success.base,
      shrink: 0,
      value: (id) => {
        if (running(id)) return SPINNER_FRAMES[frame()];
        const idle = finished(id);
        return idle && OUTCOMES[idle.outcome].mark;
      },
    },
    {
      fg: () => theme.text.base,
      shrink: 0,
      value: (id) => capitalize(data.session.get(id)?.agent ?? "subagent"),
    },
    { shrink: 1, value: (id) => data.session.get(id)?.title },
    {
      shrink: 0,
      value: (id) => {
        const session = data.session.get(id);
        const model = session?.model;
        return (
          model &&
          (data.location.model
            .list(session.location)
            ?.find((item) => item.providerID === model.providerID && item.id === model.id)?.name ??
            model.id) + (model.variant ? ` (${model.variant})` : "")
        );
      },
    },
    {
      shrink: 0,
      // 最後の応答の時点でサブエージェントのコンテキストに載っているtoken数
      value: (id) => {
        const usage = assistant(id).findLast((message) => message.tokens)?.tokens;
        return (
          usage &&
          formatTokens(
            usage.input + usage.output + usage.reasoning + usage.cache.read + usage.cache.write,
          )
        );
      },
    },
    {
      shrink: 0,
      // サブエージェントを起動してからの時間。親が追加の指示を送っても数え直さない。終わった後は進めない。
      value: (id) => {
        const session = data.session.get(id);
        const end = running(id) ? now() : finished(id)?.time.created;
        return session && end !== undefined && formatElapsed(end - session.time.created);
      },
    },
    {
      shrink: 100,
      // 直近に呼んだtool。終わった後は結果
      value: (id) => {
        if (!running(id)) {
          const idle = finished(id);
          return idle && OUTCOMES[idle.outcome].label;
        }
        const tool = assistant(id)
          .flatMap((message) => message.content.filter((part) => part.type === "tool"))
          .at(-1);
        if (!tool) return;
        // 入力を受け取っている途中のtoolは、inputがJSONの断片の文字列になっている。
        const input =
          tool.state.status !== "streaming" &&
          Object.values(tool.state.input).find((value) => typeof value === "string");
        return input
          ? `${capitalize(tool.name)}: ${input.replace(/\s+/g, " ")}`
          : capitalize(tool.name);
      },
    },
  ];

  return (
    <Show when={agents().length > 0}>
      <Panel
        context={props.context}
        color={theme.text.feedback.success.base}
        title={
          <text fg={theme.text.base}>
            {runningCount() || "No"} {runningCount() === 1 ? "agent" : "agents"} running
          </text>
        }
        rows={agents()}
        columns={columns}
      />
    </Show>
  );
}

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

// status.shのstateを、表示の分類 (作業中・判断待ち・待機中・未起動) に分ける。doneは並べない
const WORKER_STATES: Record<string, { mark: string; label: string; waiting?: boolean }> = {
  working: { mark: "●", label: "working" },
  "needs-user": { mark: "!", label: "needs you", waiting: true },
  blocked: { mark: "!", label: "needs you", waiting: true },
  idle: { mark: "◌", label: "idle" },
  unknown: { mark: "◌", label: "idle" },
  "no-pane": { mark: "◌", label: "idle" },
  pending: { mark: "○", label: "pending" },
};
const WORKERS_REFRESH_MS = 3_000;

function Workers(props: { context: Plugin.Context }) {
  const { theme } = props.context;
  // 同じ一覧が返るたびに描き直さないよう、中身で比べる
  const [tasks, setTasks] = createSignal<Task[]>([], {
    equals: (a, b) => JSON.stringify(a) === JSON.stringify(b),
  });
  const [now, setNow] = createSignal(Date.now());

  // TUI pluginは端末のプロセスで動くので、paneの環境変数が読める。Herdrの外ではorchestratorが動いていない
  const pane = process.env.HERDR_PANE_ID;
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

  const state = (task: Task) => WORKER_STATES[task.state]!;
  // 判断待ちの行は、行全体を黄色にする
  const fg = (task: Task, color: Color) =>
    state(task).waiting ? theme.text.feedback.warning.base : color;
  const pending = () => tasks().filter((task) => task.state === "pending").length;
  const waiting = () => tasks().filter((task) => state(task).waiting).length;

  const columns: Column<Task>[] = [
    {
      shrink: 0,
      fg: (task) =>
        fg(task, task.state === "working" ? theme.text.feedback.success.base : theme.text.muted),
      value: (task) => state(task).mark,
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

interface Column<T> {
  // 省略すると控えめな色
  fg?: (row: T) => Color;
  shrink: number;
  value: (row: T) => string | false | null | undefined;
}

// 入力欄と同じ左の線の枠に、見出しと行を並べる。
// 列ごとに先頭を揃えるため、行ではなく列を単位に並べる。幅が足りないときは、shrinkが大きい列から省略する。
function Panel<T>(props: {
  context: Plugin.Context;
  color: Color;
  title: JSX.Element;
  rows: T[];
  columns: Column<T>[];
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
                    <text fg={column.fg?.(row) ?? theme.text.muted} wrapMode="none" truncate>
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

function capitalize(text: string) {
  return text.charAt(0).toUpperCase() + text.slice(1);
}

function formatTokens(count: number) {
  return count < 1000 ? String(count) : `${(count / 1000).toFixed(1)}k`;
}

function formatElapsed(ms: number) {
  const seconds = Math.max(0, Math.floor(ms / 1000));
  return seconds < 60 ? `${seconds}s` : `${Math.floor(seconds / 60)}m ${seconds % 60}s`;
}
