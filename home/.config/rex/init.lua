rex.bind("opt+cmd+up", "client.tab.previous")
rex.bind("opt+cmd+down", "client.tab.next")
rex.bind("cmd+e", "session.rename")
rex.bind("shift+cmd+e", "client.tab.rename")

-- Two half-point steps change the font by one point across all tabs.
local fontSize = "client.setting.terminal.typography.size"
rex.bind("cmd+=", fontSize, { increase = 2 })
rex.bind("shift+cmd+=", fontSize, { increase = 2 })
rex.bind("cmd+-", fontSize, { decrease = 2 })

local config = os.getenv("HOME") .. "/.config/rex/"
dofile(config .. "inbox.lua")
dofile(config .. "worktrees.lua")
rex.bind("cmd+i", "agent_inbox")
rex.unbind("shift+cmd+n", "client.window.new")
rex.bind("shift+cmd+n", "new_session_in_worktree")
rex.bind("ctrl+cmd+n", "client.window.new")

local guideLabel = "Rex Agent Guide"
local viewer = os.getenv("HOME") .. "/.local/bin/plannotator-tui"
local guidePath = os.getenv("HOME") .. "/Desktop/Markdown/Guides/Rex Agent Guide.md"
local function toggleGuide(ctx)
  local view, err = rex.session.view{session_id=ctx.session_id}
  if not view then error(err, 0) end
  for _, window in ipairs(view.windows) do
    local here, guide, root
    for _, layer in ipairs(window.layers) do
      if layer.kind == "tiled" then root = layer.layout end
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then here = true end
        if block.label == guideLabel and block.flavor == "com.superlogical.terminal.shell" then
          -- A renamed shell can share the label. Only close our viewer.
          local process = rex.block.call("com.superlogical.terminal", "process", {block_id=block.block_id})
          if process and process.child and process.child.invoked_path == viewer then
            guide = block.block_id
          end
        end
      end
    end
    if here then
      local result, why
      if guide then
        result, why = rex.call("block.close", {
          session_id=ctx.session_id, block_id=guide, keep_last=true})
      else
        -- Anchor to the whole tiled layout, including nested splits.
        result, why = rex.session.new_split{
          session_id=ctx.session_id, anchor_id=root.block_id or root.split.split_id,
          direction="horizontal", side="after", ratio=0.60, focus=false,
          layout=rex.layout.block{label=guideLabel, flavor="com.superlogical.terminal.shell",
            options={command={viewer, guidePath}}}}
      end
      if why then error(why, 0) end
      return result
    end
  end
  error("Could not find the current Rex tab.", 0)
end
rex.action{name="toggle_agent_guide", title="Toggle Rex Agent Guide", category="Agents",
  description="Show or hide the guide on the right of this tab.", run=toggleGuide}
rex.bind("cmd+g", "toggle_agent_guide")
