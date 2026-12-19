local api = ...
local plrs = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local runs = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local ws = game:GetService("Workspace")
local ts = game:GetService("TweenService")
local hs = game:GetService("HttpService")
local ver = "11"

local lp = api.player or plrs.LocalPlayer
local mhidden = false

local function hwarn(msg)
	warn("[hub] "..tostring(msg))
end

local function herr(msg)
	error("[hub] "..tostring(msg), 0)
end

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

local create = safefn(api.create, function(cls, props, parent)
	return mk(cls, props, parent)
end)
local paint = safefn(api.paint, function() end)
local roundable = safefn(api.roundable, function(inst, rad)
	if inst then
		mk("UICorner", {CornerRadius = UDim.new(0, rad or 8)}, inst)
	end
end)
local accent = safefn(api.accent, function() end)
local twsvc = (type(api.tween) == "table" and api.tween) or ts

local function trk(conn)
	if conn and api.connections then
		table.insert(api.connections, conn)
	end
	return conn
end

local function getcols()
	if type(api.getcolors) == "function" then
		local ok, p, s = pcall(api.getcolors)
		if ok then
			return p or Color3.fromRGB(220, 45, 75), s or Color3.fromRGB(140, 25, 45)
		end
	end
	return Color3.fromRGB(220, 45, 75), Color3.fromRGB(140, 25, 45)
end

local defs = {
	SilentAim = false,
	SilentAimShowFOV = true,
	SilentAimWallCheck = false,
	SilentAimTeamCheck = false,
	SilentAimHitPart = "Head",
	SilentAimFOV = 180,
	SilentAimHitChance = 100,
	TargetKillerWeapon = "AK-47",
	TargetAntiAimbot = true,
	Spinbot = false,
	SpinSpeed = 30,
	SpinMode = "Spin",
	AntiKillTarget = false,
	AntiKillFreecam = true,
	AntiKillFreecamSpeed = 60,
	AntiInvis = false,
	TaseBypass = false,
	Noclip = false,
	Invisible = false,
	QuickRespawn = false,
	ReturnOnDeath = false,
	AutoCriminal = false,
	AutoRun = true,
	RapidFire = false,
	FireRate = 0.05,
	AutoWeapon = false,
	WeaponScroll = false,
	WeaponScrollDelay = 0.12,
	ESP = false,
	TeamColors = true,
	Highlight = true,
	HighlightColor = Color3.fromRGB(255, 70, 70),
	HighlightTransparency = 0.5,
	AmmoHUD = true,
	ReloadHUD = true,
	DamageNumbers = false,
	ESPBoxes = false,
	ESPHealthBars = true,
	ESPWeapon = false,
	Tracers = false,
	TracerOrigin = "Bottom",
	SilentTargetSnap = false,
	ColorfulBullets = true,
	BetterBullets = false,
	ShowRealBulletPath = false,
	CustomCrosshair = false,
	CrosshairStyle = "Cross",
	CrosshairGap = 5,
	Hitmarker = false,
	KillEffect = false,
	KillEffectStyle = "Shatter",
	RespawnEffect = false,
}

local cfg = {}
for k, v in pairs(defs) do
	cfg[k] = v
end
_G.Settings = cfg

local espobjs = {}
local ctrls = {}

local function getchar()
	local ch = lp.Character
	if not ch then
		return nil, nil, nil
	end
	return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
end

local function rstvel(rt)
	if rt then
		rt.AssemblyLinearVelocity = Vector3.zero
		rt.AssemblyAngularVelocity = Vector3.zero
	end
end

local function getguipar()
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then
			return h
		end
	end
	local core = game:GetService("CoreGui")
	if pcall(function()
		local f = Instance.new("Folder")
		f.Parent = core
		f:Destroy()
	end) then
		return core
	end
	return lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
end

local function setchmouse(hide)
	if hide and not mhidden then
		mhidden = true
		pcall(function()
			uis.MouseIconEnabled = false
		end)
	elseif not hide and mhidden then
		mhidden = false
		pcall(function()
			uis.MouseIconEnabled = true
		end)
	end
end

local function getchpos()
	local cam = ws.CurrentCamera
	if cam then
		if uis.MouseBehavior == Enum.MouseBehavior.LockCenter or (uis.TouchEnabled and not uis.MouseEnabled) then
			return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
		end
		local pos = uis:GetMouseLocation()
		if uis.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition and pos.X <= 1 and pos.Y <= 1 then
			return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
		end
		return pos
	end
	return uis:GetMouseLocation()
end

local gunhints = {"remington", "shotgun", "ak", "m4", "mp5", "fnfal", "sniper", "m9", "revolver", "taser"}
local function isgun(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	if tool:FindFirstChild("GunStates") or tool:GetAttribute("ToolType") == "Gun" then
		return true
	end
	local n = tool.Name:lower()
	for _, h in ipairs(gunhints) do
		if n:find(h) then
			return true
		end
	end
	return false
end

local function getgundefs(tn)
	local n = tostring(tn or ""):lower()
	if n:find("mp5") then return 0.09, 0.09, 25, 2.0 end
	if n:find("m4") then return 0.09, 0.09, 30, 2.0 end
	if n:find("ak") then return 0.1, 0.11, 30, 1.85 end
	if n:find("fnfal") then return 0.15, 0.15, 20, 2.2 end
	if n:find("remington") or n:find("shotgun") then return 0.8, 0.8, 6, 2.8 end
	if n:find("sniper") then return 0.8, 0.8, 5, 2.8 end
	if n:find("revolver") then return 0.18, 0.15, 6, 1.8 end
	if n:find("m9") then return 0.18, 0.15, 15, 1.8 end
	if n:find("taser") then return 0.12, 0.15, 1, 1.8 end
	return 0.12, 0.15, 25, 1.8
end

local function getpellets(tool)
	if not tool then
		return 1
	end
	for _, an in ipairs({"Bullets", "BulletCount", "Pellets", "PelletCount", "NumBullets"}) do
		local v = tonumber(tool:GetAttribute(an))
		if v and v >= 1 then
			return math.floor(v)
		end
	end
	local gs = tool:FindFirstChild("GunStates")
	if gs then
		local ok, st = pcall(require, gs)
		if ok and type(st) == "table" and tonumber(st.Bullets) and tonumber(st.Bullets) >= 1 then
			return math.floor(tonumber(st.Bullets))
		end
	end
	local n = tostring(tool.Name or ""):lower()
	if n:find("remington") or n:find("shotgun") then
		return 5
	end
	return 1
end

local function hasshield(ch, incname)
	if not ch then
		return false
	end
	if ch:FindFirstChildOfClass("ForceField") or ch:FindFirstChild("ForceField") then
		return true
	end
	for _, d in ipairs(ch:GetChildren()) do
		local n = d.Name:lower()
		if d:IsA("ForceField") or n:find("forcefield") or (incname and n:find("shield")) then
			return true
		end
	end
	return false
end

local function sameteam(p1, p2)
	if not p1 or not p2 then
		return false
	end
	if p1.Team and p2.Team then
		if p1.Team == p2.Team or p1.Team.Name:lower() == p2.Team.Name:lower() then
			return true
		end
	end
	if not p1.Neutral and not p2.Neutral and p1.TeamColor and p2.TeamColor and p1.TeamColor == p2.TeamColor then
		return true
	end
	local a1, a2 = p1:GetAttribute("Team"), p2:GetAttribute("Team")
	if a1 ~= nil and a2 ~= nil and a1 == a2 then
		return true
	end
	return false
end

local function unkillable(p)
	if not p or p == lp then
		return true
	end
	if sameteam(lp, p) then
		return true
	end
	if p.Neutral or not p.Team or p.Team.Name == "Neutral" then
		return true
	end
	return false
end

local giverdefs = {
	fnfal = {{71, 72, 70, 73, 69}, false},
	ak = {{206, 207, 205, 208, 209}, true},
	remington = {{183, 184, 182, 185, 181}, false},
	shotgun = {{183, 184, 182, 185, 181}, false},
	mp5 = {{187, 188, 186, 189, 185}, false},
	sniper = {{236, 237, 235, 238, 234}, false},
}

local function restg(idxs, nested)
	local kids = ws:GetChildren()
	local function pick(obj)
		if not obj then
			return nil
		end
		local tg = obj:FindFirstChild("TouchGiver")
		if nested and tg then
			tg = tg:FindFirstChild("TouchGiver")
		end
		return (tg and tg:IsA("BasePart")) and tg or nil
	end
	for _, idx in ipairs(idxs) do
		local hit = pick(kids[idx])
		if hit then
			return hit
		end
	end
	local ctr = idxs[1] or 180
	for i = math.max(1, ctr - 6), math.min(#kids, ctr + 6) do
		local hit = pick(kids[i])
		if hit then
			return hit
		end
	end
	return nil
end

local function getgiver(wname)
	if not wname then
		return nil
	end
	local n = tostring(wname):lower()
	if n:find("m4a1") or n:find("m4") then
		local obj = ws:FindFirstChild("TouchGiver")
		local inner = obj and obj:FindFirstChild("TouchGiver")
		if inner and inner:IsA("BasePart") then
			return inner
		end
		if obj and obj:IsA("BasePart") then
			return obj
		end
	end
	for k, sp in pairs(giverdefs) do
		if n:find(k) then
			local found = restg(sp[1], sp[2])
			if found then
				return found
			end
		end
	end
	local items = ws:FindFirstChild("Prison_ITEMS")
	local gvs = items and items:FindFirstChild("giver")
	if gvs then
		for _, m in ipairs(gvs:GetChildren()) do
			local mn = m.Name:lower()
			if mn:find(n, 1, true) or (n:find("ak") and mn:find("ak")) or ((n:find("shotgun") or n:find("remington")) and mn:find("remington")) then
				local tg = m:FindFirstChild("TouchGiver") or m:FindFirstChildWhichIsA("BasePart")
				if tg and tg:IsA("BasePart") then
					return tg
				end
			end
		end
	end
	return nil
end

local function tploc(cf)
	local ch, hum, rt = getchar()
	if not ch or not rt or not hum then
		return
	end
	if hum.Sit then
		hum.Sit = false
		task.wait(0.05)
	end
	local dst = cf + Vector3.new(0, 3, 0)
	rt.CFrame = dst
	pcall(function()
		ch:PivotTo(dst)
	end)
	rstvel(rt)
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
end

local function tpgiver(tgt)
	local ch, hum, rt = getchar()
	if not ch or not rt or not hum or hasshield(ch, false) then
		return
	end
	local gv
	pcall(function()
		gv = type(tgt) == "function" and tgt() or getgiver(tgt)
	end)
	if not gv or not gv:IsA("BasePart") then
		return
	end
	local saved = rt.CFrame
	local off = Vector3.new(0, 3, 2)
	rt.CFrame = gv.CFrame + off
	local bv = mk("BodyVelocity", {MaxForce = Vector3.new(1e6, 1e6, 1e6), Velocity = -off.Unit * 50}, rt)
	task.wait(0.2)
	bv:Destroy()
	rt.CFrame = saved
	pcall(function()
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
end

local crchst = {crch = false}
local sprst = {shift = false}

trk(uis.InputBegan:Connect(function(inp, gpe)
	if gpe then
		return
	end
	if inp.KeyCode == Enum.KeyCode.C then
		crchst.crch = not crchst.crch
	elseif inp.KeyCode == Enum.KeyCode.LeftShift or inp.KeyCode == Enum.KeyCode.RightShift then
		sprst.shift = true
	end
end))

trk(uis.InputEnded:Connect(function(inp)
	if inp.KeyCode == Enum.KeyCode.LeftShift or inp.KeyCode == Enum.KeyCode.RightShift then
		sprst.shift = false
	end
end))

local function iscrouching(ch, hum)
	if crchst.crch then
		return true
	end
	if uis:IsKeyDown(Enum.KeyCode.C) and not uis:GetFocusedTextBox() then
		return true
	end
	if ch and (ch:GetAttribute("Crouching") == true or ch:GetAttribute("IsCrouching") == true) then
		return true
	end
	if hum then
		local anm = hum:FindFirstChildOfClass("Animator")
		if anm then
			for _, t in ipairs(anm:GetPlayingAnimationTracks()) do
				local nm = (t.Name..(t.Animation and t.Animation.Name or "")):lower()
				if nm:find("crouch") or nm:find("crawl") or nm:find("prone") then
					return true
				end
			end
		end
	end
	return false
end

trk(runs.Heartbeat:Connect(function()
	if not cfg.AutoRun then
		return
	end
	local ch, hum = getchar()
	if not ch or not hum or hum.Health <= 0 then
		return
	end
	if iscrouching(ch, hum) then
		if hum.WalkSpeed > 16 then
			hum.WalkSpeed = 16
		end
	else
		if hum.MoveDirection.Magnitude > 0.05 or sprst.shift then
			if hum.WalkSpeed < 24 then
				hum.WalkSpeed = 24
			end
		elseif hum.WalkSpeed == 24 then
			hum.WalkSpeed = 16
		end
	end
end))

trk(lp.CharacterAdded:Connect(function(ch)
	crchst.crch = false
	task.wait(0.1)
	local aj = ch:FindFirstChild("AntiJump")
	if aj then
		aj.Disabled = true
	end
	ch.ChildAdded:Connect(function(c)
		if c.Name == "AntiJump" and (c:IsA("Script") or c:IsA("LocalScript")) then
			c.Disabled = true
		end
	end)
end))

local function rmesp(p)
	local obj = espobjs[p]
	if not obj then
		return
	end
	if obj.hl then
		obj.hl:Destroy()
	end
	if obj.bb then
		obj.bb:Destroy()
	end
	espobjs[p] = nil
end

local function getpcol(p)
	if cfg.TeamColors and p.Team and p.Team.TeamColor then
		return p.Team.TeamColor.Color
	end
	local pri = getcols()
	return pri
end

local function mkesp(p)
	if not cfg.ESP or p == lp then
		rmesp(p)
		return
	end
	rmesp(p)
	local ch = p.Character
	local rt = ch and ch:FindFirstChild("HumanoidRootPart")
	if not rt then
		return
	end
	local col = getpcol(p)
	local hl = cfg.Highlight and mk("Highlight", {
		Name = "NightfallHighlight",
		Adornee = ch,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillTransparency = cfg.HighlightTransparency,
		OutlineTransparency = 0,
		FillColor = col,
		OutlineColor = col,
	}, ch) or nil
	local bb = mk("BillboardGui", {
		Name = "NightfallESP",
		Adornee = rt,
		Size = UDim2.fromOffset(220, 55),
		StudsOffset = Vector3.new(0, 3.2, 0),
		AlwaysOnTop = true,
		Active = true,
	}, rt)
	local lbl = mk("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamSemibold,
		TextSize = 13,
		TextStrokeTransparency = 0.5,
		TextColor3 = col,
		Text = p.DisplayName,
		AutoButtonColor = false,
		Active = true,
		Selectable = false,
	}, bb)
	espobjs[p] = {hl = hl, bb = bb, lbl = lbl}
end

local lastesp = 0
local function updesp()
	if not cfg.ESP then
		for p in pairs(espobjs) do
			rmesp(p)
		end
		return
	end
	local now = os.clock()
	if now - lastesp < 0.1 then
		return
	end
	lastesp = now
	local _, _, myrt = getchar()
	local mypos = myrt and myrt.Position
	for _, p in ipairs(plrs:GetPlayers()) do
		if p ~= lp then
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local rt = ch and ch:FindFirstChild("HumanoidRootPart")
			if ch and rt and hum and hum.Health > 0 then
				local ex = espobjs[p]
				if not ex or (cfg.Highlight and not ex.hl) or (not cfg.Highlight and ex.hl) then
					mkesp(p)
				end
				local obj = espobjs[p]
				if obj and obj.lbl then
					local dst = mypos and math.floor((rt.Position - mypos).Magnitude) or 0
					local hp = math.floor(hum.Health)
					if obj.ld ~= dst or obj.lh ~= hp then
						obj.ld, obj.lh = dst, hp
						obj.lbl.Text = string.format("%s [%dm] | %d HP", p.DisplayName, dst, hp)
					end
					local col = getpcol(p)
					if obj.lc ~= col then
						obj.lc = col
						obj.lbl.TextColor3 = col
						if obj.hl then
							obj.hl.FillColor = col
							obj.hl.OutlineColor = col
						end
					end
					local alp = cfg.HighlightTransparency or 0.5
					if obj.hl and obj.hl.FillTransparency ~= alp then
						obj.hl.FillTransparency = alp
					end
				end
			elseif espobjs[p] then
				rmesp(p)
			end
		end
	end
end

local lasttp, tphelt = 0, false
trk(uis.InputBegan:Connect(function(inp, gpe)
	if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Q then
		tphelt = true
		return
	end
	if gpe or not tphelt then
		return
	end
	local clk = inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch
	if not clk or (os.clock() - lasttp) < 0.3 then
		return
	end
	local cam = ws.CurrentCamera
	local _, _, myrt = getchar()
	if not cam or not myrt then
		return
	end
	local cpos = (inp.UserInputType == Enum.UserInputType.Touch) and Vector2.new(inp.Position.X, inp.Position.Y) or uis:GetMouseLocation()
	local bestp, bestd = nil, 60
	for p, obj in pairs(espobjs) do
		local bb = obj.bb
		if bb and bb.Adornee and bb.Parent then
			local sp, ons = cam:WorldToViewportPoint(bb.Adornee.Position + bb.StudsOffset)
			if ons then
				local d = (Vector2.new(sp.X, sp.Y) - cpos).Magnitude
				if d < bestd then
					bestd, bestp = d, p
				end
			end
		end
	end
	local trt = bestp and bestp.Character and bestp.Character:FindFirstChild("HumanoidRootPart")
	if trt then
		lasttp = os.clock()
		myrt.CFrame = CFrame.new(trt.Position - trt.CFrame.LookVector * 3, trt.Position)
		rstvel(myrt)
	end
end))
trk(uis.InputEnded:Connect(function(inp)
	if inp.KeyCode == Enum.KeyCode.Q then
		tphelt = false
	end
end))

local dmgnums = (function()
	local st = {on = false, lhp = {}, cons = {}}
	local function spwnnum(pos, amt)
		local pri = getcols()
		local anc = mk("Part", {Name = "nf_dmganc", Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Anchored = true, Massless = true, CFrame = CFrame.new(pos)}, ws.CurrentCamera)
		local bb = mk("BillboardGui", {Name = "nf_dmgnum", Size = UDim2.fromOffset(120, 50), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 300, Adornee = anc}, ws.CurrentCamera)
		local lbl = mk("TextLabel", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = pri, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.new(0, 0, 0), Text = "-"..tostring(amt)}, bb)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 1 do
				local t = os.clock() - t0
				if anc.Parent then
					anc.CFrame = CFrame.new(pos + Vector3.new(0, 4 * t, 0))
				end
				lbl.TextTransparency = t
				lbl.TextStrokeTransparency = t
				task.wait(0.03)
			end
			if bb.Parent then
				bb:Destroy()
			end
			if anc.Parent then
				anc:Destroy()
			end
		end)
	end
	local function unhook(p)
		if st.cons[p] then
			for _, c in ipairs(st.cons[p]) do
				pcall(function()
					c:Disconnect()
				end)
			end
			st.cons[p] = nil
		end
		st.lhp[p] = nil
	end
	local function hook(p)
		if p == lp then
			return
		end
		unhook(p)
		if not st.on then
			return
		end
		local ch = p.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
		st.lhp[p] = hum.Health
		st.cons[p] = {
			hum.HealthChanged:Connect(function(hp)
				if not st.on then
					return
				end
				local dlt = (st.lhp[p] or hp) - hp
				st.lhp[p] = hp
				if dlt > 0 then
					local ref = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
					local pos = ref and (ref.Position + Vector3.new(0, 2, 0)) or Vector3.zero
					spwnnum(pos, math.floor(dlt + 0.5))
				end
			end)
		}
	end
	local function set(v)
		if v == st.on then
			return st.on
		end
		st.on = v
		if v then
			st.lhp = {}
			for _, p in ipairs(plrs:GetPlayers()) do
				hook(p)
			end
		else
			for p in pairs(st.cons) do
				unhook(p)
			end
			st.cons, st.lhp = {}, {}
		end
		return st.on
	end
	return {set = set, get = function() return st.on end, hook = hook, clean = unhook}
end)()

