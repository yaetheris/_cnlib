local api = ...
local plrs = game:GetService("Players")
local mps = game:GetService("MarketplaceService")
local rs = game:GetService("ReplicatedStorage")
local rns = game:GetService("RunService")
local lp = api.player or plrs.LocalPlayer

local curtarget = "all"
local autofarm = false
local farmth = nil
local reachon = false
local reachconn = nil
local reachinterval = 0.1
local toolparts = {}
local othercache = {}

local function disfeedback()
	local ps = lp:FindFirstChild("PlayerScripts") or lp:WaitForChild("PlayerScripts", 10)
	if not ps then
		return
	end
	for _, d in ipairs(ps:GetDescendants()) do
		if d:IsA("LocalScript") and d.Name == "PurchaseFeedback" then
			d.Enabled = false
		end
	end
	table.insert(api.connections, ps.DescendantAdded:Connect(function(d)
		if d:IsA("LocalScript") and d.Name == "PurchaseFeedback" then
			d.Enabled = false
		end
	end))
end
task.spawn(disfeedback)

local ids = {
	freeze = 3565105619,
	spin = 3565106941,
	shake = 3565106237,
	jumpscare = 3565103008,
	bunnyhop = 3565099890,
	fog = 3565101260,
	fling = 3565101014,
	fire = 3565105965,
	explode = 3565100707,
	kick = 3565103399,
	skip = 3565106774,
	explodeall = 3565100200,
	flingall = 3565100472,
	jumpscareall = 3565102855,
	freezeall = 3565101461,
	kickall = 3565103225,
}

local actions = {
	{key = "freeze", label = "freeze target"},
	{key = "spin", label = "spin target"},
	{key = "shake", label = "shake target"},
	{key = "jumpscare", label = "jumpscare target"},
	{key = "bunnyhop", label = "bunnyhop target"},
	{key = "fog", label = "set fog on target"},
	{key = "fling", label = "fling target"},
	{key = "fire", label = "set target on fire"},
	{key = "explode", label = "explode target"},
	{key = "kick", label = "kick target"},
}

local function setspec(name)
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	local trgui = pg and pg:FindFirstChild("Troll")
	local spec = trgui and (trgui:FindFirstChild("Spectate") or trgui:FindFirstChildWhichIsA("Frame"))
	local pval = spec and spec:FindFirstChild("Player")
	if pval and pval:IsA("StringValue") then
		pval.Value = name or ""
	end
end

local function firepid(pid)
	if not pid then
		return
	end
	pcall(function()
		mps:SignalPromptProductPurchaseFinished(lp.UserId, pid, true)
	end)
end

local function runact(key)
	local singleid = ids[key]
	if curtarget == "all" then
		local allid = ids[key .. "all"]
		if allid then
			setspec("")
			firepid(allid)
			return
		end
		if not singleid then
			return
		end
		for _, p in ipairs(plrs:GetPlayers()) do
			if p ~= lp then
				setspec(p.Name)
				firepid(singleid)
				task.wait(0.01)
			end
		end
		return
	end
	if not curtarget or not singleid then
		return
	end
	setspec(curtarget.Name)
	firepid(singleid)
end

local function getcoil()
	local r = rs:FindFirstChild("GetCoil") or rs:WaitForChild("GetCoil", 5)
	if r and r:IsA("RemoteEvent") then
		r:FireServer()
	end
end

local function nearval(a, b, tol)
	return math.abs(a - b) <= (tol or 0.02)
end

local function istargetpart(inst)
	if not inst:IsA("BasePart") then
		return false
	end
	local s = inst.Size
	local c = inst.Color
	local r = math.floor(c.R * 255 + 0.5)
	local g = math.floor(c.G * 255 + 0.5)
	local b = math.floor(c.B * 255 + 0.5)
	return nearval(s.X, 10.938) and nearval(s.Y, 1) and nearval(s.Z, 13.874) and r == 248 and g == 248 and b == 248 and nearval(inst.Transparency, 0.7)
end

