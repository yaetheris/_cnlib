local env = ...
local create = env.create
local settings = env.settings
local getprimary = env.getprimary
local localmouse = env.localmouse
local randomletter = env.randomletter
local gui = env.gui
local cells = env.cells
local white = env.white
local black = env.black
local width = env.width
local height = env.height
local columns = env.columns
local rows = env.rows
local letters = env.letters
local ver = "2"
local primary = getprimary()

local function makelayer(name)
	return create("Frame", {Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, env.background)
end

local grid = create("Frame", {Name = "grid", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, env.background)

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

local curllayer = makelayer("curl")
local dotlayer = makelayer("dots")
local firelayer = makelayer("fire")
local holelayer = makelayer("hole")
local auroralayer = makelayer("aurora")
local vizlayer = makelayer("visualizer")

local layers = {
	["curl flow"] = curllayer,
	dots = dotlayer,
	fire = firelayer,
	["black hole"] = holelayer,
	aurora = auroralayer,
	visualizer = vizlayer,
}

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
	}, curllayer)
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
			}, dotlayer)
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
				}, firelayer),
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
			}, holelayer)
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
				}, holelayer)
			end
		end
		for index = 1, 56 do
			local frame = create("Frame", {
				Name = "halo",
				Size = UDim2.fromOffset(4, 4),
				BorderSizePixel = 0,
				ZIndex = 4,
			}, holelayer)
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
			}, holelayer)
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
	}, auroralayer)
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
		}, auroralayer)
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
			}, auroralayer)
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
		}, vizlayer)
		vizcore = create("Frame", {
			Name = "core",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(vizx0 + (width - vizx0 - 8) / 2, height / 2),
			Size = UDim2.fromOffset(80, 80),
			BackgroundColor3 = primary,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			Visible = false,
		}, vizlayer)
		create("UICorner", {CornerRadius = UDim.new(1, 0)}, vizcore)
		for index = 1, vizbars do
			vizframes[index] = create("Frame", {Name = "band", BorderSizePixel = 0}, vizlayer)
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

local lifelayer = makelayer("life")
local starlayer = makelayer("constellation")
local waveslayer = makelayer("waves")
layers["game of life"] = lifelayer
layers.constellation = starlayer
layers.waves = waveslayer

local lifecell = 16
local lifecolumns = width // lifecell
local liferows = math.ceil(height / lifecell)
local lifecount = lifecolumns * liferows
local lifeframes = {}
local lifealive = {}
local lifenext = {}
local lifeage = {}
local lifeglow = {}
local lifebucket = {}
local lifeneighbors = {}
local lifehistory = {}
local lifetimer = 0
local lifegeneration = 0
local lifelastinject = 0
local lifelastprimary

local function lifeindex(column, row)
	return ((row - 1) % liferows) * lifecolumns + ((column - 1) % lifecolumns) + 1
end

local function lifenoise(column, row, columnsize, rowsize, density)
	for dy = 0, rowsize - 1 do
		for dx = 0, columnsize - 1 do
			lifealive[lifeindex(column + dx, row + dy)] = math.random() < density and 1 or 0
		end
	end
end

local function lifeglider()
	local pattern = {{1, 0}, {2, 1}, {0, 2}, {1, 2}, {2, 2}}
	local flipx = math.random() < 0.5 and 1 or -1
	local flipy = math.random() < 0.5 and 1 or -1
	local column = math.random(1, lifecolumns)
	local row = math.random(1, liferows)
	for _, offset in ipairs(pattern) do
		lifealive[lifeindex(column + offset[1] * flipx, row + offset[2] * flipy)] = 1
	end
end

local function lifeinject(big)
	if big then
		for _ = 1, 4 do
			lifenoise(math.random(1, lifecolumns), math.random(1, liferows), 16, 10, 0.38)
		end
	else
		for _ = 1, 2 do
			lifenoise(math.random(1, lifecolumns), math.random(1, liferows), 12, 8, 0.4)
		end
	end
	for _ = 1, big and 4 or 2 do
		lifeglider()
	end
	table.clear(lifehistory)
	lifelastinject = lifegeneration
end

