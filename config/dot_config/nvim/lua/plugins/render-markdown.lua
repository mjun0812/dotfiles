return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = "markdown",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
  opts = {
    -- 見出しの記号をアイコンに置き換えず、元の # のまま表示する
    heading = { icons = {} },
    -- 表の本文の行の間にも横の罫線を引く
    pipe_table = { grid = true },
  },
}
