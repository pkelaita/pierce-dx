-- Run Git directly with argv. Paths and prompts never become shell code.
local function run(cwd, argv)
  local r, err = rex.exec(argv, { cwd = cwd, timeout = 30 })
  if not r then error(err, 0) end
  if not r.ok then error(r.stderr ~= "" and r.stderr or "Command failed: " .. argv[1], 0) end
  return (r.stdout:gsub("\n$", ""))
end

local function list(cwd)
  local r = rex.exec({ "/usr/bin/git", "worktree", "list", "--porcelain", "-z" }, { cwd = cwd })
  if not r or not r.ok then return {} end
  local items = {}
  for record in r.stdout:gmatch("(.-)%z%z") do
    local path = record:match("^worktree ([^%z]+)")
    local branch = record:match("%zbranch refs/heads/([^%z]+)")
    if path and not record:find("%zprunable") and not record:find("%zbare") then
      table.insert(items, { id = path, title = branch or "Detached HEAD", subtitle = path })
    end
  end
  return items
end

local function create(cwd, name)
  local slug = name:lower():gsub("[^a-z0-9]+", "-"):sub(1,48):gsub("^%-",""):gsub("%-$","")
  if slug == "" then error("Use a worktree name with letters or numbers.", 0) end
  local root = run(cwd, {"/usr/bin/git", "rev-parse", "--show-toplevel"})
  local commit = run(cwd, {"/usr/bin/git", "rev-parse", "--verify", "HEAD"})
  local base = os.getenv("HOME") .. "/.local/share/rex-worktrees"
  if (base .. "/"):sub(1,#root+1) == root .. "/" then
    error("The Rex worktree folder is inside this repository.", 0)
  end
  run(cwd, {"/bin/mkdir", "-p", base})
  local path = run(cwd, {"/usr/bin/mktemp", "-d", base .. "/" .. slug .. "-XXXXXX"})
  local branch = "rex/" .. path:match("([^/]+)$")
  local ok, why = pcall(run, cwd, {"/usr/bin/git", "worktree", "add", "-b", branch, path, commit})
  if not ok then
    rex.exec({"/bin/rmdir", path}) -- only remove an empty reservation
    error(tostring(why) .. " Check git worktree list before retrying.", 0)
  end
  return path
end
return { list = list, create = create }
