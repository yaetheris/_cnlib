local api = ...
local players = game:GetService("Players")
local replicatedstorage = game:GetService("ReplicatedStorage")
local runservice = game:GetService("RunService")
local userinputservice = game:GetService("UserInputService")
local workspace = game:GetService("Workspace")
local tweenservice = game:GetService("TweenService")
local debris = game:GetService("Debris")
local ver = "1"

local localplayer = api.player or players.LocalPlayer
local controls = {}
local espobjects = {}
local activeobjects = {}
local selectedtarget = nil
local selectedlot = 1
local selectedfirecolor = "White"
local selecteddupeitem = "Equipped Tool"
local dupeamount = 25
local selectedprop = "Blocks"
local selectedmusic = 1843559048
local orbitangle = 0
local orbitradius = 6
local orbitspeed = 4

local function safefn(fn, fb)
	if type(fn) == "function" then
		return fn
	end
	return fb
end

local function mk(cls, props, parent)
	local inst = Instance.new(cls)
	if props then
		for k, v in pairs(props) do
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local create = safefn(api.create, mk)
local paint = safefn(api.paint, function() end)
local roundable = safefn(api.roundable, function(inst, rad)
	if inst then
		mk("UICorner", { CornerRadius = UDim.new(0, rad or 8) }, inst)
	end
end)
local accent = safefn(api.accent, function() end)
local tween = (type(api.tween) == "table" and api.tween) or tweenservice

local function trackconn(conn)
	if conn and api.connections then
		table.insert(api.connections, conn)
	end
	return conn
end

local function getcolors()
	if type(api.getcolors) == "function" then
		local ok, p, s = pcall(api.getcolors)
		if ok then
			return p or Color3.fromRGB(220, 45, 75), s or Color3.fromRGB(140, 25, 45)
		end
	end
	return Color3.fromRGB(220, 45, 75), Color3.fromRGB(140, 25, 45)
end

local remotes = setmetatable({}, {
	__index = function(t, k)
		local re = replicatedstorage:FindFirstChild("RE") or replicatedstorage:WaitForChild("RE", 2)
		if not re then
			return nil
		end
		local map = {
			tool = "1Too1l",
			cleartools = "1Clea1rTool1s",
			babyfollow = "1Bab1yFollo1w",
			car = "1Ca1r",
			playershouse = "1Player1sHous1e",
			playertrigger = "1Playe1rTrigge1rEven1t",
			props = "Props",
		}
		local r = re:FindFirstChild(map[k] or k)
		if r then
			rawset(t, k, r)
		end
		return r
	end,
})

local secretwaypoints = {
	["Secret Beach"] = Vector3.new(-279.0, 22.0, 1116.0),
	["Secret Underground"] = Vector3.new(505.0, -75.0, 143.0),
	["Secret Location 1"] = Vector3.new(223.2, -37.6, -153.5),
	["Secret 2 (Mansion)"] = Vector3.new(-350.3, 45.4, -123.7),
	["Secret 3 (Police Station)"] = Vector3.new(-151.8, 22.6, 7.8),
	["Secret Room (Workshop)"] = Vector3.new(0.0, 4.0, -495.0),
	["Secret Bunker"] = Vector3.new(-343.0, 4.0, -613.0),
	["Limbo Platform"] = Vector3.new(18.0, -28.8, -61.8),
	["X-Ray Room"] = Vector3.new(-349.0, 4.4, 98.0),
	["Inside X-Ray"] = Vector3.new(-57.2, -11.8, 109.7),
	["Under Boat"] = Vector3.new(-108.2, 0.3, 873.8),
	["Under Spawn"] = Vector3.new(-26.0, -8.5, 14.0),
}

local townwaypoints = {
	["Spawn / Plaza"] = Vector3.new(-33.0, 4.0, -30.0),
	["Police Station"] = Vector3.new(-150.0, 4.0, 30.0),
	["Hospital"] = Vector3.new(-290.0, 4.0, 50.0),
	["Bank"] = Vector3.new(-14.0, 4.0, 175.0),
	["School"] = Vector3.new(-260.0, 4.0, 260.0),
	["Airport"] = Vector3.new(380.0, 4.0, -200.0),
	["Gas Station"] = Vector3.new(-20.0, 4.0, -320.0),
	["Arcade"] = Vector3.new(160.0, 4.0, -80.0),
	["Cemetery"] = Vector3.new(110.0, 4.0, 380.0),
	["Fire Station"] = Vector3.new(140.0, 4.0, 110.0),
	["Daycare"] = Vector3.new(170.0, 4.0, 230.0),
	["Motel"] = Vector3.new(-180.0, 4.0, -140.0),
}

local flamepalettes = {
	White = { Color = Color3.fromRGB(255, 255, 255), Secondary = Color3.fromRGB(180, 180, 180) },
	Orange = { Color = Color3.fromRGB(255, 120, 20), Secondary = Color3.fromRGB(200, 50, 0) },
	Green = { Color = Color3.fromRGB(40, 255, 60), Secondary = Color3.fromRGB(0, 160, 20) },
	Blue = { Color = Color3.fromRGB(20, 160, 255), Secondary = Color3.fromRGB(0, 70, 200) },
	Purple = { Color = Color3.fromRGB(190, 50, 255), Secondary = Color3.fromRGB(110, 0, 160) },
	Dark = { Color = Color3.fromRGB(20, 20, 20), Secondary = Color3.fromRGB(5, 5, 5) },
}

