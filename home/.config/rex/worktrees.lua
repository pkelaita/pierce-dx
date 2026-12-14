-- Run Git directly with argv. Paths and prompts never become shell code.
local function run(cwd, argv)
  local r, err = rex.exec(argv, { cwd = cwd, timeout = 30 })
  if not r then error(err, 0) end
  if not r.ok then error(r.stderr ~= "" and r.stderr or "Command failed: " .. argv[1], 0) end
  return (r.stdout:gsub("\n$", ""))
end

local home = os.getenv("HOME")
local base = home .. "/.local/share/rex-worktrees"

local function display(path)
  if path == home then return "~" end
  if path:sub(1,#home+1) == home .. "/" then return "~" .. path:sub(#home+1) end
  return path
end

local function repository(cwd)
  local ok, root = pcall(run, cwd, {"/usr/bin/git", "rev-parse", "--show-toplevel"})
  if not ok then return nil, "Not a Git working directory" end
  if root == "/" or (base .. "/"):sub(1,#root+1) == root .. "/" then
    return nil, "This repository contains the worktree destination"
  end
  local valid, commit = pcall(run, cwd, {"/usr/bin/git", "rev-parse", "--verify", "HEAD^{commit}"})
  if not valid then return nil, "No commit to branch from" end
  return {root=root, commit=commit}
end

local function enterPath(cwd)
  local value, title = display(cwd), "Choose Directory"
  while true do
    value = rex.ui.input{title=title, value=value, confirm="Open Directory"}
    if not value then return cwd end
    local path = value
    if path == "~" or path:sub(1,2) == "~/" then path = home .. path:sub(2) end
    if path:sub(1,1) ~= "/" then path = cwd .. "/" .. path end
    local ok, resolved = pcall(run, path, {"/bin/pwd", "-P"})
    if ok then return resolved end
    title = "Can’t open directory — check the path"
  end
end

local function folders(cwd)
  -- Prune at the first level. Follow directory links and keep spaces intact.
  local result = rex.exec({"/usr/bin/find", "-L", ".", "!", "-name", ".", "-prune",
    "-type", "d", "-print0"}, {cwd=cwd, timeout=3})
  local names = {}
  for name in (result and result.stdout or ""):gmatch("%./([^%z]+)%z") do
    if name:sub(1,1) ~= "." then table.insert(names, name) end
  end
  table.sort(names, function(a,b) return a:lower() < b:lower() end)
  return names
end

local function chooseDirectory(cwd)
  while true do
    local repo, reason = repository(cwd)
    local items = {}
    if repo then
      table.insert(items, {id="use", icon="branch", title="Use " .. repo.root:match("[^/]+$"),
        subtitle="From HEAD · " .. repo.commit:sub(1,7), detail="Continue"})
    end
    table.insert(items, {id="path", icon="folder", title="Enter Directory Path…",
      subtitle=reason})
    local parent = cwd:match("^(.*)/[^/]+$")
    if parent then
      if parent == "" then parent = "/" end
      table.insert(items, {id="up", title="Parent Directory", subtitle=display(parent), icon="folder"})
    end
    for _, name in ipairs(folders(cwd)) do
      if #items == 2000 then break end -- Rex palette limit
      table.insert(items, {id="child:" .. name, title=name, icon="folder"})
    end
    local choice = rex.ui.pick{title="Worktree · " .. display(cwd), items=items,
      placeholder="Filter folders"}
    if not choice then return end
    if choice == "use" and repo then return cwd, repo end
    if choice == "path" then cwd = enterPath(cwd)
    elseif choice == "up" then cwd = parent
    elseif choice:sub(1,6) == "child:" then cwd = (cwd == "/" and "" or cwd) .. "/" .. choice:sub(7) end
  end
end

local function create(cwd, commit, name, automatic)
  local slug = name:lower():gsub("[^a-z0-9]+", "-"):sub(1,48):gsub("^%-",""):gsub("%-$","")
  if slug == "" then error("Use a worktree name with letters or numbers.", 0) end
  run(cwd, {"/bin/mkdir", "-p", base})
  local path = base .. "/" .. slug
  if automatic then
    -- Reserve the exact Rex name without reusing an existing checkout.
    run(cwd, {"/bin/mkdir", path})
  else
    path = run(cwd, {"/usr/bin/mktemp", "-d", path .. "-XXXXXX"})
  end
  local branch = "rex/" .. path:match("([^/]+)$")
  local ok, why = pcall(run, cwd, {"/usr/bin/git", "worktree", "add", "-b", branch, path, commit})
  if not ok then
    rex.exec({"/bin/rmdir", path}) -- only remove an empty reservation
    error(tostring(why) .. " Check git worktree list before retrying.", 0)
  end
  return path
end

local function newSession(ctx)
  local process = rex.block.call("com.superlogical.terminal", "process", {block_id=ctx.block_id})
  local start = process and process.foreground and process.foreground.cwd
  local cwd, repo = chooseDirectory(start or home)
  if not cwd then return end
  local name = rex.ui.input{title="New Session in " .. display(cwd),
    placeholder="Leave blank for a Rex name", confirm="Create from " .. repo.commit:sub(1,7)}
  if not name then return end
  name = name:match("^%s*(.-)%s*$")
  if #name > 128 then error("Session names must be at most 128 bytes.", 0) end

  local current, reason = repository(cwd)
  if not current then error(reason, 0) end
  if current.root ~= repo.root or current.commit ~= repo.commit then
    error("The repository changed. Choose the worktree source again.", 0)
  end

  -- Rex assigns the label when the session is created. Add its shell only
  -- after the corresponding worktree is ready.
  local session, why = rex.call("session.create", {label=name})
  if not session then error(why, 0) end
  local ref = {session_id=session.session_id}
  local ok, failure = pcall(function()
    local attached, reason = rex.call("session.attach", ref)
    if not attached then error(reason, 0) end
    local path = create(cwd, repo.commit, attached.view.label, name == "")
    local window, problem = rex.call("session.new_window", {
      session_id=session.session_id, focus=true,
      layout=rex.layout.block{flavor="com.superlogical.terminal.shell", options={cwd=path}},
    })
    if not window then error(problem .. " Worktree kept at " .. path, 0) end
  end)
  if not ok then
    local view = rex.call("session.view", ref)
    if view and #(view.windows or {}) == 0 then rex.call("session.destroy", ref) end
    error(failure, 0)
  end
  rex.client.queue("session.select", ref)
end

rex.action{name="new_session_in_worktree", title="New Session in Worktree…", category="Sessions",
  description="Open a shell in a new Git worktree from HEAD.", run=newSession}
