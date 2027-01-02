--- @since 26.9
--- `u` and `<C-r>` for undo.yazi, which only knows the trash of Linux. On macOS a
--- delete is undone and redone here, with its journal. All the rest is its own.

local M = {}

local HOME = os.getenv("HOME") or ""
local STATE = (os.getenv("XDG_STATE_HOME") or HOME .. "/.local/state") .. "/yazi"
local LOG, REDO = STATE .. "/undo.log", STATE .. "/undo-redo.log"

local in_trash = ya.sync(function() return tostring(cx.active.current.cwd):find("^trash://") ~= nil end)

local function notify(verb, content, level)
	ya.notify { title = verb .. " [action: delete]", content = content, level = level, timeout = 6 }
end

local function read_lines(path)
	local lines = {}
	local f = io.open(path, "r")
	for line in f and f:lines() or function() end do
		lines[#lines + 1] = line
	end
	if f then
		f:close()
	end
	return lines
end

-- the newest record goes from one journal to the other
local function shift(from, to, lines, record)
	local f = assert(io.open(to, "a"))
	f:write(record, "\n")
	f:close()
	lines[#lines] = nil
	f = assert(io.open(from, "w"))
	f:write(table.concat(lines, "\n"), #lines > 0 and "\n" or "")
	f:close()
end

-- When each path was moved into its folder, asked from Foundation. Not ctime:
-- macOS touches the items of the Trash later on.
local ADDED = [[
ObjC.import("Foundation")
function run(paths) {
	return paths.map(p => {
		const date = Ref()
		const ok = $.NSURL.fileURLWithPath(p).getResourceValueForKeyError(date, $.NSURLAddedToDirectoryDateKey, null)
		return ok && date[0].js !== undefined ? date[0].timeIntervalSince1970 : 0
	}).join("\n")
}]]

-- Where a deleted path is in ~/.Trash. macOS renames a second "a.txt" to
-- "a.txt 19-23-37-940.txt", and only an app with Full Disk Access may list the
-- folder. Without it, only the item that kept its name can be reached.
-- The put-back location in .DS_Store is sometimes missing, so the time of the
-- move into the Trash decides, and the location only rules items out.
local function find(path, rec, all)
	local name = path:match("[^/]+$")
	local ents = all or { (fs.trash.entry { top = HOME .. "/.Trash/" .. name, rel = Path.os("") }) }
	local found = {}
	for _, ent in ipairs(ents) do
		local base = tostring(ent.backing):match("[^/]+$")
		local renamed = base:sub(1, #name + 1) == name .. " " and base:find("^%d+%-%d+%-%d+%-%d+", #name + 2)
		if (base == name or renamed) and (not ent.original or tostring(ent.original) == path) then
			found[#found + 1] = tostring(ent.backing)
		end
	end
	if #found == 0 then
		return nil
	end

	local out = Command("/usr/bin/osascript"):arg({ "-l", "JavaScript", "-e", ADDED }):arg(found):output()
	local slack = 2 + #rec.paths / 10 -- a record is written once its whole batch is in the trash
	local best, gap, i = nil, slack, 0
	for added in (out and out.stdout or ""):gmatch("[^\n]+") do
		i = i + 1
		local d = math.abs((tonumber(added) or 0) - rec.time)
		if d <= gap then
			best, gap = found[i], d
		end
	end
	return best
end

local function restore(rec)
	local all, plan = fs.trash.list(), {}
	for _, path in ipairs(rec.paths) do
		local from = find(path, rec, all)
		if not from then
			return nil, "not found in the Trash: " .. path
				.. (all and "" or "\nIf macOS renamed it there, Ghostty needs Full Disk Access (System Settings > Privacy & Security)")
		elseif fs.cha(Url(path)) then
			return nil, "occupied: " .. path
		end
		plan[#plan + 1] = { from = from, to = path }
	end
	for _, step in ipairs(plan) do
		fs.create("dir_all", Url(step.to).parent)
		local ok, err = fs.rename(Url(step.from), Url(step.to))
		if not ok then
			return nil, string.format("could not restore %s: %s", step.to, err)
		end
	end
	return true
end

function M:entry(job)
	local undo, redo = require("undo"), job.args[1] == "redo"
	if ya.target_os() ~= "macos" or in_trash() then
		return undo:entry(job)
	end

	local from, to = redo and REDO or LOG, redo and LOG or REDO
	local lines = read_lines(from)
	local rec = lines[1] and undo.decode(lines[#lines])
	if not rec or rec.action ~= "delete" then
		return undo:entry(job)
	end

	local verb, n = redo and "redo" or "undo", #rec.paths
	if redo then
		local out, err = Command("/usr/bin/trash"):arg(rec.paths):stderr(Command.PIPED):output()
		if not out or not out.status.success then
			return notify(verb, tostring(out and out.stderr or err), "warn")
		end
	else
		local ok, err = restore(rec)
		if not ok then
			return notify(verb, err, "warn")
		end
	end

	shift(from, to, lines, undo.encode("delete", rec.paths, redo and os.time() or rec.time))
	notify(verb, string.format("%d item(s) %s", n, redo and "back in the Trash" or "restored"), "info")
	ya.emit("refresh", {})
end

return M
