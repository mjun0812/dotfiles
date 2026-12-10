// 許可のモード (mode.ts) を切り替えて入力欄の下に出し、auto modeの判定役のモデルを選ぶ。
// sessionの中ではそのsessionのモードを、ホーム画面では新しいsessionの既定のモードを切り替える。
// sessionのモードは最上位のsessionのmetadataに書き、サーバー側 (index.ts) はそれを読んで判定を変える。
import { Plugin } from "@opencode/plugin/tui";
import { Show, createSignal } from "solid-js";
import { METADATA_KEY, MODES, type Mode, modeOf } from "./mode.ts";
import { AutoModeRpc } from "./rpc.ts";

export default Plugin.define({
  id: "mjun.auto-mode",
  setup(context) {
    const { data, ui, theme } = context;
    const rpc = context.client.rpc(AutoModeRpc);

    // 新しいsessionの既定のモード。サーバーから読むまではundefinedで、表示もしない
    const [defaultMode, setDefaultMode] = createSignal<Mode>();
    const loadDefault = async () => {
      const { mode } = await rpc.defaultMode({});
      setDefaultMode(mode);
      return mode;
    };
    // サーバーを起動した直後は、サーバー側のpluginがまだ読み込まれておらず、RPCが失敗する
    void (async () => {
      for (let attempt = 0; attempt < 10 && defaultMode() === undefined; attempt++) {
        try {
          await loadDefault();
        } catch {
          await new Promise((resolve) => setTimeout(resolve, 1_000));
        }
      }
    })();
    // 別のTUIで既定を変えたときも、表示を合わせる
    const stopEvents = rpc.events.on("defaultModeChanged", (event) =>
      setDefaultMode(event.data.mode as Mode),
    );

    // 引数が無ければ ask → auto → bypass の順に1つ進め、モードの名前があればそれにする
    const setMode = async (input?: string) => {
      const route = ui.router.current();
      const root = route.type === "session" ? data.session.root(route.sessionID) : undefined;
      const metadata = root ? data.session.get(root)?.metadata : undefined;
      const current = modeOf(metadata) ?? defaultMode() ?? (await loadDefault());
      const name = input?.trim();
      const next = name
        ? MODES.find((mode) => mode === name)
        : MODES[(MODES.indexOf(current) + 1) % MODES.length];
      if (!next) {
        ui.toast.show({ message: `モードは ${MODES.join(" / ")} のどれかです`, variant: "error" });
        return;
      }
      if (root) {
        await context.client.session.update({
          sessionID: root,
          metadata: { ...metadata, [METADATA_KEY]: next },
        });
      } else {
        await rpc.setDefaultMode({ mode: next });
        setDefaultMode(next);
      }
      // 色は入力欄の下の表示に揃える。灰色のお知らせは無いので、askは情報の色にする
      ui.toast.show({
        message: `Mode: ${next}`,
        variant: ({ ask: "info", auto: "warning", bypass: "error" } as const)[next],
      });
    };

    const chooseJudge = async () => {
      const current = await rpc.judge({});
      await data.location.model.sync();
      // 判定は文章の生成で行うので、decision modelなどの生成しないモデルは選べない
      const models = (data.location.model.list() ?? []).filter(
        (model) => model.enabled && (model.type ?? "chat") === "chat",
      );
      const model = await ui.dialog.select({
        title: "auto modeの判定役",
        options: models.map((model) => ({
          title: model.name,
          value: model,
          description: `${model.providerID}/${model.id}`,
          category: model.providerID,
        })),
        current: models.find(
          (model) => model.providerID === current.providerID && model.id === current.id,
        ),
      });
      if (!model) return;
      let variant: string | undefined;
      if (model.variants.length > 0) {
        // 空の文字列はモデルの既定のvariant
        const picked = await ui.dialog.select({
          title: `${model.name}のvariant`,
          options: [
            { title: "既定", value: "" },
            ...model.variants.map((item) => ({ title: item.id, value: item.id })),
          ],
          current: current.variant ?? "",
        });
        if (picked === undefined) return;
        variant = picked || undefined;
      }
      await rpc.setJudge({
        providerID: model.providerID,
        id: model.id,
        ...(variant && { variant }),
      });
      ui.toast.show({
        message: `判定役: ${model.providerID}/${model.id}${variant ? ` (${variant})` : ""}`,
        variant: "success",
      });
    };

    context.keymap.layer(() => ({
      // 省くと、コマンドパレットにもslashの補完にも出ない
      mode: "global",
      commands: [
        {
          id: "mjun.auto-mode.cycle",
          title: "Cycle permission mode (ask / auto / bypass)",
          group: "Session",
          palette: true,
          // /mode は組み込みの /model と前方一致し、補完で /model が選ばれる
          slash: { name: "automode", arguments: true },
          run: (input) => setMode(input),
        },
        {
          id: "mjun.auto-mode.judge",
          title: "Choose the auto mode judge model",
          group: "Session",
          palette: true,
          slash: { name: "judge" },
          run: () => chooseJudge(),
        },
      ],
    }));
    // キーはClaude Codeと同じshift+tabにし、入力欄にいるときだけ効かせる。上のglobalの層に置くと、
    // 許可の確認などのダイアログの中でも切り替わる。組み込みのagent切り替え (agent.cycle) は、cli.jsonで外している
    context.keymap.layer(() => ({
      commands: [{ title: "Cycle permission mode", bind: "shift+tab", run: () => setMode() }],
    }));

    // ホーム画面と、まだモードが書かれていないsessionでは既定のモードを出す。色はClaude Codeに合わせる
    const stopSlot = ui.slot({
      append: "prompt.footer.status",
      render: (input) => {
        const mode = () =>
          (input.sessionID &&
            modeOf(data.session.get(data.session.root(input.sessionID))?.metadata)) ||
          defaultMode();
        return (
          <Show when={mode()}>
            {(current) => (
              <text
                fg={
                  {
                    ask: theme.text.muted,
                    auto: theme.text.feedback.warning.base,
                    bypass: theme.text.feedback.error.base,
                  }[current()]
                }
              >
                {{ ask: "ask mode", auto: "auto mode", bypass: "bypass permissions" }[current()]}
              </text>
            )}
          </Show>
        );
      },
    });
    return () => {
      stopSlot();
      stopEvents();
    };
  },
});