local function patchtool(tool)
	if not tool or not tool:IsA("Tool") or tool:GetAttribute("ToolType") ~= "Gun" then
		return
	end
	local orig = tool:GetAttribute("NF_OrigFireRate")
	if orig == nil then
		local cur = tonumber(tool:GetAttribute("FireRate"))
		orig = (cur and (not cfg.RapidFire or cur > 0.06)) and cur or select(1, getgundefs(tool.Name))
		pcall(function()
			tool:SetAttribute("NF_OrigFireRate", orig)
		end)
	end
	local tgt = cfg.RapidFire and math.max(tonumber(cfg.FireRate) or 0.05, 0.01) or orig
	pcall(function()
		tool:SetAttribute("FireRate", tgt)
	end)
end

local function updrf()
	for _, ctr in ipairs({lp.Character, lp:FindFirstChildOfClass("Backpack")}) do
		if ctr then
			for _, item in ipairs(ctr:GetChildren()) do
				if item:IsA("Tool") then
					patchtool(item)
				end
			end
		end
	end
end

local rfhkd = {}
local function hktool(tool)
	if not tool or not tool:IsA("Tool") or rfhkd[tool] then
		return
	end
	rfhkd[tool] = true
	if cfg.RapidFire then
		patchtool(tool)
	end
	trk(tool.Equipped:Connect(function()
		if cfg.RapidFire then
			patchtool(tool)
		end
	end))
end

local function hkrfch(ch)
	for _, c in ipairs(ch:GetChildren()) do
		if c:IsA("Tool") then
			hktool(c)
		end
	end
	trk(ch.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			task.wait(0.2)
			hktool(c)
		end
	end))
end
trk(lp.CharacterAdded:Connect(function(ch)
	task.wait(0.2)
	hkrfch(ch)
end))
if lp.Character then
	hkrfch(lp.Character)
end

local scridx, lastscr = 1, 0
local scrnames = {"remington", "shotgun", "ak", "m4", "mp5", "fnfal", "sniper"}

local function getscrwpns()
	local ch, bp = lp.Character, lp:FindFirstChildOfClass("Backpack")
	if not ch or not bp then
		return {}
	end
	local fnd, seen = {}, {}
	for _, ctr in ipairs({ch, bp}) do
		for _, item in ipairs(ctr:GetChildren()) do
			if item:IsA("Tool") and not seen[item] then
				local n = item.Name:lower()
				for _, k in ipairs(scrnames) do
					if n:find(k) then
						seen[item] = true
						table.insert(fnd, item)
						break
					end
				end
			end
		end
	end
	return fnd
end

trk(runs.Heartbeat:Connect(function()
	if not cfg.WeaponScroll then
		return
	end
	local now = os.clock()
	if now - lastscr < (tonumber(cfg.WeaponScrollDelay) or 0.12) then
		return
	end
	local ch, hum = getchar()
	if not hum or hum.Health <= 0 then
		return
	end
	local wpns = getscrwpns()
	if #wpns < 2 then
		return
	end
	scridx = (scridx % #wpns) + 1
	local nxt = wpns[scridx]
	if nxt and nxt.Parent ~= ch then
		hum:EquipTool(nxt)
		lastscr = now
	end
end))

local noclip = (function()
	local st = {on = false, con = nil, walls = {}}
	local ovp = OverlapParams.new()
	ovp.FilterType = Enum.RaycastFilterType.Exclude
	local grp = RaycastParams.new()
	grp.FilterType = Enum.RaycastFilterType.Exclude

	local function getyb(p)
		local cf, sz = p.CFrame, p.Size
		local hx, hy, hz = sz.X * 0.5, sz.Y * 0.5, sz.Z * 0.5
		local ye = math.abs(cf.UpVector.Y) * hy + math.abs(cf.RightVector.Y) * hx + math.abs(cf.LookVector.Y) * hz
		return cf.Position.Y - ye, cf.Position.Y + ye
	end

	local function islad(p)
		if p:IsA("TrussPart") then
			return true
		end
		local n = p.Name:lower()
		return n:find("ladder") or n:find("truss") or n:find("climb")
	end

	local function isflr(p, ry)
		local n = p.Name:lower()
		if n:find("floor") or n:find("ground") or n:find("baseplate") or n:find("road")
			or n:find("sidewalk") or n:find("yard") or n:find("grass") or n:find("concrete")
			or n:find("pavement") or n:find("runway") then
			return true
		end
		local sz = p.Size
		local miny, maxy = getyb(p)
		return sz.Y <= 4.5 and math.max(sz.X, sz.Z) >= 24 and miny < ry and maxy <= ry + 1.5
	end

	local function rstwalls()
		for p, oc in pairs(st.walls) do
			if p and p.Parent then
				pcall(function()
					p.CanCollide = oc
				end)
			end
		end
		st.walls = {}
	end

	local function onstp()
		if not st.on then
			return
		end
		local ch, hum, rt = getchar()
		if not rt or not hum then
			return
		end
		if rt.Anchored then
			rstwalls()
			return
		end
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then
				p.CanCollide = false
			end
		end
		grp.FilterDescendantsInstances = {ch}
		ovp.FilterDescendantsInstances = {ch}
		local prot = {}
		local gray = ws:Raycast(rt.Position + Vector3.new(0, 3.5, 0), Vector3.new(0, -10, 0), grp)
		local gy = rt.Position.Y - 3
		if gray and gray.Instance then
			prot[gray.Instance] = true
			gy = gray.Position.Y
		end
		local tch = {}
		pcall(function()
			tch = ws:GetPartBoundsInBox(rt.CFrame * CFrame.new(0, 0.8, 0), Vector3.new(5, 5.5, 5), ovp)
		end)
		local curw = {}
		local chy = rt.Position.Y + 0.6
		local mwt = gy + 1.4
		for _, p in ipairs(tch) do
			if p:IsA("BasePart") and not p:IsA("Terrain") then
				if not prot[p] and not islad(p) and not isflr(p, rt.Position.Y) then
					local _, maxy = getyb(p)
					if maxy > mwt and maxy > chy then
						curw[p] = true
						if st.walls[p] == nil then
							st.walls[p] = p.CanCollide
						end
						p.CanCollide = false
					end
				end
			end
		end
		for p, oc in pairs(st.walls) do
			if not curw[p] then
				if p and p.Parent then
					pcall(function()
						p.CanCollide = oc
					end)
				end
				st.walls[p] = nil
			end
		end
	end

	return {
		set = function(v)
			if v and not st.on then
				st.on = true
				cfg.Noclip = true
				st.con = trk(runs.Stepped:Connect(onstp))
			elseif not v and st.on then
				st.on = false
				cfg.Noclip = false
				if st.con then
					st.con:Disconnect()
					st.con = nil
				end
				rstwalls()
				local ch = lp.Character
				if ch then
					for _, p in ipairs(ch:GetDescendants()) do
						if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
							p.CanCollide = true
						end
					end
				end
			end
			return st.on
		end,
	}
end)()

local tasebp = (function()
	local tanms = {["rbxassetid://279227693"] = true, ["rbxassetid://279229192"] = true}
	local on, hum, lspd, ljmp = false, nil, 16, 7.2
	local econs, hcons, ccon = {}, {}, nil
	local grem = rs:FindFirstChild("GunRemotes")
	local ptased = grem and grem:FindFirstChild("PlayerTased")

	local function clrt(t)
		for _, c in ipairs(t) do
			pcall(function()
				c:Disconnect()
			end)
		end
		table.clear(t)
	end

	local function enbp()
		if lp:GetAttribute("BackpackEnabled") ~= true then
			lp:SetAttribute("BackpackEnabled", true)
		end
	end

	local function setupch(ch)
		if not ch or not on then
			return
		end
		local h = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
		if not h or not on then
			return
		end
		hum = h
		if h.WalkSpeed > 0 then
			lspd = h.WalkSpeed
		end
		if h.JumpHeight > 0 then
			ljmp = h.JumpHeight
		end
		clrt(hcons)
		hcons[#hcons + 1] = h:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			if h.WalkSpeed > 0 then
				lspd = h.WalkSpeed
			end
		end)
		hcons[#hcons + 1] = h:GetPropertyChangedSignal("JumpHeight"):Connect(function()
			if h.JumpHeight > 0 then
				ljmp = h.JumpHeight
			end
		end)
	end

	local function fixtase()
		if not on or not hum or not hum.Parent or hum.Health <= 0 then
			return
		end
		if hum.WalkSpeed == 0 and hum.JumpHeight == 0 then
			hum.WalkSpeed = lspd
			hum.JumpHeight = ljmp
		end
		for _, t in ipairs(hum:GetPlayingAnimationTracks()) do
			if t.Animation and tanms[t.Animation.AnimationId] then
				t:Stop(0)
			end
		end
		enbp()
	end

	return {
		set = function(v)
			if v == true and not on then
				on = true
				if ptased then
					econs[#econs + 1] = trk(ptased.OnClientEvent:Connect(function()
						task.defer(fixtase)
					end))
				end
				econs[#econs + 1] = trk(lp:GetAttributeChangedSignal("BackpackEnabled"):Connect(function()
					if on and lp:GetAttribute("BackpackEnabled") ~= true then
						enbp()
					end
				end))
				ccon = trk(lp.CharacterAdded:Connect(function(c)
					hum = nil
					task.spawn(function()
						setupch(c)
						enbp()
					end)
				end))
				if lp.Character then
					task.spawn(function()
						setupch(lp.Character)
						enbp()
					end)
				end
			elseif not v and on then
				on = false
				clrt(econs)
				clrt(hcons)
				if ccon then
					ccon:Disconnect()
					ccon = nil
				end
				hum = nil
			end
			return on
		end,
	}
end)()

local feinvis = (function()
	local st = {on = false, shft = false, doff = nil, trk = nil, hbc = nil, hl = nil, svd = {}, rkey = "NF_CrimsonInvis"}
	local function alive()
		local _, h = getchar()
		return h ~= nil and h.Health > 0
	end
	local function rstup()
		if not st.shft then
			return
		end
		local _, _, rt = getchar()
		if rt and st.doff then
			rt.CFrame = rt.CFrame * st.doff:Inverse()
		end
		st.shft = false
		st.doff = nil
		if st.trk then
			st.trk:AdjustWeight(0.001)
		end
	end
	local function shftdn()
		if not st.on or st.shft or not alive() then
			return
		end
		local _, h, rt = getchar()
		if not h or not rt or h.SeatPart then
			return
		end
		local r15 = h.RigType == Enum.HumanoidRigType.R15
		local dy = h.HipHeight + rt.Size.Y * 0.5 - 1
		local doff = CFrame.new(0, -dy, 0) * CFrame.Angles(math.rad(r15 and 180 or 90), 0, 0)
		st.doff = doff
		st.shft = true
		rt.CFrame = rt.CFrame * doff
		if st.trk then
			st.trk:AdjustWeight(100)
		end
	end
	local function clean()
		rstup()
		if st.hbc then
			st.hbc:Disconnect()
			st.hbc = nil
		end
		pcall(function()
			runs:UnbindFromRenderStep(st.rkey)
		end)
		if st.trk then
			pcall(function()
				st.trk:Stop(0)
				st.trk:Destroy()
			end)
			st.trk = nil
		end
		st.svd = {}
		if st.hl then
			pcall(function()
				st.hl:Destroy()
			end)
			st.hl = nil
		end
	end
	local function en()
		if st.on or not alive() then
			return
		end
		local ch, h = getchar()
		if not ch or not h then
			return
		end
		st.on = true
		local pri = getcols()
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
				st.svd[d] = st.svd[d] or d.Transparency
				d.Transparency = 0.99
			end
		end
		st.hl = mk("Highlight", {Name = "FEInvisibleGhostOutline", FillTransparency = 1, OutlineColor = pri, OutlineTransparency = 0.1, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = ch}, ch)
		local r15 = h.RigType == Enum.HumanoidRigType.R15
		local anm = mk("Animation", {AnimationId = "rbxassetid://"..(r15 and "18665825805" or "215384594")})
		local anmr = h:FindFirstChildOfClass("Animator") or mk("Animator", nil, h)
		st.trk = anmr:LoadAnimation(anm)
		st.trk.Priority = Enum.AnimationPriority.Action4
		st.trk:Play(0, 0.001, 0)
		anm:Destroy()
		task.delay(0, function()
			if st.trk then
				st.trk.TimePosition = r15 and 1.95 or 0.4
			end
		end)
		runs:BindToRenderStep(st.rkey, Enum.RenderPriority.Camera.Value - 1, rstup)
		st.hbc = trk(runs.Heartbeat:Connect(shftdn))
	end
	local function dis()
		if not st.on then
			return
		end
		st.on = false
		for inst, val in pairs(st.svd) do
			if inst and inst.Parent then
				inst.Transparency = val
			end
		end
		clean()
	end
	trk(lp.CharacterAdded:Connect(function()
		if st.on then
			st.on = false
			clean()
			task.wait(0.2)
			en()
		end
	end))
	return {
		set = function(v)
			if v then
				en()
			else
				dis()
			end
			return st.on
		end,
	}
end)()