local audiotracks = {
	["Drift Phonk"] = 1843559048,
	["Hardstyle Bass"] = 1837135064,
	["Midnight Drive"] = 1843404009,
	["Chill Echoes"] = 1843493489,
	["Vibe Beat"] = 1843423456,
	["Cyber City"] = 1842884920,
}

local allgametools = {
	"AA-12", "AUG", "AmberStaff", "Apple", "AppleGreen", "Axe", "BabyBottle", "BabyBoy",
	"BabyGirl", "BabyHippo", "BabyMonkey", "BabyRattle", "Balloon", "Banana", "Baseball",
	"Basketball", "Baton", "Beaker", "Binocks", "Bloxaide", "BlueRaptorSoftToy", "Bomb",
	"Book", "Boombox", "BottledWater", "Bouquet", "Bow", "Box", "BoxOfChocolates",
	"BreakfestPlate1", "BrushAndPalette", "Bucket", "BurgerTray", "Burrito", "CakePink",
	"Camcorder", "Candle", "CandyBasket", "Cannon", "CarryOn", "CatWand", "Chainsaw", "ChainSaw",
	"ChineseTray", "ChipsGreen", "ChipsRed", "ChocolateBar", "ClapperBoard", "CleaningTrolley",
	"ClipBoard", "Coke", "Cones", "CookieChip", "CottonCandyPurple", "CreditCardBoy",
	"CreditCardGirl", "Crutches", "Cuffs", "Cupcake", "DSLR Camera", "DessertTray",
	"DinnerPlate1", "DinnerPlate2", "DinnerPlate3", "Donut", "DrumSticks", "DuffelBag",
	"ElectricGuitar", "EmergencyButton", "Envelope", "FireExtinguisher", "FireX",
	"FireworksBasket", "FishingRod", "Flashlight", "FlowerPot", "FoamFinger", "FoodCart",
	"FoodTray", "Football", "FrapMint", "FrapStrawberry", "GiftBag", "GlendaWand",
	"GlowingBatons", "GoldBar", "GrapplingHook", "Guda", "Guitar", "Hamburger", "Hammer",
	"Hershey", "HorseBrush", "HotDog", "Icecream", "KeyFab", "Knife", "Ladder",
	"Laptop", "LaserGun", "LaundryBasket", "Letter", "Lollipop", "LunchPlate1",
	"MagnifyingGlass", "MarshmallowStick", "MedicalBag", "MedicalGloves", "Microphone",
	"Milk", "Mocha", "MoneyBag", "Mop", "MuffinBlueBerry", "Mug", "NailGun", "Newspaper",
	"PaintBrush", "PaintRoller", "Pancakes", "PaperBag", "Parachute", "PetFoodBowl",
	"Pizza", "PizzaBox", "Popcorn", "Popsicle", "Present", "Pretzel", "PrisonTray",
	"PropMaker", "RadarGun", "Rake", "Reeses", "Ribbon", "Roses", "Sandwich", "Saucepan",
	"SchoolBag", "Scissors", "Scrubs", "Shield", "ShotPBlue", "Shovel", "Sign", "Skateboard",
	"SleepingBag", "SmokeGrenade", "Snowball", "SnowballCannon", "Snowboard", "SoccerBall",
	"Spatula", "Stethoscope", "StopSign", "Stretcher", "Suitcase", "Syringe", "Taco",
	"TakeOut", "TakeOutHappyBurger", "TakeOutPizza", "TapeMeasure", "Taser", "Tea",
	"TeddyBear", "TennisRacket", "Thermos", "Ticket", "Toast", "ToolBox", "Toothbrush",
	"Torch", "Towel", "ToyCar", "TrashBag", "Umbrella", "UraniumRod", "Vacuum", "Vase",
	"Wagon", "WalkieTalkie", "WaterBottle", "WaterGun", "WateringCan", "Weights",
	"Wheelchair", "Whip", "Winchester", "WineGlass", "Wrench", "YummyBread",
}

local secrettools = {
	["ChainSaw"] = "ChainSaw",
	["Money Gun"] = "MoneyGun",
	["Cannon"] = "Cannon",
	["Nuclear Barrel"] = "NuclearBarrel",
	["Snow Cannon"] = "SnowballCannon",
	["Crystals"] = "Crystals",
	["Super Cannon"] = "SuperCannon",
	["Money Bag"] = "DuffleBagMoney",
}

local presetstyles = {
	["Midnight Enforcer"] = { Shirt = 10185794567, Pants = 10185802213 },
	["Cyber Soldier"] = { Shirt = 8295628172, Pants = 8295632194 },
	["Gold Luxury"] = { Shirt = 6982405781, Pants = 6982408922 },
}

local toggles = {}
local antishit = false
local freecamconn = nil
local carflyconn = nil
local carboostconn = nil
local autorightconn = nil
local orbitconn = nil
local clicktpconn = nil
local bypassconn = nil
local chamsconn = nil
local espaddedconn = nil
local trailrunning = false
local chromarunning = false

local function getchar(p)
	local pl = p or localplayer
	return pl and pl.Character
end

local function gethrp(p)
	local ch = getchar(p)
	return ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso"))
