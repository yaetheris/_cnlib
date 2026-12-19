local g = getgenv and getgenv() or _G
local ver = "5.4"
local ui = {}

if g.cl_sys and type(g.cl_sys.exit) == "function" then
	pcall(function()
		g.cl_sys.exit()
	end)
end

local cfgfile = "crimson_lib_cfg.json"
local srcfile = "crimson_lib_src.lua"
local http = game:GetService("HttpService")
local unsaved = {walkspeed = true, jumppower = true, hipheight = true, noclip = true, infjump = true, quickrespawn = true}

local function savecfg(tbl)
	if not writefile or not tbl then
		return
	end
	local data = {}
	for key, value in pairs(tbl) do
		if not unsaved[key] then
			data[key] = value
		end
	end
	pcall(function()
		writefile(cfgfile, http:JSONEncode(data))
	end)
end

local function loadcfg(base)
	if not isfile or not readfile then
		return
	end
	pcall(function()
		if isfile(cfgfile) then
			local raw = readfile(cfgfile)
			local decoded = http:JSONDecode(raw)
			if type(decoded) == "table" then
				for k, v in pairs(decoded) do
					if not unsaved[k] and base[k] ~= nil and type(v) == type(base[k]) then
						base[k] = v
					end
				end
			end
		end
	end)
end

local function queueauto()
	local qtp = queue_on_teleport or (syn and syn.queue_on_teleport) or queueonteleport
	if not qtp then
		return
	end
	pcall(function()
		qtp([[
			local g = getgenv and getgenv() or _G
			if g.cl_queued then
				return
			end
			if isfile and readfile and isfile("crimson_lib_cfg.json") then
				local ok, data = pcall(function()
					return game:GetService("HttpService"):JSONDecode(readfile("crimson_lib_cfg.json"))
				end)
				if ok and data.autorun == false then
					return
				end
			end
			g.cl_queued = true
			task.spawn(function()
				if not game:IsLoaded() then
					game.Loaded:Wait()
				end
				task.wait(1)
				g.cl_queued = false
				local code = g.cl_src
				if not code and isfile and readfile and isfile("crimson_lib_src.lua") then
					local ok, data = pcall(readfile, "crimson_lib_src.lua")
					if ok and type(data) == "string" and #data > 0 then
						code = data
					end
				end
				if code then
					local fn = loadstring(code)
					if fn then
						fn()
					end
				end
			end)
		]])
	end)
end

g.cl_sys = {}

local players = game:GetService("Players")
local runservice = game:GetService("RunService")
local userinput = game:GetService("UserInputService")
local tweenservice = game:GetService("TweenService")
local contentprovider = game:GetService("ContentProvider")
local soundservice = game:GetService("SoundService")
local debris = game:GetService("Debris")
local guiservice = game:GetService("GuiService")
local coregui = game:GetService("CoreGui")
local starterplayer = game:GetService("StarterPlayer")

local player = players.LocalPlayer
local connections = {}
local updaters = {}
local themed = {}
local renderers = {}
local roundables = {}
local accents = {}
local cells = {}
local pages = {}
local categoryoffsets = {}
local orbit = {}
local orbitangles = {}

local white = Color3.fromRGB(255, 255, 255)
local black = Color3.fromRGB(0, 0, 0)
local gray = Color3.fromRGB(150, 150, 150)
local offcolor = Color3.fromRGB(45, 45, 45)

local scripts = {
	["Infinite Yield"] = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
	["Dex Explorer"] = "https://raw.githubusercontent.com/infyiff/backup/refs/heads/main/dexplusplus.lua",
	["Moondex"] = "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua",
	["Audio Logger"] = "https://raw.githubusercontent.com/infyiff/backup/main/audiologger.lua",
	["Animation Logger"] = "https://raw.githubusercontent.com/infyiff/backup/refs/heads/main/animationlogger.lua",
	["Product faker 2.0"] = "https://loadstring.net/raw/Va8W0lE1PS",
	["Fly R15"] = "https://raw.githubusercontent.com/396abc/Script/refs/heads/main/FlyR15.lua",
	["The Creature R15"] = "https://raw.githubusercontent.com/hotdogbr/sabonetegravido/main/tcr15",
	["Kron Hub (Lumber Tycoon 2)"] = "https://rawscripts.net/raw/Lumber-Tycoon-2-Kron-Hub-20796",
	["Brookhaven RP Sander XY"] = "https://rawscripts.net/raw/Brookhaven-RP-Sander-XY-35845",
}

local gamemodules = {
	[86164638330564] = "https://raw.githubusercontent.com/yaetheris/_cnlib/refs/heads/main/_games/86164638330564.lua",
	[92432535588391] = "https://raw.githubusercontent.com/yaetheris/_cnlib/refs/heads/main/_games/92432535588391.lua",
	[4924922222] = "https://raw.githubusercontent.com/yaetheris/_cnlib/refs/heads/main/_games/4924922222.lua",
	[155615604] = "https://raw.githubusercontent.com/yaetheris/_cnlib/refs/heads/main/_games/155615604.lua",
}

local activegameurl = gamemodules[game.PlaceId] or gamemodules[game.GameId]

local settings = {
	walkspeed = 16,
	jumppower = 50,
	hipheight = 0,
	fov = 70,
	noclip = false,
	infjump = false,
	followhead = false,
	cameradistance = 128,
	hue = 0,
	saturation = 1,
	light = 0.5,
	hue2 = 0,
	saturation2 = 1,
	light2 = 0.2,
	secondaryedited = false,
	autocolor = false,
	dragtrail = false,
	hidebutton = false,
	gameplaypaused = false,
	mainscale = 1,
	buttonscale = 1,
	theme = "perlin",
	modern = false,
	fps = 30,
	imageid = "18559538994",
	imageopacity = 0.6,
	firesize = 1,
	vizid = "83116309646243",
	vizvolume = 0.5,
	vizpitch = 1,
	vizmode = "bars",
	vizsensitivity = 1,
	vizsmooth = 0.6,
	togglekey = "F5",
	translate = true,
	autorun = true,
	quickrespawn = false,
	buttonx = -1,
	buttony = 0.5,
}

local width = 720
local height = 440
local columns = 30
local rows = 20
local orbitradius = 34
local mobile = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled
local activeinput
local activerelease
local letters = "01ABCDEFGHKMNRXZ#$%&@?!"

local primary
local secondary
local applytheme
local holder
local sidebar
local separator
local hubopen = false
local ready = false
local leaving = false
local listening = false
local activeslider
local dragging = false
local dragstart
local startposition
local walkchanged = false
local jumpchanged = false
local hipchanged = false
local fovchanged = false
local bgtimer = 0
local lasttrail = 0
local lastslide = 0
local sessionstart = os.clock()

local function hsl(h, s, l)
	local v = l + s * math.min(l, 1 - l)
	local sv = v == 0 and 0 or 2 * (1 - l / v)
	return Color3.fromHSV(h, sv, v)
end

primary = hsl(settings.hue, settings.saturation, settings.light)
secondary = hsl(settings.hue2, settings.saturation2, settings.light2)

local function makefmt(fmt)
	if type(fmt) == "function" then
		return fmt
	end
	if type(fmt) == "string" then
		return function(v)
			return string.format(fmt, v)
		end
	end
	return tostring
end

local function create(class, properties, parent)
	local object = Instance.new(class)
	for name, value in pairs(properties) do
		object[name] = value
	end
	object.Parent = parent
	return object
end

local function paint(object, property, kind, mix)
	table.insert(themed, {object = object, property = property, kind = kind, mix = mix})
end

local function roundable(object, radius)
	table.insert(roundables, {object = object, radius = radius})
	return object
end

local function accent(object, xoffset)
	table.insert(accents, {object = object, xoffset = xoffset or 0})
	return object
end

local function setcorners(state)
	for _, item in ipairs(roundables) do
		if state and not item.corner then
			item.corner = create("UICorner", {CornerRadius = UDim.new(0, item.radius)}, item.object)
		elseif not state and item.corner then
			item.corner:Destroy()
			item.corner = nil
		end
	end
	for _, item in ipairs(accents) do
		if state then
			item.object.Position = UDim2.new(0, item.xoffset, 0, 8)
			item.object.Size = UDim2.new(0, 3, 1, -16)
			if not item.corner then
				item.corner = create("UICorner", {CornerRadius = UDim.new(1, 0)}, item.object)
			end
		else
			item.object.Position = UDim2.fromOffset(0, 0)
			item.object.Size = UDim2.new(0, 3, 1, 0)
			if item.corner then
				item.corner:Destroy()
				item.corner = nil
			end
		end
	end
	if sidebar and separator then
		if state then
			sidebar.Position = UDim2.fromOffset(8, 8)
			sidebar.Size = UDim2.new(0, 164, 1, -16)
			separator.Visible = false
		else
			sidebar.Position = UDim2.fromOffset(0, 0)
			sidebar.Size = UDim2.new(0, 180, 1, 0)
			separator.Visible = true
		end
	end
end

