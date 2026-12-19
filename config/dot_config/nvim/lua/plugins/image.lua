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

          if image.is_enabled() and vim.tbl_contains(opts.integrations.markdown.filetypes, vim.bo.filetype) then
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

          -- 通常画像はカーソル位置で自動popup
          only_render_image_at_cursor = true,
          only_render_image_at_cursor_mode = "popup",

          floating_windows = false,
          filetypes = {
            "markdown",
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
      local diagram = require("diagram")
      local markdown = require("diagram.integrations.markdown")
      local image_nvim = require("image")
      local image_utils = require("image/utils")
      local uv = vim.uv or vim.loop

      local mermaid_options = {
        theme = "dark",
        background = "transparent",
        scale = 1,
      }

      -- diagram.nvim自身によるインライン描画は無効化
      diagram.setup({
        integrations = {
          markdown,
        },

        events = {
          render_buffer = {},
          clear_buffer = {},
        },

        renderer_options = {
          mermaid = mermaid_options,
        },
      })

      -- CursorHoldの待機時間。
      -- 既に短い値が設定されている場合は変更しない。
      if vim.o.updatetime > 400 then
        vim.o.updatetime = 400
      end

      local preview = {
        win = nil,
        buf = nil,
        image = nil,
        timer = nil,
        key = nil,
        generation = 0,
      }

      local function close_preview()
        preview.generation = preview.generation + 1
        preview.key = nil

        if preview.timer then
          local timer = preview.timer
          preview.timer = nil

          if not timer:is_closing() then
            timer:stop()
            timer:close()
          end
        end

        if preview.image then
          local current_image = preview.image
          preview.image = nil
          pcall(function()
            current_image:clear()
          end)
        end

        if preview.win and vim.api.nvim_win_is_valid(preview.win) then
          pcall(vim.api.nvim_win_close, preview.win, true)
        end
        preview.win = nil

        if preview.buf and vim.api.nvim_buf_is_valid(preview.buf) then
          pcall(vim.api.nvim_buf_delete, preview.buf, {
            force = true,
          })
        end
        preview.buf = nil
      end

      local function find_mermaid_at_cursor()
        local bufnr = vim.api.nvim_get_current_buf()

        if vim.bo[bufnr].filetype ~= "markdown" then
          return nil, nil
        end

        local ok, diagrams = pcall(markdown.query_buffer_diagrams, bufnr)
        if not ok then
          return nil, nil
        end

        local cursor_row = vim.api.nvim_win_get_cursor(0)[1] - 1
        local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)

        for _, current in ipairs(diagrams) do
          if current.renderer_id == "mermaid" then
            -- info_stringから開きフェンスを探す
            local start_row = current.range.start_row

            for row = start_row, 0, -1 do
              local line = lines[row + 1]

              if line and line:match("^%s*```") then
                start_row = row
                break
              end
            end

            -- 同じ開きフェンスを拾わないよう、
            -- 次の行から閉じフェンスを探す
            local end_row = #lines - 1

            for row = start_row + 1, #lines - 1 do
              local line = lines[row + 1]

              if line and line:match("^%s*```%s*$") then
                end_row = row
                break
              end
            end

            if cursor_row >= start_row and cursor_row <= end_row then
              local key = table.concat({
                tostring(bufnr),
                tostring(start_row),
                vim.fn.sha256(current.source),
              }, ":")

              return current, key
            end
          end
        end

        return nil, nil
      end

      local function find_mermaid_renderer()
        for _, renderer in ipairs(markdown.renderers) do
          if renderer.id == "mermaid" then
            return renderer
          end
        end

        return nil
      end

      local function open_popup(file_path, key, generation)
        if generation ~= preview.generation then
          return
        end

        local _, current_key = find_mermaid_at_cursor()
        if current_key ~= key then
          return
        end

        if vim.fn.filereadable(file_path) ~= 1 then
          return
        end

        local max_width = math.max(20, math.floor(vim.o.columns * 0.8))

        local available_lines = vim.o.lines - vim.o.cmdheight - 2

        local max_height = math.max(8, math.floor(available_lines * 0.65))

        local bufnr = vim.api.nvim_create_buf(false, true)

        vim.bo[bufnr].buftype = "nofile"
        vim.bo[bufnr].bufhidden = "wipe"
        vim.bo[bufnr].swapfile = false

        -- 仮の位置で開き、画像の大きさが分かってから位置を決める
        local winid = vim.api.nvim_open_win(bufnr, false, {
          relative = "editor",
          row = 0,
          col = 0,
          width = 1,
          height = 1,
          style = "minimal",
          border = "rounded",
          focusable = false,
          noautocmd = true,
          zindex = 70,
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

        local term_size = image_utils.term.get_size()
        if not term_size then
          current_image:clear()
          pcall(vim.api.nvim_win_close, winid, true)
          return
        end

        local width, height = image_utils.math.adjust_to_aspect_ratio(
          term_size,
          current_image.image_width,
          current_image.image_height,
          max_width,
          max_height
        )

        width = math.max(1, math.min(width, max_width))
        height = math.max(1, math.min(height, max_height))

        -- 画面からはみ出す位置を渡すと、Neovimは次の再描画で枠をずらす。
        -- image.nvimは再描画の前に枠の位置を読むので、画像だけが元の位置に残る。
        -- 枠線を含めた大きさで、最初から画面に収まる位置を渡す。
        local outer_width = width + 2
        local outer_height = height + 2
        local cursor = vim.fn.screenpos(0, vim.fn.line("."), vim.fn.col("."))
        local last_row = vim.o.lines - vim.o.cmdheight - 1

        -- カーソルの下に収まらなければ上へ出す
        local top = cursor.row
        if top + outer_height > last_row then
          top = cursor.row - 1 - outer_height
        end

        vim.api.nvim_win_set_config(winid, {
          relative = "editor",
          row = math.max(0, math.min(top, last_row - outer_height)),
          col = math.max(0, math.min(cursor.col, vim.o.columns - outer_width)),
          width = width,
          height = height,
        })

        local empty_lines = {}
        for _ = 1, height do
          table.insert(empty_lines, "")
        end

        vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, empty_lines)

        -- popupには上で計算したサイズを使う
        current_image.ignore_global_max_size = true

        preview.win = winid
        preview.buf = bufnr
        preview.image = current_image
        preview.key = key

        current_image:render({
          x = 0,
          y = 0,
          width = width,
          height = height,
        })
      end

      local function show_mermaid_popup()
        local current, key = find_mermaid_at_cursor()

        if not current then
          close_preview()
          return
        end

        if preview.key == key and preview.win and vim.api.nvim_win_is_valid(preview.win) then
          return
        end

        close_preview()

        local renderer = find_mermaid_renderer()
        if not renderer then
          return
        end

        local generation = preview.generation
        local result = renderer.render(current.source, mermaid_options)

        if not result then
          return
        end

        -- キャッシュ済みなら即座に表示
        if not result.job_id then
          open_popup(result.file_path, key, generation)
          return
        end

        -- mmdcの非同期処理を待つ
        local timer = uv.new_timer()
        if not timer then
          return
        end

        preview.timer = timer

        timer:start(
          0,
          100,
          vim.schedule_wrap(function()
            if generation ~= preview.generation then
              return
            end

            local status = vim.fn.jobwait({ result.job_id }, 0)[1]

            if status == -1 then
              return
            end

            if preview.timer == timer then
              preview.timer = nil
            end

            if not timer:is_closing() then
              timer:stop()
              timer:close()
            end

            if status == 0 then
              open_popup(result.file_path, key, generation)
            end
          end)
        )
      end

      -- カーソル行にある![](path) のpathを返す
      local function find_image_url_at_cursor()
        local bufnr = vim.api.nvim_get_current_buf()
        local cursor_row = vim.api.nvim_win_get_cursor(0)[1] - 1

        local parser = vim.treesitter.get_parser(bufnr, "markdown")
        parser:parse(true)

        local inlines = parser:children().markdown_inline
        if not inlines then
          return nil
        end

        local query = vim.treesitter.query.parse("markdown_inline", "(image (link_destination) @url)")
        local url = nil

        inlines:for_each_tree(function(tree)
          for _, node in query:iter_captures(tree:root(), bufnr) do
            if not url and node:range() == cursor_row then
              url = vim.treesitter.get_node_text(node, bufnr)
            end
          end
        end)

        return url
      end

      -- カーソル位置のMermaid(PNG)・画像のパスかURLを返す
      local function resolve_image_at_cursor()
        local current = find_mermaid_at_cursor()

        if current then
          local renderer = find_mermaid_renderer()
          local result = renderer and renderer.render(current.source, mermaid_options)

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

        local url = find_image_url_at_cursor()

        if not url then
          vim.notify("カーソル行に画像・Mermaidがありません", vim.log.levels.INFO)
          return nil
        end

        if url:match("^https?://") then
          return url
        end

        if not url:match("^[/~]") then
          url = vim.fs.joinpath(vim.fs.dirname(vim.api.nvim_buf_get_name(0)), url)
        end

        return vim.fs.normalize(url)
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

        close_preview()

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

      local function preview_html(path)
        local win = vim.api.nvim_get_current_win()
        local buf = vim.api.nvim_get_current_buf()
        local png = vim.fn.tempname() .. ".png"
        local session = "nvim-" .. vim.fn.getpid() .. "-" .. vim.fn.fnamemodify(png, ":t:r")
        local commands = {
          { "open", vim.uri_from_fname(path) },
          { "screenshot", png, "--full" },
          { "close" },
        }

        vim.system(
          { "agent-browser", "--session", session, "batch" },
          {
            stdin = vim.json.encode(commands),
            text = true,
          },
          vim.schedule_wrap(function(result)
            if result.code ~= 0 then
              vim.notify("HTMLの描画に失敗しました: " .. result.stderr, vim.log.levels.ERROR)
              return
            end

            if
              vim.api.nvim_get_current_win() == win
              and vim.api.nvim_get_current_buf() == buf
              and vim.fn.mode() == "n"
            then
              show_fullscreen(png)
            end
          end)
        )
      end

      local function html_at_cursor()
        local node = vim.treesitter.get_node({ ignore_injections = true })
        while node do
          if node:type() == "html_block" then
            return vim.treesitter.get_node_text(node, 0)
          end
          if node:type() == "fenced_code_block" then
            local is_html = false
            for child in node:iter_children() do
              if child:type() == "info_string" then
                is_html = vim.treesitter.get_node_text(child, 0):match("^%S+") == "html"
              elseif is_html and child:type() == "code_fence_content" then
                return vim.treesitter.get_node_text(child, 0)
              end
            end
            return
          end
          node = node:parent()
        end
      end

      local function open_fullscreen()
        if vim.bo.filetype == "html" then
          if vim.bo.modified or vim.api.nvim_buf_get_name(0) == "" then
            vim.notify("HTMLを保存してからプレビューしてください", vim.log.levels.INFO)
            return
          end
          preview_html(vim.api.nvim_buf_get_name(0))
          return
        end

        local html = html_at_cursor()
        if html then
          local path = vim.fn.tempname() .. ".html"
          -- 一時ファイルからもMarkdownと同じ相対パスで画像やCSSを参照する
          local base = vim.uri_from_fname(vim.fn.expand("%:p:h")) .. "/"
          local header = '<!doctype html><meta charset="utf-8"><base href="' .. base .. '">'
          vim.fn.writefile(vim.split(header .. html, "\n"), path)
          preview_html(path)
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

      local group = vim.api.nvim_create_augroup("mermaid-hover-popup", { clear = true })

      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "markdown", "html" },
        callback = function(args)
          if vim.bo[args.buf].filetype == "markdown" then
            vim.keymap.set("n", "<leader>io", open_in_viewer, {
              buffer = args.buf,
              desc = "Open image/Mermaid in external viewer",
            })
          end
          vim.keymap.set("n", "<CR>", open_fullscreen, {
            buffer = args.buf,
            desc = "Preview image, Mermaid or HTML in fullscreen float",
          })
        end,
      })

      -- Mermaidブロック内でカーソルを止めると自動表示
      vim.api.nvim_create_autocmd("CursorHold", {
        group = group,
        pattern = "*.md",
        callback = show_mermaid_popup,
      })

      -- カーソル移動・スクロール・編集開始で即座に消す
      vim.api.nvim_create_autocmd({
        "CursorMoved",
        "CursorMovedI",
        "InsertEnter",
        "WinScrolled",
        "BufLeave",
        "WinLeave",
        "TextChanged",
        "TextChangedI",
      }, {
        group = group,
        callback = close_preview,
      })
    end,
  },
}
