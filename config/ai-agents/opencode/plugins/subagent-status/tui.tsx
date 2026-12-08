// 実行中のサブエージェントを、入力欄のすぐ上に1つ1行で並べる。
// 標準の表示は入力欄の下の「↓ N subagents」だけで、何が動いているかは一覧を開くまで分からない。
import { Plugin } from "@opencode/plugin/tui";
import { For, Show, createEffect, createMemo, createSignal, onCleanup } from "solid-js";

export default Plugin.define({
  id: "mjun.subagent-status",
  setup(context) {
    return context.ui.slot({
      append: "session.composer.top",
      render: (props) => <RunningAgents context={context} sessionID={props.sessionID} />,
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

function RunningAgents(props: { context: Plugin.Context; sessionID: string }) {
  const { data, theme } = props.context;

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
  const agents = createMemo(() =>
    data.session
      .family(props.sessionID)
      .filter((id) => isUnder(id) && data.session.status(id) === "running"),
  );

  // 経過時間を進めるための現在時刻。サブエージェントが動いている間だけ更新する。
  const [now, setNow] = createSignal(Date.now());
  createEffect(() => {
    if (agents().length === 0) return;
    setNow(Date.now());
    const timer = setInterval(() => setNow(Date.now()), 1_000);
    onCleanup(() => clearInterval(timer));
  });

  const assistant = (id: string) =>
    data.session.message.list(id).filter((message) => message.type === "assistant");
  const tools = (id: string) =>
    assistant(id).flatMap((message) => message.content.filter((part) => part.type === "tool"));

  // 列ごとに先頭を揃えるため、行ではなく列を単位に並べる。幅が足りないときは、shrinkが大きい列から省略する。
  const columns: {
    bright?: boolean;
    shrink: number;
    value: (id: string) => string | false | undefined;
  }[] = [
    {
      bright: true,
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
      value: (id) => {
        const count = tools(id).length;
        return count > 0 && `${count} ${count === 1 ? "tool" : "tools"}`;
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
      // サブエージェントを起動してからの時間。親が追加の指示を送っても数え直さない。
      value: (id) => {
        const session = data.session.get(id);
        return session && formatElapsed(now() - session.time.created);
      },
    },
    {
      shrink: 100,
      // 直近に呼んだtool
      value: (id) => {
        const tool = tools(id).at(-1);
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
      <box
        marginBottom={1}
        border={["left"]}
        borderColor={theme.text.feedback.success.base}
        customBorderChars={LEFT_BAR}
      >
        <box
          width="100%"
          paddingTop={1}
          paddingBottom={1}
          paddingLeft={2}
          paddingRight={2}
          backgroundColor={theme.background.raised.base}
        >
          <text fg={theme.text.base}>
            {agents().length} {agents().length === 1 ? "agent" : "agents"} running
          </text>
          <box flexDirection="row" gap={2}>
            <For each={columns}>
              {(column) => (
                <box flexShrink={column.shrink} minWidth={0}>
                  <For each={agents()}>
                    {(id) => (
                      <text
                        fg={column.bright ? theme.text.base : theme.text.muted}
                        wrapMode="none"
                        truncate
                      >
                        {/* 空の文字列だと行の高さが無くなり、下の行がずれる。 */}
                        {column.value(id) || " "}
                      </text>
                    )}
                  </For>
                </box>
              )}
            </For>
          </box>
        </box>
      </box>
    </Show>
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
