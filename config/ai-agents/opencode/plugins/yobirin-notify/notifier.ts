// OpenCodeのイベントから、どの場面で何を通知するかを決める。
// mjun-orchestrateのworkerの端末では、通知の代わりに完了通知を頼む。
// 通知クリックで戻るWezTermのwindowの記録も、ここで頼む。
// OpenCodeにも外部コマンドにも依存させず、必要な操作はPortsで受け取る。

export interface SessionInfo {
  parentID?: string;
  directory?: string;
}

export interface Ports {
  // OpenCodeが持っているセッションの情報。まだ無ければundefined
  session(id: string): SessionInfo | undefined;
  // 親のセッションに、実行中の子セッションがあるか
  hasRunningChild(id: string): boolean;
  // この端末が表示しているセッションのID。セッションを表示していなければundefined
  current(): string | undefined;
  // セッションの最後の応答の本文。取れなければ空文字列
  lastAssistantText(id: string): Promise<string>;
  notify(title: string, body: string, sessionID: string): void;
  cancel(sessionID: string): void;
  // 通知クリックで戻るWezTermのwindowとpaneを、入力した時点のものとして記録する
  capture(sessionID: string): void;
  // mjun-orchestrateのworkerの入力と終了を、orchestratorへの完了通知の判定へ渡す
  report(event: "turn_start" | "stop", sessionID: string, prompt?: string): void;
}

// OpenCodeのイベント (details)。使うのは type、created、data だけ
export interface Event {
  type: string;
  created: number;
  data: any;
}

// 利用者の入力からこのミリ秒数未満で終わったターンは通知しない。
const MIN_ELAPSED_MS = 300_000;
const BODY_MAX_CHARS = 100;

export function createNotifier(
  ports: Ports,
  env: { MJUN_ORCH_WORKER?: string },
): (event: Event) => Promise<void> {
  // 子セッションの実行が始まった時点では、ports.sessionにまだparentIDが入っていないことがある。
  // session.createdのparentIDを覚えておき、それで子セッションを見分ける。
  const parents = new Map<string, string>();
  const turnStartedAt = new Map<string, number>();
  // この端末で利用者が最後に入力したセッション。eventは同じサーバーへ繋がる全端末へ届くので、
  // 通知するのはここにあるセッションだけにする。全端末が通知すると、端末の数だけ同じ通知が出る。
  const owned = new Set<string>();

  const parentOf = (id: string) => parents.get(id) ?? ports.session(id)?.parentID;

  // サブエージェントの結果が親へ届く入力 (synthetic) は、利用者から見たターンの途中なので数えない。
  const isUserInput = (data: any) => data.item.type === "user" && !parentOf(data.sessionID);

  // 子の実行中に親の実行が一度終わることがある。サブエージェントの終了と合わせ、利用者から見たターンの終わりとは数えない。
  const endsTurn = (id: string) => !parentOf(id) && !ports.hasRunningChild(id);

  // 通知の取り消しとpaneへ戻る動作はセッションIDで束ねているので、子セッションの通知も親のIDで出す。
  const rootOf = (id: string) => {
    let root = id;
    for (let parent = parentOf(root); parent; parent = parentOf(root)) root = parent;
    return root;
  };

  const notify = (emoji: string, body: string, sessionID: string) => {
    if (!owned.has(sessionID)) return;
    const repo = ports.session(sessionID)?.directory?.split("/").pop() || "unknown";
    // OpenCodeのセッションIDは先頭が作成時刻に近い値なので、見分けられる末尾を出す。
    ports.notify(`${emoji} OpenCode [${repo}] #${sessionID.slice(-8)}`, sanitize(body), sessionID);
  };

  // mjun-orchestrateのworkerの状態はorchestratorが受け取ってユーザーへ伝えるので、通知しない。
  // MJUN_ORCH_WORKERはこの端末のものなので、表示しているセッションだけを扱う。
  const handleWorker = async ({ type, data }: Event) => {
    switch (type) {
      case "session.inbox.enqueued":
        if (!isUserInput(data) || data.sessionID !== ports.current()) return;
        ports.report("turn_start", data.sessionID, data.item.payload.text);
        return;
      case "session.execution.succeeded":
        if (!endsTurn(data.sessionID) || data.sessionID !== ports.current()) return;
        ports.report("stop", data.sessionID);
        return;
    }
  };

  const handleUser = async ({ type, created, data }: Event) => {
    switch (type) {
      case "session.inbox.enqueued": {
        if (!isUserInput(data)) return;
        const id = data.sessionID;
        ports.cancel(id);
        // 別の端末で入力されたセッションは、その端末が通知する。
        if (id !== ports.current()) {
          owned.delete(id);
          turnStartedAt.delete(id);
          return;
        }
        // 通知を出す時点では、利用者が別のwindowへ移っていることがある。入力した時点のwindowを先に記録する。
        if (!owned.has(id)) {
          owned.add(id);
          ports.capture(id);
        }
        turnStartedAt.set(id, created);
        return;
      }
      case "permission.asked":
        notify(
          "🔐",
          `${data.action}: ${data.resources.join(" ")} の許可を待っています`,
          rootOf(data.sessionID),
        );
        return;
      case "form.created": {
        const { form } = data;
        const field = form.fields?.[0];
        notify("❓", field?.description || field?.title || form.title, rootOf(form.sessionID));
        return;
      }
      case "session.execution.succeeded": {
        const id = data.sessionID;
        // ターンが終わっていないので、子の結果を受けた後の終了まで開始時刻を残す。
        if (!endsTurn(id) || !owned.has(id)) return;
        const startedAt = turnStartedAt.get(id);
        turnStartedAt.delete(id);
        // 開始時刻が無いターンは、長さが分からないので通知する。
        if (startedAt !== undefined && created - startedAt < MIN_ELAPSED_MS) return;
        notify("✅", (await ports.lastAssistantText(id)).trim() || "次の指示を待っています", id);
        return;
      }
      case "session.execution.failed":
        if (parentOf(data.sessionID)) return;
        turnStartedAt.delete(data.sessionID);
        notify("⚠️", "応答がエラーで打ち切られました", data.sessionID);
        return;
      case "session.execution.interrupted":
        turnStartedAt.delete(data.sessionID);
        return;
    }
  };

  const handle = env.MJUN_ORCH_WORKER ? handleWorker : handleUser;
  return async (event) => {
    if (event.type === "session.created" && event.data.parentID) {
      parents.set(event.data.sessionID, event.data.parentID);
    }
    await handle(event);
  };
}

// サロゲートペアを割らないよう、コードポイント単位で切る。
function sanitize(text: string): string {
  return Array.from(text.replace(/\s+/g, " ").trim()).slice(0, BODY_MAX_CHARS).join("");
}