end

local function gethum(p)
	local ch = getchar(p)
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function resetvel(part)
	if part and part:IsA("BasePart") then
		part.AssemblyLinearVelocity = Vector3.zero
		part.AssemblyAngularVelocity = Vector3.zero
	end
end

local function tp(cf)
	local hrp = gethrp()
	if not hrp then
		return
	end
	hrp.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	resetvel(hrp)
end

local function givetool(name, count)
	if not remotes.tool then
		return
	end
	for _ = 1, (count or 1) do
		task.spawn(function()
			pcall(function()
				remotes.tool:InvokeServer("PickingTools", name)
			end)
		end)
	end
end

local function getlocalcar()
	local hum = gethum()
	local seat = hum and hum.SeatPart
	if seat and seat:IsA("VehicleSeat") then
		return seat:FindFirstAncestorOfClass("Model") or seat.Parent, seat
	end
	local vf = workspace:FindFirstChild("Vehicles")
	if vf and hum then
		for _, car in ipairs(vf:GetChildren()) do
			local s = car:FindFirstChildWhichIsA("VehicleSeat", true)
			if s and s.Occupant == hum then
				return car, s
			end
		end
	end
	return nil, nil
end

local function getallvehicles()
	local list = {}
	local vf = workspace:FindFirstChild("Vehicles")
	if vf then
		for _, v in ipairs(vf:GetChildren()) do
			if v:IsA("Model") then
				table.insert(list, v)
			end
		end
	end
	for _, v in ipairs(workspace:GetChildren()) do
		if v:IsA("Model") and (v:FindFirstChildWhichIsA("VehicleSeat") or v.Name:lower():find("car")) and not table.find(list, v) then
			table.insert(list, v)
		end
	end
	return list
end

local function clearlist(tbl)
	for i = #tbl, 1, -1 do
		local obj = tbl[i]
		if obj then
			pcall(function()
				obj:Destroy()
			end)
		end
		tbl[i] = nil
	end
end

local function createchams(p)
	if p == localplayer or not p.Character then
		return
	end
	local primary, secondary = getcolors()
	local hl = mk("Highlight", {
		Name = "Crimson_BHChams",
		Adornee = p.Character,
		FillColor = primary,
		OutlineColor = secondary,
		FillTransparency = 0.4,
		OutlineTransparency = 0.1,
	}, p.Character)
	table.insert(espobjects, hl)
end

local function createbillboard(p)
	if p == localplayer or not p.Character then
		return
	end
	local head = p.Character:FindFirstChild("Head")
	if not head or head:FindFirstChild("Crimson_BHESP") then
		return
	end
	local primary = getcolors()
	local bb = mk("BillboardGui", {
		Name = "Crimson_BHESP",
		Adornee = head,
		Size = UDim2.new(0, 160, 0, 40),
		StudsOffset = Vector3.new(0, 2.5, 0),
		AlwaysOnTop = true,
	}, head)
	mk("TextLabel", {
		Size = UDim2.new(1, 0, 0.5, 0),
		BackgroundTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.2,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		Text = p.Name,
	}, bb)
	local distlbl = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0.5, 0),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundTransparency = 1,
		TextColor3 = primary,
		TextStrokeTransparency = 0.2,
		TextSize = 11,
		Font = Enum.Font.Gotham,
		Text = "",
	}, bb)
	table.insert(espobjects, bb)
	task.spawn(function()
		while bb and bb.Parent do
			local myhrp = gethrp()
			local thrp = gethrp(p)
			local thum = gethum(p)
			if myhrp and thrp then
				local d = math.floor((myhrp.Position - thrp.Position).Magnitude)
				local hp = thum and math.floor((thum.Health / math.max(thum.MaxHealth, 1)) * 100) or 100
				distlbl.Text = string.format("%d studs | HP %d%%", d, hp)
			end
			task.wait(0.25)
		end
	end)
end

local function clearcategoryesp(cls)
	for i = #espobjects, 1, -1 do
		local obj = espobjects[i]
		if obj and obj:IsA(cls) then
			pcall(function()
				obj:Destroy()
			end)
			table.remove(espobjects, i)
		end
	end
end

local function playmusic(id)
	local hrp = gethrp()
	local num = tonumber(tostring(id or ""):match("%d+"))
	if not hrp or not num or num == 0 then
		return
	end
	local snd = hrp:FindFirstChild("Crimson_BHMusic") or mk("Sound", {
		Name = "Crimson_BHMusic",
		Looped = true,
		Volume = 2,
	}, hrp)
	snd.SoundId = "rbxassetid://" .. num
	snd:Play()
end

local function stopmusic()
	local hrp = gethrp()
	local snd = hrp and hrp:FindFirstChild("Crimson_BHMusic")
	if snd then
		snd:Stop()
		snd:Destroy()
	end
end

local ord = 10
local function nextord()
	ord += 1
	return ord
end

