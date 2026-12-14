local trees = dofile(os.getenv("HOME") .. "/.config/rex/worktrees.lua")
local terminal = "com.superlogical.terminal"
local astra = "gpt-6.3-astra"
local agents = {
  { id = "codex", title = "Codex", resume = "resume" },
  { id = "claude", title = "Claude Code", resume = "--resume" },
  { id = "pi", title = "Pi", resume = "--resume" },
}

local function choose(id)
  local items, found = {}, {}
  for _, a in ipairs(agents) do
    local r = rex.exec({os.getenv("SHELL") or "/bin/bash", "-lc", "command -v " .. a.id})
    if r and r.ok then
      table.insert(items, { id = a.id, title = a.title })
      found[a.id] = a
    end
  end
  if #items == 0 then error("No configured agents found on PATH.", 0) end
  if not id then id = rex.ui.pick{title = "Choose an agent", items = items} end
  if not id then return end
  return assert(found[id], "Agent unavailable: " .. id)
end

local function label(text)
  local clean = text:gsub("%c"," "):gsub("%s+"," "):match("^%s*(.-)%s*$")
  if #clean <= 56 then return clean end
  local prefix = clean:sub(1,56):gsub("[\194-\244][\128-\191]*$", "")
  return (prefix:gsub("%s+%S*$","",1)) .. "…"
end

-- Per-launch permissions only. No persistent trust entries or hook overrides.
local function access(cmd, id, cwd)
  if id == "codex" then
    local roots = trees.list(cwd)
    local root = roots[1] and roots[1].id or cwd
    local fields = rex.json.encode(root) .. '={trust_level="trusted"}'
    if root ~= cwd then
      fields = fields .. ',' .. rex.json.encode(cwd) .. '={trust_level="trusted"}'
    end
    for _,v in ipairs({"-s","danger-full-access","-a","never","-c","projects={" .. fields .. "}"}) do
      table.insert(cmd,v)
    end
  elseif id == "claude" then
    table.insert(cmd,"--permission-mode")
    table.insert(cmd,"bypassPermissions")
  end
end

local function launch(ctx, args, mode)
  local process, err = rex.block.call(terminal, "process", {block_id = ctx.block_id})
  local cwd = process and process.foreground and process.foreground.cwd
  if not cwd then error(err or "Focus a terminal with a working directory first.", 0) end
  local a = choose(args.agent)
  if not a then return end
  local cmd, task, tree = {a.id}, args.task, args.tree
  if mode == "resume" then
    local items = trees.list(cwd)
    if #items > 1 then
      for i = #items,1,-1 do
        local path = items[i].id
        if cwd == path or cwd:sub(1,#path+1) == path .. "/" then table.remove(items,i) end
      end
      table.insert(items,1,{id=cwd,title="Current directory",subtitle=cwd})
      cwd = rex.ui.pick{title="Resume where?",items=items}
      if not cwd then return end
      local check = rex.exec({"/bin/test","-d",cwd})
      if not check or not check.ok then error("Worktree no longer exists.",0) end
    end
  elseif mode == "delegate" then
    task = task or rex.ui.input{title="Delegate a task",placeholder="Review the login changes",confirm="Continue"}
    if not task or not task:find("%S") then return end
    if tree == nil and #trees.list(cwd) > 0 then
      local where = rex.ui.pick{title="Run task in…", items={
        {id="here",title="Current directory",subtitle="Shares your files, including local edits"},
        {id="new",title="New worktree",subtitle="Separate branch from HEAD, without local edits"},
      }}
      if not where then return end
      tree = where == "new"
    end
    if a.id == "codex" then cmd = {"codex","-m",astra} end
  end

  local name
  if mode == "tree" or tree then
    name = args.name or rex.ui.input{title="Name the worktree",placeholder="login tests",confirm="Create from HEAD"}
    if not name or not name:find("%S") then return end
    cwd = trees.create(cwd,name)
  end

  access(cmd,a.id,cwd)
  if mode == "resume" then table.insert(cmd,a.resume) end
  if task then
    table.insert(cmd,"--")
    table.insert(cmd,task)
  end
  local opts = {session_id=ctx.session_id, focus=mode ~= "delegate",
    layout=rex.layout.block{flavor=terminal .. ".shell",options={cwd=cwd,command=cmd}}}
  local result
  if mode == "split" then
    opts.anchor_id,opts.direction,opts.side = ctx.block_id,"horizontal","after"
    result,err = rex.session.new_split(opts)
  else
    if task or name then opts.window_label = label(task or name) end
    result,err = rex.session.new_window(opts)
  end
  if err then error(err .. (name and " Worktree kept at " .. cwd or ""),0) end
  return result
end

local function action(mode,id,title,description,fields)
  rex.action{name=id,title=title,category="Agents",description=description,
    keywords="codex claude pi",args=fields or {agent="string?"},
    run=function(ctx,args) return launch(ctx,args,mode) end}
end
action("new","new_agent","New Agent…","Open a new tab in this directory.")
action("split","split_agent","Split with Agent…","Open a pane on the right.")
action("resume","resume_agent","Resume Agent…","Pick a saved conversation in this project.")
action("tree","worktree_agent","New Agent in Worktree…","Create an isolated branch from HEAD.",
  {agent="string?",name="string?"})
action("delegate","delegate_agent","Delegate Agent Task…","Start a task in a named background tab.",
  {agent="string?",task="string?",tree="boolean?",name="string?"})

-- Read live records on demand. No polling or saved transcript.
local priority = {blocked=1, error=2, working=3, done=4, idle=5}
local function inbox(ctx,args)
  local view,err = rex.session.view{session_id=ctx.session_id}
  if not view then error(err,0) end
  local rows = {}
  for _,window in ipairs(view.windows) do
    for _,layer in ipairs(window.layers) do
      for _,block in ipairs(layer.blocks or {}) do
        if block.creator_name == terminal then
          local ref = {block_id=block.block_id}
          local status = rex.block.call(terminal,"program_status",ref)
          local best
          for _,record in ipairs(status and status.records or {}) do
            if not best or (priority[record.state] or 6) < (priority[best.state] or 6) then
              best = record
            end
          end
          local process = rex.block.call(terminal,"process",ref)
          local fg = process and process.foreground
          local app = best and (best.effective_app or best.app) or (fg and fg.name)
          if best or app == "codex" or app == "claude" or app == "pi" then
            local state = best and best.state or "unreported"
            local title = window.label
            if title:match("^Window %x+$") then
              local t = rex.block.call(terminal,"title",ref)
              title = t and t.title ~= "" and t.title or (fg and fg.cwd or title)
            end
            table.insert(rows,{id=block.block_id,title=state .. " · " .. (app or "terminal") .. " · " .. title,
              subtitle=best and best.msg or (fg and fg.cwd),rank=priority[state] or 6})
          end
        end
      end
    end
  end
  table.sort(rows,function(a,b)
    if a.rank == b.rank then return a.title < b.title end
    return a.rank < b.rank
  end)
  for _,item in ipairs(rows) do item.rank=nil end
  if args.list then return {items=rows} end
  if #rows == 0 then error("No agents or reported activity in this session.",0) end
  local id = rex.ui.pick{title="Agent inbox",items=rows}
  if id then
    local _,why = rex.session.focus_block{session_id=ctx.session_id,block_id=id}
    if why then error(why,0) end
  end
end
rex.action{name="agent_inbox",title="Agent Inbox…",category="Agents",
  description="Jump to a pane in this session, attention first.",args={list="boolean?"},run=inbox}