local function ispress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function randomletter()
	local index = math.random(1, #letters)
	return letters:sub(index, index)
end

local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

local function randomname()
	local parts = {}
	for part = 1, 3 do
		local text = ""
		for _ = 1, 5 do
			local index = math.random(1, #chars)
			text = text .. chars:sub(index, index)
		end
		parts[part] = text
	end
	return table.concat(parts, "-")
end

local function humanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function percentformat(value)
	return math.floor(value * 100 + 0.5) .. "%"
end

local function multiplierformat(value)
	return string.format("x%.2f", value)
end

local gui = create("ScreenGui", {
	Name = randomname(),
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

if sethiddenproperty then
	pcall(function() sethiddenproperty(gui, "Parent", coregui) end)
else
	gui.Parent = coregui
end

ui.clicksound = create("Sound", {Name = "click", SoundId = "rbxassetid://119354387183704", Volume = 1}, gui)
ui.exitsound = create("Sound", {Name = "exit", SoundId = "rbxassetid://12222170", Volume = 1}, gui)
ui.slidesound = create("Sound", {Name = "slide", SoundId = "rbxassetid://131677038997771", Volume = 0.35}, gui)

ui.executesound = create("Sound", {Name = "execute", SoundId = "rbxassetid://12221944", Volume = 1}, gui)

local function playclick()
	ui.clicksound.TimePosition = 0
	ui.clicksound:Play()
end

local function playslide(alpha)
	local clock = os.clock()
	if clock - lastslide < 0.06 then
		return
	end
	lastslide = clock
	ui.slidesound.PlaybackSpeed = 0.6 + alpha * 0.9
	ui.slidesound.TimePosition = 0
	ui.slidesound:Play()
end

local function hoverfade(button, normal, hover)
	button.MouseEnter:Connect(function()
		tweenservice:Create(button, TweenInfo.new(0.15), {BackgroundTransparency = hover}):Play()
	end)
	button.MouseLeave:Connect(function()
		tweenservice:Create(button, TweenInfo.new(0.15), {BackgroundTransparency = normal}):Play()
	end)
end

local function makelabel(parent, text, font, size, x, y, labelwidth, labelheight, color)
	return create("TextLabel", {
		Size = UDim2.fromOffset(labelwidth, labelheight),
		Position = UDim2.fromOffset(x, y),
		BackgroundTransparency = 1,
		Font = font,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Text = text,
	}, parent)
end

local main = create("Frame", {
	Name = "main",
	Size = UDim2.fromOffset(width, height),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
}, gui)
paint(main, "BackgroundColor3", "secondary", 0.85)
roundable(main, 14)

local scale = create("UIScale", {Scale = 1}, main)

local function mainscale()
	if not mobile then
		return settings.mainscale
	end
	local camera = workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(width, height)
	local fit = math.min(1, (view.X - 24) / width, (view.Y - 24) / height)
	return fit * math.min(settings.mainscale, 1)
end

local function localmouse()
	local mouse = userinput:GetMouseLocation()
	local inset = guiservice:GetGuiInset()
	local origin = main.AbsolutePosition
	return (mouse.X - inset.X - origin.X) / scale.Scale, (mouse.Y - inset.Y - origin.Y) / scale.Scale
end

local background = create("Frame", {Name = "background", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, main)
local grid = create("Frame", {Name = "grid", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, background)

local function makelayer(name)
	return create("Frame", {Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, background)
end

ui.curllayer = makelayer("curl")
ui.dotlayer = makelayer("dots")
ui.firelayer = makelayer("fire")
ui.holelayer = makelayer("hole")
ui.auroralayer = makelayer("aurora")
ui.vizlayer = makelayer("visualizer")

local layers = {
	["curl flow"] = ui.curllayer,
	dots = ui.dotlayer,
	fire = ui.firelayer,
	["black hole"] = ui.holelayer,
	aurora = ui.auroralayer,
	visualizer = ui.vizlayer,
}

ui.oldbackground = create("ImageLabel", {
	Name = "2015",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop,
	Image = "rbxassetid://17896375545",
	Visible = false,
}, background)
layers["2015"] = ui.oldbackground

ui.imagebackground = create("ImageLabel", {
	Name = "image",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop,
	Image = "rbxassetid://" .. settings.imageid,
	ImageTransparency = 1 - settings.imageopacity,
	Visible = false,
}, background)

ui.gradientbackground = create("Frame", {
	Name = "gradient",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = white,
	BorderSizePixel = 0,
	Visible = false,
}, background)
local gradient = create("UIGradient", {
	Rotation = -45,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 0.55),
	}),
}, ui.gradientbackground)

for row = 1, rows do
	for column = 1, columns do
		local label = create("TextLabel", {
			Name = "cell",
			Size = UDim2.fromOffset(24, 22),
			Position = UDim2.fromOffset((column - 1) * 24, (row - 1) * 22),
			BackgroundTransparency = 1,
			Font = Enum.Font.Arcade,
			TextSize = 18,
			Text = "0",
			TextTransparency = 1,
		}, grid)
		table.insert(cells, {label = label, column = column, row = row})
	end
end

sidebar = create("Frame", {
	Name = "sidebar",
	Size = UDim2.new(0, 180, 1, 0),
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
	ZIndex = 2,
}, main)
paint(sidebar, "BackgroundColor3", "secondary", 0.92)
roundable(sidebar, 10)

separator = create("Frame", {
	Name = "separator",
	Size = UDim2.new(0, 1, 1, 0),
	Position = UDim2.fromOffset(180, 0),
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 3,
}, main)
paint(separator, "BackgroundColor3", "primary", 0.3)

local title = create("TextLabel", {
	Name = "title",
	Size = UDim2.new(1, 0, 0, 44),
	Position = UDim2.fromOffset(0, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextSize = 18,
	RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = '<font color="#8c8c8c" size="12">CS</font>  crimson lib',
}, sidebar)
create("UIPadding", {PaddingLeft = UDim.new(0, 22)}, title)
paint(title, "TextColor3", "primary", 0)

makelabel(sidebar, "v" .. ver, Enum.Font.Gotham, 11, 22, 50, 100, 14, gray)

local content = create("Frame", {
	Name = "content",
	Size = UDim2.new(1, -181, 1, 0),
	Position = UDim2.fromOffset(181, 0),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, main)

local header = create("TextLabel", {
	Name = "header",
	Size = UDim2.new(1, -48, 0, 34),
	Position = UDim2.fromOffset(24, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 26,
	TextColor3 = white,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "welcome",
}, content)

local headerline = create("Frame", {
	Name = "line",
	Size = UDim2.fromOffset(40, 3),
	Position = UDim2.fromOffset(24, 52),
	BorderSizePixel = 0,
}, content)
paint(headerline, "BackgroundColor3", "primary", 0)

local dragbar = create("Frame", {
	Name = "dragbar",
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundTransparency = 1,
	ZIndex = 10,
}, main)

local function spawntrail()
	local size = main.AbsoluteSize
	local ghost = create("Frame", {
		Name = "trail",
		Size = UDim2.fromOffset(size.X, size.Y),
		Position = main.Position,
		AnchorPoint = main.AnchorPoint,
		BackgroundColor3 = black,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		ZIndex = 0,
	}, gui)
	if settings.modern then
		create("UICorner", {CornerRadius = UDim.new(0, 14 * scale.Scale)}, ghost)
	end
	local tween = tweenservice:Create(ghost, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = primary,
		BackgroundTransparency = 1,
	})
	tween.Completed:Connect(function()
		ghost:Destroy()
	end)
	tween:Play()
end

dragbar.InputBegan:Connect(function(input)
	if ispress(input) then
		dragging = true
		dragstart = input.Position
		startposition = main.Position
	end
end)

local selector = create("Frame", {
	Name = "selector",
	Size = UDim2.new(1, 0, 0, 44),
	Position = UDim2.fromOffset(0, 84),
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	ZIndex = 1,
}, sidebar)
paint(selector, "BackgroundColor3", "primary", 0)
roundable(selector, 6)

local strip = create("Frame", {Name = "strip", Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0}, selector)
paint(strip, "BackgroundColor3", "primary", 0)
accent(strip, 4)

local function showpage(name)
	for pagename, page in pairs(pages) do
		page.Visible = pagename == name
	end
	header.Text = name == "dashboard" and "welcome" or name
	tweenservice:Create(selector, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.fromOffset(0, categoryoffsets[name])}):Play()
end

local function makecategory(name, positiony, icon)
	categoryoffsets[name] = positiony

	local button = create("TextButton", {
		Name = name,
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, positiony),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 2,
	}, sidebar)

	local label = create("TextLabel", {
		Name = "label",
		Size = UDim2.new(1, -56, 1, 0),
		Position = UDim2.fromOffset(56, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		TextColor3 = white,
		Text = name,
	}, button)

	local image = create("ImageLabel", {
		Name = "icon",
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromOffset(24, 12),
		BackgroundTransparency = 1,
		Image = "rbxassetid://" .. icon,
	}, button)
	paint(image, "ImageColor3", "primary", 0)

	local progress = 0
	local target = 0
	
	local function render()
		local word = ui.translate and ui.translate(name) or name
		local position = progress * (utf8.len(word) + 3)
		local parts = {}
		local index = 0
		for _, code in utf8.codes(word) do
			index = index + 1
			local amount = math.clamp((position - (index - 1)) / 3, 0, 1)
			parts[index] = '<font color="#' .. white:Lerp(primary, amount):ToHex() .. '">' .. utf8.char(code) .. "</font>"
		end
		label.Text = table.concat(parts)
	end

	table.insert(renderers, render)

	button.MouseEnter:Connect(function()
		target = 1
	end)

	button.MouseLeave:Connect(function()
		target = 0
	end)

	button.MouseButton1Click:Connect(function()
		playclick()
		showpage(name)
	end)

	table.insert(updaters, function(delta)
		if progress == target then
			return
		end
		if target > progress then
			progress = math.min(progress + delta * 5, 1)
		else
			progress = math.max(progress - delta * 5, 0)
		end
		render()
	end)
end

makecategory("dashboard", 84, 170940873)
makecategory("player", 132, 81489458260315)
makecategory("scripts", 180, 77860784119644)
if activegameurl then
	makecategory("game", 228, 16538185173)
	makecategory("settings", 276, 7059346373)
else
	makecategory("settings", 228, 7059346373)
end

local function makecard(parent, name, x, y, cardwidth, cardheight)
	local card = create("Frame", {
		Name = name,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(cardwidth, cardheight),
		BackgroundColor3 = black,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, parent)
	roundable(card, 8)
	local line = create("Frame", {Name = "line", Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0}, card)
	paint(line, "BackgroundColor3", "primary", 0)
	accent(line, 0)
	local heading = create("TextLabel", {
		Name = "heading",
		Size = UDim2.new(1, -32, 0, 16),
		Position = UDim2.fromOffset(16, 10),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.upper(name),
	}, card)
	paint(heading, "TextColor3", "primary", 0)
	return card
end

local function makestat(card, name, y)
	makelabel(card, name, Enum.Font.Gotham, 14, 16, y, 200, 20, gray)
	local value = makelabel(card, "-", Enum.Font.GothamMedium, 14, 16, y, 460, 20, white)
	value.TextXAlignment = Enum.TextXAlignment.Right
	return value
end

local function makescroll(name)
	local scroll = create("ScrollingFrame", {
		Name = name,
		Size = UDim2.new(1, 0, 1, -68),
		Position = UDim2.fromOffset(0, 68),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Visible = false,
	}, content)
	paint(scroll, "ScrollBarImageColor3", "primary", 0)
	create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
	create("UIPadding", {PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16)}, scroll)
	return scroll
end

local function makeheader(parent, text, order)
	local label = create("TextLabel", {
		Name = text,
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Text = string.upper(text),
		LayoutOrder = order,
	}, parent)
	paint(label, "TextColor3", "primary", 0)
	return label
end

local function makeslider(parent, name, order, minimum, maximum, start, rounding, formatter, onchange)
	local fmtfn = makefmt(formatter)

	local row = create("Frame", {Name = name, Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = order}, parent)

	create("TextLabel", {
		Name = "name",
		Size = UDim2.new(0.6, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
	}, row)

	local valuelabel = create("TextLabel", {
		Name = "value",
		Size = UDim2.new(0.4, 0, 0, 20),
		Position = UDim2.fromScale(0.6, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = gray,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	local hit = create("TextButton", {
		Name = "hit",
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 24),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
	}, row)

	local track = create("Frame", {
		Name = "track",
		Size = UDim2.new(1, 0, 0, 6),
		Position = UDim2.fromScale(0, 0.5),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = white,
		BorderSizePixel = 0,
	}, hit)
	roundable(track, 3)

	local trackgradient = create("UIGradient", {}, track)

	local knob = create("Frame", {
		Name = "knob",
		Size = UDim2.fromOffset(12, 12),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = white,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, track)

	local function show(value)
		local clamped = math.clamp(value, minimum, maximum)
		knob.Position = UDim2.new((clamped - minimum) / (maximum - minimum), 0, 0.5, 0)
		valuelabel.Text = fmtfn(math.floor(value * 100 + 0.5) / 100)
	end

	local slider

	local function update(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local value = minimum + (maximum - minimum) * alpha
		if rounding > 0 then
			value = math.floor(value / rounding + 0.5) * rounding
		end
		value = math.clamp(value, minimum, maximum)
		show(value)
		playslide(alpha)
		onchange(value)
	end

	hit.InputBegan:Connect(function(input)
		if ispress(input) then
			activeslider = update
			activeinput = input
			activerelease = slider.release
			local scroller = parent:IsA("ScrollingFrame") and parent or parent:FindFirstAncestorWhichIsA("ScrollingFrame")
			if scroller then
				scroller.ScrollingEnabled = false
			end
			update(input.Position.X)
		end
	end)

	show(start)

	slider = {row = row, gradient = trackgradient, set = show}
	return slider
end

local function maketoggle(parent, name, order, start, onchange)
	local state = start

	local row = create("TextButton", {
		Name = name,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = order,
	}, parent)

	create("TextLabel", {
		Name = "name",
		Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
	}, row)

	local track = create("Frame", {
		Name = "track",
		Size = UDim2.fromOffset(40, 18),
		Position = UDim2.new(1, -40, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BorderSizePixel = 0,
	}, row)
	roundable(track, 9)

	local knob = create("Frame", {
		Name = "knob",
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = white,
		BorderSizePixel = 0,
	}, track)
	roundable(knob, 7)

	local function paintstate()
		track.BackgroundColor3 = state and primary:Lerp(black, 0.2) or offcolor
	end

	local function place()
		return state and UDim2.fromOffset(24, 2) or UDim2.fromOffset(2, 2)
	end

	local function setstate(value)
		state = value
		paintstate()
		tweenservice:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = place()}):Play()
	end

	table.insert(renderers, paintstate)
	knob.Position = place()
	paintstate()

	row.MouseButton1Click:Connect(function()
		playclick()
		setstate(not state)
		onchange(state)
	end)

	return {set = setstate, row = row}
end

local function makebutton(parent, text, order)
	local button = create("TextButton", {
		Name = text,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = black,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		LayoutOrder = order,
	}, parent)
	create("UIPadding", {PaddingLeft = UDim.new(0, 12)}, button)
	roundable(button, 6)
	local stroke = create("UIStroke", {
		Thickness = 1,
		Transparency = 0.85,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)
	paint(stroke, "Color", "primary", 0.2)
	hoverfade(button, 0.6, 0.4)
	button.MouseEnter:Connect(function()
		tweenservice:Create(stroke, TweenInfo.new(0.15), {Transparency = 0.3}):Play()
	end)
	button.MouseLeave:Connect(function()
		tweenservice:Create(stroke, TweenInfo.new(0.15), {Transparency = 0.85}):Play()
	end)
	return button
end

local function makebox(parent, name, order, start, placeholder, onfocuslost)
	local row = create("Frame", {
		Name = name,
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
		Visible = false,
		LayoutOrder = order,
	}, parent)

	create("TextLabel", {
		Name = "name",
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
	}, row)

	local box = create("TextBox", {
		Name = "box",
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 22),
		BackgroundColor3 = black,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = white,
		PlaceholderText = placeholder,
		PlaceholderColor3 = gray,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = start,
	}, row)
	create("UIPadding", {PaddingLeft = UDim.new(0, 10)}, box)
	roundable(box, 6)

	box.FocusLost:Connect(function()
		onfocuslost(box.Text)
	end)

	return {row = row, box = box}
end

local homepage = create("Frame", {
	Name = "dashboard",
	Size = UDim2.new(1, 0, 1, -68),
	Position = UDim2.fromOffset(0, 68),
	BackgroundTransparency = 1,
}, content)
pages.dashboard = homepage

local updatestats
do
local madecard = makecard(homepage, "made by", 24, 0, 240, 92)
makelabel(madecard, "Crimson nullity", Enum.Font.GothamBold, 20, 16, 34, 208, 26, white)
makelabel(madecard, "creator of crimson lib", Enum.Font.Gotham, 13, 16, 62, 208, 18, gray)

local projectcard = makecard(homepage, "project", 276, 0, 240, 92)
makelabel(projectcard, "a swag hub with swag thingys", Enum.Font.Gotham, 14, 16, 34, 208, 44, white)

local statscard = makecard(homepage, "stats", 24, 104, 492, 212)
local playersvalue = makestat(statscard, "Players", 36)
local agevalue = makestat(statscard, "Server age", 64)
local sessionvalue = makestat(statscard, "Session time", 92)
local fpsvalue = makestat(statscard, "FPS", 120)
local pingvalue = makestat(statscard, "Ping", 148)
local filteringvalue = makestat(statscard, "Filtering enabled", 176)

local filtering = true
local filteringok, filteringresult = pcall(function()
	return workspace.FilteringEnabled
end)
if filteringok and type(filteringresult) == "boolean" then
	filtering = filteringresult
end
filteringvalue.Text = tostring(filtering)

if not filtering then
	table.insert(updaters, function()
		filteringvalue.TextColor3 = Color3.fromHSV(os.clock() * 0.5 % 1, 1, 1)
	end)
end

local green = Color3.fromRGB(80, 220, 100)
local yellow = Color3.fromRGB(245, 220, 70)
local orange = Color3.fromRGB(255, 150, 50)
local red = Color3.fromRGB(255, 70, 70)

local function formatage(seconds)
	local total = math.floor(seconds)
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	if hours > 0 then
		return hours .. "h " .. minutes .. "m"
	end
	return minutes .. "m"
end

function updatestats(fps)
	playersvalue.Text = #players:GetPlayers() .. " / " .. players.MaxPlayers
	agevalue.Text = formatage(workspace.DistributedGameTime)
	sessionvalue.Text = formatage(os.clock() - sessionstart)
	fpsvalue.Text = tostring(math.floor(fps + 0.5))
	fpsvalue.TextColor3 = fps >= 55 and green or fps >= 40 and yellow or fps >= 25 and orange or red
	local ok, ping = pcall(function()
		return player:GetNetworkPing() * 1000
	end)
	pingvalue.Text = ok and (math.floor(ping + 0.5) .. " ms") or "-"
	if ok then
		pingvalue.TextColor3 = ping <= 80 and green or ping <= 150 and yellow or ping <= 250 and orange or red
	end
end

local statstimer = 0
local framecount = 0
table.insert(updaters, function(delta)
	statstimer = statstimer + delta
	framecount = framecount + 1
	if statstimer < 0.5 then
		return
	end
	local fps = framecount / statstimer
	statstimer = 0
	framecount = 0
	if homepage.Visible and main.Visible then
		updatestats(fps)
	end
end)
end

if workspace.CurrentCamera then
	settings.fov = math.floor(workspace.CurrentCamera.FieldOfView + 0.5)
end
settings.cameradistance = math.min(math.floor(player.CameraMaxZoomDistance + 0.5), 200)

if mobile then
	settings.fps = 20
end

local defaults = {}
for key, value in pairs(settings) do
	defaults[key] = value
end
local origminzoom = player.CameraMinZoomDistance
local origmaxzoom = player.CameraMaxZoomDistance

local playerscroll = makescroll("player")
pages.player = playerscroll

local function setzoom(value)
	local minimum = value
	local maximum = value
	if value >= 200 then
		minimum = 0.5
		maximum = 100000
	end
	pcall(function()
		player.CameraMinZoomDistance = 0.5
	end)
	pcall(function()
		player.CameraMaxZoomDistance = maximum
	end)
	pcall(function()
		player.CameraMinZoomDistance = minimum
	end)
end

local prevfov = settings.fov
local prevdist = settings.cameradistance
local originals = {}

loadcfg(settings)

if settings.theme == "modern" then
	settings.theme = "perlin"
	settings.modern = true
end

primary = hsl(settings.hue, settings.saturation, settings.light)
secondary = hsl(settings.hue2, settings.saturation2, settings.light2)
ui.imagebackground.Image = "rbxassetid://" .. settings.imageid
ui.imagebackground.ImageTransparency = 1 - settings.imageopacity

if settings.fov ~= prevfov then
	fovchanged = true
end
if settings.cameradistance ~= prevdist then
	setzoom(settings.cameradistance)
end
if settings.gameplaypaused then
	pcall(function()
		guiservice:SetGameplayPausedNotificationEnabled(false)
	end)
end

local function distanceformat(value)
	return value >= 200 and "max" or tostring(value)
end

local function setnoclip(state)
	settings.noclip = state
	if not state then
		local character = player.Character
		if character then
			for _, name in ipairs({"HumanoidRootPart", "Head", "Torso", "UpperTorso", "LowerTorso"}) do
				local part = character:FindFirstChild(name)
				if part then
					part.CanCollide = true
				end
			end
		end
	end
end

local function remember(property)
	local current = humanoid()
	if current and originals[property] == nil then
		originals[property] = current[property]
	end
end

local function restore()
	walkchanged = false
	jumpchanged = false
	hipchanged = false
	local current = humanoid()
	if current then
		for property, value in pairs(originals) do
			pcall(function()
				current[property] = value
			end)
		end
	end
	table.clear(originals)
end

table.insert(connections, player.CharacterAdded:Connect(function()
	table.clear(originals)
end))

makeheader(playerscroll, "movement", 1)

ui.walkslider = makeslider(playerscroll, "walk speed", 2, 0, 200, settings.walkspeed, 1, nil, function(value)
	remember("WalkSpeed")
	settings.walkspeed = value
	walkchanged = true
end)

ui.jumpslider = makeslider(playerscroll, "jump power", 3, 0, 300, settings.jumppower, 1, nil, function(value)
	remember("JumpPower")
	settings.jumppower = value
	jumpchanged = true
end)

ui.hipslider = makeslider(playerscroll, "hip height", 4, 0, 30, settings.hipheight, 0.5, nil, function(value)
	remember("HipHeight")
	settings.hipheight = value
	hipchanged = true
end)

table.insert(updaters, function()
	local current = humanoid()
	if not current or not main.Visible then
		return
	end
	if not walkchanged then
		settings.walkspeed = current.WalkSpeed
		ui.walkslider.set(current.WalkSpeed)
	end
	if not jumpchanged then
		settings.jumppower = current.JumpPower
		ui.jumpslider.set(current.JumpPower)
	end
	if not hipchanged then
		settings.hipheight = current.HipHeight
		ui.hipslider.set(current.HipHeight)
	end
end)

ui.nocliptoggle = maketoggle(playerscroll, "noclip", 5, settings.noclip, setnoclip)

ui.infjumptoggle = maketoggle(playerscroll, "infinite jump", 6, settings.infjump, function(state)
	settings.infjump = state
end)

ui.respawntoggle = maketoggle(playerscroll, "quick respawn", 6, settings.quickrespawn, function(state)
	settings.quickrespawn = state
end)

ui.forcebutton = makebutton(playerscroll, "force reset", 6)
ui.forcebutton.MouseButton1Click:Connect(function()
	playclick()
	local current = humanoid()
	if current then
		current:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
		current.Health = 0
		current:ChangeState(Enum.HumanoidStateType.Dead)
		current.Parent:BreakJoints()
	end
end)

do
	local deathspot

	local function watch(character)
		local current = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not current or not root then
			return
		end
		if deathspot and settings.quickrespawn then
			task.wait(0.2)
			character:PivotTo(deathspot)
		end
		deathspot = nil
		table.insert(connections, current.Died:Connect(function()
			if settings.quickrespawn then
				deathspot = root.CFrame
			end
		end))
	end

	table.insert(connections, player.CharacterAdded:Connect(watch))
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

makeheader(playerscroll, "camera", 7)

ui.fovslider = makeslider(playerscroll, "field of view", 8, 30, 120, settings.fov, 1, nil, function(value)
	settings.fov = value
	fovchanged = true
	savecfg(settings)
end)

ui.distanceslider = makeslider(playerscroll, "camera distance", 9, 1, 200, settings.cameradistance, 1, distanceformat, function(value)
	settings.cameradistance = value
	setzoom(value)
	savecfg(settings)
end)

ui.followtoggle = maketoggle(playerscroll, "camera follows head", 10, settings.followhead, function(state)
	settings.followhead = state
	savecfg(settings)
	if not state then
		local camera = workspace.CurrentCamera
		local current = humanoid()
		if camera and current then
			camera.CameraSubject = current
		end
	end
end)

ui.resetbutton = makebutton(playerscroll, "reset camera", 11)

ui.resetbutton.MouseButton1Click:Connect(function()
	playclick()
	fovchanged = false
	settings.fov = 70
	ui.fovslider.set(70)
	settings.followhead = false
	ui.followtoggle.set(false)
	local maximum = math.min(starterplayer.CameraMaxZoomDistance, 200)
	settings.cameradistance = maximum
	ui.distanceslider.set(maximum)
	pcall(function()
		player.CameraMinZoomDistance = starterplayer.CameraMinZoomDistance
		player.CameraMaxZoomDistance = starterplayer.CameraMaxZoomDistance
		player.CameraMode = Enum.CameraMode.Classic
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 70
		camera.CameraType = Enum.CameraType.Custom
		local current = humanoid()
		if current then
			camera.CameraSubject = current
		end
	end
	savecfg(settings)
end)

local scriptsscroll = makescroll("scripts")
pages.scripts = scriptsscroll

makeheader(scriptsscroll, "loader", -1)

local search = makebox(scriptsscroll, "search", 0, "", "type a script name", function() end)
search.row.Visible = true

if mobile then
	local warning = makelabel(scriptsscroll, "keep in mind that some scripts do not support mobile!", Enum.Font.GothamMedium, 13, 0, 0, 0, 34, Color3.fromRGB(245, 220, 70))
	warning.Size = UDim2.new(1, 0, 0, 34)
	warning.LayoutOrder = -2
end

local scriptnames = {}
for name in pairs(scripts) do
	table.insert(scriptnames, name)
end
table.sort(scriptnames)

for index, name in ipairs(scriptnames) do
	local button = makebutton(scriptsscroll, name, index)
	search.box:GetPropertyChangedSignal("Text"):Connect(function()
		button.Visible = string.find(name:lower(), search.box.Text:lower(), 1, true) ~= nil
	end)
	button.MouseButton1Click:Connect(function()
		if settings.theme == "2015" then
			ui.executesound:Play()
		else
			playclick()
		end
		button.Text = name .. "  (loading)"
		task.spawn(function()
			local ok = pcall(function()
				loadstring(game:HttpGet(scripts[name]))()
			end)
			button.Text = name .. (ok and "  (executed)" or "  (failed)")
			task.wait(2)
			button.Text = name
		end)
	end)
end

if activegameurl then
	local gamescroll = makescroll("game")
	pages.game = gamescroll

	local reloadbutton
	local container
	local moduleconnections = {}
	local moduleupdaters = {}

	table.insert(updaters, function(delta)
		for _, updater in ipairs(moduleupdaters) do
			updater(delta)
		end
	end)

	local gameapi = {
		player = player,
		connections = moduleconnections,
		updaters = moduleupdaters,
		placeid = game.PlaceId,
		gameid = game.GameId,
		create = create,
		paint = paint,
		roundable = roundable,
		accent = accent,
		tween = tweenservice,
		getcolors = function()
			return primary, secondary
		end,
		header = function(text, order)
			return makeheader(container, text, order or 1)
		end,
		button = function(text, order, fn)
			local b = makebutton(container, text, order or 2)
			if fn then
				b.MouseButton1Click:Connect(function()
					playclick()
					fn()
				end)
			end
			return b
		end,
		toggle = function(name, order, start, fn)
			return maketoggle(container, name, order or 3, start or false, function(state)
				playclick()
				if fn then
					fn(state)
				end
			end)
		end,
		slider = function(name, order, minv, maxv, start, step, fmt, fn)
			return makeslider(container, name, order or 4, minv, maxv, start, step or 1, fmt, fn or function() end)
		end,
		box = function(name, order, start, placeholder, fn)
			return makebox(container, name, order or 5, start or "", placeholder or "", fn or function() end)
		end,
	}

	makeheader(gamescroll, "module", 0)
	local statusbutton = makebutton(gamescroll, "status: loading game module...", 1)
	reloadbutton = makebutton(gamescroll, "reload module", 2)
	local loading = false

	local function clearmodule()
		for _, connection in ipairs(moduleconnections) do
			pcall(function()
				connection:Disconnect()
			end)
		end
		table.clear(moduleconnections)
		table.clear(moduleupdaters)
		if container then
			container:Destroy()
		end
		for _, list in ipairs({themed, roundables, accents}) do
			for index = #list, 1, -1 do
				local object = list[index].object
				if not object:IsDescendantOf(gui) then
					table.remove(list, index)
				end
			end
		end
	end

	local function loadmodule()
		if loading then
			return
		end
		loading = true
		clearmodule()
		container = create("Frame", {
			Name = "container",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 3,
		}, gamescroll)
		create("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, container)
		gameapi.parent = container
		statusbutton.Text = "status: loading game module..."
		task.spawn(function()
			local ok, raw = pcall(function()
				return game:HttpGet(activegameurl .. "?t=" .. os.time(), true)
			end)
			if ok and type(raw) == "string" and #raw > 0 then
				local fn, err = loadstring(raw)
				if fn then
					local ran, problem = pcall(fn, gameapi)
					if ran then
						statusbutton.Text = "status: loaded (" .. tostring(game.PlaceId) .. ")"
					else
						statusbutton.Text = "status: runtime error"
						warn("[crimson lib] game module error: " .. tostring(problem))
					end
				else
					statusbutton.Text = "status: compile error"
					warn("[crimson lib] game compile error: " .. tostring(err))
				end
			else
				statusbutton.Text = "status: failed to fetch module"
			end
			if settings.modern then
				setcorners(true)
			end
			applytheme()
			loading = false
		end)
	end

	reloadbutton.MouseButton1Click:Connect(function()
		playclick()
		loadmodule()
	end)

	task.defer(loadmodule)
	table.insert(connections, {Disconnect = clearmodule})
end

local settingsscroll = makescroll("settings")
pages.settings = settingsscroll

local function reveal(object, top)
	task.spawn(function()
		task.wait(0.06)
		local size = hubopen and mainscale() or 1
		local bottom = object.AbsolutePosition.Y + object.AbsoluteSize.Y
		local windowbottom = settingsscroll.AbsolutePosition.Y + settingsscroll.AbsoluteSize.Y
		local room = top.AbsolutePosition.Y - settingsscroll.AbsolutePosition.Y
		local move = math.min(bottom - windowbottom, room) / size
		if move > 0 then
			local goal = settingsscroll.CanvasPosition + Vector2.new(0, move + 8)
			tweenservice:Create(settingsscroll, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CanvasPosition = goal}):Play()
		end
	end)
end

ui.keyheader = makeheader(settingsscroll, "keybinds", 1)

ui.keybutton = makebutton(settingsscroll, "toggle hub: " .. settings.togglekey, 2)

ui.keybutton.MouseButton1Click:Connect(function()
	playclick()
	listening = true
	ui.keybutton.Text = "toggle hub: press a key... (esc to cancel)"
end)

makeheader(settingsscroll, "preferences", 3)

ui.primaryhue = makeslider(settingsscroll, "primary hue", 4, 0, 1, settings.hue, 0, percentformat, function(value)
	settings.hue = value
	applytheme()
	savecfg(settings)
end)

ui.primarysaturation = makeslider(settingsscroll, "primary saturation", 5, 0, 1, settings.saturation, 0, percentformat, function(value)
	settings.saturation = value
	applytheme()
	savecfg(settings)
end)

ui.primarylight = makeslider(settingsscroll, "primary lightness", 6, 0, 1, settings.light, 0, percentformat, function(value)
	settings.light = value
	applytheme()
	savecfg(settings)
end)

ui.secondaryhue = makeslider(settingsscroll, "secondary hue", 7, 0, 1, settings.hue2, 0, percentformat, function(value)
	settings.secondaryedited = true
	settings.hue2 = value
	applytheme()
	savecfg(settings)
end)

ui.secondarysaturation = makeslider(settingsscroll, "secondary saturation", 8, 0, 1, settings.saturation2, 0, percentformat, function(value)
	settings.secondaryedited = true
	settings.saturation2 = value
	applytheme()
	savecfg(settings)
end)

ui.secondarylight = makeslider(settingsscroll, "secondary lightness", 9, 0, 1, settings.light2, 0, percentformat, function(value)
	settings.secondaryedited = true
	settings.light2 = value
	applytheme()
	savecfg(settings)
end)

local rainbow = {}
for step = 0, 6 do
	table.insert(rainbow, ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step / 6, 1, 1)))
end
ui.primaryhue.gradient.Color = ColorSequence.new(rainbow)
ui.secondaryhue.gradient.Color = ColorSequence.new(rainbow)

ui.autotoggle = maketoggle(settingsscroll, "auto change color", 10, settings.autocolor, function(state)
	settings.autocolor = state
	savecfg(settings)
end)

ui.moderntoggle = maketoggle(settingsscroll, "modern design", 10, settings.modern, function(state)
	settings.modern = state
	setcorners(state)
	savecfg(settings)
end)

ui.trailtoggle = maketoggle(settingsscroll, "drag trail", 11, settings.dragtrail, function(state)
	settings.dragtrail = state
	savecfg(settings)
end)

local function updatebutton()
	holder.Visible = ready and (mobile or not settings.hidebutton)
end

ui.hidetoggle = maketoggle(settingsscroll, "hide open button", 12, settings.hidebutton, function(state)
	settings.hidebutton = state
	updatebutton()
	savecfg(settings)
end)

local function setgameplaypaused(state)
	settings.gameplaypaused = state
	pcall(function()
		guiservice:SetGameplayPausedNotificationEnabled(not state)
	end)
	savecfg(settings)
end

ui.pausedtoggle = maketoggle(settingsscroll, "hide gameplay paused", 13, settings.gameplaypaused, setgameplaypaused)

ui.autoruntoggle = maketoggle(settingsscroll, "execute after teleport", 13, settings.autorun, function(state)
	settings.autorun = state
	savecfg(settings)
end)

local language
do
	local localization = game:GetService("LocalizationService")
	local locale = localization.RobloxLocaleId:sub(1, 2):lower()
	if locale == "pt" or locale == "es" then
		language = locale
	else
		local ok, country = pcall(function()
			return localization:GetCountryRegionForPlayerAsync(player)
		end)
		if ok then
			local spanish = {ES = true, MX = true, AR = true, CO = true, CL = true, PE = true, VE = true, EC = true, GT = true, CU = true, BO = true, DO = true, HN = true, PY = true, SV = true, NI = true, CR = true, PA = true, UY = true, PR = true}
			if country == "BR" or country == "PT" then
				language = "pt"
			elseif spanish[country] then
				language = "es"
			end
		end
	end
end

local words = {}
local originaltext = setmetatable({}, {__mode = "k"})
local shown = setmetatable({}, {__mode = "k"})

local function upper(text)
	local result = text:upper()
	for low, high in pairs({["á"] = "Á", ["ã"] = "Ã", ["â"] = "Â", ["ç"] = "Ç", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í", ["ó"] = "Ó", ["õ"] = "Õ", ["ô"] = "Ô", ["ú"] = "Ú", ["ñ"] = "Ñ"}) do
		result = result:gsub(low, high)
	end
	return result
end

local function translate(text)
	local list = settings.translate and language and words[language]
	if not list then
		return text
	end
	local found = list[text:lower()]
	if found then
		if text == text:upper() then
			return upper(found)
		elseif text:match("^%u") then
			return found:sub(1, 1):upper() .. found:sub(2)
		end
		return found
	end
	local name, state = text:match("^(.-)  %((%a+)%)$")
	if name then
		return translate(name) .. "  (" .. translate(state) .. ")"
	end
	local key, value = text:match("^([^:<]+): (.+)$")
	if key then
		return translate(key) .. ": " .. translate(value)
	end
	return text
end

local function refresh(object)
	local property = object:IsA("TextBox") and "PlaceholderText" or "Text"
	if object[property] ~= shown[object] then
		originaltext[object] = object[property]
	end
	shown[object] = translate(originaltext[object])
	if object[property] ~= shown[object] then
		object[property] = shown[object]
	end
end

local function watchtext(object)
	if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
		if object.Name == "log" or object.Name == "letter" or object:IsDescendantOf(background) then
			return
		end
		local property = object:IsA("TextBox") and "PlaceholderText" or "Text"
		object:GetPropertyChangedSignal(property):Connect(function()
			refresh(object)
		end)
		refresh(object)
	end
end

local function refreshall()
	for _, object in ipairs(gui:GetDescendants()) do
		if originaltext[object] then
			refresh(object)
		end
	end
	if primary then
		for _, renderer in ipairs(renderers) do
			renderer()
		end
	end
end

ui.translate = translate

ui.translatetoggle = nil
if language then
	ui.translatetoggle = maketoggle(settingsscroll, "automatic translation", 13, settings.translate, function(state)
		settings.translate = state
		savecfg(settings)
		refreshall()
	end)
end

if mobile then
	ui.keyheader.Visible = false
	ui.keybutton.Visible = false
end

makeheader(settingsscroll, "ui scaling", 14)

ui.openscale = nil

ui.mainsizeslider = makeslider(settingsscroll, "main size", 15, 0.5, 1.5, settings.mainscale, 0.05, multiplierformat, function(value)
	settings.mainscale = value
end)
ui.mainsizeslider.release = function()
	if hubopen then
		scale.Scale = mainscale()
	end
	savecfg(settings)
end

ui.buttonsizeslider = makeslider(settingsscroll, "button size", 16, 0.6, 1.6, settings.buttonscale, 0.05, multiplierformat, function(value)
	settings.buttonscale = value
	if ready and ui.openscale then
		ui.openscale.Scale = value
	end
	savecfg(settings)
end)

ui.hidetoggle.row.Visible = not mobile

makeheader(settingsscroll, "theme", 17)

local fx = (function()
local drops = {}
local curlparticles = {}
local dotparticles = {}
local fireparticles = {}
local diskpixels = {}
local halopixels = {}
local sparkles = {}
local dotcolumns = 20
local dotrows = 13
local curlcount = 220
local firecount = 130
local firerate = 130
local holex = 448
local holey = 220
local holeradius = 30
local lastmousex
local lastmousey
local fireaccum = 0
local firenext = 0
local function stepperlin()
	local clock = os.clock()
	for _, cell in ipairs(cells) do
		local shape = math.noise(cell.column * 0.1 + clock * 0.2 + 0.5, cell.row * 0.12 + clock * 0.1 + 0.5, clock * 0.35)
		local brightness = math.clamp(shape * 2 + 0.5, 0, 1)
		cell.label.TextTransparency = 1 - brightness * brightness * 0.35
		local pick = math.noise(cell.column * 0.25 + 50.5, cell.row * 0.25 + 50.5, clock * 0.3)
		local index = math.clamp(math.floor((pick + 0.5) * #letters) + 1, 1, #letters)
		local character = letters:sub(index, index)
		if cell.label.Text ~= character then
			cell.label.Text = character
		end
	end
end

local function resetrain()
	for column = 1, columns do
		drops[column] = {head = -math.random(0, 20), speed = math.random(6, 14), length = math.random(6, 14)}
	end
end

local function stephackerman(delta)
	local headcolor = primary:Lerp(white, 0.7)
	for column = 1, columns do
		local drop = drops[column]
		drop.head = drop.head + drop.speed * delta
		if drop.head - drop.length > rows then
			drop.head = -math.random(0, 8)
			drop.speed = math.random(6, 14)
			drop.length = math.random(6, 14)
		end
	end
	for _, cell in ipairs(cells) do
		local drop = drops[cell.column]
		local distance = drop.head - cell.row
		local label = cell.label
		if distance >= 0 and distance <= drop.length then
			label.TextTransparency = 1 - (1 - distance / drop.length) * 0.6
			local wanted = primary
			if distance < 1 then
				label.Text = randomletter()
				wanted = headcolor
			end
			if label.TextColor3 ~= wanted then
				label.TextColor3 = wanted
			end
		else
			label.TextTransparency = 1
		end
	end
end

local curlterms = {
	{m = 1, n = 1, w = 0.5, p = 0, a = 3000},
	{m = 2, n = 1, w = -0.4, p = 1.3, a = 2000},
	{m = 1, n = 2, w = 0.35, p = 2.1, a = 2000},
	{m = 3, n = 2, w = -0.25, p = 0.7, a = 1200},
}

for _, term in ipairs(curlterms) do
	term.km = math.pi * 2 * term.m / width
	term.kn = math.pi * 2 * term.n / height
end

local function newcurlframe()
	return create("Frame", {
		Name = "streak",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(4, 2),
		BorderSizePixel = 0,
		BackgroundColor3 = primary,
		Visible = false,
	}, ui.curllayer)
end

local function setupcurl()
	if #curlparticles == 0 then
		for index = 1, curlcount do
			curlparticles[index] = {frame = newcurlframe(), twinx = newcurlframe(), twiny = newcurlframe(), x = 0, y = 0}
		end
	end
	for _, particle in ipairs(curlparticles) do
		particle.x = math.random() * width
		particle.y = math.random() * height
		local transparency = 1 - (0.25 + math.random() * 0.55)
		particle.frame.BackgroundTransparency = transparency
		particle.twinx.BackgroundTransparency = transparency
		particle.twiny.BackgroundTransparency = transparency
		particle.frame.Visible = true
		particle.twinx.Visible = false
		particle.twiny.Visible = false
	end
end

local function placetwin(twin, offsetx, offsety, x, y, size, rotation)
	if offsetx ~= 0 or offsety ~= 0 then
		twin.Visible = true
		twin.Size = size
		twin.Rotation = rotation
		twin.Position = UDim2.fromOffset(x + offsetx, y + offsety)
	elseif twin.Visible then
		twin.Visible = false
	end
end

local function stepcurl(delta)
	delta = math.min(delta, 0.1)
	local time = os.clock()
	local margin = 26
	for _, particle in ipairs(curlparticles) do
		local vx = 0
		local vy = 0
		for _, term in ipairs(curlterms) do
			local wave = math.cos(term.km * particle.x + term.kn * particle.y + term.w * time + term.p) * term.a
			vx = vx + wave * term.kn
			vy = vy - wave * term.km
		end
		particle.x = (particle.x + vx * delta) % width
		particle.y = (particle.y + vy * delta) % height
		local speed = math.sqrt(vx * vx + vy * vy)
		local size = UDim2.fromOffset(3 + speed * 0.14, 2)
		local rotation = math.deg(math.atan2(vy, vx))
		particle.frame.Size = size
		particle.frame.Rotation = rotation
		particle.frame.Position = UDim2.fromOffset(particle.x, particle.y)
		local offsetx = 0
		if particle.x < margin then
			offsetx = width
		elseif particle.x > width - margin then
			offsetx = -width
		end
		local offsety = 0
		if particle.y < margin then
			offsety = height
		elseif particle.y > height - margin then
			offsety = -height
		end
		placetwin(particle.twinx, offsetx, 0, particle.x, particle.y, size, rotation)
		placetwin(particle.twiny, 0, offsety, particle.x, particle.y, size, rotation)
	end
end

local function setupdots()
	if #dotparticles == 0 then
		for index = 1, dotcolumns * dotrows do
			local frame = create("Frame", {
				Name = "dot",
				Size = UDim2.fromOffset(3, 3),
				BackgroundColor3 = primary,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, ui.dotlayer)
			dotparticles[index] = {frame = frame, x = 0, y = 0, vx = 0, vy = 0, homex = 0, homey = 0}
		end
	end
	for index, particle in ipairs(dotparticles) do
		local column = (index - 1) % dotcolumns
		local row = (index - 1) // dotcolumns
		particle.homex = (column + 0.5) * (width / dotcolumns)
		particle.homey = (row + 0.5) * (height / dotrows)
		particle.x = particle.homex
		particle.y = particle.homey
		particle.vx = 0
		particle.vy = 0
		particle.frame.Size = UDim2.fromOffset(3, 3)
		particle.frame.BackgroundTransparency = 0.88
		particle.frame.Position = UDim2.fromOffset(particle.x - 1.5, particle.y - 1.5)
	end
end

local function stepdots(delta)
	delta = math.min(delta, 0.05)
	local mousex, mousey = localmouse()
	local damping = math.exp(-delta * 6)
	for _, particle in ipairs(dotparticles) do
		local dx = particle.x - mousex
		local dy = particle.y - mousey
		local distance = math.sqrt(dx * dx + dy * dy)
		local ax = (particle.homex - particle.x) * 40
		local ay = (particle.homey - particle.y) * 40
		if distance < 120 and distance > 0.01 then
			local push = (1 - distance / 120) * 3500
			ax = ax + dx / distance * push
			ay = ay + dy / distance * push
		end
		particle.vx = (particle.vx + ax * delta) * damping
		particle.vy = (particle.vy + ay * delta) * damping
		particle.x = particle.x + particle.vx * delta
		particle.y = particle.y + particle.vy * delta
		local glow = math.clamp(1 - distance / 170, 0, 1)
		glow = glow * glow
		local size = 3 + glow * 4
		particle.frame.Size = UDim2.fromOffset(size, size)
		particle.frame.BackgroundTransparency = 1 - (0.12 + glow * 0.88)
		particle.frame.Position = UDim2.fromOffset(particle.x - size / 2, particle.y - size / 2)
	end
end

local function setupfire()
	if #fireparticles == 0 then
		for index = 1, firecount do
			fireparticles[index] = {
				label = create("TextLabel", {
					Name = "flame",
					Size = UDim2.fromOffset(16, 16),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Font = Enum.Font.Code,
					TextSize = 16,
					Text = "@",
					Visible = false,
				}, ui.firelayer),
				active = false,
				x = 0,
				y = 0,
				vx = 0,
				vy = 0,
				age = 0,
				life = 1,
				seed = math.random() * 6,
			}
		end
	end
	for _, particle in ipairs(fireparticles) do
		particle.active = false
		particle.label.Visible = false
	end
	lastmousex = nil
	lastmousey = nil
	fireaccum = 0
end

local function spawnfire(x, y, vx, vy)
	local size = settings.firesize
	for _ = 1, #fireparticles do
		firenext = firenext % #fireparticles + 1
		local particle = fireparticles[firenext]
		if not particle.active then
			particle.active = true
			particle.x = x + math.random(-5, 5) * size
			particle.y = y + math.random(-3, 3) * size
			particle.vx = vx * 0.35 + math.random(-25, 25) * math.sqrt(size)
			particle.vy = vy * 0.35 - math.random(40, 90) * math.sqrt(size)
			particle.age = 0
			particle.life = 0.5 + math.random() * 0.6
			particle.label.Visible = true
			return
		end
	end
end

local function stepfire(delta)
	delta = math.min(delta, 0.1)
	local time = os.clock()
	local size = settings.firesize
	local mousex, mousey = localmouse()
	local inside = mousex >= 0 and mousex <= width and mousey >= 0 and mousey <= height
	local mousevx = 0
	local mousevy = 0
	if lastmousex then
		mousevx = math.clamp((mousex - lastmousex) / delta, -1200, 1200)
		mousevy = math.clamp((mousey - lastmousey) / delta, -1200, 1200)
	end
	lastmousex = mousex
	lastmousey = mousey
	if inside then
		fireaccum = fireaccum + firerate * delta
		while fireaccum >= 1 do
			fireaccum = fireaccum - 1
			spawnfire(mousex, mousey, mousevx, mousevy)
		end
	else
		fireaccum = 0
	end
	local young = primary:Lerp(white, 0.8)
	local dying = primary:Lerp(black, 0.75)
	local drag = math.exp(-delta * 2.2)
	local rise = 170 * math.sqrt(size)
	for _, particle in ipairs(fireparticles) do
		if particle.active then
			particle.age = particle.age + delta
			if particle.age >= particle.life then
				particle.active = false
				particle.label.Visible = false
			else
				local life = particle.age / particle.life
				particle.vx = particle.vx * drag + math.sin(time * 9 + particle.seed) * 40 * size * delta
				particle.vy = particle.vy * drag - rise * delta
				particle.x = particle.x + particle.vx * delta
				particle.y = particle.y + particle.vy * delta
				local label = particle.label
				label.Position = UDim2.fromOffset(particle.x, particle.y)
				label.TextSize = math.clamp(math.floor((18 - 9 * life) * size), 4, 100)
				label.TextTransparency = 0.05 + 0.95 * life * life
				if life < 0.4 then
					label.TextColor3 = young:Lerp(primary, life / 0.4)
				else
					label.TextColor3 = primary:Lerp(dying, (life - 0.4) / 0.6)
				end
				if math.random() < 0.35 then
					local pool = "@#&%"
					if life > 0.65 then
						pool = "^~':.,`"
					elseif life > 0.3 then
						pool = "*+x%"
					end
					local index = math.random(1, #pool)
					label.Text = pool:sub(index, index)
				end
			end
		end
	end
end

local function snap(value)
	return math.floor(value / 4 + 0.5) * 4
end

local function setuphole()
	if #diskpixels == 0 then
		for _ = 1, 240 do
			local radius = 34 + math.random() ^ 1.6 * 118
			local frame = create("Frame", {
				Name = "pixel",
				Size = UDim2.fromOffset(4, 4),
				BackgroundTransparency = 0.1 + (radius - 34) / 118 * 0.55,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, ui.holelayer)
			table.insert(diskpixels, {
				frame = frame,
				radius = radius,
				angle = math.random() * math.pi * 2,
				speed = 300 / radius ^ 1.5,
				phase = math.random() * 6.28,
			})
		end
		for row = -holeradius, holeradius - 4, 4 do
			local middle = row + 2
			local half = math.sqrt(holeradius * holeradius - middle * middle)
			local barwidth = math.floor(half * 2 / 4) * 4
			if barwidth > 0 then
				create("Frame", {
					Name = "void",
					Size = UDim2.fromOffset(barwidth, 4),
					Position = UDim2.fromOffset(holex - barwidth / 2, holey + row),
					BackgroundColor3 = black,
					BorderSizePixel = 0,
					ZIndex = 2,
				}, ui.holelayer)
			end
		end
		for index = 1, 56 do
			local frame = create("Frame", {
				Name = "halo",
				Size = UDim2.fromOffset(4, 4),
				BorderSizePixel = 0,
				ZIndex = 4,
			}, ui.holelayer)
			table.insert(halopixels, {frame = frame, angle = index / 56 * math.pi * 2, phase = math.random() * 6.28})
		end
		for _ = 1, 70 do
			local angle = math.random() * math.pi * 2
			local radius = 60 + math.random() * 220
			local x = math.clamp(holex + math.cos(angle) * radius, 6, width - 6)
			local y = math.clamp(holey + math.sin(angle) * radius, 6, height - 6)
			local size = math.random(1, 2) * 2
			local frame = create("Frame", {
				Name = "sparkle",
				Size = UDim2.fromOffset(size, size),
				Position = UDim2.fromOffset(math.floor(x / 2) * 2, math.floor(y / 2) * 2),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 1,
			}, ui.holelayer)
			table.insert(sparkles, {frame = frame, speed = 1 + math.random() * 2.5, phase = math.random() * 6.28})
		end
	end
end

local function stephole(delta)
	delta = math.min(delta, 0.1)
	local time = os.clock()
	local hue, saturation, value = primary:ToHSV()
	local tilt = math.rad(-18)
	local costilt = math.cos(tilt)
	local sintilt = math.sin(tilt)
	for _, pixel in ipairs(diskpixels) do
		pixel.angle = pixel.angle + pixel.speed * delta
		local sine = math.sin(pixel.angle)
		local px = pixel.radius * math.cos(pixel.angle)
		local py = pixel.radius * 0.3 * sine
		local x = holex + px * costilt - py * sintilt
		local y = holey + px * sintilt + py * costilt
		local frame = pixel.frame
		frame.Position = UDim2.fromOffset(snap(x), snap(y))
		local zindex = sine > 0 and 3 or 1
		if frame.ZIndex ~= zindex then
			frame.ZIndex = zindex
		end
		local heat = 1 - (pixel.radius - 34) / 118
		local base = Color3.fromHSV((hue + 0.05 * math.sin(time * 0.6 + pixel.phase)) % 1, saturation, value)
		local color = base:Lerp(white, heat * 0.55)
		if sine <= 0 then
			color = color:Lerp(black, 0.35)
		end
		frame.BackgroundColor3 = color
	end
	local ring = holeradius + 4
	for _, pixel in ipairs(halopixels) do
		local angle = pixel.angle + time * 0.25
		pixel.frame.Position = UDim2.fromOffset(snap(holex + math.cos(angle) * ring), snap(holey + math.sin(angle) * ring))
		pixel.frame.BackgroundColor3 = primary:Lerp(white, 0.55 + 0.25 * math.sin(time * 3 + pixel.phase))
		pixel.frame.BackgroundTransparency = 0.05 + 0.35 * (0.5 + 0.5 * math.sin(time * 4 + pixel.phase * 2))
	end
	for _, sparkle in ipairs(sparkles) do
		local glow = math.max(0, math.sin(time * sparkle.speed + sparkle.phase))
		sparkle.frame.BackgroundTransparency = 1 - glow * glow
		sparkle.frame.BackgroundColor3 = primary:Lerp(white, 0.4 + 0.6 * glow)
	end
end

local auroracolumns = 45
local aurorastrips = {}
local aurorastars = {}
local aurorasky
local aurorasky_gradient

local function setupaurora()
	if #aurorastrips > 0 then
		return
	end
	aurorasky = create("Frame", {
		Name = "sky",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = white,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, ui.auroralayer)
	aurorasky_gradient = create("UIGradient", {Rotation = 90}, aurorasky)
	for _ = 1, 70 do
		local size = math.random() < 0.85 and math.random(4, 7) or math.random(10, 16)
		local frame = create("ImageLabel", {
			Name = "star",
			Size = UDim2.fromOffset(size, size),
			Position = UDim2.fromOffset(math.random(0, width - size), math.random(0, math.floor(height * 0.65))),
			BackgroundTransparency = 1,
			Image = "rbxassetid://112882057182762",
			ImageTransparency = 1,
		}, ui.auroralayer)
		table.insert(aurorastars, {frame = frame, speed = 0.6 + math.random() * 1.8, phase = math.random() * 6.28})
	end
	local stripwidth = width // auroracolumns
	for layer = 1, 2 do
		for index = 1, auroracolumns do
			local x = (index - 1) * (width / auroracolumns)
			local frame = create("Frame", {
				Name = "curtain",
				Size = UDim2.fromOffset(stripwidth, 200),
				Position = UDim2.fromOffset(x, 60),
				BackgroundColor3 = primary,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, ui.auroralayer)
			create("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.55, 0.6),
					NumberSequenceKeypoint.new(0.85, 0.1),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}, frame)
			table.insert(aurorastrips, {frame = frame, x = x, width = stripwidth, index = index, layer = layer})
		end
	end
end

local function stepaurora(delta)
	local time = os.clock()
	local hue, saturation = primary:ToHSV()
	saturation = math.clamp(saturation, 0.35, 1)
	aurorasky_gradient.Color = ColorSequence.new(black, primary:Lerp(black, 0.8))
	for _, star in ipairs(aurorastars) do
		local twinkle = 0.5 + 0.5 * math.sin(time * star.speed + star.phase)
		star.frame.ImageTransparency = 1 - (0.15 + twinkle * twinkle * 0.85)
	end
	for _, strip in ipairs(aurorastrips) do
		local layer = strip.layer
		local flow = math.noise(strip.index * 0.06 + time * (0.07 + layer * 0.03), layer * 11.3, time * 0.11) * 2
		local swell = math.noise(strip.index * 0.11 - time * 0.09, layer * 5.9 + 30.5, time * 0.17) * 2
		local top = height * (0.1 + layer * 0.06) + flow * 80
		local length = height * 0.5 + swell * 90
		local frame = strip.frame
		frame.Position = UDim2.fromOffset(strip.x, top)
		frame.Size = UDim2.fromOffset(strip.width, math.max(length, 30))
		local shift = flow * 0.12 + (layer - 1) * 0.14
		frame.BackgroundColor3 = Color3.fromHSV((hue + shift) % 1, saturation, 1)
		frame.BackgroundTransparency = math.clamp(0.4 - swell * 0.45 + (layer - 1) * 0.12, 0.12, 0.92)
	end
end

local vizbars = 48
local vizmodes = {"bars", "mirror", "radial", "wave"}
local vizx0 = 190
local vizframes = {}
local vizvalues = {}
local vizbands = {}
local vizpeak = 0.05
local vizflash
local vizcore
local audioplayer
local analyzer

local function ensureaudio()
	if audioplayer and analyzer then
		return true
	end
	local ok = pcall(function()
		audioplayer = create("AudioPlayer", {
			Name = "player",
			Volume = settings.vizvolume,
			PlaybackSpeed = settings.vizpitch,
			Looping = true,
		}, gui)
		analyzer = create("AudioAnalyzer", {Name = "analyzer"}, gui)
		local output = create("AudioDeviceOutput", {Name = "output"}, gui)
		create("Wire", {Name = "toanalyzer", SourceInstance = audioplayer, TargetInstance = analyzer}, gui)
		create("Wire", {Name = "tooutput", SourceInstance = audioplayer, TargetInstance = output}, gui)
	end)
	if not ok then
		audioplayer = nil
		analyzer = nil
		return false
	end
	return true
end

local function stopmusic()
	if audioplayer then
		pcall(function()
			audioplayer:Stop()
		end)
	end
end

local function playmusic()
	local id = tostring(settings.vizid or ""):match("%d+")
	if not id or tonumber(id) == 0 then
		stopmusic()
		return
	end
	if not ensureaudio() then
		return
	end
	pcall(function()
		audioplayer:Stop()
		local asset = "rbxassetid://" .. id
		local ok = pcall(function()
			audioplayer.Asset = asset
		end)
		if not ok then
			audioplayer.AssetId = asset
		end
		audioplayer.Volume = settings.vizvolume
		audioplayer.PlaybackSpeed = settings.vizpitch
		audioplayer.TimePosition = 0
		audioplayer:Play()
	end)
end

local function setupviz()
	if #vizframes == 0 then
		vizflash = create("Frame", {
			Name = "flash",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = primary,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, ui.vizlayer)
		vizcore = create("Frame", {
			Name = "core",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(vizx0 + (width - vizx0 - 8) / 2, height / 2),
			Size = UDim2.fromOffset(80, 80),
			BackgroundColor3 = primary,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			Visible = false,
		}, ui.vizlayer)
		create("UICorner", {CornerRadius = UDim.new(1, 0)}, vizcore)
		for index = 1, vizbars do
			vizframes[index] = create("Frame", {Name = "band", BorderSizePixel = 0}, ui.vizlayer)
			vizvalues[index] = 0
			vizbands[index] = 0
		end
	end
	vizpeak = 0.05
	playmusic()
end

local function readbands()
	if not analyzer then
		return 0
	end
	local ok, spectrum = pcall(function()
		return analyzer:GetSpectrum()
	end)
	if not ok or type(spectrum) ~= "table" then
		return 0
	end
	local count = #spectrum
	if count < 8 then
		return 0
	end
	local top = math.max(8, math.floor(count * 0.5))
	local maxvalue = 0
	for band = 1, vizbars do
		local low = 1 + (top - 1) * ((band - 1) / vizbars) ^ 2
		local high = 1 + (top - 1) * (band / vizbars) ^ 2
		local first = math.floor(low)
		local last = math.min(math.max(first + 1, math.ceil(high)), count)
		local peak = 0
		for index = first, last do
			local value = spectrum[index]
			if value and value > peak then
				peak = value
			end
		end
		peak = peak * (1 + band / vizbars * 1.5)
		vizbands[band] = peak
		if peak > maxvalue then
			maxvalue = peak
		end
	end
	return maxvalue
end

local function stepviz(delta)
	delta = math.min(delta, 0.1)
	local time = os.clock()
	local maxvalue = readbands()
	local active = maxvalue > 0.0005
	if active then
		vizpeak = math.max(vizpeak - vizpeak * 0.15 * delta, maxvalue, 0.02)
	end
	local attack = 1 - 0.2 ^ (delta * 60)
	local decay = 1 - settings.vizsmooth ^ (delta * 60)
	local bass = 0
	for band = 1, vizbars do
		local target
		if active then
			target = math.clamp((vizbands[band] / vizpeak) ^ 1.3 * settings.vizsensitivity, 0, 1)
		else
			target = 0.04 + 0.03 * (0.5 + 0.5 * math.sin(time * 1.5 + band * 0.4))
		end
		local value = vizvalues[band]
		value = value + (target - value) * (target > value and attack or decay)
		vizvalues[band] = value
		if band <= 4 then
			bass = bass + value / 4
		end
	end

	local hue, saturation, brightness = primary:ToHSV()
	brightness = math.max(brightness, 0.7)
	local mode = settings.vizmode
	local areawidth = width - vizx0 - 8
	local barwidth = areawidth / vizbars
	local centerx = vizx0 + areawidth / 2
	local centery = height / 2
	local half = vizbars / 2

	vizflash.BackgroundColor3 = primary
	vizflash.BackgroundTransparency = 1 - bass * 0.25
	vizcore.Visible = mode == "radial"
	if mode == "radial" then
		local diameter = 70 + bass * 40
		vizcore.Size = UDim2.fromOffset(diameter, diameter)
		vizcore.BackgroundColor3 = primary
		vizcore.BackgroundTransparency = 0.85 - bass * 0.5
	end

	for index = 1, vizbars do
		local frame = vizframes[index]
		local value = vizvalues[index]
		local angle
		if mode == "radial" then
			local band
			if index <= half then
				band = index
				angle = -math.pi / 2 + (index - 0.5) / half * math.pi
			else
				band = vizbars + 1 - index
				angle = math.pi / 2 + (index - half - 0.5) / half * math.pi
			end
			value = vizvalues[band * 2]
			angle = angle + time * 0.12
		end
		frame.Visible = true
		frame.BackgroundColor3 = Color3.fromHSV((hue + index / vizbars * 0.18) % 1, saturation, brightness):Lerp(white, value * 0.35)
		frame.BackgroundTransparency = 0.1 + (1 - value) * 0.45

		if mode == "bars" then
			local barheight = 4 + value * (height - 110)
			frame.AnchorPoint = Vector2.new(0, 0)
			frame.Rotation = 0
			frame.Size = UDim2.fromOffset(math.max(barwidth - 2, 1), barheight)
			frame.Position = UDim2.fromOffset(vizx0 + (index - 1) * barwidth, height - 16 - barheight)
		elseif mode == "mirror" then
			local barheight = 2 + value * (height * 0.42)
			frame.AnchorPoint = Vector2.new(0, 0)
			frame.Rotation = 0
			frame.Size = UDim2.fromOffset(math.max(barwidth - 2, 1), barheight * 2)
			frame.Position = UDim2.fromOffset(vizx0 + (index - 1) * barwidth, centery - barheight)
		elseif mode == "radial" then
			local radius = 52 + bass * 10
			local length = 5 + value * 95
			frame.AnchorPoint = Vector2.new(0.5, 0.5)
			frame.Size = UDim2.fromOffset(5, length)
			frame.Rotation = math.deg(angle) - 90
			frame.Position = UDim2.fromOffset(centerx + math.cos(angle) * (radius + length / 2), centery + math.sin(angle) * (radius + length / 2))
		else
			if index == vizbars then
				frame.Visible = false
			else
				local function point(i)
					local x = vizx0 + (i - 1) / (vizbars - 1) * areawidth
					local y = centery - vizvalues[i] * 150 * math.sin(i * 0.9 + time * 5)
					return x, y
				end
				local x1, y1 = point(index)
				local x2, y2 = point(index + 1)
				local dx = x2 - x1
				local dy = y2 - y1
				frame.AnchorPoint = Vector2.new(0.5, 0.5)
				frame.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 3)
				frame.Rotation = math.deg(math.atan2(dy, dx))
				frame.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
			end
		end
	end
end

local themesteps = {
	perlin = stepperlin,
	hackerman = stephackerman,
	["curl flow"] = stepcurl,
	dots = stepdots,
	fire = stepfire,
	["black hole"] = stephole,
	aurora = stepaurora,
	visualizer = stepviz,
}

local themenames = {"perlin", "hackerman", "curl flow", "dots", "fire", "black hole", "aurora", "visualizer", "gradient", "custom", "2015", "none"}
return {
	curlparticles = curlparticles,
	dotparticles = dotparticles,
	themesteps = themesteps,
	themenames = themenames,
	resetrain = resetrain,
	setupcurl = setupcurl,
	setupdots = setupdots,
	setupfire = setupfire,
	setuphole = setuphole,
	setupaurora = setupaurora,
	setupviz = setupviz,
	stopmusic = stopmusic,
	playmusic = playmusic,
	vizmodes = vizmodes,
	applyaudio = function()
		if audioplayer then
			pcall(function()
				audioplayer.Volume = settings.vizvolume
				audioplayer.PlaybackSpeed = settings.vizpitch
			end)
		end
	end,
}
end)()

local themesteps = fx.themesteps
local themenames = fx.themenames
local vizmodes = fx.vizmodes
if mobile then
	local allowed = {}
	for _, name in ipairs(themenames) do
		if name ~= "fire" and name ~= "dots" then
			table.insert(allowed, name)
		end
	end
	themenames = allowed
	if settings.theme == "fire" or settings.theme == "dots" then
		settings.theme = "perlin"
	end
end
local stopmusic = fx.stopmusic
local playmusic = fx.playmusic
ui.themebutton = makebutton(settingsscroll, "theme: perlin", 18)

ui.dropdown = create("Frame", {
	Name = "themes",
	Size = UDim2.new(1, 0, 0, #themenames * 30),
	BackgroundColor3 = black,
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
	Visible = false,
	LayoutOrder = 19,
}, settingsscroll)
roundable(ui.dropdown, 6)

ui.fpsslider = makeslider(settingsscroll, "fps", 20, 5, 60, settings.fps, 1, nil, function(value)
	settings.fps = value
	savecfg(settings)
end)

ui.imagebox = nil
ui.imagebox = makebox(settingsscroll, "image (decal id)", 21, settings.imageid, "paste a decal id", function(text)
	local id = text:match("%d+")
	if id then
		settings.imageid = id
		ui.imagebackground.Image = "rbxassetid://" .. id
		savecfg(settings)
	end
end)
ui.imagerow = ui.imagebox.row

ui.opacityslider = makeslider(settingsscroll, "image opacity", 22, 0, 1, settings.imageopacity, 0, percentformat, function(value)
	settings.imageopacity = value
	ui.imagebackground.ImageTransparency = 1 - value
	savecfg(settings)
end)
ui.opacityslider.row.Visible = false

ui.firesizeslider = makeslider(settingsscroll, "fire size", 23, 0.5, 3, settings.firesize, 0.1, multiplierformat, function(value)
	settings.firesize = value
	savecfg(settings)
end)
ui.firesizeslider.row.Visible = false

ui.vizidbox = makebox(settingsscroll, "audio id (empty or 0 = stop)", 24, settings.vizid, "paste an audio id", function(text)
	settings.vizid = text:match("%d+") or ""
	if settings.theme == "visualizer" then
		playmusic()
	end
	savecfg(settings)
end)

ui.vizvolumeslider = makeslider(settingsscroll, "music volume", 25, 0, 2, settings.vizvolume, 0.05, multiplierformat, function(value)
	settings.vizvolume = value
	fx.applyaudio()
	savecfg(settings)
end)
ui.vizvolumeslider.row.Visible = false

ui.vizpitchslider = makeslider(settingsscroll, "music pitch", 26, 0.5, 2, settings.vizpitch, 0.05, multiplierformat, function(value)
	settings.vizpitch = value
	fx.applyaudio()
	savecfg(settings)
end)
ui.vizpitchslider.row.Visible = false

ui.vizmodebutton = makebutton(settingsscroll, "visualizer mode: " .. settings.vizmode, 27)
ui.vizmodebutton.Visible = false

ui.vizmodebutton.MouseButton1Click:Connect(function()
	playclick()
	local current = table.find(vizmodes, settings.vizmode) or 1
	settings.vizmode = vizmodes[current % #vizmodes + 1]
	ui.vizmodebutton.Text = "visualizer mode: " .. settings.vizmode
	savecfg(settings)
end)

ui.vizsensslider = makeslider(settingsscroll, "sensitivity", 28, 0.3, 3, settings.vizsensitivity, 0.05, multiplierformat, function(value)
	settings.vizsensitivity = value
	savecfg(settings)
end)
ui.vizsensslider.row.Visible = false

ui.vizsmoothslider = makeslider(settingsscroll, "smoothness", 29, 0.1, 0.95, settings.vizsmooth, 0.05, percentformat, function(value)
	settings.vizsmooth = value
	savecfg(settings)
end)
ui.vizsmoothslider.row.Visible = false

ui.vizrows = {ui.vizidbox.row, ui.vizvolumeslider.row, ui.vizpitchslider.row, ui.vizmodebutton, ui.vizsensslider.row, ui.vizsmoothslider.row}

makeheader(settingsscroll, "reset", 40)
ui.resetallbutton = makebutton(settingsscroll, "reset all settings", 41)

local function settheme(name)
	settings.theme = name
	savecfg(settings)
	bgtimer = 0
	grid.Visible = name == "perlin" or name == "hackerman"
	for layername, layer in pairs(layers) do
		layer.Visible = layername == name
	end
	ui.imagebackground.Visible = name == "custom"
	ui.gradientbackground.Visible = name == "gradient"
	ui.imagerow.Visible = name == "custom"
	ui.opacityslider.row.Visible = name == "custom"
	ui.firesizeslider.row.Visible = name == "fire"
	for _, row in ipairs(ui.vizrows) do
		row.Visible = name == "visualizer"
	end
	ui.fpsslider.row.Visible = themesteps[name] ~= nil
	ui.themebutton.Text = "theme: " .. name
	setcorners(settings.modern)
	local retro = name == "2015"
	title.Text = '<font color="#8c8c8c" size="12">CS</font>  ' .. (retro and "EPIK HUB!1" or "crimson lib")
	ui.clicksound.SoundId = retro and "rbxassetid://12221976" or "rbxassetid://119354387183704"
	ui.slidesound.SoundId = retro and "rbxassetid://12222170" or "rbxassetid://131677038997771"
	for _, cell in ipairs(cells) do
		cell.label.TextColor3 = primary
		cell.label.TextTransparency = 1
	end
	if name ~= "visualizer" then
		stopmusic()
	end
	if name == "hackerman" then
		fx.resetrain()
	elseif name == "curl flow" then
		fx.setupcurl()
	elseif name == "dots" then
		fx.setupdots()
	elseif name == "fire" then
		fx.setupfire()
	elseif name == "black hole" then
		fx.setuphole()
	elseif name == "aurora" then
		fx.setupaurora()
	elseif name == "visualizer" then
		fx.setupviz()
	end
	applytheme()
end

for index, name in ipairs(themenames) do
	local option = create("TextButton", {
		Name = name,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, (index - 1) * 30),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextColor3 = white,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = name,
	}, ui.dropdown)
	create("UIPadding", {PaddingLeft = UDim.new(0, 12)}, option)

	option.MouseEnter:Connect(function()
		tweenservice:Create(option, TweenInfo.new(0.15), {TextColor3 = primary}):Play()
	end)

	option.MouseLeave:Connect(function()
		tweenservice:Create(option, TweenInfo.new(0.15), {TextColor3 = white}):Play()
	end)

	option.MouseButton1Click:Connect(function()
		playclick()
		settheme(name)
		ui.dropdown.Visible = false
		local last = ui.themebutton
		for _, row in ipairs({ui.fpsslider.row, ui.imagebox.row, ui.opacityslider.row, ui.firesizeslider.row, unpack(ui.vizrows)}) do
			if row.Visible and row.LayoutOrder > last.LayoutOrder then
				last = row
			end
		end
		reveal(last, ui.themebutton)
	end)
end

ui.themebutton.MouseButton1Click:Connect(function()
	playclick()
	ui.dropdown.Visible = not ui.dropdown.Visible
	if ui.dropdown.Visible then
		reveal(ui.dropdown, ui.themebutton)
	end
end)

holder = create("Frame", {
	Name = "toggle",
	Size = UDim2.fromOffset(46, 46),
	Position = UDim2.new(0, 60, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Visible = false,
}, gui)
ui.openscale = create("UIScale", {Scale = 0}, holder)

local openbutton = create("TextButton", {
	Name = "button",
	Size = UDim2.fromScale(1, 1),
	AnchorPoint = Vector2.new(0, 0),
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
}, holder)
paint(openbutton, "BackgroundColor3", "secondary", 0.35)
create("UICorner", {CornerRadius = UDim.new(0, 12)}, openbutton)
create("UIGradient", {Rotation = 90, Color = ColorSequence.new(white, Color3.fromRGB(120, 120, 120))}, openbutton)

local openstroke = create("UIStroke", {
	Thickness = 1.5,
	Transparency = 0.2,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, openbutton)
paint(openstroke, "Color", "primary", 0)

local openicon = create("ImageLabel", {
	Name = "icon",
	Size = UDim2.fromScale(0.55, 0.55),
	Position = UDim2.fromScale(0.5, 0.46),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Image = "rbxassetid://11952288204",
}, openbutton)
paint(openicon, "ImageColor3", "primary", 0.2)

local orbitlayer = create("Frame", {Name = "orbit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, holder)

for index = 1, 10 do
	local letter = create("TextLabel", {
		Name = "letter",
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.Arcade,
		TextSize = 14,
		TextTransparency = 0.15,
		Text = randomletter(),
	}, orbitlayer)
	paint(letter, "TextColor3", "primary", 0)
	orbit[index] = letter
	orbitangles[index] = 0
end

local function squircle(angle, radius)
	local c = math.cos(angle)
	local s = math.sin(angle)
	local function shape(v)
		return (v >= 0 and 1 or -1) * math.abs(v) ^ 0.55
	end
	return shape(c) * radius, shape(s) * radius
end

local function placebutton()
	if settings.buttonx < 0 then
		holder.Position = UDim2.new(0, 60, 0.5, 0)
	else
		holder.Position = UDim2.fromScale(settings.buttonx, settings.buttony)
	end
end
placebutton()

local function sethub(state)
	hubopen = state
	if state then
		main.Visible = true
		scale.Scale = mainscale() * 0.9
		tweenservice:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = mainscale()}):Play()
	else
		local tween = tweenservice:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = mainscale() * 0.9})
		tween.Completed:Connect(function()
			if not hubopen then
				main.Visible = false
			end
		end)
		tween:Play()
	end
end

local function resetall()
	for key, value in pairs(defaults) do
		settings[key] = value
	end
	settings.secondaryedited = false
	listening = false
	walkchanged = false
	jumpchanged = false
	hipchanged = false
	fovchanged = false

	restore()
	local current = humanoid()
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = defaults.fov
		camera.CameraType = Enum.CameraType.Custom
		if current then
			camera.CameraSubject = current
		end
	end
	pcall(function()
		player.CameraMinZoomDistance = 0.5
	end)
	pcall(function()
		player.CameraMaxZoomDistance = origmaxzoom
	end)
	pcall(function()
		player.CameraMinZoomDistance = origminzoom
	end)
	setnoclip(false)
	setgameplaypaused(false)

	ui.nocliptoggle.set(false)
	ui.infjumptoggle.set(false)
	ui.fovslider.set(defaults.fov)
	ui.distanceslider.set(defaults.cameradistance)
	ui.followtoggle.set(false)

	ui.keybutton.Text = "toggle hub: " .. settings.togglekey
	ui.primaryhue.set(settings.hue)
	ui.primarysaturation.set(settings.saturation)
	ui.primarylight.set(settings.light)
	ui.autotoggle.set(false)
	ui.trailtoggle.set(false)
	ui.moderntoggle.set(false)
	ui.hidetoggle.set(false)
	ui.respawntoggle.set(false)
	ui.autoruntoggle.set(true)
	if ui.translatetoggle then
		ui.translatetoggle.set(true)
		refreshall()
	end
	placebutton()
	ui.pausedtoggle.set(false)
	ui.mainsizeslider.set(settings.mainscale)
	ui.buttonsizeslider.set(settings.buttonscale)
	ui.fpsslider.set(settings.fps)
	ui.imagebox.box.Text = settings.imageid
	ui.imagebackground.Image = "rbxassetid://" .. settings.imageid
	ui.opacityslider.set(settings.imageopacity)
	ui.imagebackground.ImageTransparency = 1 - settings.imageopacity
	ui.firesizeslider.set(settings.firesize)
	ui.vizidbox.box.Text = settings.vizid
	ui.vizvolumeslider.set(settings.vizvolume)
	ui.vizpitchslider.set(settings.vizpitch)
	ui.vizmodebutton.Text = "visualizer mode: " .. settings.vizmode
	ui.vizsensslider.set(settings.vizsensitivity)
	ui.vizsmoothslider.set(settings.vizsmooth)
	fx.applyaudio()

	if hubopen then
		scale.Scale = mainscale()
	end
	if ready then
		ui.openscale.Scale = settings.buttonscale
	end
	updatebutton()
	ui.dropdown.Visible = false
	settheme(settings.theme)
	ui.secondaryhue.set(settings.hue2)
	ui.secondarysaturation.set(settings.saturation2)
	ui.secondarylight.set(settings.light2)
	savecfg(settings)
end

local resettoken = 0
local confirming = false
ui.resetallbutton.MouseButton1Click:Connect(function()
	playclick()
	if not confirming then
		confirming = true
		resettoken = resettoken + 1
		local mine = resettoken
		ui.resetallbutton.Text = "click again to confirm"
		task.delay(3, function()
			if resettoken == mine then
				confirming = false
				ui.resetallbutton.Text = "reset all settings"
			end
		end)
		return
	end
	resettoken = resettoken + 1
	confirming = false
	ui.resetallbutton.Text = "reset all settings"
	resetall()
end)

local function unload()
	if leaving then
		return
	end
	leaving = true
	stopmusic()
	restore()
	setnoclip(false)
	settings.infjump = false
	guiservice:SetGameplayPausedNotificationEnabled(true)
	if delfile and isfile and isfile(srcfile) then
		pcall(delfile, srcfile)
	end
	ui.exitsound.Parent = soundservice
	ui.exitsound:Play()
	debris:AddItem(ui.exitsound, 8)
	for index, letter in ipairs(orbit) do
		local angle = orbitangles[index]
		local distance = orbitradius + 220 + math.random(0, 140)
		tweenservice:Create(letter, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.5, math.sin(angle) * distance),
			TextTransparency = 1,
		}):Play()
	end
	if main.Visible then
		tweenservice:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0}):Play()
	end
	task.wait(0.5)
	tweenservice:Create(ui.openscale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0}):Play()
	task.wait(0.7)
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	g.cl_sys.exit = nil
	gui:Destroy()
	pcall(function()
		script:Destroy()
	end)
end

ui.buttoninput = nil
ui.buttonstart = nil
ui.buttonorigin = nil
ui.buttonmoved = false

openbutton.InputBegan:Connect(function(input)
	if not ispress(input) or leaving then
		return
	end
	ui.buttoninput = input
	ui.buttonstart = input.Position
	ui.buttonorigin = holder.AbsolutePosition + holder.AbsoluteSize / 2 - gui.AbsolutePosition
	ui.buttonmoved = false
end)

table.insert(connections, userinput.InputBegan:Connect(function(input, processed)
	if listening then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			if input.KeyCode ~= Enum.KeyCode.Escape then
				settings.togglekey = input.KeyCode.Name
				savecfg(settings)
			end
			ui.keybutton.Text = "toggle hub: " .. settings.togglekey
		end
		return
	end
	if processed or not ready or leaving then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == settings.togglekey then
		playclick()
		sethub(not hubopen)
	end
end))

table.insert(connections, userinput.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if ui.buttoninput and (input == ui.buttoninput or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local delta = input.Position - ui.buttonstart
		if ui.buttonmoved or delta.Magnitude > 8 then
			ui.buttonmoved = true
			local view = gui.AbsoluteSize
			settings.buttonx = math.clamp((ui.buttonorigin.X + delta.X) / view.X, 0.04, 0.96)
			settings.buttony = math.clamp((ui.buttonorigin.Y + delta.Y) / view.Y, 0.06, 0.94)
			placebutton()
		end
	end
	if dragging then
		local clock = os.clock()
		if settings.dragtrail and clock - lasttrail > 0.012 then
			lasttrail = clock
			spawntrail()
		end
		local delta = input.Position - dragstart
		main.Position = UDim2.new(startposition.X.Scale, startposition.X.Offset + delta.X, startposition.Y.Scale, startposition.Y.Offset + delta.Y)
	end
	if activeslider and (input == activeinput or input.UserInputType == Enum.UserInputType.MouseMovement) then
		activeslider(input.Position.X)
	end
end))

table.insert(connections, userinput.InputEnded:Connect(function(input)
	if not ispress(input) then
		return
	end
	dragging = false
	if activeslider and (input == activeinput or input.UserInputType == Enum.UserInputType.MouseButton1) then
		activeslider = nil
		playerscroll.ScrollingEnabled = true
		settingsscroll.ScrollingEnabled = true
		if pages.game then
			pages.game.ScrollingEnabled = true
		end
		if activerelease then
			activerelease()
			activerelease = nil
		end
	end
	if ui.buttoninput and (input == ui.buttoninput or input.UserInputType == Enum.UserInputType.MouseButton1) then
		ui.buttoninput = nil
		if ui.buttonmoved then
			savecfg(settings)
		else
			playclick()
			sethub(not hubopen)
		end
	end
end))

table.insert(connections, userinput.JumpRequest:Connect(function()
	if not settings.infjump then
		return
	end
	local current = humanoid()
	if current then
		current:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

table.insert(connections, runservice.Stepped:Connect(function()
	if not settings.noclip then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
		end
	end
end))

table.insert(connections, runservice.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if fovchanged and camera.FieldOfView ~= settings.fov then
		camera.FieldOfView = settings.fov
	end
	if settings.followhead then
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		if head and camera.CameraSubject ~= head then
			camera.CameraSubject = head
		end
	end
end))

applytheme = function()
	if not settings.secondaryedited then
		settings.hue2 = settings.hue
		settings.saturation2 = settings.saturation
		settings.light2 = settings.light * 0.4
		ui.secondaryhue.set(settings.hue2)
		ui.secondarysaturation.set(settings.saturation2)
		ui.secondarylight.set(settings.light2)
	end
	primary = hsl(settings.hue, settings.saturation, settings.light)
	secondary = hsl(settings.hue2, settings.saturation2, settings.light2)
	if settings.theme == "2015" then
		primary = hsl(0.56, 1, 0.5)
		secondary = hsl(0.56, 1, 0.2)
	end
	for _, item in ipairs(themed) do
		local source = item.kind == "secondary" and secondary or primary
		item.object[item.property] = source:Lerp(black, item.mix)
	end
	for _, renderer in ipairs(renderers) do
		renderer()
	end
	ui.primarylight.gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, black),
		ColorSequenceKeypoint.new(0.5, hsl(settings.hue, settings.saturation, 0.5)),
		ColorSequenceKeypoint.new(1, white),
	})
	ui.primarysaturation.gradient.Color = ColorSequence.new(white, hsl(settings.hue, 1, 0.5))
	ui.secondarylight.gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, black),
		ColorSequenceKeypoint.new(0.5, hsl(settings.hue2, settings.saturation2, 0.5)),
		ColorSequenceKeypoint.new(1, white),
	})
	ui.secondarysaturation.gradient.Color = ColorSequence.new(white, hsl(settings.hue2, 1, 0.5))
	gradient.Color = ColorSequence.new(primary:Lerp(black, 0.3))
	if grid.Visible then
		for _, cell in ipairs(cells) do
			cell.label.TextColor3 = primary
		end
	end
	if ui.curllayer.Visible then
		for _, particle in ipairs(fx.curlparticles) do
			particle.frame.BackgroundColor3 = primary
			particle.twinx.BackgroundColor3 = primary
			particle.twiny.BackgroundColor3 = primary
		end
	end
	if ui.dotlayer.Visible then
		for _, particle in ipairs(fx.dotparticles) do
			particle.frame.BackgroundColor3 = primary
		end
	end
end

local autotimer = 0

table.insert(connections, runservice.Heartbeat:Connect(function(delta)
	if main.Visible then
		local step = themesteps[settings.theme]
		if step then
			bgtimer = bgtimer + delta
			if bgtimer >= 1 / settings.fps then
				local elapsed = bgtimer
				bgtimer = 0
				step(elapsed)
			end
		end
	end
	if settings.autocolor then
		autotimer = autotimer + delta
		if autotimer >= 1 / 30 then
			settings.hue = (settings.hue + autotimer * 0.08) % 1
			autotimer = 0
			ui.primaryhue.set(settings.hue)
			applytheme()
		end
	end
	if walkchanged or jumpchanged or hipchanged then
		local current = humanoid()
		if current then
			if walkchanged and current.WalkSpeed ~= settings.walkspeed then
				remember("WalkSpeed")
				current.WalkSpeed = settings.walkspeed
			end
			if jumpchanged then
				if not current.UseJumpPower then
					current.UseJumpPower = true
				end
				if current.JumpPower ~= settings.jumppower then
					remember("JumpPower")
					current.JumpPower = settings.jumppower
				end
			end
			if hipchanged and current.HipHeight ~= settings.hipheight then
				remember("HipHeight")
				current.HipHeight = settings.hipheight
			end
		end
	end
	if not leaving and holder.Visible then
		local clock = os.clock()
		for index, letter in ipairs(orbit) do
			local angle = clock * 1.6 + index * (math.pi * 2 / #orbit)
			orbitangles[index] = angle
			local ox, oy = squircle(angle, orbitradius)
			letter.Position = UDim2.new(0.5, ox, 0.5, oy)
			if math.random(1, 90) == 1 then
				letter.Text = randomletter()
			end
		end
	end
	for _, updater in ipairs(updaters) do
		updater(delta)
	end
end))

g.cl_sys.exit = function()
	leaving = true
	stopmusic()
	restore()
	setnoclip(false)
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	if gui then
		pcall(function()
			gui:Destroy()
		end)
	end
end

do
	local teleport = game:GetService("TeleportService")

	local function dashbutton(text, x, action)
		local button = makebutton(homepage, text, 1)
		button.Size = UDim2.fromOffset(117, 32)
		button.Position = UDim2.fromOffset(24 + x * 125, 328)
		button.MouseButton1Click:Connect(function()
			playclick()
			action(button)
		end)
	end

	local function flash(button, message)
		local original = button.Name
		button.Text = message
		task.delay(2, function()
			button.Text = original
		end)
	end

	dashbutton("rejoin", 0, function()
		if #players:GetPlayers() <= 1 then
			player:Kick("rejoining...")
			task.wait(0.3)
			teleport:Teleport(game.PlaceId, player)
		else
			teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
		end
	end)

	dashbutton("server hop", 1, function(button)
		button.Text = "searching..."
		local ok, result = pcall(function()
			local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
			return http:JSONDecode(game:HttpGet(url))
		end)
		local servers = {}
		if ok and result.data then
			for _, server in ipairs(result.data) do
				if server.id ~= game.JobId and server.playing < server.maxPlayers then
					table.insert(servers, server.id)
				end
			end
		end
		if #servers == 0 then
			flash(button, "none found")
			return
		end
		flash(button, "teleporting...")
		teleport:TeleportToPlaceInstance(game.PlaceId, servers[math.random(#servers)], player)
	end)

	dashbutton("unload hub", 2, unload)

	dashbutton("reload hub", 3, function(button)
		local code = g.cl_src
		if not code and isfile and readfile and isfile(srcfile) then
			code = readfile(srcfile)
		end
		local fn = code and loadstring(code)
		if fn then
			task.spawn(fn)
		else
			flash(button, "no source")
		end
	end)
end

if writefile and g.cl_src then
	pcall(function()
		writefile(srcfile, g.cl_src)
	end)
end

for _, object in ipairs(gui:GetDescendants()) do
	watchtext(object)
end
table.insert(connections, gui.DescendantAdded:Connect(watchtext))

task.spawn(function()
	local ok, data = pcall(function()
		return http:JSONDecode(game:HttpGet("https://raw.githubusercontent.com/yaetheris/_cnlib/refs/heads/main/lang.json?t=" .. os.time()))
	end)
	if ok and type(data) == "table" then
		words = data
		refreshall()
	end
end)

if mobile then
	table.insert(updaters, function()
		if hubopen then
			local goal = mainscale()
			if math.abs(scale.Scale - goal) > 0.12 then
				scale.Scale = goal
			end
		end
	end)
end

queueauto()
settheme(settings.theme)
showpage("dashboard")
updatestats(60)

local function path(item)
	local text = item.Name
	local parent = item.Parent
	while parent and parent ~= gui do
		text = parent.Name .. "/" .. text
		parent = parent.Parent
	end
	return "[hub]/" .. text
end

task.spawn(function()
	task.wait(1)

	local loglabel = create("TextLabel", {
		Name = "log",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(520, 260),
		BackgroundTransparency = 1,
		Font = Enum.Font.Code,
		TextSize = 13,
		TextColor3 = primary:Lerp(white, 0.25),
		TextTransparency = 0.5,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Text = "",
	}, gui)

	local lines = {}

	local function logline(text)
		table.insert(lines, text)
		if #lines > 16 then
			table.remove(lines, 1)
		end
		loglabel.Text = table.concat(lines, "\n")
	end

	logline("[boot] crimson lib")
	logline("[boot] checking assets")

	local descendants = gui:GetDescendants()

	for _, item in ipairs(descendants) do
		if item:IsA("Sound") or (item:IsA("ImageLabel") and item.Image ~= "") then
			local id = item:IsA("Sound") and item.SoundId or item.Image
			logline("[assets]/" .. id .. "  reloading")
			pcall(function()
				contentprovider:PreloadAsync({item})
			end)
			task.wait(0.05)
		end
	end

	logline("[boot] building tree")

	local groupnames = {[grid] = "cell", [orbitlayer] = "letter"}
	local logged = {}
	local count = 0

	for _, item in ipairs(descendants) do
		local parent = item.Parent
		if groupnames[parent] then
			if not logged[parent] then
				logged[parent] = true
				logline(path(parent) .. "/" .. groupnames[parent] .. " x" .. #parent:GetChildren() .. "  ok")
			end
		else
			logline(path(item) .. "  ok")
			count = count + 1
			if count % 4 == 0 then
				task.wait(0.03)
			end
		end
	end

	logline("[hub]/ready")
	print("[hub] crimson lib v" .. ver)
	task.wait(0.6)

	ready = true
	updatebutton()
	tweenservice:Create(ui.openscale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = settings.buttonscale}):Play()

	loglabel.Text = "[hub] " .. translate("loaded successfully")
	if not mobile then
		loglabel.Text = loglabel.Text .. ", " .. translate("press to open") .. ": " .. settings.togglekey
	end
	loglabel.TextTransparency = 0
	loglabel.TextStrokeColor3 = black
	loglabel.TextStrokeTransparency = 0
	task.wait(3)

	local fade = tweenservice:Create(loglabel, TweenInfo.new(0.5), {TextTransparency = 1, TextStrokeTransparency = 1})
	fade:Play()
	fade.Completed:Wait()
	loglabel:Destroy()
end)