local function makeselector(h)
	local container = create("Frame", {
		Name = "selector_container",
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		LayoutOrder = nextord(),
	}, api.parent)
	roundable(container, 8)

	local line = create("Frame", { Name = "line", Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0 }, container)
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
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

	local items = {}
	local selected

	local function refresh()
		for k, item in pairs(items) do
			local on = tostring(k) == tostring(selected)
			tween:Create(item.stroke, TweenInfo.new(0.15), { Transparency = on and 0 or 0.85 }):Play()
			tween:Create(item.button, TweenInfo.new(0.15), { BackgroundTransparency = on and 0.3 or 0.6 }):Play()
		end
	end

	local function additem(k, lbl, o, fn)
		local btn = create("TextButton", {
			Name = tostring(k),
			Size = UDim2.new(1, 0, 0, 26),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextColor3 = Color3.fromRGB(230, 230, 236),
			Text = lbl,
			LayoutOrder = o,
		}, scroll)
		roundable(btn, 6)
		create("UIPadding", { PaddingLeft = UDim.new(0, 10) }, btn)
		local stroke = create("UIStroke", {
			Thickness = 1,
			Transparency = 0.85,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, btn)
		paint(stroke, "Color", "primary", 0.2)
		items[k] = { button = btn, stroke = stroke }
		btn.MouseButton1Click:Connect(function()
			selected = k
			refresh()
			if fn then
				fn(k)
			end
		end)
	end

	local function clear()
		for k, item in pairs(items) do
			item.button:Destroy()
			items[k] = nil
		end
	end

	local function select(k)
		selected = k
		refresh()
	end

	return { additem = additem, clear = clear, select = select }
end

local function makecycle(prefix, opts, def, fn)
	local idx = table.find(opts, def) or 1
	local btn
	btn = api.button(prefix .. ": " .. tostring(opts[idx]), nextord(), function()
		idx = (idx % #opts) + 1
		local v = opts[idx]
		btn.Text = prefix .. ": " .. tostring(v)
		if fn then
			fn(v)
		end
	end)
	return btn
end

api.header("player utilities", nextord())

controls.antishit = api.toggle("anti-seat", nextord(), false, function(s)
	antishit = s
	local hum = gethum()
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Seated, not s)
	end
end)

trackconn(localplayer.CharacterAdded:Connect(function(ch)
	task.wait(0.2)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum and antishit then
		hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	end
end))

controls.clicktp = api.toggle("click tp (ctrl + click)", nextord(), false, function(s)
	toggles.clicktp = s
	if clicktpconn then
		clicktpconn:Disconnect()
		clicktpconn = nil
	end
	if s then
		clicktpconn = trackconn(userinputservice.InputBegan:Connect(function(input, gpe)
			if gpe then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 and userinputservice:IsKeyDown(Enum.KeyCode.LeftControl) then
				local mouse = localplayer:GetMouse()
				if mouse and mouse.Hit then
					tp(mouse.Hit.Position + Vector3.new(0, 3, 0))
				end
			end
		end))
	end
end)

controls.freecam = api.toggle("freecam", nextord(), false, function(s)
	toggles.freecam = s
	local hrp = gethrp()
	local cam = workspace.CurrentCamera
	if freecamconn then
		freecamconn:Disconnect()
		freecamconn = nil
	end
	if s and hrp and cam then
		hrp.Anchored = true
		cam.CameraType = Enum.CameraType.Scriptable
		freecamconn = trackconn(runservice.RenderStepped:Connect(function()
			if not toggles.freecam then
				return
			end
			local move = Vector3.zero
			if userinputservice:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.E) then move += Vector3.new(0, 1, 0) end
			if userinputservice:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.new(0, 1, 0) end
			cam.CFrame = cam.CFrame + (move * 1.5)
		end))
	else
		if hrp then
			hrp.Anchored = false
		end
		if cam then
			cam.CameraType = Enum.CameraType.Custom
		end
	end
end)

api.header("secret locations", nextord())
local secretnames = {}
for n in pairs(secretwaypoints) do table.insert(secretnames, n) end
table.sort(secretnames)
local cursecret = secretnames[1]
makecycle("secret spot", secretnames, cursecret, function(v) cursecret = v end)
api.button("teleport secret spot", nextord(), function()
	if secretwaypoints[cursecret] then
		tp(secretwaypoints[cursecret])
	end
end)

api.header("town locations", nextord())
local townnames = {}
for n in pairs(townwaypoints) do table.insert(townnames, n) end
table.sort(townnames)
local curtown = townnames[1]
makecycle("town spot", townnames, curtown, function(v) curtown = v end)
api.button("teleport town spot", nextord(), function()
	if townwaypoints[curtown] then
		tp(townwaypoints[curtown])
	end
end)

api.header("items & dupe", nextord())
controls.dupeamount = api.slider("dupe amount", nextord(), 1, 100, dupeamount, 1, "%d", function(v)
	dupeamount = v
end)

local dupelist = { "Equipped Tool", "ChainSaw", "MoneyGun", "Cannon", "NuclearBarrel", "Crystals", "SnowballCannon", "SuperCannon", "DuffleBagMoney" }
makecycle("dupe item", dupelist, selecteddupeitem, function(v) selecteddupeitem = v end)

api.button("duplicate selected item", nextord(), function()
	local name = selecteddupeitem
	if name == "Equipped Tool" then
		local ch = getchar()
		local bp = localplayer:FindFirstChild("Backpack")
		local tool = (ch and ch:FindFirstChildOfClass("Tool")) or (bp and bp:FindFirstChildOfClass("Tool"))
		if not tool then
			return
		end
		name = tool.Name
	end
	givetool(name, dupeamount)
end)

