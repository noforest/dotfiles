-- dwm's keys (suckless/dwm/config.h) on Omarchy, with Super on Option.
-- hyprland.lua turns Omarchy's default bindings off. The files below put back
-- the ones worth keeping: media keys, universal clipboard, and the utilities
-- (menus, panels, capture, lid switch, notifications). Omarchy's tiling,
-- application, input-method and dictation bindings stay out.
--
-- Hyprland's unbind() removes every bind on a chord, so the defaults that clash
-- with a dwm key are unbound right after their file loads, before ours exist.
-- See every binding: omarchy menu keybindings --print (or Super + Ctrl + K).

require("default.hypr.bindings.media")
require("default.hypr.bindings.clipboard")
require("default.hypr.bindings.utilities")

for _, chord in ipairs({
  "SUPER + A", -- select all, here shiftview
  "SUPER + D", -- agent dialogue, here removemaster
  "SUPER + K", -- keybindings, here focusstack
  "SUPER + CTRL + K", -- herdr keybindings, here the keybindings menu
  "SUPER + SHIFT + SPACE", -- top bar, here togglefloating (the bar is Super + B)
  "SUPER + SHIFT + T", -- activity, here master on top
  "SUPER + CTRL + T", -- theme menu, here orientation cycle (theme stays on Super + Shift + Ctrl + Space)
  "SUPER + comma", -- notifications, here focusmon (moved to Super + N)
  "SUPER + SHIFT + comma", -- dismiss all notifications, here tagmon
}) do
  hl.unbind(chord)
end

