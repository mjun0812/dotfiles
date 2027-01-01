return {
  {
    "3rd/image.nvim",
    lazy = false,
    build = false,
    config = function(_, opts)
      local image = require("image")
      image.setup(opts)

      -- popup描画時のウィンドウ切り替えでVisualモードが解除されるため、選択中は描画を止める
      local paused = false
      vim.api.nvim_create_autocmd("ModeChanged", {
        callback = function()
          if not vim.v.event.new_mode:match("^[vV\22]") then
            if paused then
              paused = false
              image.enable()
            end
            return
          end

          if image.is_enabled() and vim.tbl_contains({ "html", "markdown", "vimwiki" }, vim.bo.filetype) then
            image.disable()
            paused = true
          end
        end,
      })
    end,
    opts = {
      backend = "kitty",
      processor = "magick_cli",
      kitty_method = "normal",

      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = true,
          download_remote_images = false,

          -- Markdownはrender-markdownの描画に合わせて本文中に表示する
          only_render_image_at_cursor = true,
          only_render_image_at_cursor_mode = "popup",

          floating_windows = false,
          filetypes = {
            "vimwiki",
          },
        },

        asciidoc = { enabled = false },
        typst = { enabled = false },
        neorg = { enabled = false },
        syslang = { enabled = false },
        html = { enabled = false },
        css = { enabled = false },
        org = { enabled = false },
      },

      max_width_window_percentage = 60,
      max_height_window_percentage = 25,

      scale_factor = 1.0,
      window_overlap_clear_enabled = false,
      editor_only_render_when_focused = true,
      tmux_show_only_in_active_window = false,

      -- 画像ファイルを直接開いた際の自動描画は無効
      hijack_file_patterns = {},
    },
  },
  {
    "3rd/diagram.nvim",
    lazy = false,
    dependencies = {
      "3rd/image.nvim",
    },

    config = function()
      local image_nvim = require("image")
      local image_utils = require("image/utils")

      -- カーソル位置のMermaid(PNG)・画像のパスかURLを返す
      local function resolve_image_at_cursor()
        local source = require("config.html-preview").fenced_source("mermaid")

        if source then
          local result = require("diagram.renderers.mermaid").render(source, {
            theme = "dark",
            background = "transparent",
            scale = 1,
          })

          if not result then
            return nil
          end

          -- 未キャッシュならmmdcの完了を待つ
          if result.job_id and vim.fn.jobwait({ result.job_id }, 10000)[1] ~= 0 then
            vim.notify("Mermaidのレンダリングに失敗しました", vim.log.levels.WARN)
            return nil
          end

          return result.file_path
        end

        local buf = vim.api.nvim_get_current_buf()
        local parser = vim.treesitter.get_parser(buf, "markdown")
        parser:parse(true)
        local path = require("config.markdown-inline").image_paths(buf, parser)[vim.fn.line(".") - 1]
        if not path then
          vim.notify("カーソル行に画像・Mermaidがありません", vim.log.levels.INFO)
        end
        return path
      end

      -- カーソル位置のMermaid・画像を外部ビューアで開く
      local function open_in_viewer()
        local path = resolve_image_at_cursor()

        if path then
          vim.ui.open(path)
        end
      end

      local function show_fullscreen(file_path)
        if vim.fn.filereadable(file_path) ~= 1 then
          vim.notify("画像が見つかりません: " .. file_path, vim.log.levels.WARN)
          return
        end

        if not image_utils.term.get_size() then
          return
        end

        -- フロートは先頭行が画面外に出るとimage.nvimが原点を取得できない。
        -- 通常のウィンドウで画像の高さに合わせて空行を用意し、スクロール時の切り抜きを任せる。
        vim.cmd.tabnew()
        local buf, win = vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win()
        vim.bo[buf].buftype = "nofile"
        vim.bo[buf].bufhidden = "wipe"
        vim.bo[buf].buflisted = false
        vim.bo[buf].swapfile = false
        vim.wo[win].number = false
        vim.wo[win].signcolumn = "no"
        vim.wo[win].cursorline = false

        local image = image_nvim.from_file(file_path, { buffer = buf, window = win, render_offset_top = -1 })
        if not image then
          vim.api.nvim_win_close(win, true)
          return
        end
        image.ignore_global_max_size = true

        local function draw()
          local width = vim.api.nvim_win_get_width(win)
          local _, rows = image_utils.math.adjust_to_aspect_ratio(
            image_utils.term.get_size(),
            image.image_width,
            image.image_height,
            width,
            math.huge
          )
          vim.bo[buf].modifiable = true
          vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ "" }, rows))
          vim.bo[buf].modifiable = false
          image.overlap = rows
          image:render({ width = width, height = rows })
        end

        for _, lhs in ipairs({ "q", "<Esc>" }) do
          vim.keymap.set("n", lhs, "<Cmd>close<CR>", { buffer = buf, nowait = true, desc = "Close fullscreen image" })
        end

        vim.api.nvim_create_autocmd({ "WinResized", "TabEnter" }, { buffer = buf, callback = draw })
        vim.api.nvim_create_autocmd("BufWipeout", {
          buffer = buf,
          once = true,
          callback = function()
            image:clear()
          end,
        })
        draw()
      end

      local function open_preview()
        if require("config.html-preview").toggle() then
          return
        end

        local file_path = resolve_image_at_cursor()

        if not file_path then
          return
        end

        if file_path:match("^https?://") then
          vim.notify("リモート画像は <leader>io で開いてください", vim.log.levels.INFO)
          return
        end

        show_fullscreen(file_path)
      end

      local group = vim.api.nvim_create_augroup("document-preview", { clear = true })

      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "markdown", "html" },
        callback = function(args)
          if vim.bo[args.buf].filetype == "markdown" then
            vim.keymap.set("n", "<leader>mp", function()
              require("config.html-preview").toggle(true)
            end, { buffer = args.buf, desc = "Toggle full Markdown preview" })
            vim.keymap.set("n", "<leader>io", open_in_viewer, {
              buffer = args.buf,
              desc = "Open image/Mermaid in external viewer",
            })
          end
          vim.keymap.set("n", "<CR>", open_preview, {
            buffer = args.buf,
            desc = "Toggle HTML preview or show image/Mermaid fullscreen",
          })
        end,
      })
    end,
  },
}