api.button("duplicate all backpack items", nextord(), function()
	local seen = {}
	for _, container in ipairs({ getchar(), localplayer:FindFirstChild("Backpack") }) do
		if container then
			for _, t in ipairs(container:GetChildren()) do
				if t:IsA("Tool") and not seen[t.Name] then
					seen[t.Name] = true
					givetool(t.Name, math.min(dupeamount, 25))
				end
			end
		end
	end
end)

api.button("get all items", nextord(), function()
	local bp = localplayer:FindFirstChild("Backpack")
	local ch = getchar()
	for _, n in ipairs(allgametools) do
		local hastool = (bp and bp:FindFirstChild(n)) or (ch and ch:FindFirstChild(n))
		if not hastool then
			givetool(n, 1)
		end
	end
end)

for title, n in pairs(secrettools) do
	api.button("get " .. title:lower(), nextord(), function()
		givetool(n, 1)
	end)
end

api.button("equip all tools", nextord(), function()
	local hum = gethum()
	local bp = localplayer:FindFirstChild("Backpack")
	if hum and bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				hum:EquipTool(t)
			end
		end
	end
end)

api.button("drop all items", nextord(), function()
	local hrp = gethrp()
	local bp = localplayer:FindFirstChild("Backpack")
	if not hrp or not bp then
		return
	end
	for _, t in ipairs(bp:GetChildren()) do
		if t:IsA("Tool") then
			t.Parent = workspace
			local h = t:FindFirstChild("Handle")
			if h then
				h.CFrame = hrp.CFrame * CFrame.new(math.random(-4, 4), 2, math.random(-4, 4))
			end
		end
	end
end)

api.button("clear inventory", nextord(), function()
	if remotes.cleartools then
		pcall(function() remotes.cleartools:FireServer() end)
	end
	local bp = localplayer:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				t:Destroy()
			end
		end
	end
end)

makecycle("trail prop", { "Blocks", "Fire", "Bunkers", "Snowman", "Trampoline", "Horses", "Dogs", "Blue Lights" }, selectedprop, function(v)
	selectedprop = v
end)

controls.proptrail = api.toggle("prop trail", nextord(), false, function(s)
	trailrunning = s
	if s then
		task.spawn(function()
			while trailrunning do
				local hrp = gethrp()
				if hrp then
					local p = mk("Part", {
						Size = Vector3.new(2, 2, 2),
						Position = hrp.Position - (hrp.CFrame.LookVector * 4),
						Anchored = true,
						CanCollide = false,
						Material = Enum.Material.Neon,
						Color = Color3.fromHSV((tick() % 4) / 4, 1, 1),
					}, workspace)
					debris:AddItem(p, 3)
				end
				task.wait(0.12)
			end
		end)
	end
end)

api.header("vehicles", nextord())

controls.carspeed = api.slider("car speed", nextord(), 10, 300, 45, 1, "%d", function(v)
	local _, seat = getlocalcar()
	if seat then
		seat.MaxSpeed = v
	end
end)

controls.carboost = api.toggle("car boost", nextord(), false, function(s)
	toggles.carboost = s
	if carboostconn then
		carboostconn:Disconnect()
		carboostconn = nil
	end
	if s then
		carboostconn = trackconn(runservice.Heartbeat:Connect(function()
			if not toggles.carboost then
				return
			end
			local car, seat = getlocalcar()
			if seat and seat.Throttle ~= 0 then
				seat.Torque = 999999
				local fwd = seat.CFrame.LookVector * (seat.Throttle * 1.5)
				local root = car.PrimaryPart or seat
				root.AssemblyLinearVelocity = Vector3.new(fwd.X * 85, root.AssemblyLinearVelocity.Y, fwd.Z * 85)
			end
		end))
	end
end)

controls.carfly = api.toggle("car fly", nextord(), false, function(s)
	toggles.carfly = s
	if carflyconn then
		carflyconn:Disconnect()
		carflyconn = nil
	end
	local car, seat = getlocalcar()
	local root = car and (car.PrimaryPart or seat)
	if not root then
		return
	end
	if s then
		local bv = mk("BodyVelocity", { Name = "Crimson_CarFlyBV", MaxForce = Vector3.new(9e5, 9e5, 9e5), Velocity = Vector3.zero }, root)
		local bg = mk("BodyGyro", { Name = "Crimson_CarFlyBG", MaxTorque = Vector3.new(9e5, 9e5, 9e5), CFrame = root.CFrame }, root)
		carflyconn = trackconn(runservice.RenderStepped:Connect(function()
			if not toggles.carfly or not root.Parent then
				return
			end
			local cam = workspace.CurrentCamera
			if not cam then
				return
			end
			bg.CFrame = cam.CFrame
			local dir = Vector3.zero
			if userinputservice:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
			if userinputservice:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
			if userinputservice:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
			bv.Velocity = dir * 75
		end))
	else
		for _, n in ipairs({ "Crimson_CarFlyBV", "Crimson_CarFlyBG" }) do
			local inst = root:FindFirstChild(n)
			if inst then
				inst:Destroy()
			end
		end
	end
end)

