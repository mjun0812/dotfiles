// 作業中のworkerの行頭で回す点字のスピナー。コマと間隔はOpenCodeのsubagent-statusに合わせる。
import type { ClientModule } from "claude-code";

const FRAMES = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];
const INTERVAL_MS = 80;

// propsは、動きを減らす設定のときに描く止まった記号
const Spinner: ClientModule<string, number> = (still, surface) => {
  const { Text } = surface.elements;
  // 起動した時刻の違うworkerの行でも同じコマになるよう、コマは時刻から決める
  if (surface.state === undefined) {
    surface.setState(Date.now());
    surface.every(INTERVAL_MS, () => surface.setState(Date.now()));
  }
  const frame = Math.floor((surface.state ?? 0) / INTERVAL_MS) % FRAMES.length;
  return <Text color="success">{surface.isMotionReduced ? still : FRAMES[frame]}</Text>;
};

export default Spinner;
