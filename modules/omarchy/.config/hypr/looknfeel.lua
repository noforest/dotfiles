-- dwm's feel on Omarchy's look: master layout, no animation. Gaps, borders,
-- rounding and colours stay Omarchy's and its theme's.
-- https://wiki.hypr.land/Configuring/Basics/Variables/

hl.config({
  animations = { enabled = false },

  general = { layout = "master" },

  -- A new window takes the master area, as in dwm. mfact 0.5 as in config.h.
  master = {
    new_status = "master",
    mfact = 0.5,
  },
})

-- Picking a layout under Appearance > Workspace Layout writes
-- ~/.local/state/omarchy/workspace-layouts/default.lua, which loads after this
-- file and wins. Delete it to come back to master.

-- Dwindle instead of master: uncomment, then in hypr/bindings.lua swap the
-- master block for the dwindle one at its end.
-- hl.config({
--   general = { layout = "dwindle" },
--   dwindle = { preserve_split = true, force_split = 2 },
-- })