controls.autounflip = api.toggle("auto unflip", nextord(), false, function(s)
	toggles.autounflip = s
	if autorightconn then
		autorightconn:Disconnect()
		autorightconn = nil
	end
	if s then
		autorightconn = trackconn(runservice.Heartbeat:Connect(function()
			if not toggles.autounflip then
				return
			end
			local car, seat = getlocalcar()
			local root = car and (car.PrimaryPart or seat)
			if root and root.CFrame.UpVector.Y < 0.2 then
				root.CFrame = CFrame.new(root.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.rad(root.Orientation.Y), 0)
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end))
	end
end)

api.button("hazard lights", nextord(), function()
	if remotes.car then
		pcall(function() remotes.car:FireServer("HazardLights") end)
	end
end)

api.button("headlights", nextord(), function()
	if remotes.car then
		pcall(function() remotes.car:FireServer("Headlights") end)
	end
end)

controls.chromacar = api.toggle("rainbow car color", nextord(), false, function(s)
	chromarunning = s
	if s then
		task.spawn(function()
			local hue = 0
			while chromarunning do
				hue = (hue + 0.03) % 1
				if remotes.car then
					pcall(function() remotes.car:FireServer("CarColor", Color3.fromHSV(hue, 1, 1)) end)
				end
				task.wait(0.2)
			end
		end)
	end
end)

api.button("teleport all cars to me", nextord(), function()
	local hrp = gethrp()
	if not hrp then
		return
	end
	for _, m in ipairs(getallvehicles()) do
		local root = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
		if root then
			pcall(function() m:PivotTo(hrp.CFrame * CFrame.new(math.random(-15, 15), 3, math.random(-15, 15))) end)
		end
	end
end)

api.button("teleport all horses to me", nextord(), function()
	local hrp = gethrp()
	if not hrp then
		return
	end
	for _, v in ipairs(workspace:GetChildren()) do
		if v:IsA("Model") and v.Name:lower():find("horse") then
			pcall(function() v:PivotTo(hrp.CFrame * CFrame.new(math.random(-10, 10), 2, math.random(-10, 10))) end)
		end
	end
end)

api.button("fling all cars", nextord(), function()
	for _, m in ipairs(getallvehicles()) do
		local root = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
		if root and not root.Anchored then
			root.AssemblyLinearVelocity = Vector3.new(math.random(-300, 300), 400, math.random(-300, 300))
			root.AssemblyAngularVelocity = Vector3.new(300, 300, 300)
		end
	end
end)

api.header("target & troll", nextord())
local targetstatus = api.button("target: none", nextord(), function() end)
local targetlist = makeselector(96)

local function rebuildtargets()
	targetlist.clear()
	targetlist.additem("none", "none", 0, function()
		selectedtarget = nil
		targetstatus.Text = "target: none"
	end)
	for i, p in ipairs(players:GetPlayers()) do
		if p ~= localplayer then
			targetlist.additem(p, p.Name, i, function()
				selectedtarget = p
				targetstatus.Text = "target: " .. p.Name
			end)
		end
	end
	if selectedtarget and selectedtarget.Parent then
		targetlist.select(selectedtarget)
		targetstatus.Text = "target: " .. selectedtarget.Name
	else
		selectedtarget = nil
		targetlist.select("none")
		targetstatus.Text = "target: none"
	end
end

rebuildtargets()
trackconn(players.PlayerAdded:Connect(rebuildtargets))
trackconn(players.PlayerRemoving:Connect(function(p)
	if selectedtarget == p then
		selectedtarget = nil
	end
	rebuildtargets()
end))

api.button("goto target", nextord(), function()
	local thrp = selectedtarget and gethrp(selectedtarget)
	if thrp then
		tp(thrp.CFrame * CFrame.new(0, 0, 3))
	end
end)

controls.spectate = api.toggle("spectate target", nextord(), false, function(s)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if s and selectedtarget then
		local thum = gethum(selectedtarget)
		if thum then
			cam.CameraSubject = thum
		end
	else
		local hum = gethum()
		if hum then
			cam.CameraSubject = hum
		end
	end
end)

controls.orbitradius = api.slider("orbit radius", nextord(), 3, 30, orbitradius, 1, "%d", function(v) orbitradius = v end)
controls.orbitspeed = api.slider("orbit speed", nextord(), 1, 15, orbitspeed, 1, "%d", function(v) orbitspeed = v end)

controls.orbit = api.toggle("orbit target", nextord(), false, function(s)
	toggles.orbit = s
	if orbitconn then
		orbitconn:Disconnect()
		orbitconn = nil
	end
	if s then
		orbitconn = trackconn(runservice.RenderStepped:Connect(function(dt)
			if not toggles.orbit or not selectedtarget then
				return
			end
			local thrp = gethrp(selectedtarget)
			local myhrp = gethrp()
			if thrp and myhrp then
				orbitangle = (orbitangle + dt * orbitspeed) % (math.pi * 2)
				local off = Vector3.new(math.cos(orbitangle) * orbitradius, 1, math.sin(orbitangle) * orbitradius)
				myhrp.CFrame = CFrame.new(thrp.Position + off, thrp.Position)
			end
		end))
	end
end)

api.button("bring by couch", nextord(), function()
	local thrp = selectedtarget and gethrp(selectedtarget)
	local myhrp = gethrp()
	if thrp and myhrp and remotes.props then
		pcall(function() remotes.props:FireServer("Couch", thrp.CFrame * CFrame.new(0, -1, 0)) end)
		task.wait(0.3)
		pcall(function() remotes.props:FireServer("Couch", myhrp.CFrame * CFrame.new(0, 0, -4)) end)
	end
end)

