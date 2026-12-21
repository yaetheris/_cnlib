local env = ...
local create = env.create
local settings = env.settings
local savecfg = env.savecfg
local getprimary = env.getprimary
local translate = env.translate
local randomname = env.randomname
local connections = env.connections
local renderers = env.renderers
local scroll = env.scroll
local makeheader = env.makeheader
local maketoggle = env.maketoggle
local makebutton = env.makebutton
local esplayer = env.esplayer
local white = env.white
local black = env.black

local players = game:GetService("Players")
local runservice = game:GetService("RunService")
local lighting = game:GetService("Lighting")
local soundservice = game:GetService("SoundService")
local tweenservice = game:GetService("TweenService")
local debris = game:GetService("Debris")
local coregui = game:GetService("CoreGui")

local player = players.LocalPlayer
local version = "2"
local module = {version = version}
local toggles = {}
local lists = {}
local state = {fullbright = false, nofog = false, noshadows = false, damage = false, flowery = false, killfx = false, deathfx = false, respawnfx = false, bodytop = false}
local stopped = false

local http = game:GetService("HttpService")
local savefile = "crimson_lib_visuals.json"
local persist = {fullbright = true, nofog = true, noshadows = true, damage = true, killfx = true, deathfx = true, respawnfx = true, bodytop = true}
local saved = {}

if isfile and readfile and isfile(savefile) then
	local ok, data = pcall(function()
		return http:JSONDecode(readfile(savefile))
	end)
	if ok and type(data) == "table" then
		saved = data
	end
end

for name in pairs(persist) do
	if settings["fx_" .. name] == true then
		state[name] = true
	end
end

local fxfolder = create("Folder", {Name = randomname()}, workspace)
local espfolder = create("Folder", {Name = randomname()}, env.guiparent or coregui)

local function makeghost(part)
	local ok, ghost = pcall(function()
		return part:Clone()
	end)
	if not ok or not ghost then
		return nil
	end
	for _, child in ipairs(ghost:GetChildren()) do
		if not child:IsA("DataModelMesh") then
			child:Destroy()
		end
	end
	ghost.Anchored = true
	ghost.CanCollide = false
	ghost.CanTouch = false
	ghost.CanQuery = false
	ghost.Massless = true
	ghost.CastShadow = false
	ghost.CFrame = part.CFrame
	pcall(function()
		ghost.TextureID = ""
	end)
	for _, child in ipairs(ghost:GetChildren()) do
		if child:IsA("SpecialMesh") then
			child.TextureId = ""
		end
	end
	return ghost
end

local function bodyparts(character)
	local list = {}
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 0.95 then
			table.insert(list, part)
		end
	end
	return list
end

local function hidepart(part, saved)
	saved[part] = part.Transparency
	part.Transparency = 1
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("Decal") or child:IsA("Texture") then
			saved[child] = child.Transparency
			child.Transparency = 1
		end
	end
end

local function restoresaved(saved)
	for object, value in pairs(saved) do
		if object.Parent then
			pcall(function()
				object.Transparency = value
			end)
		end
	end
end

local function playsoundat(position, id, volume)
	local anchor = create("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
		Position = position,
	}, fxfolder)
	local sound = create("Sound", {SoundId = id, Volume = volume or 1, RollOffMaxDistance = 120}, anchor)
	sound:Play()
	debris:AddItem(anchor, 6)
end

local esp = {entries = {}, list = {}, npcs = {}, timer = 0, textimer = 0}

local function escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function teamcolor(other)
	if other and other.Team then
		return other.TeamColor.Color
	end
	if other then
		return white
	end
	return getprimary()
end

local function destroyentry(entry)
	for _, key in ipairs({"highlight", "billboard", "line"}) do
		if entry[key] then
			pcall(function()
				entry[key]:Destroy()
			end)
		end
	end
end

local function clearesp()
	for _, entry in pairs(esp.entries) do
		destroyentry(entry)
	end
	table.clear(esp.entries)
	table.clear(esp.list)
end

