-- OmniWM settings: its defaults, except what is below. Its Settings window writes
-- changes back into this file, through the link, so into the repository. Keys are
-- in init.luau.
return {
    -- OmniWM's default shortcuts take Option on both sides, so right Option
    -- would stop typing { [ | ~. An empty list leaves every global action
    -- unassigned, init.luau binds left Option alone.
    hotkeys = {},
    -- The default too, but the swipes need it: without it the columns and the
    -- workspaces jump instead of gliding when the fingers lift.
    general = { animationsEnabled = true },
    -- Three fingers scroll the columns (the default), four change workspace.
    gestures = {
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 4,
        workspaceSwipeAxis = "horizontal",
    },
    -- No empty space past the first or the last column.
    niri = { keepStripEndsOnScreen = true },
    borders = { enabled = false },
}