local function delpath(root, segs, idx)
	if not root then
		return
	end
	local seg = segs[idx]
	if not seg then
		pcall(function()
			root:Destroy()
		end)
		return
	end
	if seg == "*" then
		for _, ch in ipairs(root:GetChildren()) do
			delpath(ch, segs, idx + 1)
		end
	else
		local ch = root:FindFirstChild(seg)
		if ch then
			delpath(ch, segs, idx + 1)
		end
	end
end

local function rembarriers()
	delpath(workspace, {"CodeDoor", "Door"}, 1)
	local fld = workspace:FindFirstChild("Folder")
	if fld then
		for _, mdl in ipairs(fld:GetChildren()) do
			if mdl:IsA("Model") and mdl.Name == "Model" then
				for _, d in ipairs(mdl:GetDescendants()) do
					if istargetpart(d) then
						pcall(function()
							d:Destroy()
						end)
					end
				end
			end
		end
	end
	delpath(workspace, {"Interactive", "GroupAccess", "Part"}, 1)
	delpath(workspace, {"Interactive", "TimedDoor"}, 1)
end

local function getwinpart()
	local inter = workspace:FindFirstChild("Interactive")
	local tp = inter and inter:FindFirstChild("TouchParts")
	local fin = tp and tp:FindFirstChild("Finish")
	if not fin then
		return nil
	end
	local part = fin:FindFirstChild("TouchPart")
	if part and part:IsA("BasePart") then
		return part
	end
	for _, d in ipairs(fin:GetDescendants()) do
		if d:IsA("BasePart") then
			return d
		end
	end
	return nil
end

local function setfarm(state)
	autofarm = state
	if not state then
		farmth = nil
		return
	end
	if farmth then
		return
	end
	farmth = task.spawn(function()
		local ang = 0
		while autofarm do
			local wp = getwinpart()
			local ch = lp.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			if wp and hrp then
				ang = (ang + 38) % 360
				local cf = wp.CFrame * CFrame.Angles(0, math.rad(ang), 0)
				pcall(function()
					ch:PivotTo(cf)
				end)
				if typeof(firetouchinterest) == "function" then
					pcall(firetouchinterest, hrp, wp, 0)
					pcall(firetouchinterest, hrp, wp, 1)
				end
			end
			task.wait(0.06)
		end
		farmth = nil
	end)
end

