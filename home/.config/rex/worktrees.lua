-- Run Git directly with argv. Paths and prompts never become shell code.
local function run(cwd, argv)
  local r, err = rex.exec(argv, { cwd = cwd, timeout = 30 })
  if not r then error(err, 0) end
  if not r.ok then error(r.stderr ~= "" and r.stderr or "Command failed: " .. argv[1], 0) end
  return (r.stdout:gsub("\n$", ""))
end

local function create(cwd, name, automatic)
  local slug = name:lower():gsub("[^a-z0-9]+", "-"):sub(1,48):gsub("^%-",""):gsub("%-$","")
  if slug == "" then error("Use a worktree name with letters or numbers.", 0) end
  local root = run(cwd, {"/usr/bin/git", "rev-parse", "--show-toplevel"})
  local commit = run(cwd, {"/usr/bin/git", "rev-parse", "--verify", "HEAD"})
  local base = os.getenv("HOME") .. "/.local/share/rex-worktrees"
  if (base .. "/"):sub(1,#root+1) == root .. "/" then
    error("The Rex worktree folder is inside this repository.", 0)
  end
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
  local process, err = rex.block.call("com.superlogical.terminal", "process", {block_id=ctx.block_id})
  local cwd = process and process.foreground and process.foreground.cwd
  if not cwd then error(err or "Focus a terminal in a Git repository.", 0) end
  local name = rex.ui.input{title="New Session in Worktree", placeholder="Leave blank for a Rex name", confirm="Create"}
  if not name then return end
  name = name:match("^%s*(.-)%s*$")
  if #name > 128 then error("Session names must be at most 128 bytes.", 0) end

  -- Rex assigns the label when the session is created. Add its shell only
  -- after the corresponding worktree is ready.
  local session, why = rex.call("session.create", {label=name})
  if not session then error(why, 0) end
  local ref = {session_id=session.session_id}
  local ok, failure = pcall(function()
    local attached, reason = rex.call("session.attach", ref)
    if not attached then error(reason, 0) end
    local path = create(cwd, attached.view.label, name == "")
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