local function setuplife()
	if #lifeframes == 0 then
		for index = 1, lifecount do
			local column = (index - 1) % lifecolumns
			local row = (index - 1) // lifecolumns
			lifeframes[index] = create("Frame", {
				Name = "cell",
				Size = UDim2.fromOffset(lifecell - 2, lifecell - 2),
				Position = UDim2.fromOffset(column * lifecell + 1, row * lifecell + 1),
				BackgroundColor3 = primary,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, lifelayer)
			lifeage[index] = 0
			lifeglow[index] = 0
			lifebucket[index] = 0
			lifealive[index] = 0
			lifenext[index] = 0
			local neighbors = {}
			local cellcolumn = column + 1
			local cellrow = row + 1
			for dy = -1, 1 do
				for dx = -1, 1 do
					if dx ~= 0 or dy ~= 0 then
						table.insert(neighbors, lifeindex(cellcolumn + dx, cellrow + dy))
					end
				end
			end
			lifeneighbors[index] = neighbors
		end
	end
	for index = 1, lifecount do
		lifealive[index] = math.random() < 0.24 and 1 or 0
		lifeage[index] = 0
		lifeglow[index] = 0
		lifebucket[index] = 0
		lifeframes[index].BackgroundTransparency = 1
	end
	table.clear(lifehistory)
	lifetimer = 0
	lifegeneration = 0
	lifelastinject = 0
	lifelastprimary = nil
end

local function lifegenerate()
	for index = 1, lifecount do
		local total = 0
		local neighbors = lifeneighbors[index]
		for n = 1, 8 do
			total = total + lifealive[neighbors[n]]
		end
		if lifealive[index] == 1 then
			lifenext[index] = (total == 2 or total == 3) and 1 or 0
		else
			lifenext[index] = total == 3 and 1 or 0
		end
	end
	local population = 0
	local hash = 0
	for index = 1, lifecount do
		if lifenext[index] == 1 then
			if lifealive[index] == 1 then
				lifeage[index] = lifeage[index] + 1
			else
				lifeage[index] = 0
			end
			population = population + 1
			hash = (hash * 31 + index) % 2147483629
		end
		lifealive[index] = lifenext[index]
	end
	lifegeneration = lifegeneration + 1
	local stuck = false
	for _, old in ipairs(lifehistory) do
		if old == hash then
			stuck = true
			break
		end
	end
	table.insert(lifehistory, hash)
	if #lifehistory > 24 then
		table.remove(lifehistory, 1)
	end
	if population < lifecount * 0.04 then
		lifeinject(true)
	elseif population > lifecount * 0.5 then
		for index = 1, lifecount do
			if math.random() < 0.5 then
				lifealive[index] = 0
			end
		end
	elseif stuck and lifegeneration - lifelastinject > 24 then
		lifeinject(false)
	elseif lifegeneration - lifelastinject > 260 then
		lifeinject(false)
	end
end

local function steplife(delta)
	if #lifeframes == 0 then
		setuplife()
	end
	delta = math.min(delta, 0.1)
	lifetimer = lifetimer + delta
	local generations = 0
	while lifetimer >= 0.14 and generations < 2 do
		lifetimer = lifetimer - 0.14
		generations = generations + 1
		lifegenerate()
	end
	local forced = lifelastprimary ~= primary
	lifelastprimary = primary
	local newborn = primary:Lerp(white, 0.65)
	local mature = primary
	local old = primary:Lerp(black, 0.25)
	local blend = math.min(1, delta * 9)
	for index = 1, lifecount do
		local target = 0
		local bucket = 0
		if lifealive[index] == 1 then
			local age = lifeage[index]
			if age < 2 then
				target = 1
				bucket = 1
			elseif age < 12 then
				target = 0.8
				bucket = 2
			else
				target = 0.6
				bucket = 3
			end
		end
		local glow = lifeglow[index]
		if glow ~= target then
			glow = glow + (target - glow) * blend
			if math.abs(glow - target) < 0.01 then
				glow = target
			end
			lifeglow[index] = glow
			lifeframes[index].BackgroundTransparency = 1 - glow * 0.85
		end
		if bucket ~= 0 and (bucket ~= lifebucket[index] or forced) then
			lifeframes[index].BackgroundColor3 = bucket == 1 and newborn or bucket == 2 and mature or old
		end
		lifebucket[index] = bucket
	end
end

local starcount = 56
local starlinks = 150
local starreach = 96
local stars = {}
local starlines = {}
local shooters = {}
local shootertimer = 1

local function placeline(frame, x1, y1, x2, y2, thickness)
	local dx = x2 - x1
	local dy = y2 - y1
	frame.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
	frame.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thickness)
	frame.Rotation = math.deg(math.atan2(dy, dx))
	frame.Visible = true
end

