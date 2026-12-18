-- Keyboard of a French Apple MacBook. Option is Super and Command is Alt
-- (system/omarchy-mac: hid_apple swap_opt_cmd=1), so right Command is Alt_R,
-- the AltGr that lv3:ralt_switch asks for. Caps Lock is Escape, as on the PC.
-- These kb_options replace Omarchy's, which drops its Shift + Caps compose.
-- https://wiki.hypr.land/Configuring/Basics/Variables/#input
hl.config({
  input = {
    kb_layout = "fr",
    kb_variant = "mac",
    kb_options = "caps:escape,lv3:ralt_switch",

    -- QWERTY instead: US ISO layout of a Mac, or the British Mac one, which
    -- has the € on the number row. The workspace keys follow, as they are
    -- bound by keycode. The monitor keys do not: in bindings.lua, COMMA and
    -- SEMICOLON become "code:59" and "code:60", or Super + M would also focus
    -- the other monitor (code:58 is M on QWERTY).
    -- kb_layout = "us",
    -- kb_variant = "mac",
    -- kb_layout = "gb",
    -- kb_variant = "mac_intl",

    -- xset r rate 250 50, as under dwm
    repeat_delay = 250,
    repeat_rate = 50,
  },
})
