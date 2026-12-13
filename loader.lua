local g = getgenv and getgenv() or _G
local url = "https://raw.githubusercontent.com/yaetheris/_cnlib/main/maincn.lua"
local cache = "crimson_lib_src.lua"

local ok, src = pcall(function()
	return game:HttpGet(url, true)
end)

if not ok or type(src) ~= "string" or #src < 50 then
	if isfile and readfile and isfile(cache) then
		local rok, data = pcall(readfile, cache)
		if rok and type(data) == "string" and #data >= 50 then
			src = data
		end
	end
end

if type(src) == "string" and #src >= 50 then
	g.cl_src = src
	if writefile then
		pcall(writefile, cache, src)
	end
	local fn, err = loadstring(src)
	if fn then
		task.spawn(fn)
	else
		warn("[crimson lib] compile error: " .. tostring(err))
	end
else
	warn("[crimson lib] failed to fetch main script")
end