local function setupstars()
	if #stars == 0 then
		for index = 1, starcount do
			local angle = math.random() * math.pi * 2
			local speed = 8 + math.random() * 16
			local size = math.random(3, 5)
			local frame = create("Frame", {
				Name = "node",
				Size = UDim2.fromOffset(size, size),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = primary,
				BorderSizePixel = 0,
			}, starlayer)
			create("UICorner", {CornerRadius = UDim.new(1, 0)}, frame)
			stars[index] = {
				frame = frame,
				x = math.random() * width,
				y = math.random() * height,
				vx = math.cos(angle) * speed,
				vy = math.sin(angle) * speed,
				phase = math.random() * 6.28,
			}
		end
		for index = 1, starlinks do
			starlines[index] = create("Frame", {
				Name = "link",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = primary,
				BorderSizePixel = 0,
				Visible = false,
			}, starlayer)
		end
		for index = 1, 3 do
			local frame = create("Frame", {
				Name = "shooter",
				Size = UDim2.fromOffset(100, 2),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = white,
				BorderSizePixel = 0,
				Visible = false,
				ZIndex = 3,
			}, starlayer)
			create("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}, frame)
			shooters[index] = {frame = frame, active = false, x = 0, y = 0, dx = 0, dy = 0, speed = 0, age = 0, life = 1}
		end
	end
	for _, shooter in ipairs(shooters) do
		shooter.active = false
		shooter.frame.Visible = false
	end
	shootertimer = 1
end

local function spawnshooter()
	for _, shooter in ipairs(shooters) do
		if not shooter.active then
			local angle = math.rad(math.random(125, 160))
			shooter.dx = math.cos(angle)
			shooter.dy = math.sin(angle)
			if math.random() < 0.6 then
				shooter.x = math.random(math.floor(width * 0.3), width + 60)
				shooter.y = -10
			else
				shooter.x = width + 10
				shooter.y = math.random(0, math.floor(height * 0.5))
			end
			shooter.speed = 420 + math.random() * 260
			shooter.age = 0
			shooter.life = 1 + math.random() * 0.6
			shooter.active = true
			shooter.frame.Rotation = math.deg(angle)
			shooter.frame.Size = UDim2.fromOffset(70 + math.random() * 70, 2)
			shooter.frame.BackgroundColor3 = primary:Lerp(white, 0.75)
			shooter.frame.Visible = true
			return
		end
	end
end

local function stepstars(delta)
	if #stars == 0 then
		setupstars()
	end
	delta = math.min(delta, 0.1)
	local time = os.clock()
	local mousex, mousey = localmouse()
	local inside = mousex >= 0 and mousex <= width and mousey >= 0 and mousey <= height
	for _, star in ipairs(stars) do
		star.x = star.x + star.vx * delta
		star.y = star.y + star.vy * delta
		if star.x < 0 or star.x > width then
			star.vx = -star.vx
			star.x = math.clamp(star.x, 0, width)
		end
		if star.y < 0 or star.y > height then
			star.vy = -star.vy
			star.y = math.clamp(star.y, 0, height)
		end
		local frame = star.frame
		frame.Position = UDim2.fromOffset(star.x, star.y)
		frame.BackgroundColor3 = primary:Lerp(white, 0.35)
		frame.BackgroundTransparency = 0.5 - 0.4 * (0.5 + 0.5 * math.sin(time * 1.6 + star.phase))
	end
	local used = 0
	for first = 1, #stars - 1 do
		local a = stars[first]
		for second = first + 1, #stars do
			local b = stars[second]
			local dx = a.x - b.x
			local dy = a.y - b.y
			local distance = math.sqrt(dx * dx + dy * dy)
			if distance < starreach and used < starlinks then
				used = used + 1
				local line = starlines[used]
				placeline(line, a.x, a.y, b.x, b.y, 1)
				line.BackgroundColor3 = primary
				line.BackgroundTransparency = 1 - (1 - distance / starreach) * 0.6
			end
		end
	end
	if inside then
		for _, star in ipairs(stars) do
			local dx = star.x - mousex
			local dy = star.y - mousey
			local distance = math.sqrt(dx * dx + dy * dy)
			if distance < 140 and used < starlinks then
				used = used + 1
				local line = starlines[used]
				placeline(line, star.x, star.y, mousex, mousey, 1.4)
				line.BackgroundColor3 = primary:Lerp(white, 0.5)
				line.BackgroundTransparency = 1 - (1 - distance / 140) * 0.85
			end
		end
	end
	for index = used + 1, starlinks do
		if starlines[index].Visible then
			starlines[index].Visible = false
		end
	end
	shootertimer = shootertimer - delta
	if shootertimer <= 0 then
		spawnshooter()
		shootertimer = 1.2 + math.random() * 2.6
	end
	for _, shooter in ipairs(shooters) do
		if shooter.active then
			shooter.age = shooter.age + delta
			shooter.x = shooter.x + shooter.dx * shooter.speed * delta
			shooter.y = shooter.y + shooter.dy * shooter.speed * delta
			local life = shooter.age / shooter.life
			if life >= 1 or shooter.x < -160 or shooter.y > height + 40 then
				shooter.active = false
				shooter.frame.Visible = false
			else
				shooter.frame.Position = UDim2.fromOffset(shooter.x, shooter.y)
				shooter.frame.BackgroundTransparency = life > 0.7 and (life - 0.7) / 0.3 or 0
			end
		end
	end
end

local wavecolumnwidth = 8
local wavecolumns = width // wavecolumnwidth
local wavecount = 3
local wavebodies = {}
local wavecrests = {}
local wavesky
local wavecolors = {}

local function setupwaves()
	if #wavebodies > 0 then
		return
	end
	wavesky = create("Frame", {
		Name = "sky",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = white,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}, waveslayer)
	create("UIGradient", {Rotation = 90, Color = ColorSequence.new(black, primary:Lerp(black, 0.7))}, wavesky)
	for layer = 1, wavecount do
		wavebodies[layer] = {}
		for column = 1, wavecolumns do
			local frame = create("Frame", {
				Name = "wave",
				Size = UDim2.fromOffset(wavecolumnwidth, 200),
				Position = UDim2.fromOffset((column - 1) * wavecolumnwidth, height * 0.6),
				BackgroundColor3 = primary,
				BackgroundTransparency = 0.45 + layer * 0.08,
				BorderSizePixel = 0,
			}, waveslayer)
			create("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(1, 0.85),
				}),
			}, frame)
			wavebodies[layer][column] = frame
		end
	end
	for column = 1, wavecolumns do
		wavecrests[column] = create("Frame", {
			Name = "crest",
			Size = UDim2.fromOffset(wavecolumnwidth, 3),
			BackgroundColor3 = white,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}, waveslayer)
	end
