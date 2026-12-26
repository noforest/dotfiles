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

-- The windows of the workspace in reading order. On niri by column then by
-- position, since a column scrolled out of view has no frame. Elsewhere left to
-- right, then top to bottom (OmniWM's y grows upward). Floating windows of niri
-- come last. Each field needs its read: "columns", "details", "frames".
local function ordered(ctx, tiledOnly)
    local windows = {}
    for _, w in ipairs(ctx.workspaceWindows or {}) do
        if (w.frame or w.column) and not w.minimized and not (tiledOnly and w.floating) then table.insert(windows, w) end
    end
    table.sort(windows, function(a, b)
        if a.column and b.column then
            if a.column ~= b.column then return a.column < b.column end
            return (a.columnPosition or 0) < (b.columnPosition or 0)
        end
        if a.column or b.column then return a.column ~= nil end
        if a.frame.x ~= b.frame.x then return a.frame.x < b.frame.x end
        return a.frame.y > b.frame.y
    end)
    return windows
end

local function neighbour(ctx, step, tiledOnly)
    local windows = ordered(ctx, tiledOnly)
    if #windows == 0 then return nil end
    local current = 0
    for i, w in ipairs(windows) do
        if w.id == ctx.windowId then current = i end
    end
    return windows[(current - 1 + step) % #windows + 1].id
end

-- dwm's focusstack, wrapping: OmniWM has no next/previous window.
local function cycle(step)
    return function(ctx)
        local target = neighbour(ctx, step, false)
        if target then wm.dispatch("window", "focus", target) end
    end
end

-- dwm's movestack: trades places with the next tile, wrapping. On niri the
-- whole column moves along the strip.
local function swap(step, onNiri)
    return function(ctx)
        local tree = ctx.dwindle
        if not tree then
            wm.dispatch(onNiri)
            return
        end
        local target = neighbour(ctx, step, true)
        local nodes, from, to = {}, nil, nil
        for i, node in ipairs(tree.nodes) do
            nodes[i] = node
            if node.kind == "leaf" then
                for _, id in ipairs(node.members) do
                    if id == ctx.windowId then from = i end
                    if id == target then to = i end
                end
            end
        end
        if not from or not to or from == to then return end
        nodes[from], nodes[to] = nodes[to], nodes[from]
        wm.dispatch("dwindle", "replace", {
            workspaceId = tree.workspaceId, revision = tree.revision, preselect = tree.preselect, nodes = nodes,
        })
    end
end

-- dwm's mfact: the split beside the window on dwindle, the column's width on niri
local function resize(onDwindle, onNiri)
    return function(ctx)
        wm.dispatch(ctx.layout == "dwindle" and onDwindle or onNiri)
    end
end

-- Windows of the current workspace
bind("J", cycle(1), { reads = { "workspaceWindows", "frames", "columns", "details" }, repeatWhileHeld = true })
bind("K", cycle(-1), { reads = { "workspaceWindows", "frames", "columns", "details" }, repeatWhileHeld = true })
bind("Shift+J", swap(1, cmd.moveColumn("right")), { reads = { "workspaceWindows", "frames", "dwindle" } })
bind("Shift+K", swap(-1, cmd.moveColumn("left")), { reads = { "workspaceWindows", "frames", "dwindle" } })
bind("H", resize(cmd.resizeDirection("left"), cmd.setContainerPrimarySpan("-5%")), { repeatWhileHeld = true })
bind("L", resize(cmd.resizeDirection("right"), cmd.setContainerPrimarySpan("+5%")), { repeatWhileHeld = true })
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
