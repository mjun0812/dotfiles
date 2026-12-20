local inline = require("config.markdown-inline")

return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = "markdown",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
  opts = {
    render_modes = { "n", "c", "t", "i" },
    code = { disable = { "mermaid", "html" } },
    on = { render = inline.render, clear = inline.clear },
    -- 見出しの記号をアイコンに置き換えず、元の # のまま表示する
    heading = { icons = {}, backgrounds = {} },
    pipe_table = {
      -- 本文の行の間にも横の罫線を引く
      grid = true,
      -- 既定の赤と橙は罫線が増えると目立ちすぎるので、控えめな色にする
      head = "NonText",
      row = "NonText",
    },
    -- 既定ではHTMLコメントが隠されるので、元の文字のまま表示する
    html = { comment = { conceal = false } },
  },
}
