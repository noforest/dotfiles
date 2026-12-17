-- Omarchy's stock ~/.config/hypr/hyprland.lua with one line changed:
-- omarchy_default_bindings = false. Omarchy's tiling and app bindings clash
-- with the dwm keys of hypr/bindings.lua, which loads the default binding files
-- worth keeping (media, clipboard, utilities) itself.
--
-- A migration only replaces this file when it still matches the stock copy, so
-- Omarchy's own changes to it never arrive here. After `omarchy update`:
--   diff /usr/share/omarchy/config/hypr/hyprland.lua ~/.config/hypr/hyprland.lua
-- and carry over anything new. Never run Update > Config or `omarchy reinstall`:
-- they overwrite this file through its link, into the repository.

-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false
--
-- Disable Omarchy's default touchpad gestures. Add your own in hypr/input.lua.
-- omarchy_default_gestures = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- dwm's rules: each application opens on its tag.
o.window("firefox", { workspace = "1" })
o.window("okular", { workspace = "4" })
o.window("vlc", { workspace = "5" })
