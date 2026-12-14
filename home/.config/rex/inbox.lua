local terminal = "com.superlogical.terminal"
local priority = {blocked=1, error=2, working=3, done=4, idle=5, unreported=6}

-- Program Status is also used by build tools and review apps. Identify the
-- agent before ranking records so a blocked helper cannot outrank its parent.
local agents = {
  agy=true, claude=true, codex=true, copilot=true, crush=true,
  gemini=true, opencode=true, pi=true, vibe=true,
}

local function agent(name)
  if name and agents[name:lower()] then return name end
end

local function activity(ref)
  local status = rex.call(terminal .. ".program_status", ref)
  local best, app
  for _, record in ipairs(status and status.records or {}) do
    local name = agent(record.effective_app or record.app or (record.owner and record.owner.name))
    if name and (not best or (priority[record.state] or 5) < (priority[best.state] or 5)) then
      best, app = record, name
    end
  end
  if best then return best.state, app, best.msg end

  local process = rex.call(terminal .. ".process", ref)
  app = agent(process and process.foreground and process.foreground.name)
  if app then return "unreported", app end
end

local function collect(rows, session, window)
  for _, layer in ipairs(window.layers) do
    for _, block in ipairs(layer.blocks or {}) do
      if block.creator_name == terminal then
        local ref = {session_id=session.session_id, block_id=block.block_id}
        local state, app, message = activity(ref)
        if state then
          local label = window.label
          if label:match("^Window %x+$") then
            local title = rex.call(terminal .. ".title", ref)
            if title and title.title and title.title ~= "" then label = title.title end
          end
          table.insert(rows, {
            id=block.block_id, session_id=session.session_id, window_id=window.window_id,
            state=state, title=state .. " · " .. session.label .. " · " .. app,
            subtitle=label .. (message and message ~= "" and " · " .. message or ""),
          })
        end
      end
    end
  end
end

local function inbox(_, args)
  local list, err = rex.call("session.list")
  if not list then error(err, 0) end
  local rows = {}
  for _, session in ipairs(list.sessions or {}) do
    local attached, why = rex.call("session.attach", {session_id=session.session_id})
    if attached then
      for _, window in ipairs(attached.view.windows or {}) do collect(rows, session, window) end
    else
      rex.log("Skipping " .. session.label .. ": " .. tostring(why))
    end
  end
  table.sort(rows, function(a, b)
    local x, y = priority[a.state] or 5, priority[b.state] or 5
    if x ~= y then return x < y end
    if a.title ~= b.title then return a.title < b.title end
    return a.subtitle < b.subtitle
  end)
  if args.list then return {items=rows} end
  if #rows == 0 then error("No agents or reported activity across sessions.", 0) end

  local items, targets = {}, {}
  for _, row in ipairs(rows) do
    table.insert(items, {id=row.id, title=row.title, subtitle=row.subtitle})
    targets[row.id] = row
  end
  local id = rex.ui.pick{title="Agent Inbox", items=items}
  if not id then return end
  local target = targets[id]
  local _, why = rex.call("session.focus_block", {session_id=target.session_id, block_id=id})
  if why then error(why, 0) end
  rex.client.queue("session.select", {session_id=target.session_id, window_id=target.window_id})
end

rex.action{name="agent_inbox", title="Agent Inbox…", category="Agents",
  description="Jump to activity across sessions on this host.", args={list="boolean?"}, run=inbox}
