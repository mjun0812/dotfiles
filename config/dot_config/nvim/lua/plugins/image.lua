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

      max_width = 80,
      max_height = 24,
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

        local term_size = image_utils.term.get_size()
        if not term_size then
          return
        end

        local bufnr = vim.api.nvim_create_buf(false, true)

        vim.bo[bufnr].buftype = "nofile"
        vim.bo[bufnr].bufhidden = "wipe"
        vim.bo[bufnr].swapfile = false

        -- 仮サイズで開き、画像の縦横比が分かってから調整する
        local winid = vim.api.nvim_open_win(bufnr, true, {
          relative = "editor",
          row = 0,
          col = 0,
          width = 1,
          height = 1,
          style = "minimal",
          border = "rounded",
          zindex = 80,
        })

        local current_image = image_nvim.from_file(file_path, {
          buffer = bufnr,
          window = winid,
          inline = true,
          with_virtual_padding = true,
          x = 0,
          y = 0,
        })

        if not current_image then
          pcall(vim.api.nvim_win_close, winid, true)
          return
        end

        local function close()
          pcall(function()
            current_image:clear()
          end)

          if vim.api.nvim_win_is_valid(winid) then
            pcall(vim.api.nvim_win_close, winid, true)
          end
        end

        -- borderの分を除いた画面いっぱいに縦横比を保って収める
        local max_width = vim.o.columns - 2
        local max_height = vim.o.lines - vim.o.cmdheight - 2

        local width, height = image_utils.math.adjust_to_aspect_ratio(
          term_size,
          current_image.image_width,
          current_image.image_height,
          max_width,
          max_height
        )

        width = math.max(1, math.min(width, max_width))
        height = math.max(1, math.min(height, max_height))

        vim.api.nvim_win_set_config(winid, {
          relative = "editor",
          row = math.floor((max_height - height) / 2),
          col = math.floor((max_width - width) / 2),
          width = width,
          height = height,
        })

        local empty_lines = {}
        for _ = 1, height do
          table.insert(empty_lines, "")
        end

        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, empty_lines)

        current_image.ignore_global_max_size = true

        for _, lhs in ipairs({ "q", "<Esc>" }) do
          vim.keymap.set("n", lhs, close, {
            buffer = bufnr,
            nowait = true,
            desc = "Close fullscreen image",
          })
        end

        -- 他のwindowへ移ったら閉じる
        vim.api.nvim_create_autocmd("WinLeave", {
          buffer = bufnr,
          once = true,
          callback = function()
            vim.schedule(close)
          end,
        })

        current_image:render({
          x = 0,
          y = 0,
          width = width,
          height = height,
        })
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
