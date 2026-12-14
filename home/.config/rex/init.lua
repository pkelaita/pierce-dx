rex.bind("opt+cmd+up", "client.tab.previous")
rex.bind("opt+cmd+down", "client.tab.next")
rex.bind("cmd+e", "session.rename")

-- Two half-point steps change the font by one point across all tabs.
local fontSize = "client.setting.terminal.typography.size"
rex.bind("cmd+=", fontSize, { increase = 2 })
rex.bind("shift+cmd+=", fontSize, { increase = 2 })
rex.bind("cmd+-", fontSize, { decrease = 2 })

dofile(os.getenv("HOME") .. "/.config/rex/agents.lua")
