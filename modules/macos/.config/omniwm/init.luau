-- dwm's keys on OmniWM. Left Option is Super, so right Option still types
-- { [ | ~ on the French Mac layout. OmniWM names keys by their US position,
-- whatever the layout prints: the French A is Q, Z is W, M is ";", the comma
-- is M and the semicolon is ",". 1 to 9 are the top row & é " ' ( § è ! ç.
-- OmniWM's own shortcuts are off (hotkeys = {} in settings.luau).
-- Written in the Lua subset of Luau, so `luac -p` can check its syntax.

local wm = omniwm
local cmd = wm.cmd

local function bind(chord, action, options)
    wm.keymap.set("Left Option+" .. chord, action, options)
end

-- dwm's focusstack: every window of the workspace in reading order (left to
-- right, then top to bottom), wrapping. OmniWM has no next/previous window.
local function cycle(step)
    return function(ctx)
        local windows = {}
        for _, w in ipairs(ctx.workspaceWindows or {}) do
            if w.frame and not w.minimized then table.insert(windows, w) end
        end
        if #windows == 0 then return end
        table.sort(windows, function(a, b)
            if a.frame.x ~= b.frame.x then return a.frame.x < b.frame.x end
            return a.frame.y < b.frame.y
        end)
        local current = 0
        for i, w in ipairs(windows) do
            if w.id == ctx.windowId then current = i end
        end
        local target = (current - 1 + step) % #windows + 1
        wm.dispatch("window", "focus", windows[target].id)
    end
end

-- Windows of the current workspace
bind("J", cycle(1), { reads = { "workspaceWindows" } })
bind("K", cycle(-1), { reads = { "workspaceWindows" } })
bind("Shift+J", cmd.moveWindowDown())
bind("Shift+K", cmd.moveWindowUp())
-- No master area in OmniWM: H and L resize the focused window
bind("H", cmd.resize("horizontal", "shrink"))
bind("L", cmd.resize("horizontal", "grow"))
bind("Shift+C", cmd.closeFocusedWindow())
bind("Shift+Space", cmd.toggleFocusedWindowFloating())

-- Layouts. T is the tiling (dwindle: A left, B over C right), the French M
-- (US ";") fills the screen with the window, the closest to monocle. OmniWM
-- has no floating layout, so F tries its scrolling strip (niri) instead.
bind("T", cmd.setWorkspaceLayout("dwindle"))
bind(";", cmd.toggleFullscreen())
bind("F", cmd.setWorkspaceLayout("niri"))

-- Tags. Shift sends the window and stays, as in dwm.
for n = 1, 9 do
    bind(tostring(n), cmd.switchWorkspace(n))
    bind("Shift+" .. tostring(n), cmd.moveToWorkspace(n))
end
bind("Tab", cmd.switchWorkspace("back-and-forth"))
bind("Q", cmd.switchWorkspace("prev"))
bind("W", cmd.switchWorkspace("next"))

-- Displays: the French comma is US M, the French semicolon is US ","
bind("M", cmd.focusMonitor("prev"))
bind(",", cmd.focusMonitor("next"))
bind("Shift+M", cmd.moveToMonitor("left"))
bind("Shift+,", cmd.moveToMonitor("right"))

-- Apps. launch runs the program directly, no shell, hence sh for "~".
bind("Shift+Return", wm.act.launch({ "/usr/bin/open", "-na", "Ghostty" }))
bind("P", cmd.openCommandPalette("applications"))
bind("G", wm.act.launch({ "/usr/bin/open", "-a", "Firefox" }))
bind("E", wm.act.launch({ "/bin/sh", "-c", "open ~" }))
bind("Shift+S", wm.act.launch({ "/usr/bin/open", "-a", "Screenshot" }))

-- Windows with a minimum size larger than a tile overflow it: they float.
for _, id in ipairs({
    "com.apple.AppStore", "com.apple.systempreferences", "com.apple.SystemProfiler",
    "com.apple.calculator", "com.apple.archiveutility", "com.apple.FontBook",
    "com.apple.FaceTime", "com.apple.ActivityMonitor",
}) do
    wm.rule({ bundleId = id, layout = "float" })
end
