// 許可のモード。sessionのmetadataに置き、TUI側が書き換え、サーバー側が読む。
// subagentは、親をたどった最上位のsessionのモードに従う。
export const MODES = ["ask", "auto", "bypass"] as const;
export type Mode = (typeof MODES)[number];

// 新しいsessionの既定のモード。TUIのホーム画面で切り替えると、サーバー側のstorageの値がこれに代わる
export const DEFAULT_MODE: Mode = "auto";
export const METADATA_KEY = "mjun.permissionMode";

// sessionにまだモードが書かれていなければundefined
export function modeOf(metadata: Record<string, unknown> | undefined): Mode | undefined {
  const value = metadata?.[METADATA_KEY];
  return MODES.find((mode) => mode === value);
}