local antiinvis = (function()
	local st = {on = false, con = nil, rev = {}}
	local function rmrev(p)
		local d = st.rev[p]
		if not d then
			return
		end
		if d.hl then
			pcall(function()
				d.hl:Destroy()
			end)
		end
		for part, orig in pairs(d.svd or {}) do
			if part and part.Parent then
				pcall(function()
					part.Transparency = orig
					part.LocalTransparencyModifier = 0
				end)
			end
		end
		st.rev[p] = nil
	end
	local function revp(p)
		local ch = p.Character
		local rt = ch and ch:FindFirstChild("HumanoidRootPart")
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not rt or not h or h.Health <= 0 then
			rmrev(p)
			return
		end
		local pri = getcols()
		local d = st.rev[p]
		if not d then
			d = {svd = {}}
			st.rev[p] = d
		end
		for _, x in ipairs(ch:GetDescendants()) do
			if (x:IsA("BasePart") and x.Name ~= "HumanoidRootPart") or x:IsA("Decal") then
				if d.svd[x] == nil then
					d.svd[x] = x.Transparency
				end
				x.Transparency = 0
				x.LocalTransparencyModifier = 0
			end
		end
		if not d.hl or not d.hl.Parent then
			d.hl = mk("Highlight", {Name = "AntiInvisHighlight", Adornee = ch, FillColor = pri, FillTransparency = 0.25, OutlineColor = Color3.new(1, 1, 1), OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, ch)
		end
	end
	local function isinvis(p)
		local ch = p.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if not ch or not h or h.Health <= 0 then
			return false
		end
		for _, nm in ipairs({"Torso", "UpperTorso", "Head"}) do
			local pt = ch:FindFirstChild(nm)
			if pt and pt.Transparency > 0.75 then
				return true
			end
		end
		local rt = ch:FindFirstChild("HumanoidRootPart")
		local tr = ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso")
		return rt and (rt.Position.Y < -5 or (tr and (rt.Position.Y - tr.Position.Y) > 2.5)) or false
	end
	local lscan = 0
	return {
		set = function(v)
			if v == st.on then
				return st.on
			end
			st.on = v
			if st.con then
				st.con:Disconnect()
				st.con = nil
			end
			if v then
				st.con = trk(runs.Heartbeat:Connect(function()
					local now = os.clock()
					if now - lscan < 0.2 then
						return
					end
					lscan = now
					for _, p in ipairs(plrs:GetPlayers()) do
						if p ~= lp then
							if isinvis(p) then
								revp(p)
							else
								rmrev(p)
							end
						end
					end
				end))
			else
				for p in pairs(st.rev) do
					rmrev(p)
				end
			end
			return st.on
		end,
		clean = rmrev,
	}
end)()

local curspin, spinact = 0, false
trk(runs.RenderStepped:Connect(function(dt)
	if not cfg.Spinbot then
		if spinact then
			spinact = false
			local _, h, rt = getchar()
			if h then
				h.AutoRotate = true
			end
			if rt then
				rt.AssemblyAngularVelocity = Vector3.zero
				local cam = ws.CurrentCamera
				if cam then
					local _, yaw = cam.CFrame:ToEulerAnglesYXZ()
					rt.CFrame = CFrame.new(rt.Position) * CFrame.Angles(0, yaw, 0)
				end
			end
		end
		return
	end
	spinact = true
	local _, h, rt = getchar()
	if not rt or not h or h.Health <= 0 or h.SeatPart then
		return
	end
	h.AutoRotate = false
	local md = cfg.SpinMode or "Spin"
	local spd = tonumber(cfg.SpinSpeed) or 30
	if md == "Jitter" then
		curspin = (curspin + 180 + math.random(-35, 35)) % 360
	elseif md == "Random" then
		curspin = (curspin + math.random(15, 60)) % 360
	else
		curspin = (curspin + spd * dt * 60) % 360
	end
	rt.CFrame = CFrame.new(rt.Position) * CFrame.Angles(0, math.rad(curspin), 0)
end))

local isrsp, isgrab, istpdth = false, false, false

local function hasgun()
	local ch, bp = lp.Character, lp:FindFirstChild("Backpack")
	for _, ctr in ipairs({ch, bp}) do
		if ctr then
			for _, c in ipairs(ctr:GetChildren()) do
				if isgun(c) then
					return true, c
				end
			end
		end
	end
	return false, nil
end

local function grabwpn(pnm, fnm)
	if isgrab or isrsp or istpdth then
		return false
	end
	isgrab = true
	local _, h, rt = getchar()
	if not rt or not h or h.Health <= 0 then
		isgrab = false
		return false
	end
	local gv = getgiver(pnm or "AK-47") or (fnm and getgiver(fnm)) or getgiver("AK-47") or getgiver("Remington")
	if not gv or not gv:IsA("BasePart") then
		isgrab = false
		return false
	end
	local svd = rt.CFrame
	local off = Vector3.new(0, 3, 2)
	rt.CFrame = gv.CFrame + off
	local bv = mk("BodyVelocity", {MaxForce = Vector3.new(1e6, 1e6, 1e6), Velocity = -off.Unit * 50}, rt)
	pcall(function()
		if typeof(firetouchinterest) == "function" then
			firetouchinterest(rt, gv, 0)
			task.wait(0.05)
			firetouchinterest(rt, gv, 1)
		end
	end)
	task.wait(0.35)
	if bv.Parent then
		bv:Destroy()
	end
	rt.CFrame = svd
	rstvel(rt)
	pcall(function()
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)
	task.wait(0.2)
	local bp = lp:FindFirstChild("Backpack")
	if bp and h then
		for _, item in ipairs(bp:GetChildren()) do
			if isgun(item) then
				h:EquipTool(item)
				break
			end
		end
	end
	isgrab = false
	return true
end

local autocrim = (function()
	local st = {on = false, thr = nil, lcf = nil, tp = false}
	local ccol = Color3.fromRGB(218, 133, 65)
	local gcol = Color3.fromRGB(13, 105, 172)
	local ccf = CFrame.new(-948.203491, 99.2255402, 2094.7876, 0, 0, -1, 0, 1, 0, 1, 0, 0)
	local function scol(a, b)
		return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
	end
	local function stp()
		if not st.on or st.tp then
			return
		end
		local ti = ws:FindFirstChild("TeamIndicators")
		local ent = ti and (ti:FindFirstChild("LocalPlayer") or ti:FindFirstChild(lp.Name))
		local fr = ent and ent:FindFirstChild("Frame")
		local col = (fr and fr:IsA("GuiObject")) and fr.BackgroundColor3 or nil
		if not col or scol(col, gcol) or not scol(col, ccol) then
			return
		end
		local _, _, rt = getchar()
		if not rt or (rt.Position - ccf.Position).Magnitude < 5 then
			return
		end
		st.tp = true
		st.lcf = rt.CFrame
		rt.CFrame = ccf
		rstvel(rt)
		task.delay(0.4, function()
			local _, _, r2 = getchar()
			if r2 and st.lcf then
				r2.CFrame = st.lcf
				rstvel(r2)
			end
			st.tp = false
		end)
	end
	return {
		set = function(v)
			st.on = v == true
			if st.thr then
				pcall(task.cancel, st.thr)
				st.thr = nil
			end
			if st.on then
				st.thr = task.spawn(function()
					while st.on do
						pcall(stp)
						task.wait(0.42)
					end
				end)
			end
		end,
	}
end)()

local rspst = {lcf = nil, ltm = nil, busy = false, died = false}

local function chgt(tn)
	local cols = {Inmates = "Bright orange", Guards = "Bright blue", Neutral = "Medium stone grey"}
	local tcol = cols[tn]
	if not tcol then
		return
	end
	local wsr = ws:FindFirstChild("Remote")
	local tev = wsr and wsr:FindFirstChild("TeamEvent")
	local ldc = wsr and wsr:FindFirstChild("loadchar")
	if not tev then
		return
	end
	if tn == "Neutral" then
		pcall(function()
			tev:FireServer("Medium stone grey")
		end)
		return
	end
	pcall(function()
		tev:FireServer("Medium stone grey")
	end)
	task.wait(0.08)
	pcall(function()
		tev:FireServer(tcol)
	end)
	task.wait(0.04)
	if ldc then
		pcall(function()
			ldc:InvokeServer(lp)
		end)
		pcall(function()
			ldc:InvokeServer(nil, tcol)
		end)
	end
end

local function fastrsp()
	if rspst.busy or isrsp then
		return
	end
	local ot = rspst.ltm or (lp.Team and lp.Team.Name) or "Inmates"
	if ot == "Criminals" or ot == "Neutral" then
		ot = "Inmates"
	end
	rspst.busy, isrsp = true, true
	task.spawn(function()
		chgt("Neutral")
		task.wait(0.15)
		chgt(ot)
		task.wait(0.4)
		rspst.busy, isrsp = false, false
	end)
end

local function hkrspch(ch)
	local h = ch:WaitForChild("Humanoid", 5)
	local rt = ch:WaitForChild("HumanoidRootPart", 5)
	if not h or not rt then
		return
	end
	trk(runs.Heartbeat:Connect(function()
		if (not cfg.QuickRespawn and not cfg.ReturnOnDeath) or rspst.busy or isrsp or isgrab or istpdth then
			return
		end
		if h.Health > 0 and rt.Parent then
			if rt.Position.Y > -50 then
				rspst.lcf = rt.CFrame
			end
			if lp.Team and lp.Team.Name ~= "Neutral" then
				rspst.ltm = lp.Team.Name
			end
		elseif h.Health <= 0 and not rspst.died then
			rspst.died = true
			if cfg.QuickRespawn then
				task.spawn(fastrsp)
			end
		end
	end))
end

trk(lp.CharacterAdded:Connect(function(nc)
	task.wait(0.05)
	if cfg.ReturnOnDeath and rspst.lcf and lp.Team and lp.Team.Name ~= "Neutral" then
		task.spawn(function()
			local rt = nc:WaitForChild("HumanoidRootPart", 4)
			local h = nc:WaitForChild("Humanoid", 4)
			if rt and h and h.Health > 0 then
				istpdth = true
				rt.CFrame = rspst.lcf
				rstvel(rt)
				task.wait(0.1)
				istpdth = false
			end
			rspst.died = false
		end)
	else
		rspst.died = false
	end
	hkrspch(nc)
	if cfg.AutoWeapon then
		task.spawn(function()
			task.wait(0.35)
			if not hasgun() then
				grabwpn("AK-47", "Remington 870")
			end
		end)
	end
end))
if lp.Character then
	hkrspch(lp.Character)
end

local akcon, akpts = nil, nil
local fccon, fcpos, fcvel, fcyaw, fcpch, fclck = nil, nil, Vector3.zero, 0, 0, false

local function getflydir(rcf)
	if uis:GetFocusedTextBox() then
		return Vector3.zero
	end
	local d = Vector3.zero
	if uis:IsKeyDown(Enum.KeyCode.W) then d += rcf.LookVector end
	if uis:IsKeyDown(Enum.KeyCode.S) then d -= rcf.LookVector end
	if uis:IsKeyDown(Enum.KeyCode.D) then d += rcf.RightVector end
	if uis:IsKeyDown(Enum.KeyCode.A) then d -= rcf.RightVector end
	if uis:IsKeyDown(Enum.KeyCode.E) or uis:IsKeyDown(Enum.KeyCode.Space) then d += Vector3.new(0, 1, 0) end
	if uis:IsKeyDown(Enum.KeyCode.Q) or uis:IsKeyDown(Enum.KeyCode.LeftControl) then d -= Vector3.new(0, 1, 0) end
	return d
end

local function stopfc()
	if fccon then
		fccon:Disconnect()
		fccon = nil
	end
	if fclck then
		fclck = false
		pcall(function()
			uis.MouseBehavior = Enum.MouseBehavior.Default
		end)
	end
	fcpos, fcvel = nil, Vector3.zero
	local cam = ws.CurrentCamera
	local _, h = getchar()
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		if h then
			cam.CameraSubject = h
		end
	end
end

local function updfc(icf)
	if not (cfg.AntiKillTarget and cfg.AntiKillFreecam) then
		stopfc()
		return
	end
	if fccon then
		return
	end
	local cam = ws.CurrentCamera
	local scf = icf or (cam and cam.CFrame) or CFrame.new(0, 100, 0)
	local p, y = scf:ToEulerAnglesYXZ()
	fcpos = scf.Position
	fcpch = math.clamp(p, -math.rad(85), math.rad(85))
	fcyaw = y
	fccon = trk(runs.RenderStepped:Connect(function(dt)
		if not (cfg.AntiKillTarget and cfg.AntiKillFreecam) then
			stopfc()
			return
		end
		local ac = ws.CurrentCamera
		if not ac then
			return
		end
		if uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			fclck = true
			pcall(function()
				uis.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end)
			local dl = uis:GetMouseDelta()
			fcyaw -= dl.X * 0.0035
			fcpch = math.clamp(fcpch - dl.Y * 0.0035, -math.rad(85), math.rad(85))
		elseif fclck then
			fclck = false
			pcall(function()
				uis.MouseBehavior = Enum.MouseBehavior.Default
			end)
		end
		local rot = CFrame.Angles(0, fcyaw, 0) * CFrame.Angles(fcpch, 0, 0)
		local md = getflydir(rot)
		local spd = tonumber(cfg.AntiKillFreecamSpeed) or 60
		if uis:IsKeyDown(Enum.KeyCode.LeftShift) then
			spd *= 2.4
		end
		local tvel = (md.Magnitude > 0) and (md.Unit * spd) or Vector3.zero
		fcvel = fcvel:Lerp(tvel, math.clamp(dt * 12, 0, 1))
		fcpos += fcvel * dt
		ac.CameraType = Enum.CameraType.Scriptable
		ac.CFrame = CFrame.new(fcpos) * rot
	end))
end

local function updak()
	if akcon then
		akcon:Disconnect()
		akcon = nil
	end
	if not cfg.AntiKillTarget then
		stopfc()
		return
	end
	updfc(ws.CurrentCamera and ws.CurrentCamera.CFrame)
	akpts = {
		Vector3.new(-943.46, 94.13, 2063.63),
		Vector3.new(-948.20, 99.23, 2094.79),
		Vector3.new(918.77, 100.0, 2379.07),
		Vector3.new(821.42, 98.0, 2479.51),
		Vector3.new(829.26, 99.98, 2242.13),
	}
	akcon = trk(runs.Heartbeat:Connect(function()
		if not cfg.AntiKillTarget or isgrab or isrsp or istpdth then
			return
		end
		local _, h, rt = getchar()
		if not h or not rt or h.Health <= 0 or rt.Anchored then
			return
		end
		local pt = akpts[math.random(1, #akpts)]
		if h.Sit then
			h.Sit = false
		end
		rt.CFrame = CFrame.new(pt + Vector3.new(0, 3.2, 0))
		rstvel(rt)
	end))
end

local function getshootev()
	local wg = ws:FindFirstChild("GunRemotes")
	if wg and wg:FindFirstChild("ShootEvent") then
		return wg.ShootEvent
	end
	local rg = rs:FindFirstChild("GunRemotes")
	return (rg and rg:FindFirstChild("ShootEvent")) or rs:FindFirstChild("ShootEvent")
end

local function getgtracers()
	local sm = rs:FindFirstChild("SharedModules")
	local gt = sm and sm:FindFirstChild("GunTracers")
	if not gt then
		for _, d in ipairs(rs:GetDescendants()) do
			if d:IsA("ModuleScript") and d.Name == "GunTracers" then
				gt = d
				break
			end
		end
	end
	if not gt then
		return nil
	end
	local ok, mod = pcall(require, gt)
	return ok and mod or nil
end

local function predaim(tp)
	if not tp then
		return nil
	end
	local pos = tp.Position
	local ch = tp.Parent
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local vel = ((hrp and hrp:IsA("BasePart") and hrp) or tp).AssemblyLinearVelocity
	local hv = Vector3.new(vel.X, 0, vel.Z)
	if hv.Magnitude <= 28 and math.abs(vel.Y) <= 22 then
		return pos
	end
	return pos + hv * 0.05
end

local function fireclean(sev, tool, orig, tpos, tpart, bcnt)
	if not sev or not orig or not tpos then
		return false
	end
	local env = (typeof(getgenv) == "function" and getgenv()) or _G
	if env._NF_MarkLocalShot then
		env._NF_MarkLocalShot()
	end
	local cnt = math.max(1, tonumber(bcnt) or 1)
	local pld = {}
	local leg = tool and tool:FindFirstChild("GunStates") ~= nil and tool:GetAttribute("ToolType") ~= "Gun"
	if leg then
		local dir = tpos - orig
		local cf, ray, dst = CFrame.new(orig, tpos), Ray.new(orig, dir), dir.Magnitude
		for i = 1, cnt do
			pld[i] = {RayObject = ray, Distance = dst, Cframe = cf, Hit = tpart}
		end
		env._NF_InternalFire = true
		pcall(function()
			sev:FireServer(pld, tool)
		end)
		env._NF_InternalFire = false
	else
		for i = 1, cnt do
			pld[i] = {orig, tpos, tpart}
		end
		env._NF_InternalFire = true
		pcall(function()
			sev:FireServer(pld)
		end)
		env._NF_InternalFire = false
	end
	return true
end

local tkill = (function()
	local st = {on = false, tgt = nil, lcf = nil, con = nil, latk = 0, oang = 0}
	local function rstp()
		local sv = st.lcf
		st.lcf = nil
		local _, h, rt = getchar()
		if h then
			h.AutoRotate = true
		end
		if sv and rt and not cfg.AntiKillTarget then
			rt.CFrame = sv + Vector3.new(0, 1, 0)
			rstvel(rt)
		end
	end
	local function eqgun()
		local ch, h = getchar()
		local bp = lp:FindFirstChild("Backpack")
		if not ch or not bp then
			return nil
		end
		local cur = ch:FindFirstChildOfClass("Tool")
		if isgun(cur) then
			return cur
		end
		for _, item in ipairs(bp:GetChildren()) do
			if isgun(item) then
				if h then
					h:EquipTool(item)
				end
				return item
			end
		end
		return nil
	end
	local function stp()
		if not st.on or not st.tgt then
			return
		end
		if not st.tgt.Parent then
			rstp()
			st.tgt = nil
			return
		end
		local ch, h, rt = getchar()
		local tc = st.tgt.Character
		local th = tc and tc:FindFirstChildOfClass("Humanoid")
		local thd = tc and tc:FindFirstChild("Head")
		if not rt or not h or h.Health <= 0 or not th or th.Health <= 0 or not thd then
			rstp()
			return
		end
		if sameteam(lp, st.tgt) or hasshield(tc, true) then
			rstp()
			return
		end
		local g = eqgun()
		if not g then
			task.spawn(function()
				grabwpn(cfg.TargetKillerWeapon or "AK-47", "AK-47")
			end)
			return
		end
		if g.Parent ~= ch then
			return
		end
		st.lcf = st.lcf or rt.CFrame
		if h.Sit then
			h.Sit = false
		end
		h.AutoRotate = false
		local now = os.clock()
		st.oang = (st.oang + 0.35) % (math.pi * 2)
		local pos = thd.Position + Vector3.new(math.cos(st.oang) * 8, 2.5, math.sin(st.oang) * 8)
		rt.CFrame = CFrame.lookAt(pos, Vector3.new(thd.Position.X, pos.Y, thd.Position.Z))
		rstvel(rt)
		if now - st.latk < 0.12 then
			return
		end
		local sev = getshootev()
		local hd = ch:FindFirstChild("Head")
		local orig = hd and hd.Position or (rt.Position + Vector3.new(0, 1.5, 0))
		local apos = predaim(thd) or thd.Position
		if sev then
			fireclean(sev, g, orig, apos, thd, getpellets(g))
			st.latk = now
		end
	end
	return {
		set = function(v)
			st.on = v == true
			if st.con then
				st.con:Disconnect()
				st.con = nil
			end
			if st.on then
				st.con = trk(runs.Heartbeat:Connect(function()
					if st.on then
						pcall(stp)
					end
				end))
			else
				rstp()
			end
		end,
		settgt = function(p)
			if st.tgt ~= p then
				rstp()
				st.tgt = p
			end
		end,
		gettgt = function()
			return st.tgt
		end,
	}
end)()

local fovfr = nil
local function updfov()
	if not cfg.SilentAim or not cfg.SilentAimShowFOV then
		if fovfr then
			fovfr.Visible = false
		end
		return
	end
	local pri = getcols()
	if not fovfr then
		local par = getguipar()
		if not par then
			return
		end
		local sg = mk("ScreenGui", {Name = "Crimson_SilentAimFOV", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1}, par)
		local fr = mk("Frame", {Name = "Circle", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, sg)
		mk("UICorner", {CornerRadius = UDim.new(1, 0)}, fr)
		mk("UIStroke", {Thickness = 1.5, Color = pri, Transparency = 0.25}, fr)
		fovfr = fr
	end
	local sk = fovfr:FindFirstChildOfClass("UIStroke")
	if sk then
		sk.Color = pri
	end
	local pos = getchpos()
	local d = (cfg.SilentAimFOV or 180) * 2
	fovfr.Size = UDim2.fromOffset(d, d)
	fovfr.Position = UDim2.fromOffset(pos.X, pos.Y)
	fovfr.Visible = true
end

local function spwnwht(orig, epos)
	if not cfg.ShowRealBulletPath or typeof(orig) ~= "Vector3" or typeof(epos) ~= "Vector3" then
		return
	end
	local dst = (epos - orig).Magnitude
	if dst <= 0.01 then
		return
	end
	local ok, pt = pcall(function()
		local p = Instance.new("Part")
		p.Name = "whitetrace"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 255, 255)
		p.Transparency = 0.45
		p.Size = Vector3.new(0.08, 0.08, dst)
		p.CFrame = CFrame.lookAt(orig, epos) * CFrame.new(0, 0, -dst * 0.5)
		p.Parent = ws.CurrentCamera or ws
		return p
	end)
	if not ok or not pt then
		return
	end
	local tw = ts:Create(pt, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 1})
	tw:Play()
	tw.Completed:Connect(function()
		if pt and pt.Parent then
			pt:Destroy()
		end
	end)
end

local function getsa_part(ch)
	if not ch then
		return nil
	end
	local md = cfg.SilentAimHitPart or "Head"
	if md == "Torso" then
		return ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("HumanoidRootPart")
	elseif md == "Arms" then
		local lst = {"Right Arm", "Left Arm", "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm", "RightHand", "LeftHand"}
		local fnd = {}
		for _, n in ipairs(lst) do
			local p = ch:FindFirstChild(n)
			if p then
				table.insert(fnd, p)
			end
		end
		return #fnd > 0 and fnd[math.random(1, #fnd)] or ch:FindFirstChild("HumanoidRootPart")
	elseif md == "Legs" then
		local lst = {"Right Leg", "Left Leg", "RightUpperLeg", "LeftUpperLeg", "RightLowerLeg", "LeftLowerLeg", "RightFoot", "LeftFoot"}
		local fnd = {}
		for _, n in ipairs(lst) do
			local p = ch:FindFirstChild(n)
			if p then
				table.insert(fnd, p)
			end
		end
		return #fnd > 0 and fnd[math.random(1, #fnd)] or ch:FindFirstChild("HumanoidRootPart")
	elseif md == "Random" then
		local lst = {"Head", "Torso", "UpperTorso", "Right Arm", "Left Arm", "Right Leg", "Left Leg"}
		local fnd = {}
		for _, n in ipairs(lst) do
			local p = ch:FindFirstChild(n)
			if p then
				table.insert(fnd, p)
			end
		end
		return #fnd > 0 and fnd[math.random(1, #fnd)] or ch:FindFirstChild("HumanoidRootPart")
	end
	return ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
end

local function issavis(orig, tp, tch)
	if not cfg.SilentAimWallCheck then
		return true
	end
	local mch = lp.Character
	if not mch or not tp or not tch then
		return false
	end
	local tpos = tp.Position
	if (tpos - orig).Magnitude <= 2 then
		return true
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.RespectCanCollide = false
	rp.IgnoreWater = true
	local ign = {mch, ws.CurrentCamera}
	local ri = ws:FindFirstChild("RayIgnore")
	if ri then
		table.insert(ign, ri)
	end
	rp.FilterDescendantsInstances = ign
	local cur = orig
	for _ = 1, 10 do
		local dir = tpos - cur
		if dir.Magnitude < 0.8 then
			return true
		end
		local hit = ws:Raycast(cur, dir, rp)
		local inst = hit and hit.Instance
		if not inst or inst:IsDescendantOf(tch) then
			return true
		end
		local acc = inst:FindFirstAncestorOfClass("Accessory")
		local mdl = inst:FindFirstAncestorOfClass("Model")
		local oh = mdl and mdl ~= tch and mdl:FindFirstChildOfClass("Humanoid")
		local n = inst.Name:lower()
		local pass = (inst.Transparency >= 0.9) or n:find("nf_") or n:find("trigger") or n:find("zone") or n:find("spawn") or acc ~= nil or oh ~= nil
		if not pass then
			hwarn("issavis blocked by "..inst:GetFullName())
			return false
		end
		table.insert(ign, acc or mdl or inst)
		rp.FilterDescendantsInstances = ign
		cur = hit.Position + dir.Unit * 0.05
	end
	return false
end

local sa = (function()
	local lrt, lrok, lrp, lrpt = 0, false, nil, nil
	local hks, thkd, lsi, lfr, sht = false, false, 0, 0, false
	local lwht = 0

	local function drawwht(orig, apos)
		local now = os.clock()
		if (now - lwht) < 0.03 then
			return
		end
		lwht = now
		spwnwht(orig, apos)
	end

	local function gettgt()
		if not cfg.SilentAim then
			return nil, nil
		end
		local ch, h = getchar()
		local cam = ws.CurrentCamera
		if not ch or not h or h.Health <= 0 or not cam then
			return nil, nil
		end
		local mpos = getchpos()
		local bdst = tonumber(cfg.SilentAimFOV) or 180
		local hd = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
		local orig = hd and hd.Position or cam.CFrame.Position
		local bp, bpt = nil, nil
		for _, p in ipairs(plrs:GetPlayers()) do
			if p ~= lp and p.Parent then
				local tc = p.Character
				local th = tc and tc:FindFirstChildOfClass("Humanoid")
				if tc and th and th.Health > 0 and not (cfg.SilentAimTeamCheck and unkillable(p)) and not hasshield(tc, false) then
					local pt = getsa_part(tc)
					if pt then
						local sp = cam:WorldToViewportPoint(pt.Position)
						local dst = sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - mpos).Magnitude or math.huge
						if dst <= bdst and issavis(orig, pt, tc) then
							bdst, bp, bpt = dst, p, pt
						end
					end
				end
			end
		end
		return bp, bpt
	end

	local function getshottgt()
		if not cfg.SilentAim then
			return nil, nil
		end
		local now = os.clock()
		if (now - lrt) < 0.025 then
			if not lrok then
				return nil, nil
			end
			local ch = lrp and lrp.Character
			local hm = ch and ch:FindFirstChildOfClass("Humanoid")
			if ch and hm and hm.Health > 0 and lrpt and lrpt.Parent == ch
				and not (cfg.SilentAimTeamCheck and unkillable(lrp))
				and not hasshield(ch, false) then
				return lrp, lrpt
			end
		end
		lrt = now
		local chn = tonumber(cfg.SilentAimHitChance) or 100
		if chn < 100 and math.random(1, 100) > chn then
			lrok, lrp, lrpt = false, nil, nil
			return nil, nil
		end
		local p, pt = gettgt()
		lrok = (p ~= nil and pt ~= nil)
		lrp, lrpt = p, pt
		if pt then
			hwarn("getshottgt locked "..p.Name.."."..pt.Name)
		end
		return p, pt
	end

	local function mkleg(b, forig, tpos, tp)
		local ro = (typeof(b.RayObject) == "Ray" and b.RayObject) or (typeof(b.rayobject) == "Ray" and b.rayobject)
		local orig = ro and ro.Origin or forig
		local dir = tpos - orig
		drawwht(orig, tpos)
		return {RayObject = Ray.new(orig, dir), Distance = dir.Magnitude, Cframe = CFrame.new(orig, tpos), Hit = tp}
	end

	local function isleg(b)
		return b.Hit ~= nil or b.hit ~= nil or b.RayObject ~= nil or b.rayobject ~= nil or b.Cframe ~= nil or b.cframe ~= nil
	end

	local function rwbullets(blts, forig, tp)
		if type(blts) ~= "table" then
			return nil
		end
		local tpos = predaim(tp) or tp.Position
		if typeof(blts[1]) == "Vector3" then
			drawwht(blts[1], tpos)
			return {blts[1], tpos, tp}
		end
		local ks = {}
		for k in pairs(blts) do
			if type(k) == "number" and k >= 1 and k == math.floor(k) then
				table.insert(ks, k)
			end
		end
		if #ks == 0 then
			if isleg(blts) then
				return mkleg(blts, forig, tpos, tp)
			end
			drawwht(forig, tpos)
			return {{forig, tpos, tp}}
		end
		table.sort(ks)
		local out = {}
		for _, k in ipairs(ks) do
			local b = blts[k]
			if type(b) == "table" and b[1] ~= nil then
				local orig = (typeof(b[1]) == "Vector3" and b[1]) or forig
				drawwht(orig, tpos)
				table.insert(out, {orig, tpos, tp})
			elseif type(b) == "table" and isleg(b) then
				table.insert(out, mkleg(b, forig, tpos, tp))
			else
				table.insert(out, b)
			end
		end
		if #out > 0 then
			return out
		end
		drawwht(forig, tpos)
		return {{forig, tpos, tp}}
	end

	local function hktracers()
		if thkd then
			return
		end
		local ok, err = pcall(function()
			local gt = getgtracers()
			if not gt then
				hwarn("hktracers: GunTracers not found")
				return
			end
			local fnk = (type(gt.createBullet) == "function" and "createBullet") or (type(gt.CreateBullet) == "function" and "CreateBullet")
			if not fnk then
				hwarn("hktracers: createBullet missing")
				return
			end
			local env = (typeof(getgenv) == "function" and getgenv()) or _G
			env._NF_SilentTracerHandler = function(sp, ep)
				if cfg.SilentAim and typeof(sp) == "Vector3" then
					local ch, _, rt = getchar()
					local hd = ch and ch:FindFirstChild("Head")
					local ref = (hd and hd.Position) or (rt and rt.Position)
					local cam = ws.CurrentCamera
					local near = (ref and (sp - ref).Magnitude < 16) or (cam and (sp - cam.CFrame.Position).Magnitude < 16)
					if near then
						local _, pt = getshottgt()
						if pt then
							local tl = ch and ch:FindFirstChildOfClass("Tool")
							local mz = tl and tl:FindFirstChild("Muzzle")
							local nsp = (mz and mz:IsA("BasePart") and ref and (mz.Position - ref).Magnitude < 12) and mz.Position or sp
							local apos = predaim(pt) or pt.Position
							drawwht(nsp, apos)
							return apos, nsp
						end
					end
				end
				return ep, sp
			end
			if not env._NF_GunTracersHookedV2 then
				local orig = gt[fnk]
				local wrp = (typeof(newcclosure) == "function" and newcclosure) or function(fn)
					return fn
				end
				local hkd = wrp(function(...)
					local args, argc = {...}, select("#", ...)
					if not (typeof(checkcaller) == "function" and checkcaller()) and env._NF_SilentTracerHandler then
						if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
							local ne, ns = env._NF_SilentTracerHandler(args[1], args[2])
							args[1], args[2] = ns, ne
						elseif typeof(args[2]) == "Vector3" and typeof(args[3]) == "Vector3" then
							local ne, ns = env._NF_SilentTracerHandler(args[2], args[3])
							args[2], args[3] = ns, ne
						end
					end
					return orig(table.unpack(args, 1, argc))
				end)
				if typeof(hookfunction) == "function" then
					local hok, herr2 = pcall(function()
						orig = hookfunction(orig, hkd)
					end)
					if not hok then
						herr("hookfunction on GunTracers failed: "..tostring(herr2))
						gt[fnk] = hkd
					end
				else
					gt[fnk] = hkd
				end
				env._NF_GunTracersHookedV2 = true
			end
			thkd = true
		end)
		if not ok then
			herr("hktracers error: "..tostring(err))
		end
	end

	do
		local env = (typeof(getgenv) == "function" and getgenv()) or _G
		local hdepth = 0
		local ncbroken = false

		local function isself()
			if env._NF_InternalFire == true or hdepth > 0 then
				return true
			end
			if typeof(checkcaller) == "function" then
				local ok, res = pcall(checkcaller)
				if ok and res then
					return true
				end
			end
			return false
		end

		local function safemth()
			if typeof(getnamecallmethod) ~= "function" then
				return nil
			end
			local ok, m = pcall(getnamecallmethod)
			return ok and m or nil
		end

		local function tryinst(bfn)
			if typeof(newcclosure) == "function" then
				local ok, err = pcall(function()
					bfn(newcclosure)
				end)
				if ok then
					return true
				end
				hwarn("newcclosure fail: "..tostring(err))
			end
			local ok2, err2 = pcall(function()
				bfn(function(fn)
					return fn
				end)
			end)
			if not ok2 then
				herr("plain hook fail: "..tostring(err2))
			end
			return ok2
		end

		env._NF_SilentShootHandlerV5 = function(_, blts)
			env._NF_HookIntercepted = true
			if not cfg.SilentAim or type(blts) ~= "table" then
				return nil
			end
			local _, pt = getshottgt()
			if not pt or not pt.Parent then
				return nil
			end
			local ch = lp.Character
			local tl = ch and ch:FindFirstChildOfClass("Tool")
			local mz = tl and tl:FindFirstChild("Muzzle")
			local hd = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
			local cam = ws.CurrentCamera
			local orig = (mz and mz:IsA("BasePart") and hd and (mz.Position - hd.Position).Magnitude < 10 and mz.Position)
				or (hd and hd.Position)
				or (cam and cam.CFrame.Position)
			return orig and rwbullets(blts, orig, pt) or nil
		end

		env._NF_SilentRayHandlerV5 = function(orig, dir)
			if not cfg.SilentAim or typeof(orig) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 25 then
				return nil
			end
			local mob = uis.TouchEnabled and not uis.MouseEnabled
			if not mob and (os.clock() - lsi) >= 0.35 and not uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return nil
			end
			local ch, _, rt = getchar()
			local tl = ch and ch:FindFirstChildOfClass("Tool")
			local cam = ws.CurrentCamera
			if not tl or not isgun(tl) or not cam then
				return nil
			end
			local ud = dir.Unit
			if ud.Magnitude == 0 or cam.CFrame.LookVector:Dot(ud) < -0.25 then
				return nil
			end
			local hd = ch:FindFirstChild("Head")
			local near = (hd and (orig - hd.Position).Magnitude < 25) or (rt and (orig - rt.Position).Magnitude < 25) or ((orig - cam.CFrame.Position).Magnitude < 25)
			if not near then
				return nil
			end
			local _, pt = getshottgt()
			local apos = pt and (predaim(pt) or pt.Position)
			local totgt = apos and (apos - orig)
			if not totgt or totgt.Magnitude < 0.01 then
				return nil
			end
			drawwht(orig, apos)
			return totgt.Unit * math.max(dir.Magnitude, totgt.Magnitude + 5)
		end

		if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
			if not env._NF_NamecallHookedV5 then
				local ok = tryinst(function(wrp)
					local oldnc
					oldnc = hookmetamethod(game, "__namecall", wrp(function(self, ...)
						if ncbroken or typeof(self) ~= "Instance" or isself() then
							return oldnc(self, ...)
						end
						local mth = safemth()
						local gs = _G.Settings
						if mth == "FireServer" and self.ClassName == "RemoteEvent" and self.Name == "ShootEvent" then
							env._NF_HookIntercepted = true
							if env._NF_MarkLocalShot then
								env._NF_MarkLocalShot()
							end
							if gs and gs.SilentAim then
								hdepth += 1
								local okrw, rw = pcall(env._NF_SilentShootHandlerV5, self, select(1, ...))
								hdepth -= 1
								if okrw and type(rw) == "table" then
									if select("#", ...) > 1 then
										return oldnc(self, rw, select(2, ...))
									end
									return oldnc(self, rw)
								end
							end
						elseif gs and gs.SilentAim and self == ws then
							if mth == "Raycast" then
								local orig, dir = ...
								hdepth += 1
								local oknd, nd = pcall(env._NF_SilentRayHandlerV5, orig, dir)
								hdepth -= 1
								if oknd and typeof(nd) == "Vector3" then
									return oldnc(self, orig, nd, select(3, ...))
								end
							elseif mth == "FindPartOnRayWithIgnoreList" or mth == "FindPartOnRayWithWhitelist" or mth == "FindPartOnRay" then
								local ray = ...
								if typeof(ray) == "Ray" then
									hdepth += 1
									local oknd, nd = pcall(env._NF_SilentRayHandlerV5, ray.Origin, ray.Direction)
									hdepth -= 1
									if oknd and typeof(nd) == "Vector3" then
										return oldnc(self, Ray.new(ray.Origin, nd), select(2, ...))
									end
								end
							end
						end
						return oldnc(self, ...)
					end))
				end)
				if ok then
					env._NF_NamecallHookedV5 = true
					hks = true
					hwarn("namecall v5 active")
				else
					ncbroken = true
					hks = false
				end
			else
				hks = true
			end
		end

		if not hks and typeof(hookfunction) == "function" and not env._NF_FireServerHookedV5 then
			local tre = getshootev()
			if tre and tre:IsA("RemoteEvent") then
				local ok = tryinst(function(wrp)
					local origfs
					origfs = hookfunction(tre.FireServer, wrp(function(self, ...)
						if self == tre and not isself() then
							local gs = _G.Settings
							if gs and gs.SilentAim then
								hdepth += 1
								local okrw, rw = pcall(env._NF_SilentShootHandlerV5, self, select(1, ...))
								hdepth -= 1
								if okrw and type(rw) == "table" then
									if select("#", ...) > 1 then
										return origfs(self, rw, select(2, ...))
									end
									return origfs(self, rw)
								end
							end
						end
						return origfs(self, ...)
					end))
				end)
				if ok then
					env._NF_FireServerHookedV5 = true
					hks = true
				end
			end
		end

		hktracers()
	end

	local function getrate(tl)
		if not tl then
			return 0.2
		end
		local at = tonumber(tl:GetAttribute("FireRate"))
		if at then
			return math.max(0.05, at)
		end
		local gs = tl:FindFirstChild("GunStates")
		if gs then
			local ok, st = pcall(require, gs)
			if ok and type(st) == "table" and tonumber(st.FireRate) then
				return math.max(0.05, tonumber(st.FireRate))
			end
		end
		return select(1, getgundefs(tl.Name))
	end

	local function trysht()
		local env = (typeof(getgenv) == "function" and getgenv()) or _G
		if hks or env._NF_NamecallHookedV5 or env._NF_HookIntercepted or not cfg.SilentAim then
			return
		end
		local ch = lp.Character
		local tl = ch and ch:FindFirstChildOfClass("Tool")
		if not tl or not isgun(tl) or tl:GetAttribute("Reloading") == true or tl:GetAttribute("IsReloading") == true then
			return
		end
		local now = os.clock()
		if (now - lfr) < math.max(0.08, getrate(tl)) then
			return
		end
		local _, pt = getshottgt()
		local hd = ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart")
		local sev = getshootev()
		if not pt or not hd or not sev then
			return
		end
		local apos = predaim(pt) or pt.Position
		fireclean(sev, tl, hd.Position, apos, pt, getpellets(tl))
		drawwht(hd.Position, apos)
		lfr = now
	end

	local function trigfb()
		local ch = lp.Character
		local tl = ch and ch:FindFirstChildOfClass("Tool")
		if not tl or not isgun(tl) then
			return
		end
		local env = (typeof(getgenv) == "function" and getgenv()) or _G
		if not hks and not env._NF_NamecallHookedV5 and not env._NF_HookIntercepted then
			trysht()
		end
	end

	trk(uis.InputBegan:Connect(function(inp, gpe)
		local ut = inp.UserInputType
		if ut == Enum.UserInputType.MouseButton1 then
			if not gpe then
				lsi, sht = os.clock(), true
				trigfb()
			end
		elseif ut == Enum.UserInputType.Touch then
			lsi = os.clock()
			if not gpe then
				sht = true
				trigfb()
			end
		end
	end))

	trk(uis.InputEnded:Connect(function(inp)
		local ut = inp.UserInputType
		if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
			sht = false
		end
	end))

	trk(runs.Heartbeat:Connect(function()
		if sht and cfg.SilentAim and not hks then
			local mob = uis.TouchEnabled and not uis.MouseEnabled
			if mob or uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				trysht()
			else
				sht = false
			end
		end
	end))

	local acon, dcon = nil, nil
	local function bndtl(tl)
		if acon then
			acon:Disconnect()
			acon = nil
		end
		if dcon then
			dcon:Disconnect()
			dcon = nil
		end
		if tl and tl:IsA("Tool") and isgun(tl) then
			hktracers()
			acon = trk(tl.Activated:Connect(function()
				lsi, sht = os.clock(), true
				trigfb()
			end))
			dcon = trk(tl.Deactivated:Connect(function()
				sht = false
			end))
		end
	end

	local function wtchch(ch)
		if not ch then
			return
		end
		local cur = ch:FindFirstChildOfClass("Tool")
		if cur then
			bndtl(cur)
		end
		trk(ch.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then
				bndtl(c)
			end
		end))
		trk(ch.ChildRemoved:Connect(function(c)
			if c:IsA("Tool") then
				sht = false
				if acon then
					acon:Disconnect()
					acon = nil
				end
				if dcon then
					dcon:Disconnect()
					dcon = nil
				end
			end
		end))
	end

	wtchch(lp.Character)
	trk(lp.CharacterAdded:Connect(wtchch))
	return {gettgt = gettgt}
end)()

