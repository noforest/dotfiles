-- Loads modules/omarchy/.config/hypr/bindings.lua against stubs of Hyprland and
-- of Omarchy's helpers, and fails when two bindings end up on the same chord:
-- Hyprland runs both, so a dwm key left on top of an Omarchy default fires two
-- actions at once. Run it after changing bindings.lua or after `omarchy update`:
--
--   nvim -l scripts/check-omarchy-bindings.lua [omarchy-path]
--
-- omarchy-path defaults to $OMARCHY_PATH, then /usr/share/omarchy. Omarchy's
-- keyboard module is stubbed: it asks the running session for the layout.

local repo = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local omarchy = arg[1] or os.getenv("OMARCHY_PATH") or "/usr/share/omarchy"
assert(vim.fn.isdirectory(omarchy .. "/default/hypr") == 1, "no Omarchy under " .. omarchy)

local binds = {} -- normalised chord -> descriptions

-- bindings.lua names some keys by keycode, Omarchy by symbol. On the fr(mac)
-- layout of input.lua these symbols sit on those keycodes, so a bind on either
-- is the same chord. Another layout needs another table.
local KEYCODE = { COMMA = "CODE:58", SEMICOLON = "CODE:59", AT = "CODE:49", NUMBERSIGN = "CODE:49" }
for n, sym in ipairs({ "AMPERSAND", "EACUTE", "QUOTEDBL", "APOSTROPHE", "PARENLEFT", "SECTION", "EGRAVE", "EXCLAM", "CCEDILLA" }) do
  KEYCODE[sym] = "CODE:" .. (n + 9)
  KEYCODE[tostring(n)] = KEYCODE[sym]
end

local function normalise(chord)
  local parts = vim.split(chord:upper(), "%s*%+%s*")
  local key = table.remove(parts)
  key = KEYCODE[key] or key
  table.sort(parts)
  table.insert(parts, key)
  return table.concat(parts, " + ")
end

-- Anything not stubbed below is a no-op that returns another no-op, so the
-- dispatcher builders (hl.dsp.window.close() and the like) all evaluate.
local function noop()
  return setmetatable({}, { __call = noop, __index = function() return noop() end })
end

_G.hl = noop()
hl.bind = function(chord, _, opts)
  local key = normalise(chord)
  binds[key] = binds[key] or {}
  table.insert(binds[key], (opts and opts.description) or "?")
  return noop()
end
hl.unbind = function(chord)
  binds[normalise(chord)] = nil
end

_G.o = noop()
o.workspaces = noop()
o.bind = function(chord, description, _, opts)
  opts = opts or {}
  opts.description = description
  hl.bind(chord, nil, opts)
end
o.bind_toggle = function(chord, description)
  o.bind(chord, description)
end
o.rebind = function(chord, ...)
  hl.unbind(chord)
  o.bind(chord, ...)
end
-- A press and its release: two binds on one chord by design, counted as one.
o.bind_hold = function(chord, description)
  o.bind(chord, description)
end

package.path = omarchy .. "/?.lua;" .. omarchy .. "/?/init.lua;" .. package.path
package.preload["default.hypr.keyboard"] = function()
  return { key = function(name) return name:lower() end }
end

dofile(repo .. "/modules/omarchy/.config/hypr/bindings.lua")

local clashes = 0
for chord, descriptions in pairs(binds) do
  if #descriptions > 1 then
    clashes = clashes + 1
    print("clash on " .. chord .. ": " .. table.concat(descriptions, " | "))
  end
end
print(("%d chords bound, %d clashes"):format(vim.tbl_count(binds), clashes))
os.exit(clashes == 0 and 0 or 1)
