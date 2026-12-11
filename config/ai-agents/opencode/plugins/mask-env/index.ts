// shell toolの出力に現れた、ローカルのzsh設定がexportした変数の値を、Claude Code・Codexと共有するscriptで伏せてからモデルへ返す。
// pstackにも入れるので、shared-hooksとは独立させている。
import { Plugin } from "@opencode/plugin";
import { spawn } from "node:child_process";
import { homedir } from "node:os";

const SCRIPT = `${homedir()}/.dotfiles/config/ai-agents/hooks/mask-env-hook.sh`;

export default Plugin.define({
  id: "mjun.mask-env",
  async setup(ctx) {
    await ctx.tool.hook("execute.after", async (event) => {
      const content = event.result?.content;
      if (event.tool !== "shell" || content === undefined) return;
      try {
        const stdout = await run({ tool_name: "Bash", tool_response: content });
        if (!stdout.trim()) return;
        event.result = {
          ...event.result,
          content: JSON.parse(stdout).hookSpecificOutput.updatedToolOutput,
        };
      } catch {
        // scriptが失敗したときは、出力を変えずにtoolを止めない
      }
    });
  },
});

// payloadをscriptへ渡し、stdoutを返す。scriptは伏せる箇所があるときだけ出力する
function run(payload: unknown): Promise<string> {
  return new Promise((resolve, reject) => {
    const child = spawn(SCRIPT, [], { timeout: 10_000 });
    let stdout = "";
    child.stdout.setEncoding("utf8").on("data", (chunk) => (stdout += chunk));
    child.on("error", reject);
    child.on("close", (code) => resolve(code === 0 ? stdout : ""));
    child.stdin.end(JSON.stringify(payload));
  });
}