local wpnhud = (function()
	local afr, acl, aml, anl, abar, aacc, astr
	local rfr, rfil, rtml, rttl, rstr, racc
	local rsts = setmetatable({}, {__mode = "k"})
	local omax = setmetatable({}, {__mode = "k"})
	local dlbl, lscan = nil, 0

	local function hasmbtns(inst)
		if not inst then
			return false
		end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("GuiButton") then
				return true
			end
		end
		return false
	end

	local function hidedefammo()
		local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		local home = pg:FindFirstChild("Home")
		local fade = home and home:FindFirstChild("fadeFrame")
		local old = fade and fade:FindFirstChild("Ammo")
		if old and old:IsA("GuiObject") and not hasmbtns(old) then
			old.Visible = false
		end
		if dlbl and dlbl.Parent and not hasmbtns(dlbl.Parent) then
			dlbl.Visible = false
			return
		end
		local now = os.clock()
		if now - lscan < 0.5 then
			return
		end
		lscan = now
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") then
				local sg = d:FindFirstAncestorOfClass("ScreenGui")
				if sg and not sg.Name:match("^Crimson") then
					local txt = d.Text or ""
					if txt:match("^%s*%d+%s*/%s*%d+%s*$") or txt:match("^%s*%d+%s*/%s*[Ii][Nn][Ff]%s*$") then
						dlbl = d
						d.Visible = false
						break
					end
				end
			end
		end
	end

	local function ensammo()
		if afr then
			return afr
		end
		local par = getguipar()
		if not par then
			return nil
		end
		local pri, sec = getcols()
		local sg = mk("ScreenGui", {Name = "Crimson_CustomAmmoHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100}, par)
		local fr = mk("Frame", {Name = "AmmoHUD", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(156, 52), Position = UDim2.new(1, -22, 1, -22), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false}, sg)
		roundable(fr, 8)
		astr = mk("UIStroke", {Thickness = 1.2, Color = pri, Transparency = 0.2}, fr)
		paint(astr, "Color", "primary", 0.2)
		aacc = mk("Frame", {Size = UDim2.new(0, 3, 1, 0), Position = UDim2.new(0, 0, 0, 0), BackgroundColor3 = pri, BorderSizePixel = 0}, fr)
		paint(aacc, "BackgroundColor3", "primary", 0)
		accent(aacc, 0)
		anl = mk("TextLabel", {Size = UDim2.new(1, -20, 0, 14), Position = UDim2.fromOffset(12, 5), BackgroundTransparency = 1, Text = "WEAPON", TextColor3 = Color3.fromRGB(230, 230, 236), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left}, fr)
		acl = mk("TextLabel", {Size = UDim2.fromOffset(60, 22), Position = UDim2.fromOffset(12, 18), BackgroundTransparency = 1, Text = "0", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left}, fr)
		aml = mk("TextLabel", {Size = UDim2.fromOffset(64, 18), Position = UDim2.fromOffset(48, 21), BackgroundTransparency = 1, Text = "/ Inf", TextColor3 = pri, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left}, fr)
		local bg = mk("Frame", {Size = UDim2.new(1, -20, 0, 4), Position = UDim2.new(0, 12, 1, -8), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0}, fr)
		mk("UICorner", {CornerRadius = UDim.new(1, 0)}, bg)
		abar = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = pri, BorderSizePixel = 0}, bg)
		mk("UICorner", {CornerRadius = UDim.new(1, 0)}, abar)
		mk("UIGradient", {Color = ColorSequence.new(pri, sec)}, abar)
		abar:SetAttribute("HasGrad", true)
		afr = fr
		return fr
	end

	local function ensrel()
		if rfr then
			return rfr
		end
		local par = getguipar()
		if not par then
			return nil
		end
		local pri, sec = getcols()
		local sg = mk("ScreenGui", {Name = "Crimson_ReloadHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 105}, par)
		local fr = mk("Frame", {Name = "ReloadHUD", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(138, 28), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false}, sg)
		roundable(fr, 6)
		rstr = mk("UIStroke", {Thickness = 1.1, Color = pri, Transparency = 0.25}, fr)
		paint(rstr, "Color", "primary", 0.2)
		racc = mk("Frame", {Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = pri, BorderSizePixel = 0}, fr)
		paint(racc, "BackgroundColor3", "primary", 0)
		rttl = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 3), BackgroundTransparency = 1, Text = "RELOADING", TextColor3 = Color3.fromRGB(230, 230, 236), Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left}, fr)
		rtml = mk("TextLabel", {Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 3), BackgroundTransparency = 1, Text = "0.0s", TextColor3 = pri, Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right}, fr)
		local bg = mk("Frame", {Size = UDim2.new(1, -16, 0, 5), Position = UDim2.fromOffset(8, 18), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0}, fr)
		mk("UICorner", {CornerRadius = UDim.new(1, 0)}, bg)
		rfil = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = pri, BorderSizePixel = 0}, bg)
		mk("UICorner", {CornerRadius = UDim.new(1, 0)}, rfil)
		mk("UIGradient", {Color = ColorSequence.new(pri, sec)}, rfil)
		rfr = fr
		return fr
	end

	local function synccols()
		local pri, sec = getcols()
		if afr then
			if astr then astr.Color = pri end
			if aacc then aacc.BackgroundColor3 = pri end
			if aml then aml.TextColor3 = pri end
			if abar then
				abar.BackgroundColor3 = pri
				local g = abar:FindFirstChildOfClass("UIGradient")
				if g then
					g.Color = ColorSequence.new(pri, sec)
				end
			end
		end
		if rfr then
			if rstr then rstr.Color = pri end
			if racc then racc.BackgroundColor3 = pri end
			if rtml then rtml.TextColor3 = pri end
			if rfil then
				rfil.BackgroundColor3 = pri
				local g = rfil:FindFirstChildOfClass("UIGradient")
				if g then
					g.Color = ColorSequence.new(pri, sec)
				end
			end
		end
	end

	local function rdammo(tl)
		local cur = tonumber(tl:GetAttribute("CurrentAmmo")) or tonumber(tl:GetAttribute("Ammo"))
		local mx = tonumber(tl:GetAttribute("MaxAmmo")) or tonumber(tl:GetAttribute("MagSize"))
		local res = tonumber(tl:GetAttribute("StoredAmmo"))
		local gs = tl:FindFirstChild("GunStates")
		if gs and (cur == nil or mx == nil) then
			local ok, st = pcall(require, gs)
			if ok and type(st) == "table" then
				cur = cur or tonumber(st.CurrentAmmo)
				mx = mx or tonumber(st.MaxAmmo)
				res = res or tonumber(st.StoredAmmo)
			end
		end
		local _, _, dmag = getgundefs(tl.Name)
		cur = cur or dmag
		mx = math.max(mx or omax[tl] or dmag, cur)
		omax[tl] = mx
		local rt = (res and res < 99999 and res ~= math.huge) and tostring(math.floor(res)) or "Inf"
		return cur, mx, rt
	end

	local function getrdur(tl)
		local at = tonumber(tl:GetAttribute("ReloadTime"))
		if at and at > 0 then
			return at
		end
		return select(4, getgundefs(tl.Name))
	end

	trk(uis.InputBegan:Connect(function(inp, gpe)
		if gpe or inp.KeyCode ~= Enum.KeyCode.R then
			return
		end
		local ch = lp.Character
		local tl = ch and ch:FindFirstChildOfClass("Tool")
		if tl and isgun(tl) then
			local cur, mx = rdammo(tl)
			if cur < mx then
				rsts[tl] = {start = os.clock(), dur = getrdur(tl), ttl = tl.Name:upper()}
			end
		end
	end))

	return {
		upd = function()
			synccols()
			local ch = lp.Character
			local tl = ch and ch:FindFirstChildOfClass("Tool")
			local cur, mx, rt = 0, 1, "Inf"
			if tl and isgun(tl) then
				cur, mx, rt = rdammo(tl)
			end
			if cfg.AmmoHUD then
				ensammo()
				pcall(hidedefammo)
				if tl and isgun(tl) and afr then
					acl.Text = tostring(cur)
					acl.TextColor3 = (cur <= 0) and Color3.fromRGB(255, 70, 70) or Color3.new(1, 1, 1)
					aml.Text = "/ "..rt
					aml.Position = UDim2.fromOffset(12 + math.max(14, acl.TextBounds.X) + 6, 21)
					anl.Text = tl.Name:upper()
					abar.Size = UDim2.new(math.clamp(cur / math.max(1, mx), 0, 1), 0, 1, 0)
					afr.Visible = true
				elseif afr then
					afr.Visible = false
				end
			elseif afr then
				afr.Visible = false
			end
			if cfg.ReloadHUD then
				ensrel()
				local now = os.clock()
				if tl and isgun(tl) then
					local ar = (tl:GetAttribute("Reloading") == true) or (tl:GetAttribute("IsReloading") == true)
					if ar and not rsts[tl] then
						rsts[tl] = {start = now, dur = getrdur(tl), ttl = tl.Name:upper()}
					end
				end
				local st = tl and rsts[tl]
				if st and (now - st.start) < st.dur and rfr then
					local el = now - st.start
					local pos = getchpos()
					rfr.Position = UDim2.fromOffset(pos.X, pos.Y - 28)
					rfil.Size = UDim2.new(math.clamp(el / st.dur, 0, 1), 0, 1, 0)
					rtml.Text = string.format("%.1fs", math.max(0, st.dur - el))
					rttl.Text = st.ttl or "RELOADING"
					rfr.Visible = true
				else
					if tl then
						rsts[tl] = nil
					end
					if rfr then
						rfr.Visible = false
					end
				end
			elseif rfr then
				rfr.Visible = false
			end
		end,
	}
