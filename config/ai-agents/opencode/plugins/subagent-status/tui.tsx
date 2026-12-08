// 実行中のサブエージェントを、入力欄のすぐ上に1つ1行で並べる。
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
          <For each={agents()}>
            {(id) => {
              const messages = () =>
                data.session.message.list(id).filter((message) => message.type === "assistant");
              const tools = createMemo(() =>
                messages().flatMap((message) =>
                  message.content.filter((part) => part.type === "tool"),
                ),
              );
              const summary = () => {
                // 最後の応答の時点でサブエージェントのコンテキストに載っているtoken数
                const usage = messages().findLast((message) => message.tokens)?.tokens;
                return [
                  data.session.get(id)?.title,
                  tools().length > 0 &&
                    `${tools().length} ${tools().length === 1 ? "tool" : "tools"}`,
                  usage &&
                    formatTokens(
                      usage.input +
                        usage.output +
                        usage.reasoning +
                        usage.cache.read +
                        usage.cache.write,
                    ),
                ]
                  .filter(Boolean)
                  .join(" · ");
              };
              const activity = () => {
                const tool = tools().at(-1);
                if (!tool) return "";
                // 入力を受け取っている途中のtoolは、inputがJSONの断片の文字列になっている。
                const input =
                  tool.state.status !== "streaming" &&
                  Object.values(tool.state.input).find((value) => typeof value === "string");
                return input
                  ? `${capitalize(tool.name)}: ${input.replace(/\s+/g, " ")}`
                  : capitalize(tool.name);
              };
              return (
                <box flexDirection="row" justifyContent="space-between" gap={2}>
                  <text fg={theme.text.muted} wrapMode="none" truncate flexShrink={1} minWidth={0}>
                    <span style={{ fg: theme.text.base }}>
                      {capitalize(data.session.get(id)?.agent ?? "subagent")}
                    </span>
                    {"  "}
                    {summary()}
                  </text>
                  {/* 幅が足りないときは、直近のtoolのほうから省略する。 */}
                  <text
                    fg={theme.text.muted}
                    wrapMode="none"
                    truncate
                    flexShrink={100}
                    minWidth={0}
                  >
                    {activity()}
                  </text>
                </box>
              );
            }}
          </For>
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