api.button("void by couch", nextord(), function()
	local thrp = selectedtarget and gethrp(selectedtarget)
	if thrp and remotes.props then
		pcall(function() remotes.props:FireServer("Couch", thrp.CFrame * CFrame.new(0, -1, 0)) end)
		task.wait(0.3)
		pcall(function() remotes.props:FireServer("Couch", CFrame.new(0, -450, 0)) end)
	end
end)

api.button("kill by car", nextord(), function()
	local thrp = selectedtarget and gethrp(selectedtarget)
	local car, seat = getlocalcar()
	local root = car and (car.PrimaryPart or seat)
	if thrp and root then
		root.CFrame = thrp.CFrame * CFrame.new(0, 1, -2)
		root.AssemblyLinearVelocity = thrp.CFrame.LookVector * 150
	end
end)

api.button("fling target", nextord(), function()
	local thrp = selectedtarget and gethrp(selectedtarget)
	local myhrp = gethrp()
	if thrp and myhrp then
		task.spawn(function()
			local bav = mk("BodyAngularVelocity", { MaxTorque = Vector3.new(1e9, 1e9, 1e9), AngularVelocity = Vector3.new(0, 99999, 0) }, myhrp)
			for _ = 1, 20 do
				if not thrp.Parent then
					break
				end
				myhrp.CFrame = thrp.CFrame * CFrame.new(math.random(-2, 2), 0, math.random(-2, 2))
				task.wait(0.05)
			end
			bav:Destroy()
		end)
	end
end)

api.header("family & baby", nextord())

api.button("create family", nextord(), function()
	if remotes.babyfollow then
		pcall(function() remotes.babyfollow:FireServer("CreateFamily") end)
	end
end)

api.button("invite all to family", nextord(), function()
	if remotes.playertrigger then
		for _, p in ipairs(players:GetPlayers()) do
			if p ~= localplayer then
				pcall(function() remotes.playertrigger:FireServer("FamilyInvite", p) end)
			end
		end
	end
end)

api.button("send baby boy", nextord(), function()
	if remotes.babyfollow then
		pcall(function() remotes.babyfollow:FireServer("SpawnChild", "Boy") end)
		if selectedtarget then
			pcall(function() remotes.babyfollow:FireServer("CharacterFollowSpawnPlayer", selectedtarget.Name) end)
		end
	end
end)

api.button("respawn baby boy", nextord(), function()
	if remotes.babyfollow then
		pcall(function() remotes.babyfollow:FireServer("SpawnChild", "Boy") end)
	end
end)

api.button("delete baby", nextord(), function()
	if remotes.babyfollow then
		pcall(function() remotes.babyfollow:FireServer("DeleteFollowCharacter") end)
	end
end)

api.header("house", nextord())

api.button("ban all from house", nextord(), function()
	if remotes.playershouse then
		for _, p in ipairs(players:GetPlayers()) do
			if p ~= localplayer then
				pcall(function() remotes.playershouse:FireServer("BanPlayerFromHouse", p) end)
			end
		end
	end
end)

api.button("unban all from house", nextord(), function()
	if remotes.playershouse then
		for _, p in ipairs(players:GetPlayers()) do
			if p ~= localplayer then
				pcall(function() remotes.playershouse:FireServer("UnBanPlayerFromHouse", p) end)
			end
		end
	end
end)

controls.bypassbarriers = api.toggle("bypass house barriers", nextord(), false, function(s)
	toggles.bypassbarriers = s
	if bypassconn then
		bypassconn:Disconnect()
		bypassconn = nil
	end
	if s then
		bypassconn = trackconn(runservice.Stepped:Connect(function()
			if not toggles.bypassbarriers then
				return
			end
			local lots = workspace:FindFirstChild("001_Lots")
			if lots then
				for _, l in ipairs(lots:GetChildren()) do
					for _, obj in ipairs(l:GetDescendants()) do
						if obj:IsA("BasePart") and (obj.Name == "Barrier" or obj.Name:find("HouseBarrier") or obj.Name:find("BannedPlayers")) then
							obj.CanCollide = false
						end
					end
				end
			end
		end))
	end
end)

controls.houselot = api.slider("house lot", nextord(), 1, 35, selectedlot, 1, "%d", function(v)
	selectedlot = v
end)

api.button("teleport to house lot", nextord(), function()
	local lots = workspace:FindFirstChild("001_Lots")
	local children = lots and lots:GetChildren()
	local lot = children and children[selectedlot]
	if lot then
		local part = lot.PrimaryPart or lot:FindFirstChildWhichIsA("BasePart", true)
		if part then
			tp(part.CFrame * CFrame.new(0, 5, 0))
			return
		end
	end
	tp(Vector3.new(-33 + (selectedlot * 15), 4, -30))
end)

api.header("visuals & esp", nextord())