end)()

local bltfx = (function()
	local act = setmetatable({}, {__mode = "k"})
	local llf = 0
	local env = (typeof(getgenv) == "function" and getgenv()) or _G

	local function mrksht()
		llf = os.clock()
	end
	env._NF_MarkLocalShot = mrksht

	local function hldgun()
		local ch = lp.Character
		local tl = ch and ch:FindFirstChildOfClass("Tool")
		return tl ~= nil and isgun(tl)
	end

	local function recsht()
		if (os.clock() - llf) <= 0.55 then
			return true
		end
		if uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and hldgun() then
			llf = os.clock()
			return true
		end
		return false
	end

	local function bcol()
		if cfg.ColorfulBullets then
			local pri = getcols()
			return pri
		end
		return Color3.fromRGB(255, 215, 110)
	end

	local function spwnbb(sp, ep)
		if not cfg.BetterBullets then
			return
		end
		local dst = (ep - sp).Magnitude
		if dst < 1 or dst > 2000 then
			return
		end
		local col = bcol()
		local clt = col:Lerp(Color3.new(1, 1, 1), 0.55)
		local csq = ColorSequence.new({ColorSequenceKeypoint.new(0, clt), ColorSequenceKeypoint.new(0.4, col), ColorSequenceKeypoint.new(1, col)})
		local prj = mk("Part", {Name = "Crimson_BetterBullet", Size = Vector3.new(0.08, 0.08, 0.45), Material = Enum.Material.Neon, Color = clt, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = CFrame.lookAt(sp, ep)}, ws)
		local a0 = mk("Attachment", {Position = Vector3.new(0, 0.05, 0)}, prj)
		local a1 = mk("Attachment", {Position = Vector3.new(0, -0.05, 0)}, prj)
		mk("Trail", {Attachment0 = a0, Attachment1 = a1, Color = csq, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1)}), WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}), Lifetime = 0.16, MinLength = 0.05, LightEmission = 1, FaceCamera = true}, prj)
		local bh = mk("Part", {Name = "Crimson_BulletBeam", Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.new(sp)}, ws)
		local ba0 = mk("Attachment", {WorldPosition = sp}, bh)
		local ba1 = mk("Attachment", {WorldPosition = ep}, bh)
		local bm = mk("Beam", {Attachment0 = ba0, Attachment1 = ba1, Color = csq, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.85)}), Width0 = 0.12, Width1 = 0.04, LightEmission = 1, FaceCamera = true}, bh)
		task.spawn(function()
			local tt = math.clamp(dst / 900, 0.03, 0.18)
			local t0 = os.clock()
			while os.clock() - t0 < tt do
				local a = (os.clock() - t0) / tt
				prj.CFrame = CFrame.lookAt(sp:Lerp(ep, a), ep)
				bm.Transparency = NumberSequence.new(0.25 + a * 0.75)
				runs.RenderStepped:Wait()
			end
			prj.CFrame = CFrame.new(ep)
			prj.Transparency = 1
			bh:Destroy()
			task.wait(0.18)
			if prj.Parent then
				prj:Destroy()
			end
		end)
	end

	local function sty(inst)
		if not inst or not inst.Parent or not cfg.ColorfulBullets then
			return
		end
		local col = bcol()
		local clt = col:Lerp(Color3.new(1, 1, 1), 0.45)
		local sq = ColorSequence.new({ColorSequenceKeypoint.new(0, clt), ColorSequenceKeypoint.new(1, col)})
		pcall(function()
			if inst:IsA("BasePart") then
				inst.Color = col
				inst.Material = Enum.Material.Neon
			elseif inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("ParticleEmitter") then
				inst.Color = sq
				inst.LightEmission = 1
			elseif inst:IsA("Light") then
				inst.Color = col
			end
		end)
	end

	trk(ws.DescendantAdded:Connect(function(d)
		if not (cfg.ColorfulBullets or cfg.BetterBullets) or not recsht() then
			return
		end
		if d:IsA("BasePart") then
			local ln = d.Name:lower()
			if ln:find("bullet") or ln:find("tracer") or ln:find("ray") or ln:find("laser") or ln:find("pellet") then
				if cfg.ColorfulBullets then
					act[d] = os.clock()
					sty(d)
				end
				if cfg.BetterBullets then
					local cf = d.CFrame
					local hf = math.max(d.Size.X, d.Size.Y, d.Size.Z) * 0.5
					if hf > 1 then
						spwnbb(cf.Position - cf.LookVector * hf, cf.Position + cf.LookVector * hf)
						d.Transparency = 1
					end
				end
			end
		end
	end))

	trk(uis.InputBegan:Connect(function(inp, gpe)
		if not gpe and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and hldgun() then
			mrksht()
		end
	end))

	trk(runs.RenderStepped:Connect(function()
		local now = os.clock()
		for inst, brn in pairs(act) do
			if not inst or not inst.Parent or (now - brn) > 0.65 then
				act[inst] = nil
			else
				sty(inst)
			end
		end
	end))

	return {spwn = spwnbb}
