local api = vim.api
local ns = api.nvim_create_namespace("markdown-inline")
local preview = require("config.html-preview")
local render_page
local states = {}
local focused = true
local M = {}

function M.image_paths(buf, parser)
  local paths = {}
  local inlines = parser:children().markdown_inline
  if not inlines then
    return paths
  end
  local dir = vim.fs.dirname(api.nvim_buf_get_name(buf))
  local query = vim.treesitter.query.parse("markdown_inline", "(image (link_destination) @url)")
  inlines:for_each_tree(function(tree)
    for _, node in query:iter_captures(tree:root(), buf) do
      local row = node:start()
      local url = vim.treesitter.get_node_text(node, buf)
      if not url:match("^https?://") then
        url = vim.fs.normalize(url:match("^[/~]") and url or vim.fs.joinpath(dir, url))
      end
      paths[row] = paths[row] or url
    end
  end)
  return paths
end

local function collect(buf)
  local parser = vim.treesitter.get_parser(buf, "markdown")
  local root = parser:parse(true)[1]:root()
  local blocks = {}
  local query = vim.treesitter.query.parse(
    "markdown",
    [[
    (html_block) @html
    ((fenced_code_block (info_string (language) @_lang) (code_fence_content) @html)
      (#eq? @_lang "html"))
    ((fenced_code_block (info_string (language) @_lang) (code_fence_content)) @mermaid
      (#eq? @_lang "mermaid"))
  ]]
  )
  for id, node in query:iter_captures(root, buf) do
    local kind = query.captures[id]
    if kind ~= "_lang" then
      local block = node:type() == "code_fence_content" and node:parent() or node
      local text = vim.trim(vim.treesitter.get_node_text(node, buf))
      if text ~= "" and not text:match("^<!%-%-") then
        -- html_blockには後続の空行まで含まれるので、末尾の空行は隠さない
        local row = block:start()
        local source = vim.trim(vim.treesitter.get_node_text(block, buf))
        local _, newlines = source:gsub("\n", "")
        blocks[row] = { last = row + newlines, text = text, html = kind == "html" }
      end
    end
  end

  for row, path in pairs(M.image_paths(buf, parser)) do
    if not path:match("^https?://") and vim.fn.filereadable(path) == 1 then
      blocks[row] = { last = row, path = path }
    end
  end
  return blocks
end

local function render_active(buf, state)
  if state.active and api.nvim_win_is_valid(state.win) and api.nvim_win_get_buf(state.win) == buf then
    M.render({ buf = buf, win = state.win })
  end
end

-- 画面内の未描画ブロックを1ページにまとめ、ブラウザの起動を共有する
local function capture(ctx, state, batch)
  local page = vim.fn.tempname() .. ".html"
  local commands = {
    -- Retinaの広いペインでも、CSSのレイアウトを変えずに十分な解像度を確保する
    { "set", "viewport", "800", "600", "3" },
    { "open", vim.uri_from_fname(page) },
    { "wait", "--fn", "window.previewReady === true" },
  }
  local sources = {}
  for i, block in ipairs(batch) do
    table.insert(sources, { text = block.text, html = block.html })
    table.insert(commands, { "screenshot", "#block-" .. (i - 1), block.path })
  end
  table.insert(commands, { "close" })
  render_page = render_page or preview.markdown_renderer()
  preview.write_html(ctx.buf, page, render_page(sources))
  state.busy = true
  local session = "inline-" .. vim.fn.getpid() .. "-" .. ctx.buf
  vim.system(
    { "agent-browser", "--session", session, "batch" },
    { stdin = vim.json.encode(commands) },
    vim.schedule_wrap(function()
      vim.fn.delete(page)
      state.busy = false
      render_active(ctx.buf, state)
    end)
  )
end

local function show(buf, win, row, block)
  -- 画像リンクは代替テキストの下に、HTMLと図はソースの先頭行から描画する
  block.image = require("image").from_file(block.path, {
    buffer = buf,
    window = win,
    with_virtual_padding = true,
    x = 0,
    y = row,
    render_offset_top = block.text and 0 or 1,
  })
  if not block.image then
    return
  end
  block.image.max_width_window_percentage = 65
  block.image.max_height_window_percentage = 45
  if block.text then
    api.nvim_buf_set_extmark(
      buf,
      ns,
      row,
      0,
      { end_col = #api.nvim_buf_get_lines(buf, row, row + 1, false)[1], conceal = "", priority = 10000 }
    )
    if block.last > row then
      api.nvim_buf_set_extmark(buf, ns, row + 1, 0, { end_row = block.last, conceal_lines = "" })
    end
  end
  block.image:render()
end

local function hide(block)
  if block.image then
    block.image:clear()
    block.image = nil
  end
end

function M.clear(ctx)
  local state = states[ctx.buf]
  if state then
    for _, block in pairs(state.blocks) do
      hide(block)
    end
    state.active = false
    api.nvim_buf_clear_namespace(ctx.buf, ns, 0, -1)
  end
end

function M.render(ctx)
  local buf, win = ctx.buf, ctx.win
  if not require("image").is_enabled() or not require("image/utils").term.get_size() then
    return
  end
  local state = states[buf]
  if not state then
    state = { blocks = {}, cache = {} }
    states[buf] = state
    api.nvim_create_autocmd("BufWipeout", {
      buffer = buf,
      once = true,
      callback = function()
        state.active = false
        states[buf] = nil
      end,
    })
  end
  local tick = api.nvim_buf_get_changedtick(buf)
  if state.tick ~= tick or state.win ~= win then
    M.clear(ctx)
    state.blocks = collect(buf)
    state.tick, state.win = tick, win
  end
  state.active = true
  local info = vim.fn.getwininfo(win)[1]
  local cursor = api.nvim_win_get_cursor(win)[1] - 1
  local batch = {}
  for row, block in pairs(state.blocks) do
    local visible = focused and row < info.botline and block.last >= info.topline - 1
    if not visible or (row <= cursor and cursor <= block.last) then
      if block.image then
        hide(block)
        api.nvim_buf_clear_namespace(buf, ns, row, block.last + 1)
      end
    elseif not block.image then
      if block.text then
        block.path = state.cache[block.text]
        if not block.path and not state.busy then
          block.path = vim.fn.tempname() .. ".png"
          state.cache[block.text] = block.path
          table.insert(batch, block)
        end
      end
      if not block.text or (not state.busy and vim.fn.filereadable(block.path) == 1) then
        show(buf, win, row, block)
      end
    end
  end
  if #batch > 0 then
    capture(ctx, state, batch)
  end
end

-- image.nvimが復元用に画像を控える前に消し、復帰時は外部更新後の行に描画する
api.nvim_create_autocmd({ "FocusLost", "FocusGained" }, {
  group = api.nvim_create_augroup("markdown-inline", { clear = true }),
  callback = function(event)
    focused = event.event == "FocusGained"
    for buf, state in pairs(states) do
      render_active(buf, state)
    end
  end,
})

return M