local function newentry(model, other)
	local entry = {model = model, plr = other, fresh = true}
	entry.highlight = create("Highlight", {
		FillColor = white,
		OutlineColor = white,
		FillTransparency = 0.75,
		OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, espfolder)
	entry.billboard = create("BillboardGui", {
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(240, 20),
		StudsOffset = Vector3.new(0, 2.6, 0),
		SizeOffset = Vector2.new(0, 0.5),
	}, espfolder)
	entry.label = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Montserrat,
		TextSize = 15,
		TextColor3 = white,
		TextStrokeColor3 = black,
		TextStrokeTransparency = 0.45,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		RichText = true,
		Text = "",
	}, entry.billboard)
	entry.line = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BorderSizePixel = 0,
		BackgroundColor3 = white,
		Visible = false,
	}, esplayer)
	esp.entries[model] = entry
	return entry
end

local function alive(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) then
		return humanoid
	end
	return nil
end

local function reconcile()
	local wanted = {}
	for _, other in ipairs(players:GetPlayers()) do
		local character = other.Character
		if other ~= player and character and alive(character) then
			wanted[character] = other
		end
	end
	if settings.espnpcs then
		for model in pairs(esp.npcs) do
			if model.Parent and model ~= player.Character then
				if wanted[model] == nil and alive(model) then
					wanted[model] = false
				end
			else
				esp.npcs[model] = nil
			end
		end
	end
	for model, entry in pairs(esp.entries) do
		if wanted[model] == nil then
			destroyentry(entry)
			esp.entries[model] = nil
		end
	end
	table.clear(esp.list)
	for model, other in pairs(wanted) do
		local entry = esp.entries[model] or newentry(model, other or nil)
		entry.hum = model:FindFirstChildOfClass("Humanoid")
		entry.root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		entry.torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or entry.root
		entry.billboard.Adornee = model:FindFirstChild("Head") or entry.root
		entry.highlight.Adornee = model
		table.insert(esp.list, entry)
	end
end