end)()

local visx = (function()
	local gpar = getguipar()
	local vgui = mk("ScreenGui", {Name = "Crimson_VisualsHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5}, gpar)
	local ovf = mk("Folder", {Name = "PlayerOverlays"}, vgui)
	local bpool, tpool = {}, {}

	local function ensbox(p)
		if bpool[p] then
			return bpool[p]
		end
		local pri = getcols()
		local box = mk("Frame", {Name = "Box_"..p.Name, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, ovf)
		local str = mk("UIStroke", {Thickness = 1.4, Color = pri}, box)
		local hbg = mk("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, -4, 0, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Color3.fromRGB(18, 18, 22), BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false}, box)
		local hfl = mk("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 255, 130), BorderSizePixel = 0}, hbg)
		local wpn = mk("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(140, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = pri, TextStrokeTransparency = 0.35, Text = "", Visible = false}, box)
		bpool[p] = {box = box, str = str, hbg = hbg, hfl = hfl, wpn = wpn}
		return bpool[p]
	end

	local function enstr(p)
		if tpool[p] then
			return tpool[p]
		end
		local pri = getcols()
		tpool[p] = mk("Frame", {Name = "Tracer_"..p.Name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = pri, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false}, ovf)
		return tpool[p]
	end

	trk(plrs.PlayerRemoving:Connect(function(p)
		if bpool[p] then
			pcall(function()
				bpool[p].box:Destroy()
			end)
			bpool[p] = nil
		end
		if tpool[p] then
			pcall(function()
				tpool[p]:Destroy()
			end)
			tpool[p] = nil
		end
	end))

	local sln = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false}, vgui)
	local srn = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, vgui)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, srn)
	local sst = mk("UIStroke", {Thickness = 1.6}, srn)

	local chrt = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Visible = false}, vgui)
	local function mkarm(nm)
		local arm = mk("Frame", {Name = nm, AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0}, chrt)
		local st = mk("UIStroke", {Thickness = 1.1, Transparency = 0.15}, arm)
		return arm, st
	end
	local cdt, cdtst = mkarm("Dot")
	cdt.Size, cdt.Position = UDim2.fromOffset(3, 3), UDim2.fromScale(0.5, 0.5)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, cdt)
	local ctp, ctpst = mkarm("Top")
	local cbt, cbtst = mkarm("Bottom")
	local clf, clfst = mkarm("Left")
	local crg, crgst = mkarm("Right")

	local hmrt = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Visible = false}, vgui)
	local htks = {}
	for i, s in ipairs({{-6, -6, 45}, {6, -6, -45}, {-6, 6, -45}, {6, 6, 45}}) do
		local t = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, s[1], 0.5, s[2]), Size = UDim2.fromOffset(9, 2), Rotation = s[3], BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, hmrt)
		mk("UIStroke", {Thickness = 1, Color = Color3.new(1, 1, 1), Transparency = 0.25}, t)
		htks[i] = t
	end

	local kf = mk("Folder", {Name = "Crimson_Effects"}, ws)
	local kwvs, krgs, arsps = {}, {}, {}

	local function spwnkfx(pos, tch)
		local pri, sec = getcols()
		local md = cfg.KillEffectStyle or "Shatter"
		local blst = md == "Explosion"
		local vrtx = md == "Vortex"
		local ascn = md == "Ascension"
		local ctr = vrtx and (pos + Vector3.new(0, 3.2, 0)) or pos
		local rng = mk("Part", {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = pri, Transparency = 0.12, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.24, 1.5, 1.5), CFrame = CFrame.new(ctr) * CFrame.Angles(0, 0, math.rad(90))}, kf)
		local orb = mk("Part", {Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = sec, Transparency = 0.08, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(2.0, 2.0, 2.0), CFrame = CFrame.new(ctr)}, kf)
		table.insert(kwvs, {md = md, rng = rng, orb = orb, brn = os.clock(), lft = blst and 0.9 or 1.4})
		if tch and tch.Parent then
			local rg = Instance.new("Model")
			rg.Name = "Crimson_KillRig"
			mk("Highlight", {Adornee = rg, FillColor = pri, FillTransparency = 0.75, OutlineColor = sec, OutlineTransparency = 0.1}, rg)
			rg.Parent = kf
			local pts = {}
			for _, d in ipairs(tch:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 0.95 and not d:FindFirstAncestorOfClass("Tool") then
					d.Transparency = 1
					d.CanCollide = false
					local ck = d:Clone()
					for _, sub in ipairs(ck:GetDescendants()) do
						if sub:IsA("JointInstance") or sub:IsA("LuaSourceContainer") or sub:IsA("Sound") then
							sub:Destroy()
						end
					end
					ck.CFrame = d.CFrame
					ck.Anchored = (vrtx or ascn)
					ck.CanCollide = not ck.Anchored
					ck.Parent = rg
					if not ck.Anchored then
						local dir = (d.Position - ctr)
						dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(math.random() - 0.5, 0.5, math.random() - 0.5).Unit
						ck.AssemblyLinearVelocity = dir * (blst and 55 or 35) + Vector3.new(0, 28, 0)
					end
					table.insert(pts, {pt = ck, scf = d.CFrame, ang = math.random() * 6.28, rad = 4 + math.random() * 4})
				end
			end
			if #pts > 0 then
				table.insert(krgs, {md = md, ctr = ctr, rt = rg, pts = pts, brn = os.clock(), lft = 2.6})
			else
				rg:Destroy()
			end
		end
	end

	local function spwnrspfx(ch)
		if not cfg.RespawnEffect or not ch or not ch.Parent then
			return
		end
		task.spawn(function()
			task.wait(0.1)
			local hrp = ch:FindFirstChild("HumanoidRootPart")
			local h = ch:FindFirstChildOfClass("Humanoid")
			if not hrp or not h or h.Health <= 0 then
				return
			end
			local pri, sec = getcols()
			local rg = Instance.new("Model")
			rg.Name = "Crimson_RespawnAssembly"
			mk("Highlight", {Adornee = rg, FillColor = pri, FillTransparency = 0.65, OutlineColor = sec, OutlineTransparency = 0}, rg)
			rg.Parent = kf
			local ro = mk("Part", {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = pri, Transparency = 0.2, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(0.15, 11, 11), CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))}, kf)
			local ri = mk("Part", {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = sec, Transparency = 0.15, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(0.18, 6, 6), CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90))}, kf)
			local itms, idx = {}, 0
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 0.95 and not d:FindFirstAncestorOfClass("Tool") then
					local ot = d.Transparency
					d.Transparency = 1
					local ck = d:Clone()
					for _, sub in ipairs(ck:GetDescendants()) do
						if sub:IsA("JointInstance") or sub:IsA("LuaSourceContainer") or sub:IsA("Sound") then
							sub:Destroy()
						end
					end
					ck.Anchored = true
					ck.CanCollide = false
					ck.Material = Enum.Material.Neon
					ck.Color = pri
					ck.Parent = rg
					idx += 1
					local ba = idx * 0.85
					ck.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(ba) * 8, -3.5, math.sin(ba) * 8))
					table.insert(itms, {lp = d, ck = ck, ot = ot, ba = ba, dly = math.min(0.35, idx * 0.04), dur = 0.65, done = false})
				end
			end
			table.insert(arsps, {ch = ch, rt = rg, ro = ro, ri = ri, itms = itms, brn = os.clock(), tot = 1.1})
		end)
	end

	trk(lp.CharacterAdded:Connect(spwnrspfx))

	local lhat, lfat = 0, 0
	local prvhp = setmetatable({}, {__mode = "k"})
	trk(uis.InputBegan:Connect(function(inp, gpe)
		if not gpe and inp.UserInputType == Enum.UserInputType.MouseButton1 then
			lfat = os.clock()
		end
	end))

	local function plcln(fr, p1, p2, thk)
		local d = p2 - p1
		local len = d.Magnitude
		if len < 1 then
			fr.Visible = false
			return
		end
		local mid = (p1 + p2) * 0.5
		fr.Position = UDim2.fromOffset(mid.X, mid.Y)
		fr.Size = UDim2.fromOffset(len, thk or 1.5)
		fr.Rotation = math.deg(math.atan2(d.Y, d.X))
		fr.Visible = true
	end

	trk(runs.RenderStepped:Connect(function()
		local now = os.clock()
		local cam = ws.CurrentCamera
		local pri, sec = getcols()
		local mpos = getchpos()

		chrt.Visible = cfg.CustomCrosshair == true
		setchmouse(chrt.Visible)
		if chrt.Visible then
			local sty = cfg.CrosshairStyle or "Cross"
			local gap = (tonumber(cfg.CrosshairGap) or 5) + ((uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or (now - lfat) < 0.12) and 3 or 0)
			local off = gap + 3.5
			chrt.Position = UDim2.fromOffset(mpos.X, mpos.Y)
			cdt.BackgroundColor3 = pri
			cdtst.Color = sec
			for _, arm in ipairs({ctp, cbt, clf, crg}) do
				arm.BackgroundColor3 = pri
			end
			for _, st in ipairs({ctpst, cbtst, clfst, crgst}) do
				st.Color = sec
			end
			cdt.Visible = (sty ~= "T-Cross")
			local sarms = (sty ~= "Dot")
			ctp.Visible = (sty == "Cross")
			cbt.Visible, clf.Visible, crg.Visible = sarms, sarms, sarms
			if sarms then
				ctp.Size, ctp.Position = UDim2.fromOffset(2, 7), UDim2.new(0.5, 0, 0.5, -off)
				cbt.Size, cbt.Position = UDim2.fromOffset(2, 7), UDim2.new(0.5, 0, 0.5, off)
				clf.Size, clf.Position = UDim2.fromOffset(7, 2), UDim2.new(0.5, -off, 0.5, 0)
				crg.Size, crg.Position = UDim2.fromOffset(7, 2), UDim2.new(0.5, off, 0.5, 0)
			end
		end

		if cfg.Hitmarker or cfg.KillEffect then
			local fir = (now - lfat) < 0.8 or uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			for _, p in ipairs(plrs:GetPlayers()) do
				if p ~= lp and p.Character then
					local h = p.Character:FindFirstChildOfClass("Humanoid")
					if h then
						local old = prvhp[h]
						if old and h.Health < old then
							if fir and h.Health >= 0 then
								lhat = now
							end
							if cfg.KillEffect and old > 0 and h.Health <= 0 then
								local ref = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
								if ref then
									spwnkfx(ref.Position, p.Character)
								end
							end
						end
						prvhp[h] = h.Health
					end
				end
			end
		end

		if cfg.Hitmarker then
			local el = now - lhat
			hmrt.Visible = el < 0.18
			if hmrt.Visible then
				hmrt.Position = UDim2.fromOffset(mpos.X, mpos.Y)
				for _, t in ipairs(htks) do
					t.BackgroundColor3 = Color3.new(1, 1, 1)
					t.BackgroundTransparency = el / 0.18
				end
			end
		else
			hmrt.Visible = false
		end

		if cam then
			local vp = cam.ViewportSize
			local md = cfg.TracerOrigin or "Bottom"
			local tst = md == "Center" and (vp * 0.5) or md == "Cursor" and mpos or Vector2.new(vp.X * 0.5, vp.Y)
			for _, p in ipairs(plrs:GetPlayers()) do
				if p ~= lp then
					local ch = p.Character
					local h = ch and ch:FindFirstChildOfClass("Humanoid")
					local rt = ch and ch:FindFirstChild("HumanoidRootPart")
					local hd = ch and ch:FindFirstChild("Head")
					local alv = ch and h and rt and h.Health > 0
					local col = getpcol(p)
					local be = bpool[p]
					if cfg.ESPBoxes and alv then
						be = ensbox(p)
						local t2, tv = cam:WorldToViewportPoint((hd and hd.Position or rt.Position) + Vector3.new(0, 1, 0))
						local b2, bv = cam:WorldToViewportPoint(rt.Position - Vector3.new(0, 3, 0))
						if (tv or bv) and t2.Z > 0 and b2.Z > 0 then
							local ht = math.max(18, math.abs(b2.Y - t2.Y))
							local wd = ht * 0.58
							be.box.Position = UDim2.fromOffset((t2.X + b2.X) * 0.5 - wd * 0.5, math.min(t2.Y, b2.Y))
							be.box.Size = UDim2.fromOffset(wd, ht)
							be.str.Color = col
							be.box.Visible = true
							be.hbg.Visible = cfg.ESPHealthBars == true
							if be.hbg.Visible then
								local r = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
								be.hfl.Size = UDim2.fromScale(1, r)
								be.hfl.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - r)), math.floor(255 * r), 70)
							end
							local eq = cfg.ESPWeapon and ch:FindFirstChildOfClass("Tool") or nil
							be.wpn.Visible = eq ~= nil
							if eq then
								be.wpn.Text = eq.Name:upper()
								be.wpn.TextColor3 = pri
							end
						else
							be.box.Visible = false
						end
					elseif be then
						be.box.Visible = false
					end
					local tr = tpool[p]
					if cfg.Tracers and alv then
						tr = enstr(p)
						local r2 = cam:WorldToViewportPoint(rt.Position)
						if r2.Z > 0 then
							tr.BackgroundColor3 = col
							plcln(tr, tst, Vector2.new(r2.X, r2.Y), 1.4)
						else
							tr.Visible = false
						end
					elseif tr then
						tr.Visible = false
					end
				end
			end

			local tp = (cfg.SilentTargetSnap and cfg.SilentAim and sa) and select(2, sa.gettgt()) or nil
			local p2 = tp and cam:WorldToViewportPoint(tp.Position)
			if p2 and p2.Z > 0 then
				local pv = Vector2.new(p2.X, p2.Y)
				sln.BackgroundColor3 = pri
				sst.Color = pri
				srn.Position, srn.Visible = UDim2.fromOffset(pv.X, pv.Y), true
				plcln(sln, mpos, pv, 1.5)
			else
				sln.Visible, srn.Visible = false, false
			end
		end

		for i = #kwvs, 1, -1 do
			local w = kwvs[i]
			local pg = (now - w.brn) / w.lft
			if pg >= 1 then
				pcall(function()
					w.rng:Destroy()
					w.orb:Destroy()
				end)
				table.remove(kwvs, i)
			else
				local s = 1.5 + pg * 16
				w.rng.Size = Vector3.new(0.2, s, s)
				w.rng.Transparency = 0.12 + pg * 0.88
				w.orb.Transparency = 0.08 + pg * 0.92
			end
		end

		for i = #krgs, 1, -1 do
			local r = krgs[i]
			local el = now - r.brn
			local pg = el / r.lft
			if pg >= 1 or not r.rt.Parent then
				pcall(function()
					r.rt:Destroy()
				end)
				table.remove(krgs, i)
			else
				for _, it in ipairs(r.pts) do
					if it.pt and it.pt.Parent then
						if r.md == "Vortex" then
							local ang = it.ang + el * 6
							local rad = it.rad * (1 - pg)
							it.pt.CFrame = CFrame.new(r.ctr + Vector3.new(math.cos(ang) * rad, el * 3, math.sin(ang) * rad))
						elseif r.md == "Ascension" then
							it.pt.CFrame = it.scf + Vector3.new(0, el * 6, 0)
						end
						if pg > 0.6 then
							it.pt.Transparency = (pg - 0.6) / 0.4
						end
					end
				end
			end
		end

		for i = #arsps, 1, -1 do
			local rsp = arsps[i]
			local el = now - rsp.brn
			local hrp = rsp.ch and rsp.ch:FindFirstChild("HumanoidRootPart")
			if el >= rsp.tot or not hrp or not rsp.ch.Parent then
				for _, it in ipairs(rsp.itms) do
					if it.lp and it.lp.Parent then
						it.lp.Transparency = it.ot or 0
					end
				end
				pcall(function()
					rsp.rt:Destroy()
					rsp.ro:Destroy()
					rsp.ri:Destroy()
				end)
				table.remove(arsps, i)
			else
				local rp = el / rsp.tot
				rsp.ro.Size = Vector3.new(0.15, 11 * (1 - rp), 11 * (1 - rp))
				rsp.ri.Size = Vector3.new(0.18, 6 * rp, 6 * rp)
				rsp.ro.Transparency = 0.2 + rp * 0.8
				rsp.ri.Transparency = 0.15 + rp * 0.85
				for _, it in ipairs(rsp.itms) do
					if not it.done and it.lp and it.lp.Parent then
						local lp2 = math.clamp((el - it.dly) / it.dur, 0, 1)
						if lp2 >= 1 then
							it.done = true
							it.lp.Transparency = it.ot or 0
							if it.ck then
								it.ck:Destroy()
							end
						else
							local ez = 1 - math.pow(1 - lp2, 3)
							local sa2 = it.ba + (1 - ez) * math.pi * 3
							local sr = (1 - ez) * 7
							local sy = (1 - ez) * -3.5
							it.ck.CFrame = (it.lp.CFrame + Vector3.new(math.cos(sa2) * sr, sy, math.sin(sa2) * sr)) * CFrame.Angles(0, (1 - ez) * 4, 0)
						end
					end
				end
			end
		end
	end))
