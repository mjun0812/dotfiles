local inline = require("config.markdown-inline")

return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = "markdown",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
  opts = {
    -- 挿入中もカーソル行だけを原文に戻す。Visual選択中は装飾を外す
    render_modes = { "n", "c", "t", "i" },
    anti_conceal = { enabled = true, above = 0, below = 0 },
    on = { render = inline.render, clear = inline.clear },
    sign = { enabled = false },
    -- 見出しは # と階層ごとの文字色を残す
    heading = { icons = {}, backgrounds = {} },
    bullet = { icons = { "•", "◦", "▪" } },
    checkbox = { checked = { scope_highlight = "@markup.strikethrough" } },
    link = {
      custom = {
        anchor = { pattern = "^#", icon = "§ " },
        markdown = { pattern = "%.md%f[%W]", icon = " " },
      },
    },
    code = {
      disable = { "mermaid", "html" },
      language_border = "─",
      language_right = " ",
      border = "thin",
      below = "─",
    },
    pipe_table = {
      preset = "round",
      cell = "trimmed",
      wrap = true,
      grid = true,
      -- 既定の赤と橙は罫線が増えると目立ちすぎるので、控えめな色にする
      head = "NonText",
      row = "NonText",
    },
    -- 既定ではHTMLコメントが隠されるので、元の文字のまま表示する
    html = { comment = { conceal = false } },
  },
}
