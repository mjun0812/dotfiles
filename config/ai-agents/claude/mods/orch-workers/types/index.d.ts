// mjun-orchestrateの `status.sh --json` が返すtask。値の無い項目はnull
export type Task = {
  slug: string;
  agent: string | null;
  model: string | null;
  state: "pending" | "working" | "blocked" | "idle" | "unknown" | "no-pane" | "needs-user" | "done";
  // 起動した時刻のUNIX秒 (分の精度)
  started: number | null;
  activity: string | null;
  activity_at: number | null;
  note: string | null;
};

// 帯に並べるtask。完了したtaskは並べない
export type ShownTask = Task & { state: Exclude<Task["state"], "done"> };

// 帯に描く一覧と、経過時間を数える時刻 (UNIX秒、分の単位に切り捨て)
export type Snapshot = { tasks: ShownTask[]; now: number };

declare module "claude-code" {
  interface PluginState {
    "orch-workers": { snapshot: Snapshot | null };
  }
}