controls.chams = api.toggle("player highlight esp", nextord(), false, function(s)
	toggles.chams = s
	if chamsconn then
		chamsconn:Disconnect()
		chamsconn = nil
	end
	if s then
		for _, p in ipairs(players:GetPlayers()) do
			createchams(p)
		end
		chamsconn = trackconn(players.PlayerAdded:Connect(function(p)
			trackconn(p.CharacterAdded:Connect(function()
				task.wait(1)
				if toggles.chams then
					createchams(p)
				end
			end))
		end))
	else
		clearcategoryesp("Highlight")
	end
end)

controls.distesp = api.toggle("name & distance esp", nextord(), false, function(s)
	toggles.distesp = s
	if espaddedconn then
		espaddedconn:Disconnect()
		espaddedconn = nil
	end
	if s then
		for _, p in ipairs(players:GetPlayers()) do
			createbillboard(p)
		end
		espaddedconn = trackconn(players.PlayerAdded:Connect(function(p)
			trackconn(p.CharacterAdded:Connect(function()
				task.wait(1)
				if toggles.distesp then
					createbillboard(p)
				end
			end))
		end))
	else
		clearcategoryesp("BillboardGui")
	end
end)

makecycle("flame color", { "White", "Orange", "Green", "Blue", "Purple", "Dark" }, selectedfirecolor, function(v)
	selectedfirecolor = v
end)

controls.fireaura = api.toggle("flame aura", nextord(), false, function(s)
	local hrp = gethrp()
	if not hrp then
		return
	end
	local existing = hrp:FindFirstChild("Crimson_BHFireAura")
	if existing then
		existing:Destroy()
	end
	if s then
		local pal = flamepalettes[selectedfirecolor] or flamepalettes.White
		local fire = mk("Fire", {
			Name = "Crimson_BHFireAura",
			Color = pal.Color,
			SecondaryColor = pal.Secondary,
			Size = 6,
			Heat = 9,
		}, hrp)
		table.insert(activeobjects, fire)
	end
end)

controls.halo = api.toggle("halo effect", nextord(), false, function(s)
	local ch = getchar()
	local head = ch and ch:FindFirstChild("Head")
	if not head then
		return
	end
	local existing = head:FindFirstChild("Crimson_BHHalo")
	if existing then
		existing:Destroy()
	end
	if s then
		local primary = getcolors()
		local ring = mk("Part", {
			Name = "Crimson_BHHalo",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 3, 3),
			Material = Enum.Material.Neon,
			Color = primary,
			CanCollide = false,
			CFrame = head.CFrame * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, 0, math.rad(90)),
		}, head)
		mk("WeldConstraint", { Part0 = head, Part1 = ring }, ring)
		table.insert(activeobjects, ring)
	end
end)

api.header("outfits", nextord())

api.button("copy target outfit", nextord(), function()
	local tchar = selectedtarget and getchar(selectedtarget)
	local mychar = getchar()
	local thum = tchar and tchar:FindFirstChildOfClass("Humanoid")
	local myhum = mychar and mychar:FindFirstChildOfClass("Humanoid")
	if thum and myhum then
		pcall(function()
			myhum:ApplyDescription(thum:GetAppliedDescription())
		end)
	end
end)

for name, outfit in pairs(presetstyles) do
	api.button("outfit: " .. name:lower(), nextord(), function()
		local ch = getchar()
		if not ch then
			return
		end
		local shirt = ch:FindFirstChildOfClass("Shirt") or mk("Shirt", nil, ch)
		local pants = ch:FindFirstChildOfClass("Pants") or mk("Pants", nil, ch)
		shirt.ShirtTemplate = "rbxassetid://" .. outfit.Shirt
		pants.PantsTemplate = "rbxassetid://" .. outfit.Pants
	end)
end

api.header("music", nextord())

api.box("custom sound id", nextord(), tostring(selectedmusic), "paste sound id...", function(txt)
	selectedmusic = tostring(txt or "")
end)

api.button("play music", nextord(), function()
	playmusic(selectedmusic)
end)

api.button("stop music", nextord(), function()
	stopmusic()
end)

for title, id in pairs(audiotracks) do
	api.button("play " .. title:lower(), nextord(), function()
		selectedmusic = tostring(id)
		playmusic(id)
	end)
end

if api.connections then
	table.insert(api.connections, {
		Disconnect = function()
			trailrunning = false
			chromarunning = false
			toggles.carfly = false
			toggles.carboost = false
			toggles.autounflip = false
			toggles.orbit = false
			toggles.clicktp = false
			toggles.freecam = false
			toggles.bypassbarriers = false
			toggles.chams = false
			toggles.distesp = false
			stopmusic()
			clearlist(espobjects)
			clearlist(activeobjects)
			local hrp = gethrp()
			if hrp then
				hrp.Anchored = false
				for _, n in ipairs({ "Crimson_CarFlyBV", "Crimson_CarFlyBG", "Crimson_BHFireAura" }) do
					local inst = hrp:FindFirstChild(n)
					if inst then
						inst:Destroy()
					end
				end
			end
			local ch = getchar()
			local head = ch and ch:FindFirstChild("Head")
			if head then
				local halo = head:FindFirstChild("Crimson_BHHalo")
				if halo then
					halo:Destroy()
				end
			end
			local cam = workspace.CurrentCamera
			local hum = gethum()
			if cam then
				cam.CameraType = Enum.CameraType.Custom
				if hum then
					cam.CameraSubject = hum
				end
			end
		end,
	})
end

print("[hub] 4924922222.moduleVer/" .. ver)
