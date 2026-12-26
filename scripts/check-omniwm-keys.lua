-- Runs OmniWM's init.luau against a stub of its API and checks the callbacks
-- behind dwm's J/K and Shift+J/K. Usage: nvim -l scripts/check-omniwm-keys.lua
local keys, sent = {}, nil
local function action(name) return function(...) return { name, ... } end end
omniwm = {
    keymap = { set = function(chord, act, opts)
        assert(not keys[chord], chord .. " is bound twice")
        keys[chord] = { act = act, reads = table.concat((opts or {}).reads or {}, " ") }
    end },
    cmd = setmetatable({}, { __index = function(_, name) return action(name) end }),
    act = { launch = action("launch") },
    rule = function() end,
    dispatch = function(...) sent = { ... } end,
}
local root = vim.fs.dirname(vim.fs.dirname(vim.fn.fnamemodify(arg[0], ":p")))
dofile(root .. "/modules/macos/.config/omniwm/init.luau")

-- A on the left, B above C on the right. y grows upward, frames need their read.
local function press(chord, focused, floating)
    local key = keys["Left Option+" .. chord]
    local frames = key.reads:find("frames") and { A = { x = 0, y = 0 }, B = { x = 700, y = 400 }, C = { x = 700, y = 0 } } or {}
    local windows = {}
    for _, id in ipairs({ "C", "A", "B" }) do
        table.insert(windows, { id = id, frame = frames[id], minimized = false, floating = id == floating })
    end
    local function leaf(id) return { kind = "leaf", members = { id == floating and "-" or id }, active = 1 } end
    sent = nil
    key.act({ windowId = focused, workspaceWindows = windows, dwindle = key.reads:find("dwindle") and {
        workspaceId = "w", revision = "r", nodes = {
            { kind = "split", orientation = "horizontal", ratio = 1 }, leaf("A"),
            { kind = "split", orientation = "vertical", ratio = 1 }, leaf("C"), leaf("B"),
        } } or nil })
    if not sent then return "nothing" end
    if sent[1] == "window" then return sent[3] end
    local leaves = ""
    for _, node in ipairs(sent[3].nodes) do leaves = leaves .. (node.members and node.members[1] or "") end
    return leaves
end
for _, case in ipairs({
    { "J", "A", "B" }, { "J", "B", "C" }, { "J", "C", "A" }, { "K", "A", "C" }, { "K", "C", "B" },
    { "Shift+J", "A", "BCA" }, { "Shift+J", "B", "ABC" }, { "Shift+K", "A", "CAB" }, { "Shift+J", "A", "CA-", "B" },
    { "Shift+J", "B", "nothing", "B" },
}) do
    local got = press(case[1], case[2], case[4])
    assert(got == case[3], ("%s from %s: %s instead of %s"):format(case[1], case[2], got, case[3]))
end

-- niri: B and C share the second column, D is scrolled out of view (no frame),
-- F floats.
local function strip(chord, focused)
    local key = keys["Left Option+" .. chord]
    assert(chord:find("^[HL]") or chord:find("Shift") or (key.reads:find("columns") and key.reads:find("details")), chord .. ": reads")
    sent = nil
    key.act({ windowId = focused, layout = "niri", workspaceWindows = {
        { id = "F", frame = { x = 0, y = 0 }, floating = true }, { id = "D", column = 3, columnPosition = 1 },
        { id = "C", column = 2, columnPosition = 2, frame = { x = 700, y = 0 } },
        { id = "A", column = 1, columnPosition = 1, frame = { x = 0, y = 0 } },
        { id = "B", column = 2, columnPosition = 1, frame = { x = 700, y = 400 } },
    } })
    return sent[1] == "window" and sent[3] or table.concat(sent[1], " ")
end
for _, case in ipairs({
    { "J", "A", "B" }, { "J", "B", "C" }, { "J", "C", "D" }, { "J", "D", "F" }, { "J", "F", "A" }, { "K", "D", "C" },
    { "Shift+J", "A", "moveColumn right" }, { "Shift+K", "A", "moveColumn left" },
    { "H", "A", "setContainerPrimarySpan -5%" }, { "L", "A", "setContainerPrimarySpan +5%" },
}) do
    local got = strip(case[1], case[2])
    assert(got == case[3], ("niri, %s from %s: %s instead of %s"):format(case[1], case[2], got, case[3]))
end
print("OmniWM keys: ok")
