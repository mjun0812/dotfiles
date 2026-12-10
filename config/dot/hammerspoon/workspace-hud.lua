-- Workspace HUD
-- ウィンドウマネージャーから渡されたワークスペース番号を画面中央下部に一時表示する。
local workspaceCanvas = nil
local workspaceHideTimer = nil
local lastWorkspace = nil

local function showWorkspaceHUD(workspace)
  workspace = tostring(workspace or "?")

  -- 同じワークスペースの中でフォーカスが動いたときにも呼ばれるので、番号が変わったときだけ表示する
  if workspace == lastWorkspace then
    return
  end
  lastWorkspace = workspace

  if workspaceHideTimer then
    workspaceHideTimer:stop()
    workspaceHideTimer = nil
  end

  if workspaceCanvas then
    workspaceCanvas:delete()
    workspaceCanvas = nil
  end

  local screen = hs.screen.mainScreen()
  if not screen then
    return
  end

  local frame = screen:frame()

  local hudWidth = 96
  local hudHeight = 72
  local bottomMargin = 56

  local x = frame.x + (frame.w - hudWidth) / 2
  local y = frame.y + frame.h - hudHeight - bottomMargin

  workspaceCanvas = hs.canvas.new({
    x = x,
    y = y,
    w = hudWidth,
    h = hudHeight,
  })

  workspaceCanvas:appendElements({
    {
      type = "rectangle",
      action = "fill",
      frame = { x = 0, y = 0, w = hudWidth, h = hudHeight },
      roundedRectRadii = { xRadius = 18, yRadius = 18 },
      fillColor = { white = 0, alpha = 0.72 },
    },
    {
      type = "text",
      text = workspace,
      frame = { x = 0, y = 8, w = hudWidth, h = hudHeight },
      textSize = 42,
      textAlignment = "center",
      textColor = { white = 1, alpha = 1 },
    },
  })

  workspaceCanvas:level(hs.canvas.windowLevels.overlay)
  workspaceCanvas:behavior(hs.canvas.windowBehaviors.canJoinAllSpaces)

  workspaceCanvas:show(0.03)

  workspaceHideTimer = hs.timer.doAfter(0.7, function()
    if workspaceCanvas then
      workspaceCanvas:delete(0.15)
      workspaceCanvas = nil
    end
    workspaceHideTimer = nil
  end)
end

hs.urlevent.bind("workspace-hud", function(_, params)
  showWorkspaceHUD(params and params["ws"])
end)
