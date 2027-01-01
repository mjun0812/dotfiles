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
        url = vim.uri_decode(url)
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
        blocks[row] = { last = row + newlines, text = text, html = kind == "html", base = 0 }
      end
    end
  end

  for row, path in pairs(M.image_paths(buf, parser)) do
    if not path:match("^https?://") and vim.fn.filereadable(path) == 1 then
      blocks[row] = { last = row, path = path, base = 1 }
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
    table.insert(commands, { "screenshot", "#block-" .. (i - 1), state.cache[block.text] })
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

local function show(buf, win, row, block, path, width)
  -- 画像リンクは代替テキストの下に、HTMLと図はソースの先頭行から描画する
  block.image = block.image
    or require("image").from_file(path, {
      buffer = buf,
      window = win,
      with_virtual_padding = true,
      x = 0,
      y = row,
    })
  if not block.image then
    return
  end
  block.image.ignore_global_max_size = true
  block.image.render_offset_top = block.base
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
  block.image:render({ width = width, height = 0 })
end

local function hide(block)
  if block.image then
    block.image:clear()
    block.image = nil
  end
end

local function clear(buf, state)
  state.active = false
  for _, block in pairs(state.blocks) do
    hide(block)
  end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

function M.clear(ctx)
  local state = states[ctx.buf]
  if not state then
    return
  end
  -- render-markdownは再解析でもclear直後にrenderを呼ぶ。描画が止まった場合だけ画像を破棄する
  state.active = false
  vim.schedule(function()
    if states[ctx.buf] == state and not state.active then
      clear(ctx.buf, state)
    end
  end)
end

local function position_image(block, offset)
  local image = block.image
  image.render_offset_top = block.base - offset
  if block.path then
    -- 上端を切り抜くときは画像と重なる代替テキストも隠す
    local row = image.geometry.y
    api.nvim_buf_clear_namespace(image.buffer, ns, row, row + 1)
    if offset > 0 then
      api.nvim_buf_set_extmark(image.buffer, ns, row, 0, { end_row = row + 1, conceal = "", priority = 10000 })
    end
  end
end

-- 画面より長い仮想行をスクロールでまたぐと、画像の中央が飛ぶ。
-- 上端に達したら画像の行にカーソルを置き、末尾が見えるまで切り抜き位置だけを動かす。
local function scroll_image(state, key, direction)
  local win = api.nvim_get_current_win()
  if not state.active or state.win ~= win then
    return false
  end
  local cursor = api.nvim_win_get_cursor(win)[1] - 1
  local by_line = key == "j" or key == "k"
  local lines = vim.wo[win].scroll
  if by_line then
    lines = 1
  elseif key:find("Wheel") then
    if vim.fn.getmousepos().winid ~= win then
      return false
    end
    lines = tonumber(vim.o.mousescroll:match("ver:(%d+)"))
  end
  local info = vim.fn.getwininfo(win)[1]
  local step = direction * lines
  for row, block in pairs(state.blocks) do
    local image = block.image
    local on_block = row <= cursor and cursor <= block.last
    if key == "k" and cursor == block.last + 1 and vim.fn.virtcol(".") <= info.width - info.textoff then
      -- 画面外で破棄された画像も、再描画時に下端から読み戻せるようにする
      state.from_below = row
      api.nvim_win_set_cursor(win, { row + 1, 0 })
      return true
    end
    if image and image.is_rendered and (not by_line or on_block) then
      local rect = image.rendered_geometry
      local limit = rect.height + block.base + 1 - info.height
      local offset = info.winrow + block.base - rect.y
      if key == "j" and limit > 0 then
        if offset < 0 then
          -- 画像の先頭が画面上端に届くまでは本文ごと1行送る
          vim.cmd.normal({ args = { vim.keycode("<C-e>") }, bang = true })
          return true
        end
        if offset >= limit then
          api.nvim_win_set_cursor(win, { math.min(block.last + 2, api.nvim_buf_line_count(0)), 0 })
          return true
        end
      end
      local down = step > 0 and offset < limit and offset + step > 0
      -- 上へ戻るときは画像の次の行にカーソルがあり、その1行分も必要になる
      local up = step < 0 and offset > 0 and offset + step <= limit + 1
      if limit > 0 and (down or up) then
        vim.fn.winrestview({ lnum = row + 1, col = 0, topline = row + 1, topfill = 0 })
        position_image(block, math.max(0, math.min(limit, offset + step)))
        image:render()
        return true
      end
    end
  end
  return false