end)()

trk(runs.RenderStepped:Connect(function()
	if cfg.ESP then
		updesp()
	end
	if cfg.SilentAim and cfg.SilentAimShowFOV then
		updfov()
	elseif fovfr and fovfr.Visible then
		fovfr.Visible = false
	end
	wpnhud.upd()
end))

for _, p in ipairs(plrs:GetPlayers()) do
	if p ~= lp then
		trk(p.CharacterAdded:Connect(function()
			task.wait(0.2)
			if cfg.ESP then
				mkesp(p)
			end
			if dmgnums.get() then
				dmgnums.hook(p)
			end
		end))
	end
end
trk(plrs.PlayerAdded:Connect(function(p)
	trk(p.CharacterAdded:Connect(function()
		task.wait(0.2)
		if cfg.ESP then
			mkesp(p)
		end
		if dmgnums.get() then
			dmgnums.hook(p)
		end
	end))
end))
trk(plrs.PlayerRemoving:Connect(function(p)
	rmesp(p)
	dmgnums.clean(p)
	antiinvis.clean(p)
end))

local ord = 10
local function nxt()
	ord += 1
	return ord
end

local function mksel(h)
	local ctr = create("Frame", {Name = "selector_container", Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, LayoutOrder = nxt()}, api.parent)
	roundable(ctr, 8)
	local ln = create("Frame", {Name = "line", Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0}, ctr)
	paint(ln, "BackgroundColor3", "primary", 0)
	accent(ln, 0)
	local scr = create("ScrollingFrame", {Name = "scroll", Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(12, 4), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, ctr)
	paint(scr, "ScrollBarImageColor3", "primary", 0)
	create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, scr)
	local itms, sel = {}, nil
	local function rfr()
		for k, it in pairs(itms) do
			local on = tostring(k) == tostring(sel)
			twsvc:Create(it.str, TweenInfo.new(0.15), {Transparency = on and 0 or 0.85}):Play()
			twsvc:Create(it.btn, TweenInfo.new(0.15), {BackgroundTransparency = on and 0.3 or 0.6}):Play()
		end
	end
	local function add(k, lbl, io, onsel)
		local btn = create("TextButton", {Name = tostring(k), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0, AutoButtonColor = false, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Color3.fromRGB(230, 230, 236), Text = lbl, LayoutOrder = io}, scr)
		roundable(btn, 6)
		create("UIPadding", {PaddingLeft = UDim.new(0, 10)}, btn)
		local str = create("UIStroke", {Thickness = 1, Transparency = 0.85, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, btn)
		paint(str, "Color", "primary", 0.2)
		itms[k] = {btn = btn, str = str}
		btn.MouseButton1Click:Connect(function()
			sel = k
			rfr()
			if onsel then
				onsel(k)
			end
		end)
	end
	local function clr()
		for k, it in pairs(itms) do
			it.btn:Destroy()
			itms[k] = nil
		end
	end
	local function sl(k)
		sel = k
		rfr()
	end
	return {add = add, clr = clr, sl = sl}
end

local function mkcyc(pfx, opts, dv, cb)
	local idx = table.find(opts, dv) or 1
	local btn
	btn = api.button(pfx..": "..tostring(opts[idx]), nxt(), function()
		idx = (idx % #opts) + 1
		local val = opts[idx]
		btn.Text = pfx..": "..tostring(val)
		if cb then
			cb(val)
		end
	end)
	return {
		set = function(val)
			local f = table.find(opts, val)
			if f then
				idx = f
				btn.Text = pfx..": "..tostring(val)
			end
		end,
		get = function()
			return opts[idx]
		end,
	}
end

api.header("quick features", nxt())
ctrls.ESP = api.toggle("esp", nxt(), cfg.ESP, function(s) cfg.ESP = s; updesp() end)
ctrls.TaseBypass = api.toggle("tase bypass", nxt(), cfg.TaseBypass, function(s) cfg.TaseBypass = s; tasebp.set(s) end)

api.header("player", nxt())
ctrls.AutoRun = api.toggle("auto run (stops on c crouch)", nxt(), cfg.AutoRun, function(s)
	cfg.AutoRun = s
	if not s then
		local _, h = getchar()
		if h and h.WalkSpeed == 24 then
			h.WalkSpeed = 16
		end
	end
end)
ctrls.Noclip = api.toggle("noclip", nxt(), cfg.Noclip, function(s) cfg.Noclip = s; noclip.set(s) end)
ctrls.Invisible = api.toggle("invisible (fe)", nxt(), cfg.Invisible, function(s) cfg.Invisible = s; feinvis.set(s) end)
ctrls.QuickRespawn = api.toggle("quick respawn", nxt(), cfg.QuickRespawn, function(s) cfg.QuickRespawn = s end)
ctrls.ReturnOnDeath = api.toggle("return on death", nxt(), cfg.ReturnOnDeath, function(s) cfg.ReturnOnDeath = s end)
ctrls.AutoCriminal = api.toggle("auto criminal", nxt(), cfg.AutoCriminal, function(s) cfg.AutoCriminal = s; autocrim.set(s) end)

api.header("vehicles controls", nxt())
api.button("coming soon", nxt(), function() end)

api.header("silent aim", nxt())
ctrls.SilentAim = api.toggle("silent aim", nxt(), cfg.SilentAim, function(s) cfg.SilentAim = s; updfov() end)
ctrls.SilentAimShowFOV = api.toggle("show fov circle", nxt(), cfg.SilentAimShowFOV, function(s) cfg.SilentAimShowFOV = s; updfov() end)
ctrls.SilentAimWallCheck = api.toggle("wall check", nxt(), cfg.SilentAimWallCheck, function(s) cfg.SilentAimWallCheck = s end)
ctrls.SilentAimTeamCheck = api.toggle("team check", nxt(), cfg.SilentAimTeamCheck, function(s) cfg.SilentAimTeamCheck = s end)
ctrls.SilentAimHitPart = mkcyc("target part", {"Head", "Torso", "Arms", "Legs", "Random"}, cfg.SilentAimHitPart, function(v) cfg.SilentAimHitPart = v end)
ctrls.SilentAimFOV = api.slider("fov radius", nxt(), 30, 600, cfg.SilentAimFOV, 5, "%d px", function(v) cfg.SilentAimFOV = v; updfov() end)
ctrls.SilentAimHitChance = api.slider("hit chance", nxt(), 1, 100, cfg.SilentAimHitChance, 1, "%d%%", function(v) cfg.SilentAimHitChance = v end)

api.header("target killer", nxt())
local tkstat = api.button("target: none", nxt(), function() end)
local tkctr = mksel(96)

local function rbtlist()
	tkctr.clr()
	tkctr.add("none", "none", 0, function()
		tkill.settgt(nil)
		tkstat.Text = "target: none"
	end)
	for i, p in ipairs(plrs:GetPlayers()) do
		if p ~= lp then
			tkctr.add(p, p.Name, i, function()
				tkill.settgt(p)
				tkstat.Text = "target: "..p.Name
			end)
		end
	end
	local cur = tkill.gettgt()
	if cur and cur.Parent then
		tkctr.sl(cur)
		tkstat.Text = "target: "..cur.Name
	else
		tkill.settgt(nil)
		tkctr.sl("none")
		tkstat.Text = "target: none"
	end
end
rbtlist()
trk(plrs.PlayerAdded:Connect(rbtlist))
trk(plrs.PlayerRemoving:Connect(rbtlist))

ctrls.TargetKillerWeapon = mkcyc("target weapon", {"AK-47", "Equipped / Any", "Remington 870", "M4A1", "MP5", "M9"}, cfg.TargetKillerWeapon, function(v) cfg.TargetKillerWeapon = v end)
ctrls.AutoKillTarget = api.toggle("auto kill target", nxt(), false, function(s) tkill.set(s) end)
ctrls.TargetAntiAimbot = api.toggle("anti-aimbot blink", nxt(), cfg.TargetAntiAimbot, function(s) cfg.TargetAntiAimbot = s end)

api.header("spinbot & defense", nxt())
ctrls.Spinbot = api.toggle("spinbot", nxt(), cfg.Spinbot, function(s) cfg.Spinbot = s end)
ctrls.SpinSpeed = api.slider("spin speed", nxt(), 5, 100, cfg.SpinSpeed, 1, "%d", function(v) cfg.SpinSpeed = v end)
ctrls.SpinMode = mkcyc("spin mode", {"Spin", "Jitter", "Random"}, cfg.SpinMode, function(v) cfg.SpinMode = v end)
ctrls.AntiKillTarget = api.toggle("anti-killtarget", nxt(), cfg.AntiKillTarget, function(s) cfg.AntiKillTarget = s; updak() end)
ctrls.AntiKillFreecam = api.toggle("anti-kill freecam", nxt(), cfg.AntiKillFreecam, function(s) cfg.AntiKillFreecam = s; updfc() end)
ctrls.AntiKillFreecamSpeed = api.slider("freecam speed", nxt(), 20, 250, cfg.AntiKillFreecamSpeed, 5, "%d", function(v) cfg.AntiKillFreecamSpeed = v end)
ctrls.AntiInvis = api.toggle("anti-invis", nxt(), cfg.AntiInvis, function(s) cfg.AntiInvis = s; antiinvis.set(s) end)

api.header("weapons", nxt())
ctrls.RapidFire = api.toggle("rapid fire", nxt(), cfg.RapidFire, function(s) cfg.RapidFire = s; updrf() end)
ctrls.FireRate = api.slider("fire rate", nxt(), 0.01, 0.5, cfg.FireRate, 0.01, "%.2fs", function(v) cfg.FireRate = v; updrf() end)
ctrls.AutoWeapon = api.toggle("auto weapon", nxt(), cfg.AutoWeapon, function(s) cfg.AutoWeapon = s end)
ctrls.WeaponScroll = api.toggle("weapon scroll", nxt(), cfg.WeaponScroll, function(s) cfg.WeaponScroll = s end)
ctrls.WeaponScrollDelay = api.slider("scroll delay", nxt(), 0.05, 0.5, cfg.WeaponScrollDelay, 0.01, "%.2fs", function(v) cfg.WeaponScrollDelay = v end)

api.header("instant weapon grab", nxt())
for _, gun in ipairs({
	{"grab remington 870", "Remington 870"},
	{"grab ak-47", "AK-47"},
	{"grab m4a1", "M4A1"},
	{"grab fnfal", "FNFAL"},
	{"grab mp5", "MP5"},
	{"grab sniper", "Sniper"},
}) do
	api.button(gun[1], nxt(), function() tpgiver(gun[2]) end)
end

api.header("visual", nxt())
ctrls.TeamColors = api.toggle("esp team colors", nxt(), cfg.TeamColors, function(s) cfg.TeamColors = s; updesp() end)
ctrls.Highlight = api.toggle("esp highlight", nxt(), cfg.Highlight, function(s) cfg.Highlight = s; updesp() end)
ctrls.HighlightTransparency = api.slider("highlight transparency", nxt(), 0, 0.95, cfg.HighlightTransparency, 0.05, "%.2f", function(v) cfg.HighlightTransparency = v; updesp() end)
ctrls.AmmoHUD = api.toggle("custom ammo counter", nxt(), cfg.AmmoHUD, function(s) cfg.AmmoHUD = s; wpnhud.upd() end)
ctrls.ReloadHUD = api.toggle("reload timer bar", nxt(), cfg.ReloadHUD, function(s) cfg.ReloadHUD = s; wpnhud.upd() end)
ctrls.DamageNumbers = api.toggle("damage visible", nxt(), cfg.DamageNumbers, function(s) cfg.DamageNumbers = s; dmgnums.set(s) end)
ctrls.ESPBoxes = api.toggle("esp boxes", nxt(), cfg.ESPBoxes, function(s) cfg.ESPBoxes = s end)
ctrls.ESPHealthBars = api.toggle("esp health bars", nxt(), cfg.ESPHealthBars, function(s) cfg.ESPHealthBars = s end)
ctrls.ESPWeapon = api.toggle("esp show weapon", nxt(), cfg.ESPWeapon, function(s) cfg.ESPWeapon = s end)
ctrls.Tracers = api.toggle("tracers", nxt(), cfg.Tracers, function(s) cfg.Tracers = s end)
ctrls.TracerOrigin = mkcyc("tracer origin", {"Bottom", "Center", "Cursor"}, cfg.TracerOrigin, function(v) cfg.TracerOrigin = v end)
ctrls.SilentTargetSnap = api.toggle("silent aim target line", nxt(), cfg.SilentTargetSnap, function(s) cfg.SilentTargetSnap = s end)

api.header("effects", nxt())
ctrls.ColorfulBullets = api.toggle("colorful bullets", nxt(), cfg.ColorfulBullets, function(s) cfg.ColorfulBullets = s end)
ctrls.BetterBullets = api.toggle("better bullets", nxt(), cfg.BetterBullets, function(s) cfg.BetterBullets = s end)
ctrls.ShowRealBulletPath = api.toggle("silent aim trajectory", nxt(), cfg.ShowRealBulletPath, function(s) cfg.ShowRealBulletPath = s end)
ctrls.CustomCrosshair = api.toggle("custom crosshair", nxt(), cfg.CustomCrosshair, function(s) cfg.CustomCrosshair = s end)
ctrls.CrosshairStyle = mkcyc("crosshair style", {"Cross", "Dot", "T-Cross"}, cfg.CrosshairStyle, function(v) cfg.CrosshairStyle = v end)
ctrls.CrosshairGap = api.slider("crosshair gap", nxt(), 1, 16, cfg.CrosshairGap, 1, "%d px", function(v) cfg.CrosshairGap = v end)
ctrls.Hitmarker = api.toggle("hitmarker", nxt(), cfg.Hitmarker, function(s) cfg.Hitmarker = s end)
ctrls.KillEffect = api.toggle("kill effect", nxt(), cfg.KillEffect, function(s) cfg.KillEffect = s end)
ctrls.KillEffectStyle = mkcyc("kill effect style", {"Shatter", "Vortex", "Ascension", "Explosion"}, cfg.KillEffectStyle, function(v) cfg.KillEffectStyle = v end)
ctrls.RespawnEffect = api.toggle("respawn assembly", nxt(), cfg.RespawnEffect, function(s) cfg.RespawnEffect = s end)

api.header("locations", nxt())
for _, loc in ipairs({
	{"criminal base", CFrame.new(-943.46, 94.13, 2063.63)},
	{"prison interior", CFrame.new(918.77, 100, 2379.07)},
	{"prison yard", CFrame.new(821.4232177734375, 97.99993133544922, 2479.514892578125)},
	{"guards armory", CFrame.new(829.2570190429688, 99.9766616821289, 2242.1328125)},
}) do
	api.button(loc[1], nxt(), function() tploc(loc[2]) end)
end

api.header("configs", nxt())
local cfgdir = "CrimsonHub/PrisonLife"
local memcfg, tcfgname, scfg = {}, "", ""

local function hasfs()
	return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
end

local function enscfgdir()
	if typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		pcall(function()
			if not isfolder("CrimsonHub") then makefolder("CrimsonHub") end
			if not isfolder(cfgdir) then makefolder(cfgdir) end
		end)
	end
end
enscfgdir()

local function listcfgs()
	local seen, nms = {}, {}
	if typeof(listfiles) == "function" and typeof(isfolder) == "function" and isfolder(cfgdir) then
		local ok, fs = pcall(listfiles, cfgdir)
		if ok and type(fs) == "table" then
			for _, fp in ipairs(fs) do
				local st = tostring(fp):match("([^/\\]+)%.json$")
				if st and not seen[st] then
					seen[st] = true
					table.insert(nms, st)
				end
			end
		end
	end
	for nm in pairs(memcfg) do
		if not seen[nm] then
			seen[nm] = true
			table.insert(nms, nm)
		end
	end
	table.sort(nms)
	return nms
end

local function setctrl(c, v)
	if not c then
		return
	end
	if type(c) == "function" then
		pcall(c, v)
		return
	end
	if type(c) == "table" then
		for _, m in ipairs({"set", "Set", "SetValue", "setvalue", "SetState", "setstate", "Update", "update"}) do
			if type(c[m]) == "function" then
				local ok = pcall(c[m], v)
				if not ok then
					pcall(c[m], c, v)
				end
				return
			end
		end
		if c.Value ~= nil then
			pcall(function()
				c.Value = v
			end)
		end
	end
end

local function applycfg(tbl)
	if type(tbl) ~= "table" then
		return
	end
	for k, v in pairs(defs) do
		local nv = tbl[k]
		if nv == nil then
			nv = v
		end
		cfg[k] = nv
		setctrl(ctrls[k], nv)
	end
	if tbl.AutoKillTarget == nil then
		setctrl(ctrls.AutoKillTarget, false)
	end
	if not cfg.AutoRun then
		local _, h = getchar()
		if h and h.WalkSpeed == 24 then
			h.WalkSpeed = 16
		end
	end
	updesp()
	updfov()
	updrf()
	updak()
	updfc()
	tasebp.set(cfg.TaseBypass)
	noclip.set(cfg.Noclip)
	feinvis.set(cfg.Invisible)
	antiinvis.set(cfg.AntiInvis)
	autocrim.set(cfg.AutoCriminal)
	dmgnums.set(cfg.DamageNumbers)
	setchmouse(cfg.CustomCrosshair == true)
	wpnhud.upd()
end

api.box("config name", nxt(), "", "enter config name...", function(txt)
	tcfgname = tostring(txt or ""):gsub("[^%w_%-%s]", ""):gsub("^%s+", ""):gsub("%s+$", "")
end)

local cfgstat = api.button("selected config: none", nxt(), function() end)
local cfgctr = mksel(84)

local function rfrcfglist()
	cfgctr.clr()
	local nms = listcfgs()
	for i, nm in ipairs(nms) do
		cfgctr.add(nm, nm, i, function()
			scfg = nm
			cfgstat.Text = "selected config: "..nm
		end)
	end
	if scfg ~= "" and table.find(nms, scfg) then
		cfgctr.sl(scfg)
	end
end
rfrcfglist()

api.button("save config", nxt(), function()
	local nm = tcfgname ~= "" and tcfgname or scfg
	if nm == "" then
		nm = "my_preset"
	end
	local snp = {}
	for k in pairs(defs) do
		snp[k] = cfg[k]
	end
	memcfg[nm] = snp
	if hasfs() then
		enscfgdir()
		pcall(function()
			writefile(cfgdir.."/"..nm..".json", hs:JSONEncode(snp))
		end)
	end
	scfg = nm
	cfgstat.Text = "selected config: "..nm
	rfrcfglist()
end)

api.button("load config", nxt(), function()
	if scfg == "" then
		return
	end
	local d = memcfg[scfg]
	local p = cfgdir.."/"..scfg..".json"
	if not d and hasfs() and isfile(p) then
		local ok, raw = pcall(readfile, p)
		if ok and raw then
			local okd, dec = pcall(function()
				return hs:JSONDecode(raw)
			end)
			if okd and type(dec) == "table" then
				d = dec
			end
		end
	end
	if d then
		applycfg(d)
	end
end)

api.button("delete config", nxt(), function()
	if scfg == "" then
		return
	end
	memcfg[scfg] = nil
	local p = cfgdir.."/"..scfg..".json"
	if typeof(delfile) == "function" and typeof(isfile) == "function" and isfile(p) then
		pcall(delfile, p)
	end
	scfg = ""
	cfgstat.Text = "selected config: none"
	rfrcfglist()
end)

api.button("reset all settings", nxt(), function()
	tkill.set(false)
	tkill.settgt(nil)
	tkstat.Text = "target: none"
	tkctr.sl("none")
	applycfg(defs)
end)

print("[hub] 155615604.moduleVer/"..ver)
