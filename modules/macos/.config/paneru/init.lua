-- dwm's keys on Paneru, a scrolling strip: no master and stack, so some keys
-- get the closest strip action. Left Option is Super (lalt), so right Option
-- still types { [ | ~ on the French Mac layout. Keys are US positions here:
-- the French A is q, Z is w, M is semicolon, the comma is m and the
-- semicolon is comma. 1 to 9 are the top row & é " ' ( § è ! ç.
-- Chords take a single " - " before the key: "lalt + shift - j".

paneru.setup({
    options = {
        focus_follows_mouse = true,
        mouse_follows_focus = false,
        -- H and L widen or narrow the window by 5% of the screen
        window_resize_step = 0.05,
        -- no animation_speed: windows move at once
    },
    padding = { top = 0, bottom = 0, left = 0, right = 0 },
    -- Four fingers: sideways scrolls the strip, up and down switches workspace.
    -- Turn macOS's own four finger gestures off (docs/install-macos.md).
    swipe = { gesture = { fingers_count = 4 } },
    restore = { enabled = true },
    windows = {
        -- A minimum size larger than a tile overflows it: these float.
        -- Non-resizable windows already float.
        appstore = { title = ".*", bundle_id = "com.apple.AppStore", floating = true },
        settings = { title = ".*", bundle_id = "com.apple.systempreferences", floating = true },
        sysinfo = { title = ".*", bundle_id = "com.apple.SystemProfiler", floating = true },
        calculator = { title = ".*", bundle_id = "com.apple.calculator", floating = true },
        archive = { title = ".*", bundle_id = "com.apple.archiveutility", floating = true },
        fontbook = { title = ".*", bundle_id = "com.apple.FontBook", floating = true },
        facetime = { title = ".*", bundle_id = "com.apple.FaceTime", floating = true },
        activity = { title = ".*", bundle_id = "com.apple.ActivityMonitor", floating = true },
    },
})

local mod, modshift = "lalt", "lalt + shift"

local function bind(chord, handler)
    paneru.bind(chord, handler)
end

local function run(program, args)
    return function() paneru.exec(program, args) end
end

-- Windows of the current workspace, wrapping like dwm's focusstack
bind(mod .. " - j", function(ws) return ws:focus(ws:next(ws:focused())) end)
bind(mod .. " - k", function(ws) return ws:focus(ws:prev(ws:focused())) end)
bind(modshift .. " - j", function(ws) return ws:swap(ws:focused(), ws:next(ws:focused())) end)
bind(modshift .. " - k", function(ws) return ws:swap(ws:focused(), ws:prev(ws:focused())) end)
bind(mod .. " - h", "window step shrink")
bind(mod .. " - l", "window step grow")
bind(modshift .. " - space", "window manage")
-- Paneru has no close: ask the window's own close button
bind(modshift .. " - c", run("/usr/bin/osascript", { "-e",
    'tell application "System Events" to tell (first process whose frontmost is true) '
    .. 'to click (first button of window 1 whose subrole is "AXCloseButton")' }))

-- No layouts on a strip. T evens the columns out, the French M (semicolon)
-- gives the window the whole screen width, the closest to monocle.
bind(mod .. " - t", "window balance")
bind(mod .. " - semicolon", "window fullwidth")

-- Tags: Paneru's virtual workspaces. Shift sends the window and stays.
local last = 1
local function view(n)
    return function(ws)
        local current = ws:current()
        if current and current ~= n then last = current end
        return ws:view(n)
    end
end
for n = 1, 9 do
    bind(mod .. " - " .. n, view(n))
    bind(modshift .. " - " .. n, "window virtualsendnum " .. n)
end
bind(mod .. " - tab", function(ws) return view(last)(ws) end)
-- A and Z (US q and w) step through tags 1 to 9 and wrap, as dwm's shiftview
local function step(delta)
    return function(ws)
        local current = ws:current() or 1
        return view((current - 1 + delta) % 9 + 1)(ws)
    end
end
bind(mod .. " - q", step(-1))
bind(mod .. " - w", step(1))

-- Displays: the French comma (US m) and semicolon (US comma). Paneru only
-- knows "next display", so both keys go there.
bind(mod .. " - m", "mouse nextdisplay")
bind(mod .. " - comma", "mouse nextdisplay")
bind(modshift .. " - m", "window nextdisplaysend")
bind(modshift .. " - comma", "window nextdisplaysend")

-- Apps
bind(modshift .. " - return", run("/usr/bin/open", { "-na", "Ghostty" }))
bind(mod .. " - p", run("/usr/bin/osascript", { "-e",
    'tell application "System Events" to key code 49 using command down' }))
bind(mod .. " - g", run("/usr/bin/open", { "-a", "Firefox" }))
bind(mod .. " - e", run("/bin/sh", { "-c", "open ~" }))
bind(modshift .. " - s", run("/usr/bin/open", { "-a", "Screenshot" }))