end

local function stepwaves(delta)
	if not wavesky then
		setupwaves()
	end
	local time = os.clock()
	local hue, saturation, value = primary:ToHSV()
	local sky = wavesky:FindFirstChildOfClass("UIGradient")
	sky.Color = ColorSequence.new(black, primary:Lerp(black, 0.7))
	for layer = 1, wavecount do
		local base = height * (0.5 + (layer - 1) * 0.12)
		local amplitude = 26 + (wavecount - layer) * 6
		local speed = 0.55 + layer * 0.22
		local direction = layer % 2 == 0 and -1 or 1
		local color = Color3.fromHSV((hue + (layer - 1) * 0.035) % 1, saturation, math.max(value, 0.6)):Lerp(black, (wavecount - layer) * 0.18)
		local bodies = wavebodies[layer]
		for column = 1, wavecolumns do
			local x = (column - 1) * wavecolumnwidth
			local y = base
				+ math.sin(x * 0.012 + time * speed * direction + layer) * amplitude
				+ math.sin(x * 0.027 - time * speed * 0.7 * direction + layer * 2) * amplitude * 0.45
			local frame = bodies[column]
			frame.Position = UDim2.fromOffset(x, y)
			frame.Size = UDim2.fromOffset(wavecolumnwidth, math.max(height - y + 4, 4))
			if wavecolors[layer] ~= color then
				frame.BackgroundColor3 = color
			end
			if layer == wavecount then
				local crest = wavecrests[column]
				crest.Position = UDim2.fromOffset(x, y)
				crest.BackgroundColor3 = primary:Lerp(white, 0.55)
			end
		end
		wavecolors[layer] = color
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
	["game of life"] = steplife,
	constellation = stepstars,
	waves = stepwaves,
}

local themenames = {"perlin", "hackerman", "curl flow", "dots", "fire", "black hole", "aurora", "visualizer", "game of life", "constellation", "waves", "gradient", "custom", "2015"}

local function sync(fn)
	return function(...)
		primary = getprimary()
		return fn(...)
	end
end

for name, fn in pairs(themesteps) do
	themesteps[name] = sync(fn)
end

return {
	curlparticles = curlparticles,
	dotparticles = dotparticles,
	themesteps = themesteps,
	themenames = themenames,
	resetrain = resetrain,
	layers = layers,
	grid = grid,
	version = ver,
	setupcurl = sync(setupcurl),
	setupdots = sync(setupdots),
	setupfire = sync(setupfire),
	setuphole = sync(setuphole),
	setupaurora = sync(setupaurora),
	setupviz = sync(setupviz),
	setups = {
		hackerman = resetrain,
		["curl flow"] = sync(setupcurl),
		dots = sync(setupdots),
		fire = sync(setupfire),
		["black hole"] = sync(setuphole),
		aurora = sync(setupaurora),
		visualizer = sync(setupviz),
		["game of life"] = sync(setuplife),
		constellation = sync(setupstars),
		waves = sync(setupwaves),
	},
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
