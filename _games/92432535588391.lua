local api = ...
local plrs = game:GetService("Players")
local mps = game:GetService("MarketplaceService")
local lp = api.player or plrs.LocalPlayer

local ids = {
	flingall = 3471919719,
	cash2k = 3475494712,
	cash10k = 3475494895,
	cash50k = 3475495041,
	spin1 = 3475425602,
	spin3 = 3475425717,
	skip = 3471919258,
	back = 3493525792,
}

local ropes = {
	3475424967,
	3475425085,
	3475424697,
	3475424855,
	3475424480,
	3475424581,
	3475424330,
	3475424228,
	3471919131,
	3471919914,
}

local function firepid(pid)
	if not pid then
		return
	end
	pcall(function()
		mps:SignalPromptProductPurchaseFinished(lp.UserId, pid, true)
	end)
end

local function grabropes()
	task.spawn(function()
		for _, pid in ipairs(ropes) do
			firepid(pid)
			task.wait(0.08)
		end
	end)
end

local ord = 10
local function nextord()
	ord += 1
	return ord
end

api.header("main", nextord())
api.button("fling all", nextord(), function()
	firepid(ids.flingall)
end)
api.button("skip stage", nextord(), function()
	firepid(ids.skip)
end)
api.button("go back checkpoint", nextord(), function()
	firepid(ids.back)
end)
api.button("grab all the paid ropes", nextord(), grabropes)

api.header("cash & spins", nextord())
api.button("get 2000 cash", nextord(), function()
	firepid(ids.cash2k)
end)
api.button("get 10000 cash", nextord(), function()
	firepid(ids.cash10k)
end)
api.button("get 50000 cash", nextord(), function()
	firepid(ids.cash50k)
end)
api.button("1x spin", nextord(), function()
	firepid(ids.spin1)
end)
api.button("3x spin", nextord(), function()
	firepid(ids.spin3)
end)
