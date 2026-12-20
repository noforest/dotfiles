-- OmniWM settings. Its Settings window writes changes back into this file,
-- through the link, so into the repository. Keys and rules are in init.luau.
return {
    general = {
        animationsEnabled = false,
        defaultLayoutType = "dwindle",
        workspaceSwitchWrapAround = true,
    },
    gaps = { size = 0, outer = { top = 0, left = 0, bottom = 0, right = 0 } },
    focus = { followsWindowToMonitor = false },
    gestures = {
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 4,
        workspaceSwipeAxis = "horizontal",
    },
    -- OmniWM's default shortcuts take Option on both sides, so right Option
    -- would stop typing { [ | ~. An empty list leaves every global action
    -- unassigned, init.luau binds left Option alone.
    hotkeys = {},
    -- No weather or lyrics requests from the bar.
    shellPermissions = { services = { weather = false, lyrics = false } },
}