local function refreshtexts()
	local character = player.Character
	local localroot = character and character:FindFirstChild("HumanoidRootPart")
	local hptext = translate("hp")
	local studstext = translate("studs")
	for _, entry in ipairs(esp.list) do
		local hum = entry.hum
		local color = teamcolor(entry.plr)
		entry.color = color
		entry.highlight.FillColor = color
		entry.highlight.OutlineColor = color
		local namecolor = color:Lerp(white, 0.45)
		local name = entry.plr and entry.plr.Name or entry.model.Name
		local lines = {'<font color="#' .. namecolor:ToHex() .. '"><b>' .. escape(name) .. "</b></font>"}
		if settings.esphealth and hum then
			local maxhealth = hum.MaxHealth
			local ratio = maxhealth > 0 and math.clamp(hum.Health / maxhealth, 0, 1) or 0
			local healthcolor = Color3.fromRGB(255, 90, 90):Lerp(Color3.fromRGB(110, 230, 130), ratio)
			table.insert(lines, '<font color="#' .. healthcolor:ToHex() .. '" size="13">' .. math.floor(hum.Health + 0.5) .. " / " .. math.floor(maxhealth + 0.5) .. " " .. escape(hptext) .. "</font>")
		end
		if settings.espdistance and localroot and entry.root then
			table.insert(lines, '<font color="#dcdcdc" size="13">' .. math.floor((localroot.Position - entry.root.Position).Magnitude + 0.5) .. " " .. escape(studstext) .. "</font>")
		end
		entry.label.Text = table.concat(lines, "\n")
		entry.billboard.Size = UDim2.fromOffset(240, #lines * 17 + 4)
	end
end

local function projectline(camera, a, b)
	local cf = camera.CFrame
	local za = cf:PointToObjectSpace(a).Z
	local zb = cf:PointToObjectSpace(b).Z
	local near = -0.3
	if za > near and zb > near then
		return nil
	end
	local ca = a
	local cb = b
	if za > near then
		ca = a:Lerp(b, (near - za) / (zb - za))
	end
	if zb > near then
		cb = b:Lerp(a, (near - zb) / (za - zb))
	end
	local pa = camera:WorldToViewportPoint(ca)
	local pb = camera:WorldToViewportPoint(cb)
	return pa.X, pa.Y, pb.X, pb.Y
end

local function drawlines()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local mine = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart"))
	for _, entry in ipairs(esp.list) do
		local line = entry.line
		if camera and mine and entry.torso and settings.espline then
			local x1, y1, x2, y2 = projectline(camera, mine.Position, entry.torso.Position)
			if x1 then
				local dx = x2 - x1
				local dy = y2 - y1
				line.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
				line.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
				line.Rotation = math.deg(math.atan2(dy, dx))
				line.BackgroundColor3 = entry.color or white
				line.Visible = true
			else
				line.Visible = false
			end
		elseif line.Visible then
			line.Visible = false
		end
	end
end

local function espstep(delta)
	if not settings.esp then
		if next(esp.entries) then
			clearesp()
		end
		return
	end
	esp.timer = esp.timer + delta
	esp.textimer = esp.textimer + delta
	if esp.timer >= 0.25 then
		esp.timer = 0
		reconcile()
		esp.textimer = 1
	end
	if esp.textimer >= 0.1 then
		esp.textimer = 0
		refreshtexts()
	end
	if settings.espline then
		drawlines()
		esp.linesshown = true
	elseif esp.linesshown then
		esp.linesshown = false
		for _, entry in ipairs(esp.list) do
			entry.line.Visible = false
		end
	end
end

local function npcadd(object)
	if object:IsA("Humanoid") then
		local model = object.Parent
		if model and model:IsA("Model") and model ~= player.Character and not players:GetPlayerFromCharacter(model) then
			esp.npcs[model] = true
		end
	end
end

local npcconnection

local function setnpcs(on)
	if npcconnection then
		npcconnection:Disconnect()
		npcconnection = nil
	end
	table.clear(esp.npcs)
	if on then
		npcconnection = workspace.DescendantAdded:Connect(npcadd)
		task.spawn(function()
			for index, object in ipairs(workspace:GetDescendants()) do
				if not settings.espnpcs or stopped then
					break
				end
				npcadd(object)
				if index % 4000 == 0 then
					task.wait()
				end
			end
		end)
	end
end

local world = {saved = {}, shadowparts = setmetatable({}, {__mode = "k"}), timer = 0, token = 0, descendant = nil}

local function worldset(object, property, value)
	local entry = world.saved[object]
	if not entry then
		entry = {}
		world.saved[object] = entry
	end
	if entry[property] == nil then
		entry[property] = object[property]
	end
	if object[property] ~= value then
		object[property] = value
	end
end

local function worldrestore()
	for object, properties in pairs(world.saved) do
		for property, value in pairs(properties) do
			pcall(function()
				object[property] = value
			end)
		end
	end
	table.clear(world.saved)
end

local function shadowsoff(on)
	world.token = world.token + 1
	local token = world.token
	if world.descendant then
		world.descendant:Disconnect()
		world.descendant = nil
	end
	if on then
		world.descendant = workspace.DescendantAdded:Connect(function(object)
			if object:IsA("BasePart") and object.CastShadow then
				world.shadowparts[object] = true
				object.CastShadow = false
			end
		end)
		task.spawn(function()
			for index, object in ipairs(workspace:GetDescendants()) do
				if world.token ~= token or stopped then
					return
				end
				if object:IsA("BasePart") and object.CastShadow then
					world.shadowparts[object] = true
					object.CastShadow = false
				end
				if index % 1500 == 0 then
					task.wait()
				end
			end
		end)
	else
		task.spawn(function()
			local count = 0
			for part in pairs(world.shadowparts) do
				if world.token ~= token then
					return
				end
				if part.Parent then
					part.CastShadow = true
				end
				world.shadowparts[part] = nil
				count = count + 1
				if count % 1500 == 0 then
					task.wait()
				end
			end
		end)
	end
end

local function worldstep(delta)
	world.timer = world.timer + delta
	if world.timer < 0.2 then
		return
	end
	world.timer = 0
	if state.fullbright then
		worldset(lighting, "Brightness", 2)
		worldset(lighting, "ClockTime", 14)
		worldset(lighting, "Ambient", Color3.fromRGB(178, 178, 178))
		worldset(lighting, "OutdoorAmbient", Color3.fromRGB(178, 178, 178))
		worldset(lighting, "GlobalShadows", false)
	end
	if state.nofog then
		worldset(lighting, "FogEnd", 1e9)
		worldset(lighting, "FogStart", 1e9)
		for _, object in ipairs(lighting:GetChildren()) do
			if object:IsA("Atmosphere") then
				worldset(object, "Density", 0)
				worldset(object, "Haze", 0)
			end
		end
	end
	if state.noshadows then
		worldset(lighting, "GlobalShadows", false)
	end
end

local function worldchanged()
	if not (state.fullbright or state.nofog or state.noshadows) then
		worldrestore()
		return
	end
	local keep = {}
	if state.fullbright then
		for _, property in ipairs({"Brightness", "ClockTime", "Ambient", "OutdoorAmbient", "GlobalShadows"}) do
			keep[property] = true
		end
	end
	if state.nofog then
		keep.FogEnd = true
		keep.FogStart = true
		keep.Density = true
		keep.Haze = true
	end
	if state.noshadows then
		keep.GlobalShadows = true
	end
	for object, properties in pairs(world.saved) do
		for property, value in pairs(properties) do
			if not keep[property] then
				pcall(function()
					object[property] = value
				end)
				properties[property] = nil
			end
		end
	end
	world.timer = 1
end

local damagefolder = create("Folder", {Name = randomname()}, fxfolder)
local damagegui = create("ScreenGui", {Name = randomname(), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3}, env.guiparent or coregui)
local flash = create("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(255, 30, 30),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, damagegui)
local damage = {watched = {}, last = setmetatable({}, {__mode = "k"})}

local function showdamage(character, amount)
	local head = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
	if not head then
		return
	end
	local billboard = create("BillboardGui", {
		Adornee = head,
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(120, 30),
		StudsOffset = Vector3.new((math.random() - 0.5) * 2, 2.8, (math.random() - 0.5) * 2),
	}, damagefolder)
	local label = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.Montserrat,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(255, 90, 90),
		TextStrokeTransparency = 0.3,
		Text = "-" .. math.floor(amount + 0.5),
	}, billboard)
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tweenservice:Create(billboard, info, {StudsOffset = billboard.StudsOffset + Vector3.new(0, 3, 0)}):Play()
	tweenservice:Create(label, info, {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
	debris:AddItem(billboard, 1)
end

local function watchhumanoid(character, humanoid, islocal)
	damage.last[humanoid] = humanoid.Health
	local connection = humanoid.HealthChanged:Connect(function(health)
		local before = damage.last[humanoid] or health
		damage.last[humanoid] = health
		if not state.damage or health >= before then
			return
		end
		if islocal then
			flash.BackgroundTransparency = 0.8
			tweenservice:Create(flash, TweenInfo.new(0.35), {BackgroundTransparency = 1}):Play()
		else
			showdamage(character, before - health)
		end
	end)
	table.insert(damage.watched, connection)
end

local function watchplayer(other)
	local function hook(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			watchhumanoid(character, humanoid, other == player)
		end
	end
	table.insert(damage.watched, other.CharacterAdded:Connect(hook))
	if other.Character then
		task.spawn(hook, other.Character)
	end
end

local function setdamage(on)
	for _, connection in ipairs(damage.watched) do
		connection:Disconnect()
	end
	table.clear(damage.watched)
	if on then
		for _, other in ipairs(players:GetPlayers()) do
			watchplayer(other)
		end
		table.insert(damage.watched, players.PlayerAdded:Connect(watchplayer))
	end
end

local fun = {
	ghosts = {},
	dissolves = {},
	assemblies = {},
	hidden = setmetatable({}, {__mode = "k"}),
	hue = 0,
	ghostlife = 0.8,
	ghostreach = 0.5,
	ghostoffset = 0.1,
	moveparts = {},
	movecframes = {},
	spawntimer = 0,
	sound = nil,
	highlight = nil,
	killstyle = "dark dissolve",
	deathstyle = "dark dissolve",
	hooks = {},
	deathhook = nil,
	respawnhook = nil,
}

local function hidepermanent(part)
	fun.hidden[part] = part.Transparency
	part.Transparency = 1
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("Decal") or child:IsA("Texture") then
			fun.hidden[child] = child.Transparency
			child.Transparency = 1
		end
	end
end

local styles = {}

styles["dark dissolve"] = function(character)
	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not root then
		return
	end
	local center = root.Position
	local items = {}
	for _, part in ipairs(bodyparts(character)) do
		local ghost = makeghost(part)
		if ghost then
			ghost.Color = Color3.fromRGB(8, 8, 10)
			ghost.Material = Enum.Material.SmoothPlastic
			ghost.Transparency = 0
			ghost.Parent = fxfolder
			local direction = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)
			if direction.Magnitude < 0.1 then
				direction = Vector3.new(0, 1, 0)
			end
			table.insert(items, {
				ghost = ghost,
				start = part.CFrame,
				direction = direction.Unit,
				spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 8,
				reach = 3 + math.random() * 5,
			})
			hidepermanent(part)
		end
	end
	playsoundat(center, "rbxassetid://10209303", 1)
	table.insert(fun.dissolves, {items = items, born = os.clock(), duration = 2.8})
end

if styles[settings.fx_killstyle] then
	fun.killstyle = settings.fx_killstyle
end
if styles[settings.fx_deathstyle] then
	fun.deathstyle = settings.fx_deathstyle
end

local function persistsave()
	for name in pairs(persist) do
		settings["fx_" .. name] = state[name]
	end
	settings.fx_killstyle = fun.killstyle
	settings.fx_deathstyle = fun.deathstyle
	savecfg(settings)
end

local function stylenames()
	local names = {}
	for name in pairs(styles) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

local function playeffect(kind, character)
	local name = kind == "kill" and fun.killstyle or fun.deathstyle
	local style = styles[name]
	if style and character then
		pcall(style, character)
	end
end

local function hookkill(other)
	if other == player then
		return
	end
	local function hook(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			table.insert(fun.hooks, humanoid.Died:Connect(function()
				if state.killfx then
					playeffect("kill", character)
				end
			end))
		end
	end
	table.insert(fun.hooks, other.CharacterAdded:Connect(hook))
	if other.Character then
		task.spawn(hook, other.Character)
	end
end

local function setkill(on)
	for _, connection in ipairs(fun.hooks) do
		connection:Disconnect()
	end
	table.clear(fun.hooks)
	if on then
		for _, other in ipairs(players:GetPlayers()) do
			hookkill(other)
		end
		table.insert(fun.hooks, players.PlayerAdded:Connect(hookkill))
	end
end

local function hookdeath(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		if fun.deathhook then
			fun.deathhook:Disconnect()
		end
		fun.deathhook = humanoid.Died:Connect(function()
			if state.deathfx then
				playeffect("death", character)
			end
		end)
	end
end

local function setdeath(on)
	if fun.deathcharacter then
		fun.deathcharacter:Disconnect()
		fun.deathcharacter = nil
	end
	if fun.deathhook then
		fun.deathhook:Disconnect()
		fun.deathhook = nil
	end
	if on then
		fun.deathcharacter = player.CharacterAdded:Connect(hookdeath)
		if player.Character then
			task.spawn(hookdeath, player.Character)
		end
	end
end

local function assemble(character)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	task.wait(0.15)
	if not state.respawnfx or not character.Parent then
		return
	end
	local primary = getprimary()
	local saved = {}
	local items = {}
	for index, part in ipairs(bodyparts(character)) do
		local ghost = makeghost(part)
		if ghost then
			local offset = Vector3.new(math.random() - 0.5, math.random() * 0.8 - 0.1, math.random() - 0.5).Unit * (7 + math.random() * 7)
			ghost.Material = Enum.Material.Neon
			ghost.Color = primary
			ghost.Transparency = 0.15
			ghost.Parent = fxfolder
			table.insert(items, {
				ghost = ghost,
				part = part,
				origin = root.CFrame * CFrame.new(offset) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
				color = part.Color,
				delay = math.min(0.35, index * 0.025),
			})
			hidepart(part, saved)
		end
	end
	table.insert(fun.assemblies, {items = items, saved = saved, born = os.clock(), duration = 1.2, primary = primary})
end

local function setrespawn(on)
	if fun.respawnhook then
		fun.respawnhook:Disconnect()
		fun.respawnhook = nil
	end
	if on then
		fun.respawnhook = player.CharacterAdded:Connect(assemble)
	end
end

local function spawnghosts(character)
	local color = Color3.fromHSV(fun.hue, 0.85, 1)
	local back = Vector3.new(0, 0, 0.5)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			back = -flat.Unit
		end
	end
	local now = os.clock()
	for _, part in ipairs(bodyparts(character)) do
		local ghost = makeghost(part)
		if ghost then
			ghost.Material = Enum.Material.Neon
			ghost.Color = color
			ghost.Transparency = 0.5
			ghost.CFrame = ghost.CFrame + back * fun.ghostoffset
			ghost.Parent = fxfolder
			table.insert(fun.ghosts, {part = ghost, born = now, start = ghost.CFrame, back = back})
		end
	end
end

local top = {gui = nil, viewport = nil, camera = nil, model = nil, pairs = {}, source = nil, connection = nil, dirty = false, stamp = 0}

local function destroytop()
	if top.connection then
		top.connection:Disconnect()
		top.connection = nil
	end
	if top.model then
		top.model:Destroy()
		top.model = nil
	end
	table.clear(top.pairs)
	top.source = nil
end

local function buildtop(character)
	destroytop()
	character.Archivable = true
	local ok, copy = pcall(function()
		return character:Clone()
	end)
	if not ok or not copy then
		return
	end
	local originals = character:GetDescendants()
	local copies = copy:GetDescendants()
	for index, object in ipairs(originals) do
		local twin = copies[index]
		if object:IsA("BasePart") and twin and twin:IsA("BasePart") and twin.Name == object.Name then
			twin.Anchored = true
			twin.CanCollide = false
			twin.CanTouch = false
			twin.CanQuery = false
			table.insert(top.pairs, {source = object, copy = twin})
		end
	end
	for _, object in ipairs(copy:GetDescendants()) do
		if object:IsA("LuaSourceContainer") or object:IsA("Sound") or object:IsA("Animator") or object:IsA("Highlight") then
			object:Destroy()
		elseif object:IsA("Humanoid") then
			object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	copy.Parent = top.viewport
	top.model = copy
	top.source = character
	top.connection = character.DescendantAdded:Connect(function()
		top.dirty = true
	end)
end

local function settop(on)
	destroytop()
	if top.gui then
		top.gui:Destroy()
		top.gui = nil
		top.viewport = nil
		top.camera = nil
	end
	if on then
		top.gui = create("ScreenGui", {Name = randomname(), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2}, env.guiparent or coregui)
		top.viewport = create("ViewportFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(190, 190, 190),
			LightColor = Color3.fromRGB(255, 255, 255),
			LightDirection = Vector3.new(-0.5, -1, -0.6),
		}, top.gui)
		top.camera = create("Camera", {}, top.viewport)
		top.viewport.CurrentCamera = top.camera
	end
end

local function toplayer(now)
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not top.viewport or not camera or not character then
		return
	end
	if top.source ~= character or (top.dirty and now - top.stamp > 0.4) then
		top.dirty = false
		top.stamp = now
		buildtop(character)
	end
	top.camera.CFrame = camera.CFrame
	top.camera.FieldOfView = camera.FieldOfView
	local root = character:FindFirstChild("HumanoidRootPart")
	top.viewport.Visible = root ~= nil and (camera.CFrame.Position - root.Position).Magnitude > 3
	for _, item in ipairs(top.pairs) do
		if item.source.Parent then
			item.copy.CFrame = item.source.CFrame
		end
	end
end

local function setflowery(on)
	if fun.sound then
		fun.sound:Destroy()
		fun.sound = nil
	end
	if fun.highlight then
		fun.highlight:Destroy()
		fun.highlight = nil
	end
	if on then
		fun.sound = create("Sound", {SoundId = "rbxassetid://119514747036826", Volume = 1, Looped = true}, soundservice)
		fun.sound:Play()
	end
end

local function funstep(delta)
	local now = os.clock()
	if state.flowery then
		fun.hue = (fun.hue + delta * 0.6) % 1
		local character = player.Character
		if character then
			if not fun.highlight or fun.highlight.Parent ~= character then
				if fun.highlight then
					fun.highlight:Destroy()
				end
				fun.highlight = create("Highlight", {
					FillTransparency = 0.99,
					OutlineTransparency = 0.5,
					DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
					Adornee = character,
				}, character)
			end
			local color = Color3.fromHSV(fun.hue, 0.85, 1)
			fun.highlight.FillColor = color
			fun.highlight.OutlineColor = color
			fun.spawntimer = fun.spawntimer + delta
			if fun.spawntimer >= 0.07 then
				fun.spawntimer = 0
				spawnghosts(character)
			end
		end
	end
	if state.bodytop then
		toplayer(now)
	end
	for part in pairs(fun.hidden) do
		if part.Parent then
			if part.Transparency < 1 then
				part.Transparency = 1
			end
		else
			fun.hidden[part] = nil
		end
	end
	local moveparts = fun.moveparts
	local movecframes = fun.movecframes
	local count = 0
	for index = #fun.ghosts, 1, -1 do
		local item = fun.ghosts[index]
		local age = (now - item.born) / fun.ghostlife
		if age >= 1 or not item.part.Parent then
			item.part:Destroy()
			table.remove(fun.ghosts, index)
		else
			count = count + 1
			moveparts[count] = item.part
			movecframes[count] = item.start + item.back * (fun.ghostreach * age)
			item.part.Transparency = 0.5 + 0.5 * age
		end
	end
	if count > 0 then
		workspace:BulkMoveTo(moveparts, movecframes, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moveparts)
		table.clear(movecframes)
	end
	for index = #fun.dissolves, 1, -1 do
		local effect = fun.dissolves[index]
		local progress = (now - effect.born) / effect.duration
		if progress >= 1 then
			for _, item in ipairs(effect.items) do
				item.ghost:Destroy()
			end
			table.remove(fun.dissolves, index)
		else
			local eased = 1 - (1 - progress) ^ 2
			local smooth = progress * progress * (3 - 2 * progress)
			for _, item in ipairs(effect.items) do
				local position = item.start.Position + item.direction * item.reach * eased + Vector3.new(0, 1.5 * eased, 0)
				local rotation = CFrame.Angles(item.spin.X * smooth, item.spin.Y * smooth, item.spin.Z * smooth)
				item.ghost.CFrame = CFrame.new(position) * rotation * item.start.Rotation
				item.ghost.Transparency = progress ^ 1.6
			end
		end
	end
	for index = #fun.assemblies, 1, -1 do
		local effect = fun.assemblies[index]
		local age = now - effect.born
		local finished = true
		for _, item in ipairs(effect.items) do
			if item.ghost.Parent then
				local progress = math.clamp((age - item.delay) / effect.duration, 0, 1)
				if progress >= 1 or not item.part.Parent then
					item.ghost:Destroy()
				else
					finished = false
					local eased = 1 - (1 - progress) ^ 3
					item.ghost.CFrame = item.origin:Lerp(item.part.CFrame, eased)
					item.ghost.Color = effect.primary:Lerp(item.color, eased)
					item.ghost.Transparency = 0.15 + 0.5 * eased
				end
			end
		end
		if finished then
			restoresaved(effect.saved)
			table.remove(fun.assemblies, index)
		end
	end
end

local function renderstep(delta)
	if stopped then
		return
	end
	espstep(delta)
	funstep(delta)
end

local renderkey = randomname()
runservice:BindToRenderStep(renderkey, Enum.RenderPriority.Last.Value, renderstep)

local worldconnection = runservice.Heartbeat:Connect(function(delta)
	if state.fullbright or state.nofog or state.noshadows then
		worldstep(delta)
	end
end)

local function makelist(parent, order, getvalue, setvalue)
	local container = create("Frame", {
		Name = "list",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = order,
	}, parent)
	create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, container)
	create("UIPadding", {PaddingLeft = UDim.new(0, 14)}, container)
	local buttons = {}
	local function refreshlist()
		for name, button in pairs(buttons) do
			button.TextColor3 = name == getvalue() and getprimary() or white
		end
	end
	for index, name in ipairs(stylenames()) do
		local button = makebutton(container, name, index)
		button.Size = UDim2.new(1, 0, 0, 30)
		button.TextSize = 13
		button.MouseButton1Click:Connect(function()
			setvalue(name)
			refreshlist()
		end)
		buttons[name] = button
	end
	table.insert(renderers, refreshlist)
	refreshlist()
	return container
end

local actions = {
	fullbright = function()
		worldchanged()
	end,
	nofog = function()
		worldchanged()
	end,
	noshadows = function(on)
		shadowsoff(on)
		worldchanged()
	end,
	damage = setdamage,
	flowery = setflowery,
	killfx = setkill,
	deathfx = setdeath,
	respawnfx = setrespawn,
	bodytop = settop,
}

local function bind(name, label, order)
	toggles[name] = maketoggle(scroll, label, order, state[name], function(on)
		state[name] = on
		actions[name](on)
		if persist[name] then
			persistsave()
		end
	end)
end

makeheader(scroll, "esp", 1)

toggles.esp = maketoggle(scroll, "esp", 2, settings.esp, function(on)
	settings.esp = on
end)

toggles.espline = maketoggle(scroll, "line to target", 3, settings.espline, function(on)
	settings.espline = on
	savecfg(settings)
end)

toggles.esphealth = maketoggle(scroll, "show health", 4, settings.esphealth, function(on)
	settings.esphealth = on
	savecfg(settings)
end)

toggles.espdistance = maketoggle(scroll, "show distance (studs)", 5, settings.espdistance, function(on)
	settings.espdistance = on
	savecfg(settings)
end)

toggles.espnpcs = maketoggle(scroll, "include npcs", 6, settings.espnpcs, function(on)
	settings.espnpcs = on
	setnpcs(on)
end)

create("TextLabel", {
	Name = "warning",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -50, 0, 0),
	Size = UDim2.new(0, 170, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = Color3.fromRGB(245, 220, 70),
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "may cause lag",
}, toggles.espnpcs.row)

makeheader(scroll, "world", 10)
bind("fullbright", "fullbright", 11)
bind("nofog", "no fog", 12)
bind("noshadows", "no shadows", 13)
bind("damage", "damage indicator", 14)
bind("bodytop", "body on top", 15)

makeheader(scroll, "fun effects", 20)
bind("flowery", "flowery effect", 21)
bind("killfx", "kill effect", 22)

lists.kill = makelist(scroll, 23, function()
	return fun.killstyle
end, function(name)
	fun.killstyle = name
	persistsave()
end)

bind("deathfx", "death effect", 24)

lists.death = makelist(scroll, 25, function()
	return fun.deathstyle
end, function(name)
	fun.deathstyle = name
	persistsave()
end)

bind("respawnfx", "respawn assembly", 26)

for name, action in pairs(actions) do
	if state[name] then
		action(true)
	end
end

local function alloff()
	for name, action in pairs(actions) do
		state[name] = false
		action(false)
	end
	setnpcs(false)
end

function module.reset()
	alloff()
	fun.killstyle = "dark dissolve"
	fun.deathstyle = "dark dissolve"
	toggles.esp.set(false)
	toggles.espline.set(settings.espline)
	toggles.esphealth.set(settings.esphealth)
	toggles.espdistance.set(settings.espdistance)
	toggles.espnpcs.set(false)
	for name in pairs(actions) do
		toggles[name].set(false)
	end
	persistsave()
end

function module.shutdown()
	if stopped then
		return
	end
	stopped = true
	settings.esp = false
	alloff()
	worldconnection:Disconnect()
	pcall(function()
		runservice:UnbindFromRenderStep(renderkey)
	end)
	for _, effect in ipairs(fun.assemblies) do
		restoresaved(effect.saved)
	end
	for part, original in pairs(fun.hidden) do
		if part.Parent then
			pcall(function()
				part.Transparency = original
			end)
		end
	end
	clearesp()
	for _, folder in ipairs({espfolder, fxfolder, damagegui}) do
		pcall(function()
			folder:Destroy()
		end)
	end
	if fun.highlight then
		pcall(function()
			fun.highlight:Destroy()
		end)
	end
end

table.insert(connections, {Disconnect = module.shutdown})

return module