local function cachetool(tool)
	local parts = {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	toolparts[tool] = parts
end

local function hookcharacter(character)
	table.clear(toolparts)
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") then
			cachetool(item)
		end
	end
	table.insert(api.connections, character.ChildAdded:Connect(function(item)
		if item:IsA("Tool") then
			cachetool(item)
		end
	end))
	table.insert(api.connections, character.ChildRemoved:Connect(function(item)
		if item:IsA("Tool") then
			toolparts[item] = nil
		end
	end))
end

if lp.Character then
	hookcharacter(lp.Character)
end
table.insert(api.connections, lp.CharacterAdded:Connect(hookcharacter))

local function gettoolparts()
	local out = {}
	for _, parts in pairs(toolparts) do
		for _, part in ipairs(parts) do
			table.insert(out, part)
		end
	end
	return out
end

local function cacheplayerparts(p)
	local character = p.Character
	if not character then
		othercache[p] = nil
		return
	end
	local parts = {}
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	othercache[p] = parts
end

local function hookplayer(p)
	if p == lp then
		return
	end
	cacheplayerparts(p)
	table.insert(api.connections, p.CharacterAdded:Connect(function()
		task.wait(0.5)
		cacheplayerparts(p)
	end))
end

for _, p in ipairs(plrs:GetPlayers()) do
	hookplayer(p)
end
table.insert(api.connections, plrs.PlayerAdded:Connect(hookplayer))
table.insert(api.connections, plrs.PlayerRemoving:Connect(function(p)
	othercache[p] = nil
end))

local function touchall(parts)
	if typeof(firetouchinterest) ~= "function" then
		return
	end
	for _, bodyparts in pairs(othercache) do
		for _, bp in ipairs(bodyparts) do
			if bp.Parent then
				for _, tp in ipairs(parts) do
					if tp.Parent then
						pcall(firetouchinterest, tp, bp, 0)
						pcall(firetouchinterest, tp, bp, 1)
					end
				end
			end
		end
	end
end

local function setreach(state)
	reachon = state
	if reachconn then
		reachconn:Disconnect()
		reachconn = nil
	end
	if state then
		local timer = 0
		reachconn = rns.Heartbeat:Connect(function(delta)
			if not reachon then
				return
			end
			timer = timer + delta
			if timer < reachinterval then
				return
			end
			timer = 0
			local parts = gettoolparts()
			if #parts > 0 then
				touchall(parts)
			end
		end)
		table.insert(api.connections, reachconn)
	end
end

local ord = 10
local function nextord()
	ord += 1
	return ord
end

api.header("main", nextord())
api.button("get fusion coil", nextord(), getcoil)
api.button("remove all barriers/doors", nextord(), rembarriers)
api.button("skip to the end", nextord(), function()
	firepid(ids.skip)
end)
api.toggle("auto farm", nextord(), false, setfarm)
api.toggle("long touch reach", nextord(), false, setreach)

api.header("troll target", nextord())
local tweenservice = api.tween
local create = api.create
local paint = api.paint
local roundable = api.roundable
local accent = api.accent

local function makeplayercontainer(order, height)
	local container = create("Frame", {
		Name = "player_container",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		LayoutOrder = order,
	}, api.parent)
	roundable(container, 8)

	local line = create("Frame", {Name = "line", Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0}, container)
	paint(line, "BackgroundColor3", "primary", 0)
	accent(line, 0)

	local scroll = create("ScrollingFrame", {
		Name = "scroll",
		Size = UDim2.new(1, -16, 1, -8),
		Position = UDim2.fromOffset(12, 4),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, container)
	paint(scroll, "ScrollBarImageColor3", "primary", 0)

	create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)

	local items = {}
	local selected

	local function refresh()
		for key, item in pairs(items) do
			local ison = tostring(key) == tostring(selected)
			tweenservice:Create(item.stroke, TweenInfo.new(0.15), {Transparency = ison and 0 or 0.85}):Play()
			tweenservice:Create(item.button, TweenInfo.new(0.15), {BackgroundTransparency = ison and 0.3 or 0.6}):Play()
		end
	end

	local function additem(key, label, itemorder, onselect)
		local button = create("TextButton", {
			Name = tostring(key),
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(230, 230, 236),
			Text = label,
			LayoutOrder = itemorder,
		}, scroll)
		roundable(button, 6)
		create("UIPadding", {PaddingLeft = UDim.new(0, 10)}, button)

		local stroke = create("UIStroke", {
			Thickness = 1,
			Transparency = 0.85,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, button)
		paint(stroke, "Color", "primary", 0.2)

		items[key] = {button = button, stroke = stroke}

		button.MouseButton1Click:Connect(function()
			selected = key
			refresh()
			onselect(key)
		end)
	end

	local function clear()
		for key, item in pairs(items) do
			item.button:Destroy()
			items[key] = nil
		end
	end

	local function select(key)
		selected = key
		refresh()
	end

	return {additem = additem, clear = clear, select = select}
end

local tstatus = api.button("target: all", nextord(), function()
end)

local playercontainer = makeplayercontainer(nextord(), 96)

local function settarget(val, tag)
	curtarget = val
	tstatus.Text = "target: " .. tag
	playercontainer.select(val)
end

local function rebuildpbox()
	playercontainer.clear()

	playercontainer.additem("all", "all", 0, function()
		settarget("all", "all")
	end)

	for index, p in ipairs(plrs:GetPlayers()) do
		if p ~= lp then
			playercontainer.additem(p, p.Name, index, function()
				settarget(p, p.Name)
			end)
		end
	end

	if curtarget ~= "all" and (typeof(curtarget) ~= "Instance" or not curtarget.Parent) then
		settarget("all", "all")
	else
		settarget(curtarget, curtarget == "all" and "all" or curtarget.Name)
	end
end

rebuildpbox()
table.insert(api.connections, plrs.PlayerAdded:Connect(rebuildpbox))
table.insert(api.connections, plrs.PlayerRemoving:Connect(rebuildpbox))

api.header("troll actions", nextord())
for _, act in ipairs(actions) do
	api.button(act.label, nextord(), function()
		runact(act.key)
	end)
end
