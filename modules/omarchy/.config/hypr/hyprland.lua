-- Omarchy's stock ~/.config/hypr/hyprland.lua with one line changed,
-- omarchy_default_bindings = false, and dwm's window rules added at the end. Omarchy's tiling and app bindings clash
-- with the dwm keys of hypr/bindings.lua, which loads the default binding files
-- worth keeping (media, clipboard, utilities) itself.
--
-- A migration only replaces this file when it still matches the stock copy, so
-- most of Omarchy's changes to it never arrive here. After `omarchy update`:
--   diff /usr/share/omarchy/config/hypr/hyprland.lua ~/.config/hypr/hyprland.lua
-- and carry over anything new. Some migrations do edit these files in place,
-- through the link and into the repository, or replace the link with a file:
-- `git status` and `dot status omarchy-mac` show it. A reset (Update > Config,
-- `omarchy reinstall`) would overwrite the file through its link: the menu and
-- the `omarchy` command run omarchy-unlink-dotfiles first, anything else must.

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
-- dwm's rules: each application opens on its tag, and the view stays where
-- it is ("silent"), as in dwm.
o.window("firefox", { workspace = "1 silent" })
-- Under Wayland okular's class is its desktop file name, org.kde.okular.
o.window("(org\\.kde\\.)?okular", { workspace = "4 silent" })
o.window("vlc", { workspace = "5 silent" })
