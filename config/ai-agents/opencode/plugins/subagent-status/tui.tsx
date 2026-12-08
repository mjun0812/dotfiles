// 実行中のサブエージェントを、入力欄のすぐ上にClaude Codeと同じ木の形で並べる。
// 標準の表示は入力欄の下の「↓ N subagents」だけで、何が動いているかは一覧を開くまで分からない。
import { Plugin } from "@opencode/plugin/tui";
import { For, Show, createMemo } from "solid-js";

export default Plugin.define({
  id: "mjun.subagent-status",
  setup(context) {
    return context.ui.slot({
      append: "session.composer.top",
      render: (props) => <RunningAgents context={context} sessionID={props.sessionID} />,
    });
  },
});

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

  return (
    <Show when={agents().length > 0}>
      <box paddingLeft={3} marginTop={1} marginBottom={1}>
        <text fg={theme.text.base}>
          <span style={{ fg: theme.text.feedback.success.base }}>● </span>
          Running {agents().length} {agents().length === 1 ? "agent" : "agents"}…
        </text>
        <For each={agents()}>
          {(id, index) => {
            const last = () => index() === agents().length - 1;
            const messages = () =>
              data.session.message.list(id).filter((message) => message.type === "assistant");
            const tools = createMemo(() =>
              messages().flatMap((message) =>
                message.content.filter((part) => part.type === "tool"),
              ),
            );
            const summary = () => {
              const session = data.session.get(id);
              // 最後の応答の時点でサブエージェントのコンテキストに載っているtoken数
              const usage = messages().findLast((message) => message.tokens)?.tokens;
              return [
                session?.title && `(${session.title})`,
                tools().length > 0 &&
                  `· ${tools().length} tool ${tools().length === 1 ? "use" : "uses"}`,
                usage &&
                  `· ${formatTokens(usage.input + usage.output + usage.reasoning + usage.cache.read + usage.cache.write)} tokens`,
              ]
                .filter(Boolean)
                .join(" ");
            };
            const activity = () => {
              const tool = tools().at(-1);
              if (!tool) return "Initializing…";
              // 入力を受け取っている途中のtoolは、inputがJSONの断片の文字列になっている。
              const input =
                tool.state.status !== "streaming" &&
                Object.values(tool.state.input).find((value) => typeof value === "string");
              return input
                ? `${capitalize(tool.name)}: ${input.replace(/\s+/g, " ")}`
                : capitalize(tool.name);
            };
            return (
              <>
                <text fg={theme.text.muted} wrapMode="none" truncate>
                  {last() ? "  └─ " : "  ├─ "}
                  <span style={{ fg: theme.text.base }}>
                    {capitalize(data.session.get(id)?.agent ?? "subagent")}
                  </span>{" "}
                  {summary()}
                </text>
                <text fg={theme.text.muted} wrapMode="none" truncate>
                  {last() ? "     " : "  │  "}⎿ {activity()}
                </text>
              </>
            );
          }}
        </For>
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
