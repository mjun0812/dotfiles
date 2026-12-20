local api = vim.api
local ns = api.nvim_create_namespace("html-preview")
local previews = {}
local M = {}

local function block_at(buf, pos, language)
  local node = vim.treesitter.get_node({ bufnr = buf, pos = pos, ignore_injections = true })
  while node do
    if language == "html" and node:type() == "html_block" then
      return node
    end
    if node:type() == "fenced_code_block" then
      local matches = false
      for child in node:iter_children() do
        if child:type() == "info_string" then
          matches = vim.treesitter.get_node_text(child, buf):match("^%S+") == language
        elseif matches and child:type() == "code_fence_content" then
          return child
        end
      end
      return
    end
    node = node:parent()
  end
end

function M.fenced_source(language)
  local node = block_at(api.nvim_get_current_buf(), nil, language)
  return node and vim.treesitter.get_node_text(node, 0)
end

function M.markdown_renderer()
  -- miseで導入したMermaid CLIに同梱されるMarkedとMermaidを使う
  local root = vim.trim(vim.system({ "mise", "where", "npm:@mermaid-js/mermaid-cli" }, { text = true }):wait().stdout)
  local modules = vim.uri_from_fname(root .. "/node_modules")
  local template = api.nvim_get_runtime_file("markdown-preview.html", false)[1]
  local page = table.concat(vim.fn.readfile(template), "\n"):gsub("{{modules}}", modules)
  return function(text)
    return page:gsub("{{markdown}}", function()
      return vim.json.encode(text):gsub("<", "\\u003c")
    end)
  end
end

-- 未保存の内容でも元ファイルからの相対パスを維持する
function M.write_html(source, path, html)
  local base = vim.uri_from_fname(vim.fn.fnamemodify(api.nvim_buf_get_name(source), ":p:h")) .. "/"
  local header = '<!doctype html><meta charset="utf-8"><base href="' .. base .. '">'
  vim.fn.writefile(vim.split(header .. html, "\n"), path)
end

function M.toggle(full_markdown)
  local source = api.nvim_get_current_buf()
  local block = not full_markdown and vim.bo.filetype == "markdown" and block_at(source, nil, "html")
  if not full_markdown and not block and vim.bo.filetype ~= "html" then
    return false
  end
  if previews[source] then
    api.nvim_win_close(previews[source], true)
    return true
  end

  -- カーソルが移動しても、開いたブロックを追跡する
  local mark
  if block then
    local row, col = block:start()
    mark = api.nvim_buf_set_extmark(source, ns, row, col, { right_gravity = false })
  end
  local render_markdown = full_markdown and M.markdown_renderer()
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].modifiable = false
  local win = api.nvim_open_win(buf, false, { split = "right", style = "minimal" })
  previews[source] = win
  local group = api.nvim_create_augroup("html-preview-" .. buf, {})
  local session = "nvim-" .. vim.fn.getpid() .. "-" .. buf
  local path = vim.fn.tempname() .. ".html"
  local timer = vim.uv.new_timer()
  local image
  local busy = false
  local pending = false

  local function clear_image()
    if image then
      image:clear()
      vim.fn.delete(image.original_path)
      image = nil
    end
  end

  local function draw()
    if not image then
      return
    end
    local width, height = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
    if not full_markdown then
      image:render({ width = width, height = height })
      return
    end

    -- プレビューと同じ高さのバッファを用意し、スクロール量だけ画像の上端を切り取る
    local utils = require("image/utils")
    local _, rows =
      utils.math.adjust_to_aspect_ratio(utils.term.get_size(), image.image_width, image.image_height, width, 0)
    local lines = api.nvim_buf_line_count(buf)
    if lines ~= rows then
      vim.bo[buf].modifiable = true
      api.nvim_buf_set_lines(buf, math.min(rows, lines), -1, false, vim.fn["repeat"]({ "" }, math.max(0, rows - lines)))
      vim.bo[buf].modifiable = false
    end
    local top = vim.fn.getwininfo(win)[1].topline - 1
    image.render_offset_top = -top
    image:render({ width = width, height = 0, y = top })
  end

  local function update()
    if timer:is_closing() then
      return
    end
    if busy then
      pending = true
      return
    end
    local html
    if mark then
      local node = block_at(source, api.nvim_buf_get_extmark_by_id(source, ns, mark, {}), "html")
      if not node then
        return
      end
      html = vim.treesitter.get_node_text(node, source)
    else
      html = table.concat(api.nvim_buf_get_lines(source, 0, -1, false), "\n")
    end

    if render_markdown then
      html = render_markdown(html)
    end

    M.write_html(source, path, html)
    local png = vim.fn.tempname() .. ".png"
    local commands = { { "open", vim.uri_from_fname(path) } }
    if full_markdown then
      table.insert(commands, 1, { "set", "viewport", "800", "600" })
      table.insert(commands, { "wait", "--fn", "window.previewReady === true" })
    end
    table.insert(commands, { "screenshot", png, "--full" })
    busy = true
    vim.system(
      { "agent-browser", "--session", session, "--idle-timeout", "1m", "batch" },
      { stdin = vim.json.encode(commands), text = true },
      vim.schedule_wrap(function(result)
        busy = false
        if timer:is_closing() then
          vim.fn.delete(png)
          return
        end
        if pending then
          pending = false
          vim.fn.delete(png)
          update()
          return
        end
        if result.code ~= 0 then
          vim.notify("プレビューの描画に失敗しました: " .. result.stderr, vim.log.levels.ERROR)
          return
        end
        clear_image()
        image = require("image").from_file(png, { window = win, buffer = buf })
        image.ignore_global_max_size = true
        if require("image").is_enabled() then
          draw()
        else
          -- 選択中に完成した画像はimage.nvimの再開後に初めて描画する
          api.nvim_create_autocmd("ModeChanged", { group = group, pattern = "*:n", once = true, callback = draw })
        end
      end)
    )
  end

  local function close()
    if api.nvim_win_is_valid(win) then
      api.nvim_win_close(win, true)
    end
  end
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, close, { buffer = buf })
  end
  api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    buffer = source,
    callback = function()
      timer:start(500, 0, vim.schedule_wrap(update))
    end,
  })
  if full_markdown then
    api.nvim_create_autocmd("WinScrolled", { group = group, pattern = tostring(win), callback = draw })
  end
  api.nvim_create_autocmd("WinResized", { group = group, callback = draw })
  api.nvim_create_autocmd("BufWinLeave", { group = group, buffer = source, callback = vim.schedule_wrap(close) })
  api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = buf,
    callback = function()
      previews[source] = nil
      timer:close()
      api.nvim_del_augroup_by_id(group)
      if mark and api.nvim_buf_is_valid(source) then
        api.nvim_buf_del_extmark(source, ns, mark)
      end
      clear_image()
      vim.fn.delete(path)
      vim.system({ "agent-browser", "--session", session, "close" })
    end,
  })
  api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      vim.system({ "agent-browser", "--session", session, "close" }):wait()
    end,
  })
  update()
  return true
end

return M
