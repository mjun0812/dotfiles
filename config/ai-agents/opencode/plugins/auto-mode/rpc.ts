// 判定役のモデルと新しいsessionの既定のモードは全sessionで共通なので、サーバー側のstorageに置き、
// TUI側からはこのRPCで読み書きする
import { Rpc } from "@opencode/plugin/rpc";
import { MODES } from "./mode.ts";

const JUDGE = {
  type: "object",
  properties: {
    providerID: { type: "string" },
    id: { type: "string" },
    variant: { type: "string" },
  },
  required: ["providerID", "id"],
  additionalProperties: false,
} as const;
const MODE = {
  type: "object",
  properties: { mode: { type: "string", enum: MODES } },
  required: ["mode"],
  additionalProperties: false,
} as const;
const EMPTY = { type: "object", additionalProperties: false } as const;

export const AutoModeRpc = Rpc.define({
  id: "mjun.auto-mode",
  methods: {
    judge: { input: EMPTY, output: JUDGE },
    setJudge: { input: JUDGE, output: EMPTY },
    defaultMode: { input: EMPTY, output: MODE },
    setDefaultMode: { input: MODE, output: EMPTY },
  },
  // 開いている他のTUIも、入力欄の下の表示を変えられるように知らせる
  events: { defaultModeChanged: { schema: MODE } },
});

export interface Judge {
  providerID: string;
  id: string;
  variant?: string;
}
