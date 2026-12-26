--- @sync entry
--- H and L for duckdb.yazi: it does not check what is hovered, and would make
--- the preview of any other file jump to line 51.
local TABLES = { csv = true, tsv = true, parquet = true, xlsx = true, db = true, duckdb = true }

return {
	entry = function(_, job)
		local h = cx.active.current.hovered
		if h and not h.cha.is_dir and TABLES[(h.url.ext or ""):lower()] then
			ya.emit("plugin", { "duckdb", job.args[1] })
		end
	end,
}