end

local function show_bottom(block, width, window_height)
  -- 初回の画像変換中は描画済みの高さがまだないので、元画像の縦横比から求める
  local image = block.image
  local utils = require("image/utils")
  local _, height =
    utils.math.adjust_to_aspect_ratio(utils.term.get_size(), image.image_width, image.image_height, width, math.huge)
  local limit = height + block.base + 1 - window_height
  if limit > 0 then
    vim.fn.winrestview({ topline = image.geometry.y + 1, topfill = 0 })
    position_image(block, limit)
    image:render()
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
    local scroll = { j = 1, k = -1, ["<ScrollWheelDown>"] = 1, ["<ScrollWheelUp>"] = -1, ["<C-d>"] = 1, ["<C-u>"] = -1 }
    for key, direction in pairs(scroll) do
      vim.keymap.set("n", key, function()
        if vim.v.count > 0 or not scroll_image(state, key, direction) then
          local prefix = (key == "j" or key == "k") and "g" or ""
          if vim.v.count > 0 then
            prefix = vim.v.count
          end
          api.nvim_feedkeys(prefix .. vim.keycode(key), "in", false)
        end
      end, { buffer = buf })
    end
    -- image.nvimが非表示のバッファの画像を破棄するので、再表示時に描画し直す
    api.nvim_create_autocmd("BufWinLeave", {
      buffer = buf,
      callback = function()
        clear(buf, state)
      end,
    })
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
  local changed = state.tick ~= tick or state.win ~= win
  if changed then
    local blocks = collect(buf)
    for row, old in pairs(state.blocks) do
      local block = blocks[row]
      if block and state.win == win and block.text == old.text and block.path == old.path then
        block.image = old.image
      else
        hide(old)
      end
    end
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    state.blocks = blocks
    state.tick, state.win = tick, win
  end
  state.active = true
  local info = vim.fn.getwininfo(win)[1]
  local width = math.min(math.floor(vim.o.columns * 0.7), info.width - info.textoff)
  local visible = focused and info.tabnr == vim.fn.tabpagenr()
  -- 縦長の画像はリンク行が画面外に出ても、直後の仮想行がまだ見えていることがある
  local top = info.topline - 1
  if visible and vim.fn.screenpos(win, info.topline, 1).row > info.winrow then
    top = top - 1
  end
  local editing = api.nvim_get_current_win() == win and api.nvim_get_mode().mode:sub(1, 1) == "i"
  local cursor = api.nvim_win_get_cursor(win)[1] - 1
  if cursor ~= state.from_below or editing then
    state.from_below = nil
  end
  local batch = {}
  for row, block in pairs(state.blocks) do
    local in_view = visible and row < info.botline and block.last >= top
    if not in_view or (editing and row <= cursor and cursor <= block.last) then
      if block.image then
        hide(block)
        api.nvim_buf_clear_namespace(buf, ns, row, block.last + 1)
      end
    elseif changed or not block.image then
      local path = block.path or state.cache[block.text]
      if not path and not state.busy then
        state.cache[block.text] = vim.fn.tempname() .. ".png"
        table.insert(batch, block)
      elseif block.image or block.path or (not state.busy and vim.fn.filereadable(path) == 1) then
        show(buf, win, row, block, path, width)
      end
    elseif
      block.image.geometry.width ~= width or (info.topline ~= row + 1 and block.image.render_offset_top < block.base)
    then
      position_image(block, 0)
      block.image:render({ width = width })
    end
    if block.image and row <= cursor and cursor <= block.last then
      vim.wo[win].concealcursor = "n"
      if state.from_below == row then
        state.from_below = nil
        show_bottom(block, width, info.height)
      end
    end
  end
  if #batch > 0 then
    capture(ctx, state, batch)
  end
end

-- image.nvimが復元用に画像を控える前に消し、復帰時は外部更新後の行に描画する
api.nvim_create_autocmd({ "FocusLost", "FocusGained", "TabEnter" }, {
  group = api.nvim_create_augroup("markdown-inline", { clear = true }),
  callback = function(event)
    if event.event ~= "TabEnter" then
      focused = event.event == "FocusGained"
    end
    for buf, state in pairs(states) do
      render_active(buf, state)
    end
  end,
})

return M