-- Keycodes rather than symbols: the workspace keys are the same physical keys
-- on a French Mac (& é " ' ( § è ! ç), a French PC or a QWERTY keyboard.
-- code:10 is the key of 1. code:58 and code:59 are , and ; on fr(mac) only:
-- on QWERTY they are M and comma, see input.lua. code:49 is the @ # key, left
-- of 1.
local COMMA, SEMICOLON, AT = "code:58", "code:59", "code:49"

-- Tags. dwm's `tag` sends a window without following it.
for n = 1, 9 do
  local key = "code:" .. tostring(n + 9)
  o.bind("SUPER + " .. key, "Workspace " .. n, o.workspaces.focus(n))
  o.bind("SUPER + SHIFT + " .. key, "Send window to workspace " .. n, o.workspaces.move_window(n, false))
end
o.bind("SUPER + TAB", "Previous workspace", hl.dsp.focus({ workspace = "previous_per_monitor" }))
-- dwm's shiftview: the next tag, 9 wrapping to 1, on this monitor. Omarchy
-- numbers a monitor's workspaces block * 10 + slot, so "r+1" would run past
-- 9 and into the next monitor's block.
local function shiftview(step)
  return function()
    local workspace = hl.get_active_workspace()
    if not (workspace and workspace.id and workspace.id >= 1) then return end
    local slot = (workspace.id - 1) % o.workspaces.slots + 1
    o.workspaces.focus((slot - 1 + step) % 9 + 1)()
  end
end
o.bind("SUPER + A", "Workspace on the left", shiftview(-1))
o.bind("SUPER + Z", "Workspace on the right", shiftview(1))

-- Master layout, as dwm's tile.
o.bind("SUPER + J", "Focus next window", hl.dsp.layout("cyclenext"))
o.bind("SUPER + K", "Focus previous window", hl.dsp.layout("cycleprev"))
o.bind("SUPER + SHIFT + J", "Move window down the stack", hl.dsp.layout("swapnext"))
o.bind("SUPER + SHIFT + K", "Move window up the stack", hl.dsp.layout("swapprev"))
o.bind("SUPER + H", "Shrink master", hl.dsp.layout("mfact -0.05"), { repeating = true })
o.bind("SUPER + L", "Grow master", hl.dsp.layout("mfact +0.05"), { repeating = true })
o.bind("SUPER + I", "One more master", hl.dsp.layout("addmaster"))
o.bind("SUPER + D", "One less master", hl.dsp.layout("removemaster"))
o.bind("SUPER + RETURN", "Swap with master", hl.dsp.layout("swapwithmaster master"))

-- Layouts, one key each. Super + T also ends the floating mode of Super + F:
-- mode "master" is a tiled mode for o.workspace_mode, and the saved floating
-- state is dropped so a restart does not bring it back. The bar and the dock
-- are refreshed as Omarchy's own layout toggle does. It also ends the monocle
-- of Super + M, as dwm's tile does.
local function tile(orientation)
  return function()
    local window = hl.get_active_window()
    if window and (window.fullscreen or 0) == 1 then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset" }))
    end
    local workspace = hl.get_active_workspace()
    if workspace and workspace.id and workspace.id >= 1 then
      local state = os.getenv("XDG_STATE_HOME") or ""
      if state == "" then state = (os.getenv("HOME") or "") .. "/.local/state" end
      o.workspace_mode({ workspace = tostring(workspace.id), mode = "master" })
      os.remove(state .. "/omarchy/workspace-layouts/" .. workspace.id .. ".lua")
      hl.exec_cmd("omarchy-shell -q omarchy.workspaces refresh; omarchy-shell -q omarchy.dock refresh")
    end
    hl.dispatch(hl.dsp.layout(orientation))
  end
end
o.bind("SUPER + T", "Tile, master on the left", tile("orientationleft"))
o.bind("SUPER + SHIFT + T", "Tile, master on top", tile("orientationtop"))
o.bind("SUPER + CTRL + T", "Rotate the master", hl.dsp.layout("orientationcycle left top right bottom center"))
-- Monocle: the window fills the screen under the bar, and Super + J / K hand
-- that state to the next window (Omarchy sets misc.on_focus_under_fullscreen).
o.bind("SUPER + M", "Monocle", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.bind("SUPER + F", "Floating workspace", "omarchy-hyprland-workspace-layout-toggle floating")
o.bind("SUPER + SHIFT + SPACE", "Toggle floating window", hl.dsp.window.float({ action = "toggle" }))
o.bind("SUPER + SHIFT + C", "Close window", hl.dsp.window.close())
o.bind("ALT + TAB", "Focus next window", hl.dsp.window.cycle_next())
o.bind("ALT + SHIFT + TAB", "Focus previous window", hl.dsp.window.cycle_next({ next = false }))

-- Monitors
o.bind("SUPER + " .. COMMA, "Focus previous monitor", hl.dsp.focus({ monitor = "-1" }))
o.bind("SUPER + " .. SEMICOLON, "Focus next monitor", hl.dsp.focus({ monitor = "+1" }))
o.bind("SUPER + SHIFT + " .. COMMA, "Send window to the left monitor", o.workspaces.move_window_to_monitor("l"))
o.bind("SUPER + SHIFT + " .. SEMICOLON, "Send window to the right monitor", o.workspaces.move_window_to_monitor("r"))

-- Mouse
o.bind("SUPER + mouse:272", "Move window", hl.dsp.window.drag(), { mouse = true })
o.bind("SUPER + mouse:273", "Resize window", hl.dsp.window.resize(), { mouse = true })
o.bind("SUPER + mouse:274", "Toggle floating window", hl.dsp.window.float({ action = "toggle" }))

-- Applications and menus
o.bind("SUPER + SHIFT + RETURN", "Terminal", o.launch_terminal())
o.bind("SUPER + P", "Apps", { ipc = "omarchy.dock.apps" })
o.bind("SUPER + G", "Firefox", o.launch("firefox"))
o.bind("SUPER + E", "Yazi", { tui = "yazi" })
o.bind("SUPER + R", "Display", { panel = "omarchy.monitor" })
o.bind_toggle("SUPER + B", "Toggle top bar", "bar")
o.bind("SUPER + SHIFT + Q", "System menu", { menu = "system" })
o.bind("SUPER + CTRL + K", "Keybindings", { menu = "learn.keybindings" })
o.bind("SUPER + SHIFT + L", "Lock", "omarchy-system-lock")
o.bind("SUPER + SHIFT + S", "Screenshot", "omarchy-capture-screenshot")
o.bind("SUPER + " .. AT, "Screen recording start or stop",
  "omarchy-capture-screenrecording --stop-recording || omarchy-menu toggle trigger.capture.screenrecord")
o.bind("SUPER + SHIFT + " .. AT, "Quake console", hl.dsp.workspace.toggle_special("qconsole"))
o.bind("SUPER + S", "Scratchpad", hl.dsp.workspace.toggle_special("scratchpad"))
o.bind("SUPER + ALT + S", "Send window to the scratchpad", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))
o.bind("SUPER + N", "Dismiss, invoke or focus the last notification", { ipc = "notifications.act" })
o.bind("SUPER + SHIFT + N", "Dismiss all notifications", { ipc = "notifications.dismissAll" })

-- Dwindle instead of master (see hypr/looknfeel.lua): replace the master
-- block above with this one.
-- o.bind("SUPER + J", "Focus next window", hl.dsp.window.cycle_next())
-- o.bind("SUPER + K", "Focus previous window", hl.dsp.window.cycle_next({ next = false }))
-- o.bind("SUPER + SHIFT + J", "Swap with the window below", hl.dsp.window.swap({ direction = "d" }))
-- o.bind("SUPER + SHIFT + K", "Swap with the window above", hl.dsp.window.swap({ direction = "u" }))
-- o.bind("SUPER + H", "Shrink window", hl.dsp.window.resize({ x = -50, y = 0, relative = true }), { repeating = true })
-- o.bind("SUPER + L", "Grow window", hl.dsp.window.resize({ x = 50, y = 0, relative = true }), { repeating = true })
-- o.bind("SUPER + T", "Toggle split direction", hl.dsp.layout("togglesplit"))
-- o.bind("SUPER + RETURN", "Swap with the window on the left", hl.dsp.window.swap({ direction = "l" }))
