-- HANX HUB v4 - FLOATING ICON DRAGGABLE + SAVE VIP + TOF VIP FULL SLIDERS & INSTANT RELOAD INSIDE OMNI-AIM
--=====HANX HUB V4 CORE & SERVICES FREE======----
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local Stats             = game:GetService("Stats")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService   = game:GetService("TeleportService")
local VirtualUser       = game:GetService("VirtualUser")
local CoreGui           = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local LP = LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local LOCAL_TEST_ENABLED = false
local LOCAL_TEST_KEY = "HANX-VIP-10S"
local LOCAL_TEST_SEC = 10

local HANX_ASSETS = {
	logo_id          = "rbxassetid://122823093583910",
	bg_id            = "rbxassetid://127355236328933",
	bg_transparency  = 0.12,
	minisize_logo_id = "rbxassetid://122823093583910",
}

local HANX_ENDPOINTS = {
	auto_activate = "https://hannxhub.vercel.app/api/auto-activate",
	verify_key    = "https://hannxhub.vercel.app/api/verify-key",
	youtube       = "https://www.youtube.com/@HANNXHUB",
	discord       = "https://discord.gg/VV3Pfnbc5D",
	website       = "https://hannxhub.vercel.app",
}

local GUARD_TOKEN = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))
local SharedEnv = (type(getgenv) == "function") and getgenv() or _G
SharedEnv.HanxHubV4_ActiveToken = GUARD_TOKEN
SharedEnv.HanxHubV4_SurvivorDefaultsSet = false -- reset tiap script dijalankan ulang
SharedEnv.HanxHubV4_UsedKeys = SharedEnv.HanxHubV4_UsedKeys or {}
SharedEnv.HanxHubV4_SavedVip = SharedEnv.HanxHubV4_SavedVip or {}
SharedEnv.HanxHubV4_ConfigSlots = SharedEnv.HanxHubV4_ConfigSlots or {}
SharedEnv.HanxHubV4_AutoLoadSlot = SharedEnv.HanxHubV4_AutoLoadSlot

local function safeClamp(val, minBound, maxBound)
	local a = tonumber(minBound)
	local b = tonumber(maxBound)
	if not a or a ~= a then a = 0 end
	if not b or b ~= b then b = a end
	if a > b then
		a, b = b, a
	end
	local n = tonumber(val)
	if not n or n ~= n then
		return a
	end
	if n < a then return a end
	if n > b then return b end
	return n
end

local function safeFind(parent, name, recursive)
	if not parent then return nil end
	local ok, res = pcall(function()
		return parent:FindFirstChild(name, recursive)
	end)
	return ok and res or nil
end

local function safeToString(val, fallback)
	local t = typeof(val)
	if t == "string" then
		return val
	elseif t == "buffer" then
		return fallback or ""
	elseif val ~= nil then
		local ok, out = pcall(tostring, val)
		if ok and type(out) == "string" then
			return out
		end
	end
	return fallback or ""
end

local function isTokenValid()
	return SharedEnv.HanxHubV4_ActiveToken == GUARD_TOKEN
end

-- [FIX EXECUTOR] Pilih parent GUI yang benar-benar bisa dipasang ScreenGui.
-- Di sebagian executor (Arceus / Delta / mobile), gethui() bisa nil dan CoreGui
-- menolak child, sehingga GUI gagal tampil. Setiap kandidat diuji dulu.
local GUIParent
do
	local candidates = {}
	pcall(function()
		if type(gethui) == "function" then
			local h = gethui()
			if typeof(h) == "Instance" then table.insert(candidates, h) end
		end
	end)
	pcall(function()
		local cg = game:GetService("CoreGui")
		if cg then table.insert(candidates, cg) end
	end)
	table.insert(candidates, PlayerGui)
	local seenParents = {}
	for _, candidate in ipairs(candidates) do
		if candidate and not seenParents[candidate] then
			seenParents[candidate] = true
			local ok = pcall(function()
				local probe = Instance.new("ScreenGui")
				probe.Name = "HanxParentProbe"
				probe.Parent = candidate
				local parented = (probe.Parent == candidate)
				probe:Destroy()
				if not parented then error("parent rejected") end
			end)
			if ok then GUIParent = candidate; break end
		end
	end
	if not GUIParent then GUIParent = PlayerGui end
end

do
local OLD_HANX_OBJECT_NAMES = {
	["HANX_HUB_V4_MAIN"] = true,
	["HANX_HUB_GUI"] = true,
	["HanxRedeemToast"] = true,
	["HanxHubV4_TOFSilentFOV"] = true,
	["HanxHubV4_TOFTargetOverlay"] = true,
	["HanxHub_FreeFovCircle"] = true,
	["HanxHub_TofTargetBox"] = true,
	["HanxHub_TofHitTag"] = true,
}

local function isOldHanxObject(name)
	return OLD_HANX_OBJECT_NAMES[name] == true
end

local function purgeOldGui()
	local targets = { PlayerGui, CoreGui }
	if GUIParent and not table.find(targets, GUIParent) then
		table.insert(targets, GUIParent)
	end
	for _, container in ipairs(targets) do
		pcall(function()
			for _, obj in ipairs(container:GetChildren()) do
				if isOldHanxObject(obj.Name) then
					pcall(function() obj:Destroy() end)
				end
			end
		end)
	end
end
purgeOldGui()
end

-- [SPLASH] Loading screen modern sebelum GUI hub muncul.
local HanxSplashGui
local HanxSplashCloseApi = nil
pcall(function()
	if not GUIParent then return end
	local TweenService = game:GetService("TweenService")
	local BG = Color3.fromRGB(4, 4, 9)
	local TOP = Color3.fromRGB(34, 30, 60)
	local BOT = Color3.fromRGB(12, 11, 22)
	local CONTROL = Color3.fromRGB(52, 47, 88)
	local TRACK = Color3.fromRGB(64, 58, 104)
	local STROKE = Color3.fromRGB(150, 138, 230)
	local ACCENT = Color3.fromRGB(128, 116, 220)
	local ACCENT_HI = Color3.fromRGB(176, 158, 255)
	local ACCENT_DEEP = Color3.fromRGB(88, 76, 170)
	local MUTED = Color3.fromRGB(200, 196, 235)
	local DIM = Color3.fromRGB(150, 146, 196)
	local WHITE_C = Color3.fromRGB(255, 255, 255)
	local CW, CH = 320, 232

	local function tw(obj, info, props)
		return TweenService:Create(obj, info, props)
	end

	local sg = Instance.new("ScreenGui")
	sg.Name = "HanxHubSplash"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 1000

	local root = Instance.new("CanvasGroup")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = BG
	root.BackgroundTransparency = 0.12
	root.BorderSizePixel = 0
	root.GroupTransparency = 1
	root.Parent = sg

	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(CW, CH)
	holder.BackgroundTransparency = 1
	holder.Parent = root
	local fitScale = Instance.new("UIScale")
	fitScale.Parent = holder
	local function fitToScreen()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
		local s = math.min(vp.X * 0.7 / CW, vp.Y * 0.5 / CH, 1)
		fitScale.Scale = math.clamp(s, 0.6, 1)
	end
	fitToScreen()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
	end

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Parent = holder
	local cardScale = Instance.new("UIScale")
	cardScale.Scale = 0.94
	cardScale.Parent = card
	local cardCorner = Instance.new("UICorner"); cardCorner.CornerRadius = UDim.new(0, 22); cardCorner.Parent = card
	local cardGrad = Instance.new("UIGradient")
	cardGrad.Rotation = 90
	cardGrad.Color = ColorSequence.new(TOP, BOT)
	cardGrad.Parent = card
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = STROKE
	cardStroke.Transparency = 0.1
	cardStroke.Thickness = 1.2
	cardStroke.Parent = card
	local strokeGrad = Instance.new("UIGradient")
	strokeGrad.Rotation = 45
	strokeGrad.Color = ColorSequence.new(ACCENT_HI, Color3.fromRGB(60, 54, 110), ACCENT_HI)
	strokeGrad.Parent = cardStroke

	-- glow ungu di pojok atas
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0)
	glow.Position = UDim2.new(0.5, 0, 0, 0)
	glow.Size = UDim2.new(1, 0, 0, 130)
	glow.BackgroundColor3 = ACCENT
	glow.BackgroundTransparency = 0.7
	glow.BorderSizePixel = 0
	glow.Parent = card
	local glowFade = Instance.new("UIGradient")
	glowFade.Rotation = 90
	glowFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	glowFade.Parent = glow

	-- badge versi di pojok kanan atas
	local badge = Instance.new("TextLabel")
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, -14, 0, 14)
	badge.Size = UDim2.fromOffset(34, 18)
	badge.BackgroundColor3 = CONTROL
	badge.BackgroundTransparency = 0.2
	badge.BorderSizePixel = 0
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 8
	badge.TextColor3 = MUTED
	badge.Text = "V4"
	badge.Parent = card
	local badgeCorner = Instance.new("UICorner"); badgeCorner.CornerRadius = UDim.new(1, 0); badgeCorner.Parent = badge

	-- logo dengan kotak
	local logoBox = Instance.new("Frame")
	logoBox.AnchorPoint = Vector2.new(0.5, 0)
	logoBox.Position = UDim2.new(0.5, 0, 0, 14)
	logoBox.Size = UDim2.fromOffset(84, 84)
	logoBox.BackgroundColor3 = Color3.fromRGB(26, 22, 48)
	logoBox.BorderSizePixel = 0
	logoBox.ClipsDescendants = true
	logoBox.Parent = card
	local logoCorner = Instance.new("UICorner"); logoCorner.CornerRadius = UDim.new(0, 22); logoCorner.Parent = logoBox
	local logoStroke = Instance.new("UIStroke")
	logoStroke.Color = ACCENT_HI
	logoStroke.Transparency = 0.35
	logoStroke.Parent = logoBox

	local logo = Instance.new("ImageLabel")
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.5)
	logo.Size = UDim2.fromScale(1, 1)
	logo.BackgroundTransparency = 1
	logo.Image = HANX_ASSETS.logo_id
	logo.ScaleType = Enum.ScaleType.Crop
	logo.Parent = logoBox
	local logoImgCorner = Instance.new("UICorner"); logoImgCorner.CornerRadius = UDim.new(0, 22); logoImgCorner.Parent = logo

	local title = Instance.new("TextLabel")
	title.Position = UDim2.new(0, 0, 0, 108)
	title.Size = UDim2.new(1, 0, 0, 22)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 17
	title.TextColor3 = WHITE_C
	title.TextTransparency = 1
	title.Text = "HANX HUB"
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.new(0, 0, 0, 130)
	sub.Size = UDim2.new(1, 0, 0, 14)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 10
	sub.TextColor3 = MUTED
	sub.TextTransparency = 1
	sub.Text = "Loading your toolkit"
	sub.Parent = card

	-- tiga chip tahap
	local chipNames = { "CORE", "MODULES", "UI" }
	local chips = {}
	local chipW, chipGap = 82, 8
	local chipStart = (CW - (#chipNames * chipW + (#chipNames - 1) * chipGap)) / 2
	for i, name in ipairs(chipNames) do
		local chip = Instance.new("Frame")
		chip.Position = UDim2.fromOffset(chipStart + (i - 1) * (chipW + chipGap), 156)
		chip.Size = UDim2.fromOffset(chipW, 20)
		chip.BackgroundColor3 = ACCENT_HI
		chip.BackgroundTransparency = 1
		chip.BorderSizePixel = 0
		chip.Parent = card
		local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = chip
		local cstroke = Instance.new("UIStroke")
		cstroke.Color = STROKE
		cstroke.Transparency = 0.35
		cstroke.Parent = chip
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 8
		lbl.TextColor3 = DIM
		lbl.TextTransparency = 1
		lbl.Text = name
		lbl.Parent = chip
		chips[i] = { frame = chip, label = lbl, stroke = cstroke }
	end
	local function setChip(idx)
		for i, c in ipairs(chips) do
			local on = i <= idx
			tw(c.frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = on and 0 or 1 }):Play()
			tw(c.stroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Transparency = on and 1 or 0.35 }):Play()
			tw(c.label, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { TextColor3 = on and Color3.fromRGB(14, 12, 28) or DIM }):Play()
		end
	end

	-- bar progres
	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 24, 0, 192)
	track.Size = UDim2.new(1, -48, 0, 5)
	track.BackgroundColor3 = TRACK
	track.BackgroundTransparency = 1
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Parent = card
	local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0.02, 1)
	fill.BackgroundColor3 = ACCENT
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(ACCENT_DEEP, ACCENT_HI)
	fg.Parent = fill
	local tip = Instance.new("Frame")
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	tip.Position = UDim2.new(1, 0, 0.5, 0)
	tip.Size = UDim2.fromOffset(7, 7)
	tip.BackgroundColor3 = WHITE_C
	tip.BorderSizePixel = 0
	tip.Parent = fill
	local tipCorner = Instance.new("UICorner"); tipCorner.CornerRadius = UDim.new(1, 0); tipCorner.Parent = tip

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Position = UDim2.new(0, 24, 0, 206)
	statusLbl.Size = UDim2.new(1, -90, 0, 12)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Font = Enum.Font.GothamMedium
	statusLbl.TextSize = 9
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.TextColor3 = MUTED
	statusLbl.TextTransparency = 1
	statusLbl.Text = "Preparing interface"
	statusLbl.Parent = card

	local pct = Instance.new("TextLabel")
	pct.Position = UDim2.new(1, -64, 0, 206)
	pct.Size = UDim2.fromOffset(40, 12)
	pct.BackgroundTransparency = 1
	pct.Font = Enum.Font.GothamBold
	pct.TextSize = 9
	pct.TextXAlignment = Enum.TextXAlignment.Right
	pct.TextColor3 = WHITE_C
	pct.TextTransparency = 1
	pct.Text = "0%"
	pct.Parent = card

	sg.Parent = GUIParent
	HanxSplashGui = sg

	-- masuk: kartu naik, lalu elemen muncul bertahap
	pcall(function()
		tw(root, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
		tw(cardScale, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		tw(badge, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.1), { BackgroundTransparency = 0.2 }):Play()
		tw(title, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.12), { TextTransparency = 0 }):Play()
		tw(sub, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.2), { TextTransparency = 0 }):Play()
		tw(track, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.25), { BackgroundTransparency = 0 }):Play()
		tw(statusLbl, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.25), { TextTransparency = 0 }):Play()
		tw(pct, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.25), { TextTransparency = 0 }):Play()
		for i, c in ipairs(chips) do
			tw(c.stroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3 + i * 0.06), { Transparency = 0.35 }):Play()
			tw(c.label, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3 + i * 0.06), { TextTransparency = 0 }):Play()
		end
	end)

	local closed = false
	local function closeSplash()
		if closed then return end
		closed = true
		if not sg or not sg.Parent then return end
		pcall(function()
			tw(cardScale, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.95 }):Play()
			tw(root, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 1 }):Play()
		end)
		task.delay(0.32, function()
			if HanxSplashGui == sg then HanxSplashGui = nil end
			pcall(function() sg:Destroy() end)
		end)
	end
	HanxSplashCloseApi = closeSplash

	-- satu sumber waktu untuk bar, persen, status, dan chip: selalu sinkron
	local DUR = 1.8
	task.spawn(function()
		local startT = os.clock()
		local lastPct, lastStage = -1, 0
		while not closed and sg.Parent do
			local t = math.clamp((os.clock() - startT) / DUR, 0, 1)
			local eased = 1 - (1 - t) ^ 4
			fill.Size = UDim2.fromScale(math.max(0.02, eased), 1)
			local pv = math.floor(eased * 100)
			if pv ~= lastPct then
				lastPct = pv
				pct.Text = pv .. "%"
			end
			local stage = t < 0.4 and 1 or (t < 0.75 and 2 or 3)
			if stage ~= lastStage then
				lastStage = stage
				setChip(stage)
				statusLbl.Text = (stage == 1 and "Preparing interface") or (stage == 2 and "Building menu") or "Almost ready"
			end
			if t >= 1 then break end
			task.wait(0.05)
		end
		if not closed and sg.Parent then
			fill.Size = UDim2.fromScale(1, 1)
			pct.Text = "100%"
			statusLbl.Text = "Ready!"
			setChip(3)
		end
	end)
end)

-- Unduhan ikon dipisah. GUI ditampilkan dulu, ikon menyusul di belakang layar.
local Lucide

local function loadLucideLibrary()
	pcall(function()
		-- Cache lintas-execute: unduhan + loadstring ikon cuma sekali, execute berikutnya tidak berat.
		local cached = SharedEnv.HanxHubV4_Lucide
		if type(cached) == "table" then Lucide = cached; return end
		local function wrapReq(fn) return function(u) local r = fn({ Url = u, Method = "GET" }); return r and (r.Body or r.body) end end
		local httpGetFn = (typeof(game.HttpGet) == "function" and function(u) return game:HttpGet(u) end)
			or (type(request) == "function" and wrapReq(request))
			or (type(http_request) == "function" and wrapReq(http_request))
			or (type(http) == "table" and type(http.request) == "function" and wrapReq(http.request))
			or (type(syn) == "table" and type(syn.request) == "function" and wrapReq(syn.request))
		if httpGetFn then
			local src = httpGetFn("https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau")
			if type(src) == "string" and #src > 0 then
				local fn = loadstring(src)
				if type(fn) == "function" then
					Lucide = fn()
					if type(Lucide) == "table" then SharedEnv.HanxHubV4_Lucide = Lucide end
				end
			end
		end
	end)
end

local Callbacks = {}
local Connections = {}
local unloaded = false

local function trackConn(conn)
	if conn then table.insert(Connections, conn) end
	return conn
end

local WHITE = Color3.fromRGB(255, 255, 255)
local MUTED_PURPLE = Color3.fromRGB(168, 152, 208)

local Theme = {
	Background    = Color3.fromRGB(7, 7, 13),
	Sidebar       = Color3.fromRGB(11, 11, 20),
	Panel         = Color3.fromRGB(13, 13, 24),
	Section       = Color3.fromRGB(19, 19, 34),
	Control       = Color3.fromRGB(25, 25, 42),
	Hover         = Color3.fromRGB(34, 33, 56),
	Stroke        = Color3.fromRGB(88, 82, 136),
	StrokeSoft    = Color3.fromRGB(46, 44, 78),
	Text          = WHITE,
	Muted         = Color3.fromRGB(150, 148, 184),
	Accent        = Color3.fromRGB(108, 96, 186),
	AccentDeep    = Color3.fromRGB(64, 56, 122),
	AccentBright  = WHITE,
	Gold          = WHITE,
	GoldSoft      = Color3.fromRGB(42, 39, 70),
	FreeTag       = WHITE,
	FreePillBg    = Color3.fromRGB(28, 40, 50),
	ExpireAlert   = WHITE,
	ExpireAmber   = WHITE,
	Danger        = WHITE,
	Off           = Color3.fromRGB(32, 32, 54),
}

local State = {
	IsVip = false,
	RoleText = "FREE",
	Key = "",
	ExpiresAt = nil,
	TotalDuration = nil,
	StartedAt = os.clock(),
	StatusMsg = "1 key = 1 ID • FREE limited • VIP unlocks all",
	ExpiringSoon = false,
	RedeemLocked = false,
}

local FeatureState = {
	PlayerESP          = false,
	KillerOutline      = false,
	Tracker            = false,
	KillerAntiBlind    = false,
	KillerAntiLoop     = false,
	KillerAimM1        = false,
	KillerAimM1Distance = 120,
	KillerAimM1Smooth  = 0.25,
	KillerAimM1Head    = false,
	KillerAimM1Hold    = false,
	KillerAimM1Zombie  = false,
	KillerAimM2        = false,
	KillerAimM2Smooth  = 0.35,
	KillerPerksInfo    = false,
	KillerAntiStun     = false,
	KillerAntiStunPallet = true,
	KillerAntiStunParry = true,
	KillerAntiStunTof   = true,
	KillerAntiStunWall  = true,
	AntiAFK            = false,
	BoostFPS           = false,
	PingBooster        = false,
	Fullbright         = false,
	MusicEnabled       = false,
	MusicVolume        = 60,
	MusicAutoPlay      = false,
	MusicAutoReplay    = false,
	MusicAutoNext      = false,
	MusicTrack         = 1,
	MusicStyle         = "Modern",
	MusicCustom        = {},
	CamDBD             = false,
	CamDBDSide         = 1,
	CamDBDSideOffset   = 2.6,
	CamDBDHeight       = 1.2,
	CamDBDZoom         = 9,
	CamDBDFov          = 75,
	CamDBDLean         = 0.35,
	CamDBDDelay        = 20,
	CamDBDFreeCursor   = false,
	CamZoomOut         = false,
	CamZoomOutDistance = 80,
	CamDBDV2           = false,
	CamDBDV2Distance   = 13,
	CamDBDV2Height     = 4.2,
	CamDBDV2RunSmooth  = 0.1,
	CamDBDV2LookSmooth = 0.28,
	CamDBDV2Sens       = 0.55,
	CamDBDV2PitchMin   = -0.55,
	CamDBDV2PitchMax   = 0.45,
	CamDBDV2FOV        = 70,
	HDMode             = false,
	TofFreeEnable      = false,
	TrapSkill          = false,
	TrapSkillMode      = "Legit",
	GenSkill           = false,
	GenSkillMode       = "Normal",
	GenSkillSpeed      = 1,
	GenSoundMode       = "DBD",
	AutoPallet         = false,
	AutoPalletDistance = 9,
	VaultEnabled       = false,
	VaultMode          = "Fast",
	VaultUnlimited     = false,
	ButcherFreeEnabled = false,
	ButcherVipEnabled  = false,
	ButcherPrediction  = true,
	ButcherPredMult    = 1,
	ButcherRange       = 50,
	ButcherSpeed       = 140,
	ButcherAimHeight   = 0.5,
	ButcherLowHp       = false,
	ButcherAimHead     = false,
	VeilFreeEnabled    = false,
	VeilVipEnabled     = false,
	VeilVipPredict     = true,
	VeilVipZig         = true,
	VeilVipRange       = 500,
	VeilVipFov         = 230,
	VeilVipSpeed       = 280,
	VeilVipDrop        = 0.5,
	VeilVipMarker      = true,
	VeilVipLine        = true,
	TofFreeFov         = 90,
	TofFreeZigZag      = false,
	TofFreeShowCircle  = false,
	TofFreeShowLaser   = false,
	TofVipEnable       = false,
	TofVipCamLock      = false,
	TofVipRange        = 1000,
	TofVipFov          = 180,
	TofVipIgnoreFov    = false,
	TofVipLeadScale    = 100,
	TofVipLineSmooth   = 70,
	TofVipZigZag       = false,
	TofVipLaser        = false,
	TofVipLaserOnlyAim = false,
	TofVipLaserLen     = 550,
	TofVipLaserThick   = 16,
	TofVipTargetBox    = false,
	TofVipHitText      = false,
	TofVipBulletSpeed   = 800,
	TofVipPingComp      = 60,
	TofVipDropComp      = 100,
	SkipLoading        = false,
	InvisVipEnable      = false,
	InvisGhost          = true,
	InvisAlpha          = 55,
	InvisSpeed          = 110,
	InvisLock           = false,
	InvisFloat          = true,
	NoFallDamage            = false,
	AntiSlowVault           = false,
	FakePerksEnable         = false,
	FakePerkCooldown        = 10,
	FakePerkQuickRecovery   = false,
	FakePerkPerfectLanding  = false,
	FakePerkAdrenalineRush  = false,
	AutoRun                 = false,
	AutoDodgeCrouch         = false,
	AutoDodgeSpear          = false,
	AutoDodgeCrouchRange    = 40,
	AutoDodgeCrouchHold     = 1.2,
	AutoDodgeSpearStep      = 8,
	AutoDodgeSpearHold      = 1,
	ActiveSlotName     = "default",
	AutoLoadEnabled    = false,
	AutoLoadSlotName   = "default",
}

local function isVipUnlocked()
	return State.IsVip == true
end

local function setPropSafe(obj, prop, value)
	obj[prop] = value
end

local function make(className, properties, parent)
	local object = Instance.new(className)
	if properties then
		for property, value in pairs(properties) do
			pcall(setPropSafe, object, property, value)
		end
	end
	if parent then object.Parent = parent end
	return object
end

local function corner(parent, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 16) }, parent)
end

local function stroke(parent, color, thickness, transparency)
	return make("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0.35,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function luxFill(parent, topCol, botCol, rotation)
	local g = make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, topCol or Color3.fromRGB(34, 31, 58)),
			ColorSequenceKeypoint.new(1, botCol or Color3.fromRGB(19, 18, 34)),
		}),
		Rotation = rotation or 90,
	}, parent)
	return g
end

local function pad(parent, left, right, top, bottom)
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, left or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingTop = UDim.new(0, top or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
	}, parent)
end

local function listLayout(parent, direction, gap, horizontalAlignment)
	return make("UIListLayout", {
		FillDirection = direction or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, gap or 0),
		HorizontalAlignment = horizontalAlignment or Enum.HorizontalAlignment.Left,
	}, parent)
end

local function tween(object, properties, duration, style, dir)
	if not object or not object.Parent then return end
	local ok, tw = pcall(function()
		return TweenService:Create(
			object,
			TweenInfo.new(
				duration or 0.22,
				style or Enum.EasingStyle.Quint,
				dir or Enum.EasingDirection.Out
			),
			properties
		)
	end)
	if ok and tw then tw:Play() end
	return tw
end

-- Efek hover dimatikan: hemat performa di HP.
local function addHover(btn, normalColor, hoverColor, normalStroke, hoverStroke)
	if not btn then return end
	hoverColor = hoverColor or Theme.Hover
	if normalStroke and hoverStroke then
		trackConn(btn.MouseEnter:Connect(function()
			if btn:GetAttribute("Locked") == true then return end
			btn.BackgroundColor3 = hoverColor
			normalStroke.Color = hoverStroke
		end))
		trackConn(btn.MouseLeave:Connect(function()
			if btn:GetAttribute("Locked") == true then return end
			btn.BackgroundColor3 = normalColor
			normalStroke.Color = Theme.Stroke
		end))
	end
end

local iconJobs = {}
local iconJobOf = {}

local ICON_GLYPHS = {
	search = "⌕", ["square-pen"] = "✎", crown = "♛", plus = "+", minus = "−", x = "✕",
	gauge = "◎", activity = "∿", ["sliders-horizontal"] = "≡", lock = "⚿", sparkles = "✦",
	link = "⛓", ["key-round"] = "⚿", ["alert-triangle"] = "⚠", eye = "◉", flame = "◈",
	shield = "⛨", radar = "◎", zap = "⚡", clock = "⏱", monitor = "▣", ["fast-forward"] = "▶▶",
	["rotate-ccw"] = "↺", copy = "⎘", crosshair = "⊕", home = "⌂", settings = "⚙",
	user = "👤", heart = "♥", star = "★", info = "ℹ", check = "✓", chevron = "›",
	["chevron-down"] = "▾", ["chevron-up"] = "▴", ["chevron-left"] = "◂", ["chevron-right"] = "▸",
	["mouse-pointer"] = "➤", music = "♪", play = "▶", pause = "⏸",
	["skip-back"] = "⏮", ["skip-forward"] = "⏭", shuffle = "⇄", ["repeat"] = "↻",
	["repeat-1"] = "↻¹", trash = "🗑", ["refresh-cw"] = "↻", ["volume-2"] = "🔊",
}
local function glyphFor(name)
	local n = tostring(name or ""):lower()
	if ICON_GLYPHS[n] then return ICON_GLYPHS[n] end
	-- fallback: first letter uppercased
	if #n > 0 then return string.upper(string.sub(n, 1, 1)) end
	return "•"
end

local function applyIconJob(job)
	if not job or not job.obj or not job.obj.Parent then return end
	if not (Lucide and type(Lucide.ImageLabel) == "function") then return end
	-- Ikon yang sudah benar tidak dibuat ulang (mencegah ikon berkedip).
	if job.image and job.image.Parent ~= nil then
		if job.appliedName == job.name and job.appliedSize == job.size then
			pcall(function() job.image.ImageColor3 = job.color end)
			return
		end
		pcall(function() job.image:Destroy() end)
		job.image = nil
	end
	pcall(function()
		local img = Lucide.ImageLabel(job.name, job.size, {
			BackgroundTransparency = 1,
			ImageColor3 = job.color,
			Size = UDim2.fromOffset(job.size, job.size),
			Position = job.position or UDim2.new(),
			AnchorPoint = job.anchor or Vector2.zero,
			Parent = job.parent,
		})
		if img then
			job.obj.Visible = false
			job.image = img
			job.appliedName = job.name
			job.appliedSize = job.size
		end
	end)
end

local function refreshAllIcons()
	task.spawn(function()
		for i, job in ipairs(iconJobs) do
			pcall(applyIconJob, job)
			if i % 15 == 0 then task.wait() end
		end
	end)
end

local function addIcon(parent, iconName, size, color, position, anchor)
	local sz = size or 18
	local col = color or WHITE
	if Lucide and type(Lucide.ImageLabel) == "function" then
		local ok, icon = pcall(function()
			return Lucide.ImageLabel(iconName, sz, {
				BackgroundTransparency = 1,
				ImageColor3 = col,
				Size = UDim2.fromOffset(sz, sz),
				Position = position or UDim2.new(),
				AnchorPoint = anchor or Vector2.zero,
				Parent = parent,
			})
		end)
		if ok and icon then
			icon.ImageColor3 = col
			return icon
		end
	end
	local lbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(sz, sz),
		Position = position or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero,
		Text = glyphFor(iconName),
		TextColor3 = col,
		TextSize = math.floor(sz * 0.9),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = parent,
	})
	local job = {
		parent = parent,
		name = iconName,
		size = sz,
		color = col,
		position = position,
		anchor = anchor,
		obj = lbl,
	}
	table.insert(iconJobs, job)
	iconJobOf[lbl] = job
	return lbl
end

local function setIconGlyph(iconObj, iconName, size, color)
	if not iconObj then return end
	local job = iconJobOf[iconObj]
	if job then
		local changed = (job.name ~= iconName) or (size ~= nil and job.size ~= size)
		job.name = iconName
		job.size = size or job.size
		if color then job.color = color end
		if changed then
			pcall(applyIconJob, job)
		elseif job.image and job.image.Parent ~= nil and color then
			pcall(function() job.image.ImageColor3 = color end)
		end
		return
	end
	if iconObj:IsA("TextLabel") then
		local g = glyphFor(iconName)
		if iconObj.Text ~= g then iconObj.Text = g end
		if color then iconObj.TextColor3 = color end
		if size then iconObj.TextSize = math.floor(size * 0.9) end
		return
	end
	if not iconObj:IsA("ImageLabel") then return end
	if color then pcall(function() iconObj.ImageColor3 = color end) end
	if iconObj:GetAttribute("HanxIconName") == iconName then return end
	if Lucide and type(Lucide.ImageLabel) == "function" then
		pcall(function()
			local temp = Lucide.ImageLabel(iconName, size or 14, { BackgroundTransparency = 1 })
			if temp and temp.Image and temp.Image ~= "" then
				iconObj.Image = temp.Image
				iconObj.ImageRectOffset = temp.ImageRectOffset
				iconObj.ImageRectSize = temp.ImageRectSize
			end
			if temp then temp:Destroy() end
		end)
		pcall(function() iconObj:SetAttribute("HanxIconName", iconName) end)
	end
end

local function invokeCallback(key, value)
	local callback = Callbacks[key]
	if type(callback) == "function" then
		task.spawn(function()
			local ok, err = pcall(callback, value)
			if not ok then warn("Callback error [" .. safeToString(key, "?") .. "]:", safeToString(err, "unknown")) end
		end)
	end
end

local function copyToClip(txt)
	local clean = safeToString(txt, "")
	pcall(function()
		if type(setclipboard) == "function" then
			setclipboard(clean)
		elseif type(toclipboard) == "function" then
			toclipboard(clean)
		elseif type(set_clipboard) == "function" then
			set_clipboard(clean)
		end
	end)
end

local function formatDuration(sec)
	local total = math.max(0, math.floor((tonumber(sec) or 0) + 0.5))
	local d = math.floor(total / 86400)
	local h = math.floor((total % 86400) / 3600)
	local m = math.floor((total % 3600) / 60)
	local s = total % 60
	if d > 0 then
		if h > 0 or m > 0 then return string.format("%dd %dh %dm", d, h, m) end
		return string.format("%dd", d)
	end
	if h > 0 then return string.format("%02d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

local function parseIsoToUnix(isoStr)
	if type(isoStr) ~= "string" then return nil end
	local y, mo, d, h, mi, s = string.match(isoStr, "(%d+)%-(%d+)%-(%d+)[T ](%d+):(%d+):(%d+)")
	if not y then return nil end
	local ok, ts = pcall(function()
		return os.time({
			year = tonumber(y), month = tonumber(mo), day = tonumber(d),
			hour = tonumber(h), min = tonumber(mi), sec = tonumber(s),
		})
	end)
	return ok and ts or nil
end

--=====VIP SAVE & AUTO ACTIVATE VIP======----
local VIP_FOLDER_NAME = "HANX_HUB_V4_CONFIGS"

local function hasVipFileIO()
	return type(isfolder) == "function"
		and type(makefolder) == "function"
		and type(isfile) == "function"
		and type(readfile) == "function"
		and type(writefile) == "function"
end

local function ensureVipFolder()
	if not hasVipFileIO() then return false end
	local ok = pcall(function()
		if not isfolder(VIP_FOLDER_NAME) then
			makefolder(VIP_FOLDER_NAME)
		end
	end)
	return ok
end

local function getSavedVipKey()
	return tostring(LocalPlayer.UserId)
end

local function getVipFilePath()
	return VIP_FOLDER_NAME .. "/vip_" .. getSavedVipKey() .. ".json"
end

local function writeVipRecordToDisk(rec)
	if not hasVipFileIO() or not ensureVipFolder() then return end
	pcall(function()
		local path = getVipFilePath()
		if type(rec) == "table" then
			writefile(path, HttpService:JSONEncode(rec))
		elseif type(delfile) == "function" and isfile(path) then
			delfile(path)
		end
	end)
end

local function readVipRecordFromDisk()
	if not hasVipFileIO() or not ensureVipFolder() then return nil end
	local path = getVipFilePath()
	local ok, raw = pcall(function()
		if isfile(path) then return readfile(path) end
		return nil
	end)
	if ok and type(raw) == "string" and #raw > 0 then
		local decOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
		if decOk and type(decoded) == "table" then
			return decoded
		end
	end
	return nil
end

local function clearSavedVip()
	SharedEnv.HanxHubV4_SavedVip[getSavedVipKey()] = nil
	writeVipRecordToDisk(nil)
end

local lastVipWriteKey, lastVipWriteAt = nil, 0
local function saveActiveVip(cleanedKey, expClock, totalDuration)
	local uidKey = getSavedVipKey()
	if expClock and expClock <= os.clock() then
		clearSavedVip()
		return
	end
	local rec
	if expClock and expClock > os.clock() then
		local remainingSec = math.max(0, expClock - os.clock())
		rec = {
			key = safeToString(cleanedKey, State.Key or ""),
			expiresUnix = os.time() + remainingSec,
			totalDuration = math.max(1, tonumber(totalDuration) or remainingSec),
			permanent = false,
		}
	else
		rec = {
			key = safeToString(cleanedKey, State.Key or ""),
			expiresUnix = nil,
			totalDuration = nil,
			permanent = true,
		}
	end
	SharedEnv.HanxHubV4_SavedVip[uidKey] = rec
	local nowWv = os.clock()
	local kNow = safeToString(cleanedKey, State.Key or "")
	if kNow ~= lastVipWriteKey or (nowWv - lastVipWriteAt) >= 20 then
		lastVipWriteKey, lastVipWriteAt = kNow, nowWv
		writeVipRecordToDisk(rec)
	end
end

local function loadSavedVip()
	local uidKey = getSavedVipKey()
	local rec = SharedEnv.HanxHubV4_SavedVip[uidKey]
	if type(rec) ~= "table" then
		rec = readVipRecordFromDisk()
		if type(rec) == "table" then
			SharedEnv.HanxHubV4_SavedVip[uidKey] = rec
		end
	end
	if type(rec) ~= "table" then return nil end

	if rec.permanent == true then
		return {
			key = safeToString(rec.key, ""),
			expClock = nil,
			totalDuration = nil,
		}
	end

	local expUnix = tonumber(rec.expiresUnix)
	if not expUnix or expUnix <= os.time() then
		clearSavedVip()
		return nil
	end
	local rem = expUnix - os.time()
	return {
		key = safeToString(rec.key, ""),
		expClock = os.clock() + rem,
		totalDuration = math.max(rem, tonumber(rec.totalDuration) or rem),
	}
end

--=====CONFIG MANAGER FREE======----
local ConfigManager = {}
local HanxMoonwalk
do
	local FOLDER_NAME = VIP_FOLDER_NAME
	local AUTO_FILE = FOLDER_NAME .. "/autoload_" .. tostring(LocalPlayer.UserId) .. ".json"

	local function hasFileIO()
		return type(isfolder) == "function"
			and type(makefolder) == "function"
			and type(isfile) == "function"
			and type(readfile) == "function"
			and type(writefile) == "function"
	end

	local function sanitizeSlotName(raw)
		local cleaned = string.match(safeToString(raw, ""), "^%s*(.-)%s*$") or ""
		cleaned = string.gsub(cleaned, "[^%w_%-]", "_")
		if cleaned == "" then cleaned = "default" end
		return string.sub(cleaned, 1, 24)
	end

	local function slotFilePath(slotName)
		return FOLDER_NAME .. "/slot_" .. tostring(LocalPlayer.UserId) .. "_" .. sanitizeSlotName(slotName) .. ".json"
	end

	local function ensureFolder()
		if not hasFileIO() then return false end
		local ok = pcall(function()
			if not isfolder(FOLDER_NAME) then
				makefolder(FOLDER_NAME)
			end
		end)
		return ok
	end

	local function collectSnapshot()
		return {
			PlayerESP          = FeatureState.PlayerESP == true,
			KillerOutline      = FeatureState.KillerOutline == true,
			Tracker            = FeatureState.Tracker == true,
			AntiAFK            = FeatureState.AntiAFK == true,
			BoostFPS           = FeatureState.BoostFPS == true,
			PingBooster        = FeatureState.PingBooster == true,
			Fullbright         = FeatureState.Fullbright == true,
			MusicEnabled       = FeatureState.MusicEnabled == true,
			MusicVolume        = safeClamp(tonumber(FeatureState.MusicVolume) or 60, 0, 100),
			MusicAutoPlay      = FeatureState.MusicAutoPlay == true,
			MusicAutoReplay    = FeatureState.MusicAutoReplay == true,
			MusicAutoNext      = FeatureState.MusicAutoNext == true,
			MusicTrack         = safeClamp(math.floor((tonumber(FeatureState.MusicTrack) or 1) + 0.5), 1, 64),
			MusicStyle         = (FeatureState.MusicStyle == "Neon") and "Neon" or "Modern",
			MusicCustom        = (function()
				local out = {}
				for _, t in ipairs(FeatureState.MusicCustom or {}) do
					if type(t) == "table" and type(t.Id) == "string" and t.Id ~= "" then
						out[#out + 1] = { Name = safeToString(t.Name, "Lagu"), Id = t.Id }
					end
				end
				return out
			end)(),
			HDMode             = FeatureState.HDMode == true,
			TofFreeEnable      = FeatureState.TofFreeEnable == true,
			TofFreeFov         = safeClamp(FeatureState.TofFreeFov, 15, 180),
			TofFreeZigZag      = FeatureState.TofFreeZigZag == true,
			TofFreeShowCircle  = FeatureState.TofFreeShowCircle == true,
			TofFreeShowLaser   = FeatureState.TofFreeShowLaser == true,
			TofVipEnable       = FeatureState.TofVipEnable == true,
			TofVipCamLock      = FeatureState.TofVipCamLock == true,
			TofVipRange        = safeClamp(FeatureState.TofVipRange, 50, 2000),
			TofVipFov          = safeClamp(FeatureState.TofVipFov, 15, 180),
			TofVipIgnoreFovV2 = FeatureState.TofVipIgnoreFov == true,
			TofVipLeadScale    = safeClamp(FeatureState.TofVipLeadScale, 30, 300),
			TofVipLineSmooth   = safeClamp(FeatureState.TofVipLineSmooth, 0, 100),
			TofVipZigZag       = FeatureState.TofVipZigZag == true,
			TofVipLaser        = FeatureState.TofVipLaser == true,
			TofVipLaserOnlyAim = FeatureState.TofVipLaserOnlyAim == true,
			TofVipLaserLen     = safeClamp(FeatureState.TofVipLaserLen, 50, 1200),
			TofVipLaserThick   = safeClamp(FeatureState.TofVipLaserThick, 5, 60),
			TofVipTargetBox    = FeatureState.TofVipTargetBox == true,
			TofVipHitText      = FeatureState.TofVipHitText == true,
			TofVipBulletSpeed = safeClamp(FeatureState.TofVipBulletSpeed, 200, 3000),
			TofVipPingComp = safeClamp(FeatureState.TofVipPingComp, 0, 200),
			TofVipDropComp = safeClamp(FeatureState.TofVipDropComp, 0, 200),
			VaultEnabled = FeatureState.VaultEnabled == true,
			VaultMode = (FeatureState.VaultMode == "Always") and "Always" or "Fast",
			VaultUnlimited = FeatureState.VaultUnlimited == true,
			ButcherFreeEnabled = FeatureState.ButcherFreeEnabled == true,
			ButcherVipEnabled = FeatureState.ButcherVipEnabled == true,
			ButcherPrediction = FeatureState.ButcherPrediction ~= false,
			ButcherPredMult = safeClamp(tonumber(FeatureState.ButcherPredMult) or 1, 0, 3),
			ButcherRange = safeClamp(tonumber(FeatureState.ButcherRange) or 50, 10, 200),
			ButcherSpeed = safeClamp(tonumber(FeatureState.ButcherSpeed) or 140, 50, 300),
			ButcherAimHeight = safeClamp(tonumber(FeatureState.ButcherAimHeight) or 0.5, -2, 3),
			ButcherLowHp = FeatureState.ButcherLowHp == true,
			ButcherAimHead = FeatureState.ButcherAimHead == true,
			VeilFreeEnabled = FeatureState.VeilFreeEnabled == true,
			VeilVipEnabled = FeatureState.VeilVipEnabled == true,
			VeilVipPredict = FeatureState.VeilVipPredict ~= false,
			VeilVipZig = FeatureState.VeilVipZig ~= false,
			VeilVipRange = safeClamp(tonumber(FeatureState.VeilVipRange) or 500, 30, 800),
			VeilVipFov = safeClamp(tonumber(FeatureState.VeilVipFov) or 230, 100, 420),
			VeilVipSpeed = safeClamp(tonumber(FeatureState.VeilVipSpeed) or 280, 60, 400),
			VeilVipDrop = safeClamp(tonumber(FeatureState.VeilVipDrop) or 0.5, 0, 1),
			VeilVipMarker = FeatureState.VeilVipMarker ~= false,
			VeilVipLine = FeatureState.VeilVipLine ~= false,
			KillerAntiBlind = FeatureState.KillerAntiBlind == true,
			KillerAntiLoop = FeatureState.KillerAntiLoop == true,
			KillerAimM1 = FeatureState.KillerAimM1 == true,
			KillerAimM1Distance = safeClamp(tonumber(FeatureState.KillerAimM1Distance) or 120, 20, 700),
			KillerAimM1Smooth = safeClamp(tonumber(FeatureState.KillerAimM1Smooth) or 0.25, 0.01, 0.5),
			KillerAimM1Head = FeatureState.KillerAimM1Head == true,
			KillerAimM1Hold = FeatureState.KillerAimM1Hold == true,
			KillerAimM1Zombie = FeatureState.KillerAimM1Zombie == true,
			KillerAimM2 = FeatureState.KillerAimM2 == true,
			KillerAimM2Smooth = safeClamp(tonumber(FeatureState.KillerAimM2Smooth) or 0.35, 0.05, 0.5),
			KillerPerksInfo = FeatureState.KillerPerksInfo == true,
			KillerAntiStun = FeatureState.KillerAntiStun == true,
			KillerAntiStunPallet = FeatureState.KillerAntiStunPallet ~= false,
			KillerAntiStunParry = FeatureState.KillerAntiStunParry ~= false,
			KillerAntiStunTof = FeatureState.KillerAntiStunTof ~= false,
			KillerAntiStunWall = FeatureState.KillerAntiStunWall ~= false,
			CamDBD = FeatureState.CamDBD == true,
			CamDBDSide = FeatureState.CamDBDSide or 1,
			CamDBDSideOffset = FeatureState.CamDBDSideOffset or 2.6,
			CamDBDHeight = FeatureState.CamDBDHeight or 1.2,
			CamDBDZoom = FeatureState.CamDBDZoom or 9,
			CamDBDFov = FeatureState.CamDBDFov or 75,
			CamDBDLean = FeatureState.CamDBDLean or 0.35,
			CamDBDDelay = safeClamp(tonumber(FeatureState.CamDBDDelay) or 20, 5, 60),
			CamDBDFreeCursor = FeatureState.CamDBDFreeCursor == true,
			CamDBDV2 = FeatureState.CamDBDV2 == true,
			CamDBDV2Distance = safeClamp(tonumber(FeatureState.CamDBDV2Distance) or 13, 6, 20),
			CamDBDV2Height = safeClamp(tonumber(FeatureState.CamDBDV2Height) or 4.2, 0, 8),
			CamDBDV2RunSmooth = safeClamp(tonumber(FeatureState.CamDBDV2RunSmooth) or 0.1, 0.02, 0.6),
			CamDBDV2LookSmooth = safeClamp(tonumber(FeatureState.CamDBDV2LookSmooth) or 0.28, 0.02, 0.9),
			CamDBDV2Sens = safeClamp(tonumber(FeatureState.CamDBDV2Sens) or 0.55, 0.1, 2),
			CamDBDV2PitchMin = safeClamp(tonumber(FeatureState.CamDBDV2PitchMin) or -0.55, -1.2, 0),
			CamDBDV2PitchMax = safeClamp(tonumber(FeatureState.CamDBDV2PitchMax) or 0.45, 0, 1.2),
			CamDBDV2FOV = safeClamp(tonumber(FeatureState.CamDBDV2FOV) or 70, 50, 100),
			CamZoomOut = FeatureState.CamZoomOut == true,
			CamZoomOutDistance = safeClamp(tonumber(FeatureState.CamZoomOutDistance) or 80, 10, 500),
			SkipLoading = FeatureState.SkipLoading == true,
			TrapSkill = FeatureState.TrapSkill == true,
			TrapSkillMode = (FeatureState.TrapSkillMode == "Instant") and "Instant" or "Legit",
			GenSkill = FeatureState.GenSkill == true,
			GenSkillMode = (function(m) if m == "Instant" then return "Instant" elseif m == "Normal" then return "Normal" else return "Perfect" end end)(FeatureState.GenSkillMode),
			GenSkillSpeed = safeClamp(math.floor((tonumber(FeatureState.GenSkillSpeed) or 1) + 0.5), 1, 3),
			GenSoundMode = (FeatureState.GenSoundMode == "Normal") and "Normal" or "DBD",
			AutoPallet = FeatureState.AutoPallet == true,
			AutoPalletDistance = safeClamp(tonumber(FeatureState.AutoPalletDistance) or 9, 5, 60),
			InvisVipEnable = FeatureState.InvisVipEnable == true,
			InvisGhost = FeatureState.InvisGhost ~= false,
			InvisAlpha = safeClamp(math.floor((tonumber(FeatureState.InvisAlpha) or 55) + 0.5), 0, 90),
			InvisSpeed = safeClamp(math.floor((tonumber(FeatureState.InvisSpeed) or 110) + 0.5), 100, 200),
			InvisLock = FeatureState.InvisLock == true,
			InvisFloat = FeatureState.InvisFloat ~= false,
			NoFallDamage = FeatureState.NoFallDamage == true,
			AntiSlowVault = FeatureState.AntiSlowVault == true,
			FakePerksEnable = FeatureState.FakePerksEnable == true,
			FakePerkCooldown = safeClamp(tonumber(FeatureState.FakePerkCooldown) or 10, 0, 60),
			FakePerkQuickRecovery = FeatureState.FakePerkQuickRecovery == true,
			FakePerkPerfectLanding = FeatureState.FakePerkPerfectLanding == true,
			FakePerkAdrenalineRush = FeatureState.FakePerkAdrenalineRush == true,
			AutoRun = FeatureState.AutoRun == true,
			AutoDodgeCrouch = FeatureState.AutoDodgeCrouch == true,
			AutoDodgeSpear = FeatureState.AutoDodgeSpear == true,
			AutoDodgeCrouchRange = safeClamp(tonumber(FeatureState.AutoDodgeCrouchRange) or 40, 5, 120),
			AutoDodgeCrouchHold = safeClamp(tonumber(FeatureState.AutoDodgeCrouchHold) or 1.2, 0.2, 4),
			AutoDodgeSpearStep = safeClamp(tonumber(FeatureState.AutoDodgeSpearStep) or 8, 3, 20),
			AutoDodgeSpearHold = safeClamp(tonumber(FeatureState.AutoDodgeSpearHold) or 1, 0.3, 3),
			AutoParryFreeEnable = FeatureState.AutoParryFreeEnable == true,
			AutoParryFreeRing = FeatureState.AutoParryFreeRing ~= false,
			AutoParryFreeRange = safeClamp(tonumber(FeatureState.AutoParryFreeRange) or 9, 1, 30),
			AutoParryFreeRangeAuto = FeatureState.AutoParryFreeRangeAuto ~= false,
			AutoParryFreeTiming = safeClamp(tonumber(FeatureState.AutoParryFreeTiming) or 0, 0, 400),
			AutoParryFreeTimingAuto = FeatureState.AutoParryFreeTimingAuto ~= false,
			AutoParryVipEnable = FeatureState.AutoParryVipEnable == true,
			AutoParryVipRange = safeClamp(tonumber(FeatureState.AutoParryVipRange) or 9, 1, 30),
			AutoParryVipRangeAuto = FeatureState.AutoParryVipRangeAuto ~= false,
			AutoParryVipTiming = safeClamp(tonumber(FeatureState.AutoParryVipTiming) or 0, 0, 400),
			AutoParryVipTimingAuto = FeatureState.AutoParryVipTimingAuto ~= false,
			AutoParryVipHitbox = FeatureState.AutoParryVipHitbox == true,
			AutoParryVipMode = (FeatureState.AutoParryVipMode == "Aman" or FeatureState.AutoParryVipMode == "Agresif") and FeatureState.AutoParryVipMode or "Seimbang",
			Visuals = (function()
				local hv = SharedEnv.HanxFullVisuals
				if type(hv) ~= "table" then return nil end
				local function col(c)
					if typeof(c) == "Color3" then return { c.R, c.G, c.B } end
					return nil
				end
				return {
					SurvivorEsp = hv.SurvivorEsp == true,
					KillerEsp = hv.KillerEsp == true,
					ShowNameDist = hv.ShowNameDist == true,
					ShowStatusHooks = hv.ShowStatusHooks == true,
					OutlineOnly = hv.OutlineOnly == true,
					PlayerMaxDist = tonumber(hv.PlayerMaxDist) or 500,
					GeneratorEsp = hv.GeneratorEsp == true,
					ShowGenProgress = hv.ShowGenProgress == true,
					Pallet = hv.Pallet == true,
					Vault = hv.Vault == true,
					SCP = hv.SCP == true,
					BearTrap = hv.BearTrap == true,
					GiftEsp = hv.GiftEsp == true,
					GiftColor = col(hv.GiftColor),
					Distance = tonumber(hv.Distance) or 500,
					Transparency = tonumber(hv.Transparency) or 0.7,
					SurvivorColor = col(hv.SurvivorColor),
					KillerColor = col(hv.KillerColor),
					GenColor = col(hv.GenColor),
					PalletColor = col(hv.Colors and hv.Colors.Pallet),
					VaultColor = col(hv.Colors and hv.Colors.Window),
					SCPColor = col(hv.Colors and hv.Colors.SCP),
					BearTrapColor = col(hv.Colors and hv.Colors.BearTrap),
				}
			end)(),
			MW_V2 = (HanxMoonwalk and HanxMoonwalk.V2 and HanxMoonwalk.V2.On == true),
			MW_V2_Float = (HanxMoonwalk and HanxMoonwalk.V2 and HanxMoonwalk.V2.Float ~= nil),
			MW_V1 = (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.On == true),
			MW_V1_Float = (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Float ~= nil),
			MW_V1_Spam = (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Spam) or 35,
			MW_V1_Intensity = (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Intensity) or 30,
		}
	end

	local function readSlotData(slotName)
		local name = sanitizeSlotName(slotName)
		if hasFileIO() and ensureFolder() then
			local path = slotFilePath(name)
			local ok, raw = pcall(function()
				if isfile(path) then return readfile(path) end
				return nil
			end)
			if ok and type(raw) == "string" and #raw > 0 then
				local decOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
				if decOk and type(decoded) == "table" then
					SharedEnv.HanxHubV4_ConfigSlots[name] = decoded
					return decoded
				end
			end
		end
		local mem = SharedEnv.HanxHubV4_ConfigSlots[name]
		return type(mem) == "table" and mem or nil
	end

	function ConfigManager.ListSlots()
		local seen = { ["default"] = true, ["survivor"] = true, ["killer"] = true }
		local list = { "default", "survivor", "killer" }
		for k in pairs(SharedEnv.HanxHubV4_ConfigSlots) do
			local clean = sanitizeSlotName(k)
			if not seen[clean] then
				seen[clean] = true
				table.insert(list, clean)
			end
		end
		if hasFileIO() and type(listfiles) == "function" then
			pcall(function()
				if isfolder(FOLDER_NAME) then
					local prefix = "slot_" .. tostring(LocalPlayer.UserId) .. "_"
					for _, filePath in ipairs(listfiles(FOLDER_NAME)) do
						local baseName = string.match(safeToString(filePath, ""), "([^/\\]+)%.json$")
						if baseName and string.sub(baseName, 1, #prefix) == prefix then
							local slot = sanitizeSlotName(string.sub(baseName, #prefix + 1))
							if not seen[slot] then
								seen[slot] = true
								table.insert(list, slot)
							end
						end
					end
				end
			end)
		end
		return list
	end

	function ConfigManager.SaveSlot(slotName)
		local name = sanitizeSlotName(slotName)
		local snap = collectSnapshot()
		SharedEnv.HanxHubV4_ConfigSlots[name] = snap
		FeatureState.ActiveSlotName = name

		if hasFileIO() and ensureFolder() then
			local ok = pcall(function()
				writefile(slotFilePath(name), HttpService:JSONEncode(snap))
			end)
			if ok then
				return true, "Saved slot '" .. name .. "' (file)"
			end
		end
		return true, "Saved slot '" .. name .. "' (session)"
	end

	function ConfigManager.ApplySnapshot(data)
		if type(data) ~= "table" then return false end
		local vip = isVipUnlocked()
		-- Beri jeda kecil tiap 10 fitur supaya load/auto load tidak bikin lag spike.
		local __rawInvoke = invokeCallback
		local __count = 0
		local function invokeCallback(k, v)
			__rawInvoke(k, v)
			__count += 1
			if __count % 10 == 0 then task.wait() end
		end

		FeatureState.PlayerESP          = (data.PlayerESP == true)
		FeatureState.AntiAFK            = (data.AntiAFK == true)
		FeatureState.BoostFPS           = (data.BoostFPS == true)
		FeatureState.PingBooster        = (data.PingBooster == true)
		FeatureState.Fullbright         = (data.Fullbright == true)
		FeatureState.MusicVolume        = safeClamp(tonumber(data.MusicVolume) or 60, 0, 100)
		FeatureState.MusicAutoPlay      = (data.MusicAutoPlay == true)
		FeatureState.MusicAutoReplay    = (data.MusicAutoReplay == true)
		FeatureState.MusicAutoNext      = (data.MusicAutoNext == true)
		FeatureState.MusicTrack         = safeClamp(math.floor((tonumber(data.MusicTrack) or 1) + 0.5), 1, 64)
		FeatureState.MusicStyle         = (data.MusicStyle == "Neon") and "Neon" or "Modern"
		FeatureState.MusicCustom        = {}
		if type(data.MusicCustom) == "table" then
			for _, t in ipairs(data.MusicCustom) do
				if type(t) == "table" and type(t.Id) == "string" and t.Id ~= "" then
					local nm = safeToString(t.Name, "Lagu")
					FeatureState.MusicCustom[#FeatureState.MusicCustom + 1] = { Name = string.sub(nm, 1, 40), Id = t.Id }
				end
			end
		end
		FeatureState.MusicEnabled       = (data.MusicEnabled == true)
		FeatureState.HDMode             = vip and (data.HDMode == true) or false
		FeatureState.KillerOutline      = vip and (data.KillerOutline == true) or false
		FeatureState.Tracker            = vip and (data.Tracker == true) or false
		FeatureState.TofFreeEnable      = (data.TofFreeEnable == true)
		FeatureState.TofFreeFov         = safeClamp(data.TofFreeFov, 15, 180)
		FeatureState.TofFreeZigZag      = (data.TofFreeZigZag == true)
		FeatureState.TofFreeShowCircle  = (data.TofFreeShowCircle == true)
		FeatureState.TofFreeShowLaser   = (data.TofFreeShowLaser == true)
		FeatureState.TofVipEnable       = vip and (data.TofVipEnable == true) or false
		FeatureState.TofVipCamLock      = (data.TofVipCamLock == true)
		FeatureState.TofVipRange        = safeClamp(data.TofVipRange or 450, 50, 2000)
		FeatureState.TofVipFov          = safeClamp(data.TofVipFov or 180, 15, 180)
		FeatureState.TofVipIgnoreFov = (data.TofVipIgnoreFovV2 == true)
		FeatureState.TofVipLeadScale    = safeClamp(data.TofVipLeadScale or 100, 30, 300)
		FeatureState.TofVipLineSmooth   = safeClamp(data.TofVipLineSmooth or 70, 0, 100)
		FeatureState.TofVipZigZag       = (data.TofVipZigZag == true)
		FeatureState.TofVipLaser        = (data.TofVipLaser == true)
		FeatureState.TofVipLaserOnlyAim = (data.TofVipLaserOnlyAim == true)
		FeatureState.TofVipLaserLen     = safeClamp(data.TofVipLaserLen or 550, 50, 1200)
		FeatureState.TofVipLaserThick   = safeClamp(data.TofVipLaserThick or 16, 5, 60)
		FeatureState.TofVipTargetBox    = (data.TofVipTargetBox == true)
		FeatureState.TofVipHitText      = (data.TofVipHitText == true)
		FeatureState.TofVipBulletSpeed = safeClamp(data.TofVipBulletSpeed or 800, 200, 3000)
		FeatureState.TofVipPingComp = safeClamp(data.TofVipPingComp or 60, 0, 200)
		FeatureState.TofVipDropComp = safeClamp(data.TofVipDropComp or 100, 0, 200)
		FeatureState.VaultEnabled = (data.VaultEnabled == true)
		FeatureState.VaultMode = (data.VaultMode == "Always") and "Always" or "Fast"
		FeatureState.VaultUnlimited = (data.VaultUnlimited == true)
		FeatureState.ButcherFreeEnabled = (data.ButcherFreeEnabled == true)
		FeatureState.ButcherVipEnabled = vip and (data.ButcherVipEnabled == true) or false
		FeatureState.ButcherPrediction = (data.ButcherPrediction ~= false)
		FeatureState.ButcherPredMult = safeClamp(tonumber(data.ButcherPredMult) or 1, 0, 3)
		FeatureState.ButcherRange = safeClamp(tonumber(data.ButcherRange) or 50, 10, 200)
		FeatureState.ButcherSpeed = safeClamp(tonumber(data.ButcherSpeed) or 140, 50, 300)
		FeatureState.ButcherAimHeight = safeClamp(tonumber(data.ButcherAimHeight) or 0.5, -2, 3)
		FeatureState.ButcherLowHp = (data.ButcherLowHp == true)
		FeatureState.ButcherAimHead = vip and (data.ButcherAimHead == true) or false
		FeatureState.VeilFreeEnabled = (data.VeilFreeEnabled == true)
		FeatureState.VeilVipEnabled = vip and (data.VeilVipEnabled == true) or false
		FeatureState.VeilVipPredict = (data.VeilVipPredict ~= false)
		FeatureState.VeilVipZig = (data.VeilVipZig ~= false)
		FeatureState.VeilVipRange = safeClamp(tonumber(data.VeilVipRange) or 500, 30, 800)
		FeatureState.VeilVipFov = safeClamp(tonumber(data.VeilVipFov) or 230, 100, 420)
		FeatureState.VeilVipSpeed = safeClamp(tonumber(data.VeilVipSpeed) or 280, 60, 400)
		FeatureState.VeilVipDrop = safeClamp(tonumber(data.VeilVipDrop) or 0.5, 0, 1)
		FeatureState.VeilVipMarker = (data.VeilVipMarker ~= false)
		FeatureState.VeilVipLine = (data.VeilVipLine ~= false)
		FeatureState.KillerAntiBlind = (data.KillerAntiBlind == true)
		FeatureState.KillerAntiLoop = (data.KillerAntiLoop == true)
		FeatureState.KillerAimM1 = (data.KillerAimM1 == true)
		FeatureState.KillerAimM1Distance = safeClamp(tonumber(data.KillerAimM1Distance) or 120, 20, 700)
		FeatureState.KillerAimM1Smooth = safeClamp(tonumber(data.KillerAimM1Smooth) or 0.25, 0.01, 0.5)
		FeatureState.KillerAimM1Head = (data.KillerAimM1Head == true)
		FeatureState.KillerAimM1Hold = (data.KillerAimM1Hold == true)
		FeatureState.KillerAimM1Zombie = (data.KillerAimM1Zombie == true)
		FeatureState.KillerAimM2 = (data.KillerAimM2 == true)
		FeatureState.KillerAimM2Smooth = safeClamp(tonumber(data.KillerAimM2Smooth) or 0.35, 0.05, 0.5)
		FeatureState.KillerPerksInfo = (data.KillerPerksInfo == true)
		FeatureState.KillerAntiStun = (data.KillerAntiStun == true)
		FeatureState.KillerAntiStunPallet = (data.KillerAntiStunPallet ~= false)
		FeatureState.KillerAntiStunParry = (data.KillerAntiStunParry ~= false)
		FeatureState.KillerAntiStunTof = (data.KillerAntiStunTof ~= false)
		FeatureState.KillerAntiStunWall = (data.KillerAntiStunWall ~= false)
		FeatureState.CamDBD = (data.CamDBD == true)
		FeatureState.CamDBDSide = tonumber(data.CamDBDSide) or 1
		FeatureState.CamDBDSideOffset = tonumber(data.CamDBDSideOffset) or 2.6
		FeatureState.CamDBDHeight = tonumber(data.CamDBDHeight) or 1.2
		FeatureState.CamDBDZoom = tonumber(data.CamDBDZoom) or 9
		FeatureState.CamDBDFov = tonumber(data.CamDBDFov) or 75
		FeatureState.CamDBDLean = tonumber(data.CamDBDLean) or 0.35
		FeatureState.CamDBDDelay = safeClamp(tonumber(data.CamDBDDelay) or 20, 5, 60)
		FeatureState.CamDBDFreeCursor = (data.CamDBDFreeCursor == true)
		FeatureState.CamDBDV2 = (data.CamDBDV2 == true)
		FeatureState.CamDBDV2Distance = safeClamp(tonumber(data.CamDBDV2Distance) or 13, 6, 20)
		FeatureState.CamDBDV2Height = safeClamp(tonumber(data.CamDBDV2Height) or 4.2, 0, 8)
		FeatureState.CamDBDV2RunSmooth = safeClamp(tonumber(data.CamDBDV2RunSmooth) or 0.1, 0.02, 0.6)
		FeatureState.CamDBDV2LookSmooth = safeClamp(tonumber(data.CamDBDV2LookSmooth) or 0.28, 0.02, 0.9)
		FeatureState.CamDBDV2Sens = safeClamp(tonumber(data.CamDBDV2Sens) or 0.55, 0.1, 2)
		FeatureState.CamDBDV2PitchMin = safeClamp(tonumber(data.CamDBDV2PitchMin) or -0.55, -1.2, 0)
		FeatureState.CamDBDV2PitchMax = safeClamp(tonumber(data.CamDBDV2PitchMax) or 0.45, 0, 1.2)
		FeatureState.CamDBDV2FOV = safeClamp(tonumber(data.CamDBDV2FOV) or 70, 50, 100)
		FeatureState.CamZoomOut = (data.CamZoomOut == true)
		FeatureState.CamZoomOutDistance = safeClamp(tonumber(data.CamZoomOutDistance) or 80, 10, 500)
		if FeatureState.CamZoomOut then FeatureState.CamDBD = false; FeatureState.CamDBDV2 = false end
		if FeatureState.CamDBDV2 then FeatureState.CamDBD = false end
		FeatureState.SkipLoading = (data.SkipLoading == true)
		FeatureState.TrapSkill = (data.TrapSkill == true)
		FeatureState.TrapSkillMode = (data.TrapSkillMode == "Instant") and "Instant" or "Legit"
		-- mode lama (Normal/Perfect) otomatis jadi Legit; engine sekarang : Legit | Instant
		FeatureState.GenSkillMode = (function(m) m = string.upper(tostring(m or "PERFECT")) if m == "INSTANT" then return "Instant" elseif m == "NORMAL" then return "Normal" else return "Perfect" end end)(data.GenSkillMode)
		FeatureState.GenSkill = (data.GenSkill == true)
		FeatureState.GenSkillSpeed = safeClamp(math.floor((tonumber(data.GenSkillSpeed) or 1) + 0.5), 1, 3)
		FeatureState.GenSoundMode = (string.upper(tostring(data.GenSoundMode or "")) == "NORMAL") and "Normal" or "DBD"
		FeatureState.AutoPallet = (data.AutoPallet == true)
		FeatureState.AutoPalletDistance = safeClamp(tonumber(data.AutoPalletDistance) or 9, 5, 60)
		FeatureState.InvisVipEnable = vip and (data.InvisVipEnable == true) or false
		FeatureState.InvisGhost = (data.InvisGhost ~= false)
		FeatureState.InvisAlpha = safeClamp(math.floor((tonumber(data.InvisAlpha) or 55) + 0.5), 0, 90)
		FeatureState.InvisSpeed = safeClamp(math.floor((tonumber(data.InvisSpeed) or 110) + 0.5), 100, 200)
		FeatureState.InvisLock = (data.InvisLock == true)
		FeatureState.InvisFloat = (data.InvisFloat ~= false)
		FeatureState.NoFallDamage = (data.NoFallDamage == true)
		FeatureState.AntiSlowVault = (data.AntiSlowVault == true)
		FeatureState.FakePerksEnable = (data.FakePerksEnable == true)
		FeatureState.FakePerkCooldown = safeClamp(tonumber(data.FakePerkCooldown) or 10, 0, 60)
		FeatureState.FakePerkQuickRecovery = (data.FakePerkQuickRecovery == true)
		FeatureState.FakePerkPerfectLanding = (data.FakePerkPerfectLanding == true)
		FeatureState.FakePerkAdrenalineRush = (data.FakePerkAdrenalineRush == true)
		FeatureState.AutoRun = (data.AutoRun == true) or (data.AutoRunPC == true) or (data.AutoRunMobile == true)
		FeatureState.AutoDodgeCrouch = (data.AutoDodgeCrouch == true)
		FeatureState.AutoDodgeSpear = (data.AutoDodgeSpear == true)
		FeatureState.AutoDodgeCrouchRange = safeClamp(tonumber(data.AutoDodgeCrouchRange) or 40, 5, 120)
		FeatureState.AutoDodgeCrouchHold = safeClamp(tonumber(data.AutoDodgeCrouchHold) or 1.2, 0.2, 4)
		FeatureState.AutoDodgeSpearStep = safeClamp(tonumber(data.AutoDodgeSpearStep) or 8, 3, 20)
		FeatureState.AutoDodgeSpearHold = safeClamp(tonumber(data.AutoDodgeSpearHold) or 1, 0.3, 3)

		FeatureState.AutoParryFreeEnable = (data.AutoParryFreeEnable == true)
		FeatureState.AutoParryFreeRing = (data.AutoParryFreeRing ~= false)
		FeatureState.AutoParryFreeRange = safeClamp(tonumber(data.AutoParryFreeRange) or 9, 1, 30)
		FeatureState.AutoParryFreeRangeAuto = (data.AutoParryFreeRangeAuto ~= false)
		FeatureState.AutoParryFreeTiming = safeClamp(tonumber(data.AutoParryFreeTiming) or 0, 0, 400)
		FeatureState.AutoParryFreeTimingAuto = (data.AutoParryFreeTimingAuto ~= false)
		FeatureState.AutoParryVipEnable = (data.AutoParryVipEnable == true)
		FeatureState.AutoParryVipRange = safeClamp(tonumber(data.AutoParryVipRange) or 9, 1, 30)
		FeatureState.AutoParryVipRangeAuto = (data.AutoParryVipRangeAuto ~= false)
		FeatureState.AutoParryVipTiming = safeClamp(tonumber(data.AutoParryVipTiming) or 0, 0, 400)
		FeatureState.AutoParryVipTimingAuto = (data.AutoParryVipTimingAuto ~= false)
		FeatureState.AutoParryVipHitbox = (data.AutoParryVipHitbox == true)
		FeatureState.AutoParryVipMode = (data.AutoParryVipMode == "Aman" or data.AutoParryVipMode == "Agresif") and data.AutoParryVipMode or "Seimbang"

		invokeCallback("Survivor / AutoParryFreeRing", FeatureState.AutoParryFreeRing)
		invokeCallback("Survivor / AutoParryFreeRange", FeatureState.AutoParryFreeRange)
		invokeCallback("Survivor / AutoParryFreeRangeAuto", FeatureState.AutoParryFreeRangeAuto)
		invokeCallback("Survivor / AutoParryFreeTiming", FeatureState.AutoParryFreeTiming)
		invokeCallback("Survivor / AutoParryFreeTimingAuto", FeatureState.AutoParryFreeTimingAuto)
		invokeCallback("Survivor / AutoParryVipRange", FeatureState.AutoParryVipRange)
		invokeCallback("Survivor / AutoParryVipRangeAuto", FeatureState.AutoParryVipRangeAuto)
		invokeCallback("Survivor / AutoParryVipTiming", FeatureState.AutoParryVipTiming)
		invokeCallback("Survivor / AutoParryVipTimingAuto", FeatureState.AutoParryVipTimingAuto)
		invokeCallback("Survivor / AutoParryVipHitbox", FeatureState.AutoParryVipHitbox)
		invokeCallback("Survivor / AutoParryVipMode", FeatureState.AutoParryVipMode)
		invokeCallback("Survivor / AutoParryFree", FeatureState.AutoParryFreeEnable)
		invokeCallback("Survivor / AutoParryVip", FeatureState.AutoParryVipEnable)

		invokeCallback("Visuals / ESP", FeatureState.PlayerESP)
		invokeCallback("Visuals / KillerOutline", FeatureState.KillerOutline)
		invokeCallback("Killer / Tracker", FeatureState.Tracker)
		invokeCallback("Misc / AntiAFK", FeatureState.AntiAFK)
		invokeCallback("Misc / BoostFPS", FeatureState.BoostFPS)
		invokeCallback("Misc / PingBooster", FeatureState.PingBooster)
		invokeCallback("Misc / Fullbright", FeatureState.Fullbright)
		invokeCallback("Misc / MusicVolume", FeatureState.MusicVolume)
		invokeCallback("Misc / MusicAutoPlay", FeatureState.MusicAutoPlay)
		invokeCallback("Misc / MusicAutoReplay", FeatureState.MusicAutoReplay)
		invokeCallback("Misc / MusicAutoNext", FeatureState.MusicAutoNext)
		invokeCallback("Misc / MusicStyle", FeatureState.MusicStyle)
		invokeCallback("Misc / MusicCustom", FeatureState.MusicCustom)
		invokeCallback("Misc / MusicTrack", FeatureState.MusicTrack)
		invokeCallback("Misc / Music", FeatureState.MusicEnabled)
		invokeCallback("Misc / HDMode", FeatureState.HDMode)
		invokeCallback("TOF / FreeFOV", FeatureState.TofFreeFov)
		invokeCallback("TOF / FreeZigZag", FeatureState.TofFreeZigZag)
		invokeCallback("TOF / FreeShowCircle", FeatureState.TofFreeShowCircle)
		invokeCallback("TOF / FreeShowLaser", FeatureState.TofFreeShowLaser)
		invokeCallback("TOF / FreeEnable", FeatureState.TofFreeEnable)
		invokeCallback("TOF / VipCamLock", FeatureState.TofVipCamLock)
		invokeCallback("TOF / VipRange", FeatureState.TofVipRange)
		invokeCallback("TOF / VipFov", FeatureState.TofVipFov)
		invokeCallback("TOF / VipIgnoreFov", FeatureState.TofVipIgnoreFov)
		invokeCallback("TOF / VipLeadScale", FeatureState.TofVipLeadScale)
		invokeCallback("TOF / VipLineSmooth", FeatureState.TofVipLineSmooth)
		invokeCallback("TOF / VipZigZag", FeatureState.TofVipZigZag)
		invokeCallback("TOF / VipShowLaser", FeatureState.TofVipLaser)
		invokeCallback("TOF / VipLaserOnlyAim", FeatureState.TofVipLaserOnlyAim)
		invokeCallback("TOF / VipLaserLen", FeatureState.TofVipLaserLen)
		invokeCallback("TOF / VipLaserThick", FeatureState.TofVipLaserThick)
		invokeCallback("TOF / VipTargetBox", FeatureState.TofVipTargetBox)
		invokeCallback("TOF / VipHitText", FeatureState.TofVipHitText)
		invokeCallback("TOF / VipBulletSpeed", FeatureState.TofVipBulletSpeed)
		invokeCallback("TOF / VipPingComp", FeatureState.TofVipPingComp)
		invokeCallback("TOF / VipDropComp", FeatureState.TofVipDropComp)
		invokeCallback("TOF / VipEnable", FeatureState.TofVipEnable)
		invokeCallback("Misc / CamDBD", FeatureState.CamDBD)
		invokeCallback("Misc / CamDBDSide", FeatureState.CamDBDSide)
		invokeCallback("Misc / CamDBDSideOffset", FeatureState.CamDBDSideOffset)
		invokeCallback("Misc / CamDBDHeight", FeatureState.CamDBDHeight)
		invokeCallback("Misc / CamDBDZoom", FeatureState.CamDBDZoom)
		invokeCallback("Misc / CamDBDFov", FeatureState.CamDBDFov)
		invokeCallback("Misc / CamDBDLean", FeatureState.CamDBDLean)
		invokeCallback("Misc / CamDBDDelay", FeatureState.CamDBDDelay)
		invokeCallback("Misc / CamDBDFreeCursor", FeatureState.CamDBDFreeCursor)
		invokeCallback("Misc / CamDBDV2Distance", FeatureState.CamDBDV2Distance)
		invokeCallback("Misc / CamDBDV2Height", FeatureState.CamDBDV2Height)
		invokeCallback("Misc / CamDBDV2RunSmooth", FeatureState.CamDBDV2RunSmooth)
		invokeCallback("Misc / CamDBDV2LookSmooth", FeatureState.CamDBDV2LookSmooth)
		invokeCallback("Misc / CamDBDV2Sens", FeatureState.CamDBDV2Sens)
		invokeCallback("Misc / CamDBDV2PitchMin", FeatureState.CamDBDV2PitchMin)
		invokeCallback("Misc / CamDBDV2PitchMax", FeatureState.CamDBDV2PitchMax)
		invokeCallback("Misc / CamDBDV2FOV", FeatureState.CamDBDV2FOV)
		invokeCallback("Misc / CamDBDV2", FeatureState.CamDBDV2)
		invokeCallback("Misc / CamZoomOutDistance", FeatureState.CamZoomOutDistance)
		invokeCallback("Misc / CamZoomOut", FeatureState.CamZoomOut)
		invokeCallback("Misc / SkipLoading", FeatureState.SkipLoading)
		if FeatureState.GenSkillMode == "Instant" then
			invokeCallback("Survivor / GenInstant", true)
		elseif FeatureState.GenSkillMode == "Normal" then
			invokeCallback("Survivor / GenNormal", true)
		else
			invokeCallback("Survivor / GenPerfect", true)
		end
		invokeCallback("Survivor / GenSkillSpeed", FeatureState.GenSkillSpeed)
		invokeCallback("Survivor / GenSoundMode", FeatureState.GenSoundMode)
		invokeCallback("Survivor / GenSkill", FeatureState.GenSkill)
		invokeCallback("Survivor / AutoPalletDistance", FeatureState.AutoPalletDistance)
		invokeCallback("Survivor / AutoPallet", FeatureState.AutoPallet)
		if FeatureState.TrapSkillMode == "Instant" then
			invokeCallback("Survivor / TrapInstant", true)
		else
			invokeCallback("Survivor / TrapLegit", true)
		end
		invokeCallback("Survivor / TrapSkill", FeatureState.TrapSkill)
		invokeCallback("Survivor / MW2_Float", data.MW_V2_Float == true)
		invokeCallback("Survivor / MoonwalkV2", data.MW_V2 == true)
		invokeCallback("Survivor / MW1_Float", data.MW_V1_Float == true)
		invokeCallback("Survivor / MW1_Spam", tonumber(data.MW_V1_Spam) or 35)
		invokeCallback("Survivor / MW1_Intensity", tonumber(data.MW_V1_Intensity) or 30)
		invokeCallback("Survivor / MoonwalkV1", data.MW_V1 == true)
		invokeCallback("Survivor / InvisGhost", FeatureState.InvisGhost)
		invokeCallback("Survivor / InvisAlpha", FeatureState.InvisAlpha)
		invokeCallback("Survivor / InvisSpeed", FeatureState.InvisSpeed)
		invokeCallback("Survivor / InvisLock", FeatureState.InvisLock)
		invokeCallback("Survivor / InvisFloat", FeatureState.InvisFloat)
		invokeCallback("Survivor / InvisVip", FeatureState.InvisVipEnable)
		invokeCallback("Survivor / NoFallDamage", FeatureState.NoFallDamage == true)
		invokeCallback("Survivor / AntiSlowVault", FeatureState.AntiSlowVault == true)
		invokeCallback("Survivor / FP_Cooldown", FeatureState.FakePerkCooldown)
		invokeCallback("Survivor / FP_QuickRecovery", FeatureState.FakePerkQuickRecovery)
		invokeCallback("Survivor / FP_PerfectLanding", FeatureState.FakePerkPerfectLanding)
		invokeCallback("Survivor / FP_AdrenalineRush", FeatureState.FakePerkAdrenalineRush)
		invokeCallback("Survivor / FakePerks", FeatureState.FakePerksEnable)
		invokeCallback("Survivor / AutoRun", FeatureState.AutoRun == true)
		invokeCallback("Survivor / AutoDodgeCrouchRange", FeatureState.AutoDodgeCrouchRange)
		invokeCallback("Survivor / AutoDodgeCrouchHold", FeatureState.AutoDodgeCrouchHold)
		invokeCallback("Survivor / AutoDodgeSpearStep", FeatureState.AutoDodgeSpearStep)
		invokeCallback("Survivor / AutoDodgeSpearHold", FeatureState.AutoDodgeSpearHold)
		invokeCallback("Survivor / AutoDodgeCrouch", FeatureState.AutoDodgeCrouch == true)
		invokeCallback("Survivor / AutoDodgeSpear", FeatureState.AutoDodgeSpear == true)
		invokeCallback("Survivor / VaultModeAlways", FeatureState.VaultMode == "Always")
		invokeCallback("Survivor / VaultFast", FeatureState.VaultEnabled)
		invokeCallback("Survivor / VaultUnlimited", FeatureState.VaultUnlimited)
		invokeCallback("Killer / ButcherFree", FeatureState.ButcherFreeEnabled)
		invokeCallback("Killer / ButcherVip", FeatureState.ButcherVipEnabled)
		invokeCallback("Killer / ButcherPredict", FeatureState.ButcherPrediction)
		invokeCallback("Killer / ButcherPredMult", FeatureState.ButcherPredMult)
		invokeCallback("Killer / ButcherRange", FeatureState.ButcherRange)
		invokeCallback("Killer / ButcherSpeed", FeatureState.ButcherSpeed)
		invokeCallback("Killer / ButcherAimH", FeatureState.ButcherAimHeight)
		invokeCallback("Killer / ButcherLowHp", FeatureState.ButcherLowHp)
		invokeCallback("Killer / ButcherAimHead", FeatureState.ButcherAimHead)
		invokeCallback("Killer / VeilFree", FeatureState.VeilFreeEnabled)
		invokeCallback("Killer / VeilVip", FeatureState.VeilVipEnabled)
		invokeCallback("Killer / VeilPredict", FeatureState.VeilVipPredict)
		invokeCallback("Killer / VeilZig", FeatureState.VeilVipZig)
		invokeCallback("Killer / VeilRange", FeatureState.VeilVipRange)
		invokeCallback("Killer / VeilFov", FeatureState.VeilVipFov)
		invokeCallback("Killer / VeilSpeed", FeatureState.VeilVipSpeed)
		invokeCallback("Killer / VeilDrop", math.floor((tonumber(FeatureState.VeilVipDrop) or 0.5) * 10 + 0.5))
		invokeCallback("Killer / VeilMarker", FeatureState.VeilVipMarker)
		invokeCallback("Killer / VeilLine", FeatureState.VeilVipLine)
		invokeCallback("Killer / AntiBlind", FeatureState.KillerAntiBlind)
		invokeCallback("Killer / AntiLoop", FeatureState.KillerAntiLoop)
		invokeCallback("Killer / AimM1Distance", FeatureState.KillerAimM1Distance)
		invokeCallback("Killer / AimM1Smooth", FeatureState.KillerAimM1Smooth)
		invokeCallback("Killer / AimM1Head", FeatureState.KillerAimM1Head)
		invokeCallback("Killer / AimM1Hold", FeatureState.KillerAimM1Hold)
		invokeCallback("Killer / AimM1Zombie", FeatureState.KillerAimM1Zombie)
		invokeCallback("Killer / AimM1", FeatureState.KillerAimM1)
		invokeCallback("Killer / AimM2Smooth", FeatureState.KillerAimM2Smooth)
		invokeCallback("Killer / AimM2", FeatureState.KillerAimM2)
		invokeCallback("Killer / PerksInfo", FeatureState.KillerPerksInfo)
		invokeCallback("Killer / AntiStun", FeatureState.KillerAntiStun)
		invokeCallback("Killer / AntiStunPallet", FeatureState.KillerAntiStunPallet)
		invokeCallback("Killer / AntiStunParry", FeatureState.KillerAntiStunParry)
		invokeCallback("Killer / AntiStunTof", FeatureState.KillerAntiStunTof)
		invokeCallback("Killer / AntiStunWall", FeatureState.KillerAntiStunWall)
		
		-- Terapkan setting halaman Visuals (toggle + slider + warna).
		local viz = (type(data.Visuals) == "table") and data.Visuals or nil
		if viz then
			local function toCol(v)
				if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then
					return Color3.new(safeClamp(tonumber(v[1]), 0, 1), safeClamp(tonumber(v[2]), 0, 1), safeClamp(tonumber(v[3]), 0, 1))
				end
				return nil
			end
			invokeCallback("Visuals / PlayerMaxDist", safeClamp(tonumber(viz.PlayerMaxDist) or 500, 50, 2000))
			invokeCallback("Visuals / ObjectDistance", safeClamp(tonumber(viz.Distance) or 500, 50, 1000))
			invokeCallback("Visuals / FillTransparency", safeClamp(tonumber(viz.Transparency) or 0.7, 0.1, 0.95))
			local c1 = toCol(viz.SurvivorColor); if c1 then invokeCallback("Visuals / C_Survivor", c1) end
			local c2 = toCol(viz.KillerColor); if c2 then invokeCallback("Visuals / C_Killer", c2) end
			local c3 = toCol(viz.GenColor); if c3 then invokeCallback("Visuals / C_Gen", c3) end
			local c4 = toCol(viz.PalletColor); if c4 then invokeCallback("Visuals / C_Pallet", c4) end
			local c5 = toCol(viz.VaultColor); if c5 then invokeCallback("Visuals / C_Vault", c5) end
			local c6 = toCol(viz.SCPColor); if c6 then invokeCallback("Visuals / C_SCP", c6) end
			local c7 = toCol(viz.BearTrapColor); if c7 then invokeCallback("Visuals / C_BearTrap", c7) end
			invokeCallback("Visuals / NameDist", viz.ShowNameDist == true)
			invokeCallback("Visuals / StatusHooks", viz.ShowStatusHooks == true)
			invokeCallback("Visuals / OutlineOnly", viz.OutlineOnly ~= false)
			invokeCallback("Visuals / ShowGenProgress", viz.ShowGenProgress ~= false)
			invokeCallback("Visuals / GeneratorESP", true)
			invokeCallback("Visuals / PalletESP", viz.Pallet == true)
			invokeCallback("Visuals / VaultESP", viz.Vault == true)
			invokeCallback("Visuals / SCPESP", viz.SCP == true)
			invokeCallback("Visuals / BearTrapESP", viz.BearTrap == true)
			local c8 = toCol(viz.GiftColor); if c8 then invokeCallback("Visuals / C_Gift", c8) end
			invokeCallback("Visuals / GiftESP", viz.GiftEsp == true)
			invokeCallback("Visuals / SurvivorESP", viz.SurvivorEsp == true)
			invokeCallback("Visuals / KillerESP", viz.KillerEsp == true)
		else
			-- Config lama (belum ada blok Visuals): toggle ESP lama dipakai untuk ESP baru.
			invokeCallback("Visuals / SurvivorESP", data.PlayerESP == true)
			invokeCallback("Visuals / KillerESP", data.KillerOutline == true)
		end
		if type(SharedEnv.HanxRefreshToggleVisuals) == "function" then
			pcall(SharedEnv.HanxRefreshToggleVisuals)
			task.delay(0.15, function()
				if type(SharedEnv.HanxRefreshToggleVisuals) == "function" then pcall(SharedEnv.HanxRefreshToggleVisuals) end
			end)
		end
		return true
	end

	function ConfigManager.LoadSlot(slotName)
		local name = sanitizeSlotName(slotName)
		local data = readSlotData(name)
		if not data then
			return false, "Slot '" .. name .. "' not found"
		end
		FeatureState.ActiveSlotName = name
		ConfigManager.ApplySnapshot(data)
		return true, "Loaded slot '" .. name .. "'"
	end

	function ConfigManager.SetAutoLoad(enabled, slotName)
		local name = sanitizeSlotName(slotName or FeatureState.AutoLoadSlotName or FeatureState.ActiveSlotName or "default")
		FeatureState.AutoLoadEnabled = (enabled == true)
		FeatureState.AutoLoadSlotName = name
		SharedEnv.HanxHubV4_AutoLoadSlot = {
			enabled = FeatureState.AutoLoadEnabled,
			slot = name,
		}
		if hasFileIO() and ensureFolder() then
			pcall(function()
				writefile(AUTO_FILE, HttpService:JSONEncode(SharedEnv.HanxHubV4_AutoLoadSlot))
			end)
		end
		if FeatureState.AutoLoadEnabled then
			return true, "Auto Load ON • Slot '" .. name .. "'"
		end
		return true, "Auto Load OFF"
	end

	function ConfigManager.ReadAutoLoadState()
		if hasFileIO() and ensureFolder() then
			local ok, raw = pcall(function()
				if isfile(AUTO_FILE) then return readfile(AUTO_FILE) end
				return nil
			end)
			if ok and type(raw) == "string" and #raw > 0 then
				local decOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
				if decOk and type(decoded) == "table" then
					FeatureState.AutoLoadEnabled = (decoded.enabled == true)
					FeatureState.AutoLoadSlotName = sanitizeSlotName(decoded.slot or "default")
					return FeatureState.AutoLoadEnabled, FeatureState.AutoLoadSlotName
				end
			end
		end
		local mem = SharedEnv.HanxHubV4_AutoLoadSlot
		if type(mem) == "table" then
			FeatureState.AutoLoadEnabled = (mem.enabled == true)
			FeatureState.AutoLoadSlotName = sanitizeSlotName(mem.slot or "default")
		end
		return FeatureState.AutoLoadEnabled, FeatureState.AutoLoadSlotName
	end
end

local function httpRequestJson(url, payloadTable)
	local reqFn = (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (type(http) == "table" and type(http.request) == "function" and http.request)
		or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
	if not reqFn then return false, nil end
	local ok, res = pcall(function()
		return reqFn({
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode(payloadTable or {}),
		})
	end)
	if not ok or not res then return false, nil end
	if type(res.Body) ~= "string" then res = { Body = res.body } end
	if type(res.Body) ~= "string" then return false, nil end
	local decOk, decoded = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if decOk and type(decoded) == "table" then
		if type(decoded.data) == "table" then
			for k, v in pairs(decoded.data) do
				if decoded[k] == nil then decoded[k] = v end
			end
		end
		return true, decoded
	end
	local lower = string.lower(res.Body)
	if string.find(lower, "\"valid\":true", 1, true) or string.find(lower, "\"active\":true", 1, true) then
		return true, { valid = true }
	end
	return false, nil
end

local function supabaseRpc(fnName, bodyTable)
	local reqFn = (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (type(http) == "table" and type(http.request) == "function" and http.request)
		or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
	if not reqFn then return false, nil end
	local SUPABASE_URL = "https://ufirwkocznxrstcezbug.supabase.co"
	local SUPABASE_ANON = "sb_publishable_vaXrn6g08VoMLSLzZwl2SA_H4zOtT19"
	local ok, res = pcall(function()
		return reqFn({
			Url = SUPABASE_URL .. "/rest/v1/rpc/" .. fnName,
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json",
				["apikey"] = SUPABASE_ANON,
				["Authorization"] = "Bearer " .. SUPABASE_ANON,
			},
			Body = HttpService:JSONEncode(bodyTable or {}),
		})
	end)
	if not ok or not res then return false, nil end
	if type(res.Body) ~= "string" then res = { Body = res.body } end
	if type(res.Body) ~= "string" then return false, nil end
	local decOk, decoded = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if decOk and type(decoded) == "table" then return true, decoded end
	return false, nil
end

local function extractExpiryClock(data)
	if type(data) ~= "table" then return nil end
	if data.expired == true or string.lower(safeToString(data.status, "")) == "expired" then return -1 end
	local rem = tonumber(
		data.remainingSeconds or data.remaining_seconds or data.expiresIn
		or data.expires_in or data.secondsLeft or data.seconds_left
		or data.durationSeconds or data.duration_seconds
	)
	if rem then
		if rem <= 0 then return -1 end
		return os.clock() + rem
	end
	local exp = data.expiresAt or data.expires_at or data.expiredAt or data.expired_at
	if type(exp) == "string" then exp = tonumber(exp) or parseIsoToUnix(exp) end
	if type(exp) == "number" then
		if exp > 1e11 then
			local diffSec = (exp - (os.time() * 1000)) / 1000
			return diffSec > 0 and (os.clock() + diffSec) or -1
		elseif exp > 1e8 then
			local diffSec = exp - os.time()
			return diffSec > 0 and (os.clock() + diffSec) or -1
		elseif exp > 0 then
			return os.clock() + exp
		end
	end
	return nil
end

local function isPayloadVipSuccess(data)
	if type(data) ~= "table" then return false end
	if data.valid == true or data.active == true or data.success == true or data.vip == true then return true end
	local roleLower = string.lower(safeToString(data.role or data.plan or data.tier, ""))
	return roleLower == "vip" or roleLower == "premium"
end

--=====GUI LAYOUT & FLOATING DRAG FREE======----
local GUIRefs = {}
GUIRefs.ScreenGui = make("ScreenGui", {
	Name = "HANX_HUB_V4_MAIN",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	Enabled = false, -- baru ditampilkan setelah halaman pertama siap (anti freeze di HP kentang)
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, GUIParent)

GUIRefs.camera = workspace.CurrentCamera
GUIRefs.viewport = (GUIRefs.camera and GUIRefs.camera.ViewportSize) or Vector2.new(1280, 720)
GUIRefs.baseWidth, GUIRefs.baseHeight = 900, 470
GUIRefs.screenMargin = 10
GUIRefs.floatTopSafeMargin = 62

local function computeSafeScale(vp)
	local isCompact = math.min(vp.X, vp.Y) <= 560
	local maxCap = isCompact and 0.68 or 0.82
	local minFloor = 0.28
	local availW = math.max(240, vp.X - GUIRefs.screenMargin * 2)
	local availH = math.max(180, vp.Y - GUIRefs.screenMargin * 2)
	local mobileFactor = isCompact and 0.85 or 1.0
	return safeClamp(math.min((availW / GUIRefs.baseWidth) * mobileFactor, (availH / GUIRefs.baseHeight) * mobileFactor, maxCap), minFloor, maxCap)
end

-- Hanya teks yang diperbesar di layar HP. Panel diperlebar ke 1040x500 agar judul fitur tidak terpotong.
local FONT_BOOST = (math.min(GUIRefs.viewport.X, GUIRefs.viewport.Y) <= 560) and 1.25 or 1
local function fsz(px)
	return math.floor((px * FONT_BOOST) + 0.5)
end

GUIRefs.UIScale = make("UIScale", { Scale = computeSafeScale(GUIRefs.viewport) }, nil)

GUIRefs.Root = make("Frame", {
	Name = "Root",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(GUIRefs.baseWidth, GUIRefs.baseHeight),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, GUIRefs.ScreenGui)
GUIRefs.UIScale.Parent = GUIRefs.Root

local function lockRootInsideScreen()
	if not GUIRefs.Root or not GUIRefs.Root.Parent then return end
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local sc = math.max(GUIRefs.UIScale.Scale or 1, 0.05)

	local maxAllowedScale = safeClamp(
		math.min(math.max(120, vp.X - GUIRefs.screenMargin * 2) / GUIRefs.baseWidth, math.max(120, vp.Y - GUIRefs.screenMargin * 2) / GUIRefs.baseHeight),
		0.24, 1.0
	)
	if sc > maxAllowedScale then
		GUIRefs.UIScale.Scale = maxAllowedScale
		sc = maxAllowedScale
	end

	local scaledW = GUIRefs.Root.Size.X.Offset * sc
	local scaledH = GUIRefs.Root.Size.Y.Offset * sc

	if scaledW > vp.X - GUIRefs.screenMargin * 2 then
		local newW = math.max(360, (vp.X - GUIRefs.screenMargin * 2) / sc)
		GUIRefs.Root.Size = UDim2.fromOffset(newW, GUIRefs.Root.Size.Y.Offset)
		scaledW = GUIRefs.Root.Size.X.Offset * sc
	end
	if scaledH > vp.Y - GUIRefs.screenMargin * 2 then
		local newH = math.max(260, (vp.Y - GUIRefs.screenMargin * 2) / sc)
		GUIRefs.Root.Size = UDim2.fromOffset(GUIRefs.Root.Size.X.Offset, newH)
		scaledH = GUIRefs.Root.Size.Y.Offset * sc
	end

	local halfW = scaledW * 0.5
	local halfH = scaledH * 0.5
	local minCenterX = GUIRefs.screenMargin + halfW
	local maxCenterX = math.max(minCenterX, vp.X - GUIRefs.screenMargin - halfW)
	local minCenterY = GUIRefs.screenMargin + halfH
	local maxCenterY = math.max(minCenterY, vp.Y - GUIRefs.screenMargin - halfH)

	local rawCenterX = (vp.X * GUIRefs.Root.Position.X.Scale) + (GUIRefs.Root.Position.X.Offset * sc)
	local rawCenterY = (vp.Y * GUIRefs.Root.Position.Y.Scale) + (GUIRefs.Root.Position.Y.Offset * sc)

	local lockedCenterX = safeClamp(rawCenterX, minCenterX, maxCenterX)
	local lockedCenterY = safeClamp(rawCenterY, minCenterY, maxCenterY)

	GUIRefs.Root.Position = UDim2.new(
		0.5, math.floor(((lockedCenterX - vp.X * 0.5) / sc) + 0.5),
		0.5, math.floor(((lockedCenterY - vp.Y * 0.5) / sc) + 0.5)
	)
end

GUIRefs.FloatButton = nil
local function lockFloatInsideScreen()
	if not GUIRefs.FloatButton or not GUIRefs.FloatButton.Parent then return end
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local w = GUIRefs.FloatButton.AbsoluteSize.X > 0 and GUIRefs.FloatButton.AbsoluteSize.X or GUIRefs.FloatButton.Size.X.Offset
	local h = GUIRefs.FloatButton.AbsoluteSize.Y > 0 and GUIRefs.FloatButton.AbsoluteSize.Y or GUIRefs.FloatButton.Size.Y.Offset

	local minX = GUIRefs.screenMargin
	local maxX = math.max(minX, vp.X - GUIRefs.screenMargin - w)
	local minY = GUIRefs.floatTopSafeMargin
	local maxY = math.max(minY, vp.Y - GUIRefs.screenMargin - h)

	local curX = GUIRefs.FloatButton.Position.X.Offset
	local curY = GUIRefs.FloatButton.Position.Y.Offset

	local clampedX = safeClamp(curX, minX, maxX)
	local clampedY = safeClamp(curY, minY, maxY)

	GUIRefs.FloatButton.AnchorPoint = Vector2.new(0, 0)
	GUIRefs.FloatButton.Position = UDim2.fromOffset(math.floor(clampedX + 0.5), math.floor(clampedY + 0.5))
end

if GUIRefs.camera then
	trackConn(GUIRefs.camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		GUIRefs.UIScale.Scale = computeSafeScale(GUIRefs.camera.ViewportSize)
		lockRootInsideScreen()
		lockFloatInsideScreen()
	end))
end

GUIRefs.sidebarWidth = 190
GUIRefs.panelGap = 10
GUIRefs.panelRadius = 22

local function attachStaticRoundedBg(parentFrame, tintAlpha, radius)
	local r = radius or GUIRefs.panelRadius
	local bgClip = make("Frame", {
		Name = "HanxRoundedBgClip",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 0,
	}, parentFrame)
	corner(bgClip, r)

	local bgImg = make("ImageLabel", {
		Name = "HanxStaticBg",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		Image = HANX_ASSETS.bg_id,
		ImageColor3 = Color3.fromRGB(150, 130, 230),
		ImageTransparency = math.min(0.92, (HANX_ASSETS.bg_transparency or 0.5) + 0.28),
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 0,
	}, bgClip)
	corner(bgImg, r)

	local tint = make("Frame", {
		Name = "HanxStaticTint",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(11, 10, 22),
		BackgroundTransparency = tintAlpha or 0.62,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, bgClip)
	corner(tint, r)
end

local function createRoundedImage(parent, sizeOffset, posOffset, radius, imageId, scaleType, padInner)
	local holder = make("Frame", {
		Size = sizeOffset,
		Position = posOffset,
		BackgroundColor3 = Theme.Control,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	corner(holder, radius or 14)
	stroke(holder, Theme.Stroke, 1, 0.35)
	luxFill(holder, Color3.fromRGB(30, 30, 52), Color3.fromRGB(19, 19, 34))

	local p = padInner or 0
	local img = make("ImageLabel", {
		Size = UDim2.new(1, -p * 2, 1, -p * 2),
		Position = UDim2.fromOffset(p, p),
		BackgroundTransparency = 1,
		Image = imageId or "",
		ScaleType = scaleType or Enum.ScaleType.Crop,
	}, holder)
	corner(img, math.max(4, (radius or 14) - p))
	return holder, img
end

-- Logo badge: sama persis dengan kotaknya (Fit, isi penuh, digeser sedikit ke atas).
local function createLogoBadge(parent, sizeOffset, posOffset, radius, imageId)
	local holder = make("Frame", {
		Size = sizeOffset,
		Position = posOffset,
		BackgroundColor3 = Theme.Control,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	corner(holder, radius or 14)
	stroke(holder, Theme.Stroke, 1, 0.35)
	luxFill(holder, Color3.fromRGB(30, 30, 52), Color3.fromRGB(19, 19, 34))

	local img = make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -6, 1, -6),
		BackgroundTransparency = 1,
		Image = imageId or "",
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 2,
	}, holder)
	corner(img, math.max(4, (radius or 14) - 3))
	-- Kotak hitam di sekitar logo ikut kotak badge, jadi tidak terlihat "miring".
	img.ImageColor3 = Color3.new(1, 1, 1)
	return holder, img
end

-- ================= SIDEBAR KIRI =================
local Sidebar = make("Frame", {
	Name = "Sidebar",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(0, GUIRefs.sidebarWidth, 1, 0),
	BackgroundColor3 = Theme.Sidebar,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, GUIRefs.Root)
corner(Sidebar, GUIRefs.panelRadius)
luxFill(Sidebar, Color3.fromRGB(19, 18, 38), Color3.fromRGB(9, 9, 19))
GUIRefs.SidebarOutline = stroke(Sidebar, Theme.Stroke, 1.25, 0.32)
attachStaticRoundedBg(Sidebar, 0.9, GUIRefs.panelRadius)

GUIRefs.SidebarTop = make("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.new(1, -24, 0, 46),
	ZIndex = 3,
}, Sidebar)

	local topLogo = createLogoBadge(GUIRefs.SidebarTop, UDim2.fromOffset(38, 38), UDim2.fromOffset(0, 3), 12, HANX_ASSETS.logo_id)
	local topLogoStroke = Instance.new("UIStroke")
	topLogoStroke.Thickness = 1.4
	topLogoStroke.Transparency = 0.1
	topLogoStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	topLogoStroke.Color = Color3.fromRGB(138, 130, 186)
	topLogoStroke.Parent = topLogo
	local topLogoStrokeGrad = Instance.new("UIGradient")
	topLogoStrokeGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 84, 160)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 142, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(84, 104, 150)),
	})
	topLogoStrokeGrad.Rotation = 45
	topLogoStrokeGrad.Parent = topLogoStroke

GUIRefs.TitleLabel = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(46, 0),
	Size = UDim2.new(1, -46 - 6, 0, 17),
	Text = "HANX HUB",
	TextColor3 = WHITE,
	TextSize = fsz(14.5),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, GUIRefs.SidebarTop)
GUIRefs.TitleGradient = Instance.new("UIGradient")
GUIRefs.TitleGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(165, 178, 198)),
	ColorSequenceKeypoint.new(0.32, Color3.fromRGB(165, 178, 198)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.68, Color3.fromRGB(165, 178, 198)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 178, 198)),
})
GUIRefs.TitleGradient.Offset = Vector2.new(-0.6, 0)
GUIRefs.TitleGradient.Parent = GUIRefs.TitleLabel

	local heroUserName = SharedEnv.HanxHubV4_ProfileName
	if type(heroUserName) ~= "string" or heroUserName == "" then
		heroUserName = tostring(LocalPlayer.DisplayName or LocalPlayer.Name)
	end
	GUIRefs.SidebarUserLabel = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(46, 18),
		Size = UDim2.new(1, -46 - 6, 0, 12),
		Text = heroUserName,
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.5),
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, GUIRefs.SidebarTop)

	local verPill = make("Frame", {
		Position = UDim2.fromOffset(46, 32),
		Size = UDim2.fromOffset(28, 13),
		BackgroundColor3 = Color3.fromRGB(132, 124, 184),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
	}, GUIRefs.SidebarTop)
	corner(verPill, 99)
	make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "V4",
		TextColor3 = WHITE,
		TextSize = fsz(7.2),
		Font = Enum.Font.GothamBold,
	}, verPill)
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(78, 31),
		Size = UDim2.new(1, -78, 0, 14),
		Text = "PREMIUM SUITE",
		TextColor3 = Theme.Muted,
		TextSize = fsz(7.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, GUIRefs.SidebarTop)

GUIRefs.SearchBox = make("Frame", {
	Position = UDim2.fromOffset(12, 64),
	Size = UDim2.new(1, -24, 0, 32),
	BackgroundColor3 = Theme.Control,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
	ZIndex = 3,
}, Sidebar)
corner(GUIRefs.SearchBox, 11)
GUIRefs.SearchStroke = stroke(GUIRefs.SearchBox, Theme.Stroke, 1, 0.42)
addIcon(GUIRefs.SearchBox, "search", 13, WHITE, UDim2.fromOffset(10, 9.5))

GUIRefs.SearchInput = make("TextBox", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(28, 0),
	Size = UDim2.new(1, -34, 1, 0),
	ClearTextOnFocus = false,
	PlaceholderText = "Search features...",
	PlaceholderColor3 = Theme.Muted,
	Text = "",
	TextColor3 = WHITE,
	TextSize = fsz(10.5),
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
}, GUIRefs.SearchBox)

trackConn(GUIRefs.SearchInput.Focused:Connect(function()
	tween(GUIRefs.SearchBox, { BackgroundColor3 = Theme.Hover, BackgroundTransparency = 0.18 }, 0.16)
	tween(GUIRefs.SearchStroke, { Color = WHITE, Transparency = 0.25 }, 0.16)
end))
trackConn(GUIRefs.SearchInput.FocusLost:Connect(function()
	tween(GUIRefs.SearchBox, { BackgroundColor3 = Theme.Control, BackgroundTransparency = 0.3 }, 0.2)
	tween(GUIRefs.SearchStroke, { Color = Theme.Stroke, Transparency = 0.42 }, 0.2)
end))

GUIRefs.NavScroll = make("ScrollingFrame", {
	Name = "Navigation",
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(12, 114),
	Size = UDim2.new(1, -24, 1, -204),
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = Theme.Stroke,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
}, Sidebar)
pad(GUIRefs.NavScroll, 0, 0, 4, 4)
listLayout(GUIRefs.NavScroll, Enum.FillDirection.Vertical, 10)

GUIRefs.ProfileCard = make("Frame", {
	Name = "ProfileCard",
	Position = UDim2.new(0, 12, 1, -80),
	Size = UDim2.new(1, -24, 0, 68),
	BackgroundColor3 = Theme.Section,
	BackgroundTransparency = 0.28,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 3,
}, Sidebar)
corner(GUIRefs.ProfileCard, 15)
GUIRefs.ProfileStroke = stroke(GUIRefs.ProfileCard, Color3.fromRGB(92, 124, 158), 1.2, 0.25)
GUIRefs.ProfileGlowGrads = {}
GUIRefs.ProfileGlowBars = {}
;(function()
	-- Garis cahaya yang muter mengelilingi kartu profil
	local glowColor = Color3.fromRGB(104, 140, 172)
	local function addGlowBar(name, size, position, vertical, index)
		local bar = make("Frame", {
			Name = name,
			Size = size,
			Position = position,
			BackgroundColor3 = glowColor,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, GUIRefs.ProfileCard)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(glowColor)
		if vertical then g.Rotation = 90 end
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = bar
		GUIRefs.ProfileGlowGrads[index] = g
		GUIRefs.ProfileGlowBars[index] = bar
	end
	-- ujung tiap sisi masuk sedikit supaya tidak nembus sudut bulat kartu
	addGlowBar("GlowTop", UDim2.new(1, -16, 0, 2), UDim2.new(0, 8, 0, 0), false, 1)
	addGlowBar("GlowRight", UDim2.new(0, 2, 1, -16), UDim2.new(1, -2, 0, 8), true, 2)
	addGlowBar("GlowBottom", UDim2.new(1, -16, 0, 2), UDim2.new(0, 8, 1, -2), false, 3)
	addGlowBar("GlowLeft", UDim2.new(0, 2, 1, -16), UDim2.new(0, 0, 0, 8), true, 4)
	-- Ekor cahaya yang jalan terus mengelilingi kartu, nyambung dari sisi ke sisi
	GUIRefs.ProfileGlowUpdate = function(now, ringCol)
		local card = GUIRefs.ProfileCard
		if not card then return end
		local grads = GUIRefs.ProfileGlowGrads
		local bars = GUIRefs.ProfileGlowBars
		local bw = math.max(card.AbsoluteSize.X - 16, 1)
		local bh = math.max(card.AbsoluteSize.Y - 16, 1)
		local perim = 2 * (bw + bh)
		local trail = math.min(80, perim * 0.45)
		local head = (now * 90) % perim
		local starts = {0, bw, bw + bh, bw * 2 + bh}
		local lens = {bw, bh, bw, bh}
		for i = 1, 4 do
			local g = grads[i]
			local bar = bars[i]
			if g and bar then
				local b0, len = starts[i], lens[i]
				local b1 = b0 + len
				local pts = {{0, 1}, {1, 1}}
				for copy = 0, 1 do
					local hp = head + copy * perim
					local lo = math.max(b0, hp - trail)
					local hi = math.min(b1, hp)
					if hi > lo + 0.001 then
						local function toG(p)
							local q = (p - b0) / len
							if i > 2 then q = 1 - q end
							return math.clamp(q, 0, 1)
						end
						table.insert(pts, {toG(lo), math.clamp((hp - lo) / trail, 0, 1)})
						table.insert(pts, {toG(hi), math.clamp((hp - hi) / trail, 0, 1)})
					end
				end
				table.sort(pts, function(a, b) return a[1] < b[1] end)
				-- Rapatkan keypoint: mulai tepat di 0, berakhir tepat di 1.0, jarak minimal 0.004.
				local keys = {}
				for k = 1, #pts do
					local t = math.clamp(tonumber(pts[k][1]) or 0, 0, 1)
					local v = math.clamp(tonumber(pts[k][2]) or 1, 0, 1)
					local last = keys[#keys]
					if last and math.abs(t - last[1]) < 0.004 then
						if v < last[2] then last[2] = v end
					else
						keys[#keys + 1] = { t, v }
					end
				end
				if #keys == 0 or keys[1][1] > 0.004 then
					table.insert(keys, 1, { 0, 1 })
				else
					keys[1][1] = 0
				end
				local lastKey = keys[#keys]
				if 1 - lastKey[1] < 0.004 then
					lastKey[1] = 1
				else
					keys[#keys + 1] = { 1, 1 }
				end
				if #keys > 20 then
					local trimmed = {}
					for k = 1, 20 do trimmed[k] = { (k - 1) / 19, keys[k][2] } end
					trimmed[20][1] = 1
					keys = trimmed
				end
				if #keys < 2 then keys = { { 0, 1 }, { 1, 1 } } end
				local kp = {}
				for k = 1, #keys do
					kp[k] = NumberSequenceKeypoint.new(keys[k][1], keys[k][2])
				end
				pcall(function()
					g.Transparency = NumberSequence.new(kp)
				end)
				g.Color = ColorSequence.new(ringCol)
				bar.BackgroundColor3 = ringCol
			end
		end
	end
end)()

local _, AvatarImg = createRoundedImage(GUIRefs.ProfileCard, UDim2.fromOffset(34, 34), UDim2.fromOffset(9, 7), 11, HANX_ASSETS.logo_id, Enum.ScaleType.Crop, 0)
pcall(function()
	local image = Players:GetUserThumbnailAsync(
		LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100
	)
	if image then AvatarImg.Image = image end
end)

GUIRefs.GetProfileName = function()
	local saved = SharedEnv.HanxHubV4_ProfileName
	if type(saved) == "string" and saved ~= "" then return saved end
	return tostring(LocalPlayer.DisplayName or LocalPlayer.Name)
end

GUIRefs.ProfileName = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(49, 6),
	Size = UDim2.new(1, -72, 0, 15),
	Text = GUIRefs.GetProfileName(),
	TextColor3 = WHITE,
	TextSize = fsz(11),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, GUIRefs.ProfileCard)

GUIRefs.ProfileHandle = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(49, 21),
	Size = UDim2.new(1, -74, 0, 14),
	Text = "@" .. tostring(LocalPlayer.Name) .. " [FREE]",
	TextColor3 = Theme.Muted,
	TextSize = fsz(9),
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, GUIRefs.ProfileCard)

GUIRefs.ProfileMeta = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 46),
	Size = UDim2.new(1, -20, 0, 14),
	Text = "Time: 00:00 | VIP: --:--",
	TextColor3 = WHITE,
	TextSize = fsz(9),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, GUIRefs.ProfileCard)

GUIRefs.ProfileActionBtn = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -9, 0, 10),
	Size = UDim2.fromOffset(20, 20),
	Text = "",
}, GUIRefs.ProfileCard)
addIcon(GUIRefs.ProfileActionBtn, "square-pen", 12, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

trackConn(GUIRefs.ProfileActionBtn.MouseButton1Click:Connect(function()
	if GUIRefs.ProfileNamePopup and GUIRefs.ProfileNamePopup.Parent then
		GUIRefs.ProfileNamePopup:Destroy()
		GUIRefs.ProfileNamePopup = nil
		return
	end
	local popup = make("Frame", {
		Name = "ProfileNamePopup",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(320, 150),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 60,
	}, GUIRefs.Root)
	corner(popup, 14)
	stroke(popup, Theme.Stroke, 1.2, 0.2)
	GUIRefs.ProfileNamePopup = popup

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -32, 0, 20),
		Text = "Change Name",
		TextColor3 = WHITE,
		TextSize = fsz(12),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 61,
	}, popup)

	local box = make("TextBox", {
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(1, -32, 0, 34),
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.1,
		Text = GUIRefs.GetProfileName(),
		PlaceholderText = "Enter your name...",
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = WHITE,
		TextSize = fsz(11),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 61,
	}, popup)
	corner(box, 9)
	stroke(box, Theme.Stroke, 1, 0.35)

	local function closePopup()
		if popup and popup.Parent then popup:Destroy() end
		if GUIRefs.ProfileNamePopup == popup then GUIRefs.ProfileNamePopup = nil end
	end

	local function saveName()
		local clean = string.gsub(safeToString(box.Text, ""), "^%s*(.-)%s*$", "%1")
		clean = string.sub(clean, 1, 24)
		if clean ~= "" then
			SharedEnv.HanxHubV4_ProfileName = clean
			if GUIRefs.ProfileName then GUIRefs.ProfileName.Text = clean end
			if GUIRefs.SidebarUserLabel then GUIRefs.SidebarUserLabel.Text = clean end
		end
		closePopup()
	end

	local saveBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Accent,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 88),
		Size = UDim2.fromOffset(88, 28),
		Text = "Save",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
		ZIndex = 61,
	}, popup)
	corner(saveBtn, 9)

	local cancelBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Control,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -112, 0, 88),
		Size = UDim2.fromOffset(88, 28),
		Text = "Cancel",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
		ZIndex = 61,
	}, popup)
	corner(cancelBtn, 9)

	trackConn(saveBtn.MouseButton1Click:Connect(saveName))
	trackConn(cancelBtn.MouseButton1Click:Connect(closePopup))
	trackConn(box.FocusLost:Connect(function(enterPressed)
		if enterPressed then saveName() end
	end))
	task.defer(function()
		if box and box.Parent then pcall(function() box:CaptureFocus() end) end
	end)
end))

-- ================= PANEL KANAN =================
GUIRefs.Right = make("Frame", {
	Name = "RightContent",
	Position = UDim2.new(0, GUIRefs.sidebarWidth + GUIRefs.panelGap, 0, 0),
	Size = UDim2.new(1, -(GUIRefs.sidebarWidth + GUIRefs.panelGap), 1, 0),
	BackgroundColor3 = Theme.Panel,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, GUIRefs.Root)
corner(GUIRefs.Right, GUIRefs.panelRadius)
luxFill(GUIRefs.Right, Color3.fromRGB(20, 19, 40), Color3.fromRGB(10, 10, 20))
GUIRefs.RightOutline = stroke(GUIRefs.Right, Theme.Stroke, 1.25, 0.32)
attachStaticRoundedBg(GUIRefs.Right, 0.9, GUIRefs.panelRadius)

GUIRefs.PageHeader = make("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.new(1, -36, 0, 46),
	ZIndex = 3,
}, GUIRefs.Right)

GUIRefs.DragHeaderStrip = make("TextButton", {
	Name = "DragHeaderStrip",
	AutoButtonColor = false,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, -270, 1, 0),
	Text = "",
	ZIndex = 2,
}, GUIRefs.PageHeader)

GUIRefs.PageTitle = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 1),
	Size = UDim2.new(1, -270, 0, 21),
	Text = "Home",
	TextColor3 = WHITE,
	TextSize = fsz(16.5),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 3,
}, GUIRefs.PageHeader)

GUIRefs.PageSubTitle = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 23),
	Size = UDim2.new(1, -270, 0, 16),
	Text = "Script information, links & redeem key",
	TextColor3 = Theme.Muted,
	TextSize = fsz(10.5),
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 3,
}, GUIRefs.PageHeader)

GUIRefs.VipBadge = make("Frame", {
	Name = "VipBadge",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -116, 0.5, 0),
	Size = UDim2.fromOffset(106, 30),
	BackgroundColor3 = Theme.GoldSoft,
	BackgroundTransparency = 0.25,
	ClipsDescendants = true,
	ZIndex = 4,
}, GUIRefs.PageHeader)
corner(GUIRefs.VipBadge, 99)
GUIRefs.VipBadgeStroke = stroke(GUIRefs.VipBadge, Theme.Stroke, 1.1, 0.32)

GUIRefs.VipExpBar = make("Frame", {
	Name = "VipExpBar",
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = Theme.Accent,
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	ZIndex = 1,
}, GUIRefs.VipBadge)
corner(GUIRefs.VipExpBar, 99)

GUIRefs.VipBadgeIcon = addIcon(GUIRefs.VipBadge, "crown", 13, WHITE, UDim2.fromOffset(10, 8.5))
GUIRefs.VipBadgeIcon.ZIndex = 2

GUIRefs.VipBadgeLabel = make("TextLabel", {
	Position = UDim2.fromOffset(26, 0),
	Size = UDim2.new(1, -30, 1, 0),
	BackgroundTransparency = 1,
	Text = "FREE",
	TextColor3 = WHITE,
	TextSize = fsz(10.5),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 2,
}, GUIRefs.VipBadge)

GUIRefs.ExpandBtn = make("TextButton", {
	Name = "Expand",
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Control,
	BackgroundTransparency = 0.3,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -76, 0.5, 0),
	Size = UDim2.fromOffset(32, 32),
	Text = "",
	ZIndex = 4,
}, GUIRefs.PageHeader)
corner(GUIRefs.ExpandBtn, 11)
GUIRefs.ExpandStroke = stroke(GUIRefs.ExpandBtn, Theme.Stroke, 1, 0.4)
addIcon(GUIRefs.ExpandBtn, "plus", 14, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
addHover(GUIRefs.ExpandBtn, Theme.Control, Theme.Hover, GUIRefs.ExpandStroke, WHITE)

GUIRefs.Minimize = make("TextButton", {
	Name = "Minimize",
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Control,
	BackgroundTransparency = 0.3,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -39, 0.5, 0),
	Size = UDim2.fromOffset(32, 32),
	Text = "",
	ZIndex = 4,
}, GUIRefs.PageHeader)
corner(GUIRefs.Minimize, 11)
GUIRefs.MinStroke = stroke(GUIRefs.Minimize, Theme.Stroke, 1, 0.4)
addIcon(GUIRefs.Minimize, "minus", 14, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
addHover(GUIRefs.Minimize, Theme.Control, Theme.Hover, GUIRefs.MinStroke, WHITE)

GUIRefs.Close = make("TextButton", {
	Name = "Close",
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Control,
	BackgroundTransparency = 0.3,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, 0, 0.5, 0),
	Size = UDim2.fromOffset(32, 32),
	Text = "",
	ZIndex = 4,
}, GUIRefs.PageHeader)
corner(GUIRefs.Close, 11)
GUIRefs.CloseStroke = stroke(GUIRefs.Close, Theme.Stroke, 1, 0.4)
addIcon(GUIRefs.Close, "x", 14, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
addHover(GUIRefs.Close, Theme.Control, Theme.Hover, GUIRefs.CloseStroke, WHITE)

;(function()
-- ===== TOMBOL BAHASA (EN / ID) DI SAMPING LOGO VIP =====
GUIRefs.LangBtn = make("TextButton", {
	Name = "LangBtn",
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Control,
	BackgroundTransparency = 0.3,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -226, 0.5, 0),
	Size = UDim2.fromOffset(42, 32),
	Text = "EN",
	TextColor3 = WHITE,
	TextSize = fsz(10.5),
	Font = Enum.Font.GothamBold,
	ZIndex = 4,
}, GUIRefs.PageHeader)
corner(GUIRefs.LangBtn, 10)
GUIRefs.LangStroke = stroke(GUIRefs.LangBtn, Theme.Stroke, 1, 0.4)
addHover(GUIRefs.LangBtn, Theme.Control, Theme.Hover, GUIRefs.LangStroke, WHITE)

-- ===== TERJEMAHAN ID / EN =====
local LangState = { Code = "EN" }
local ID_DICT = {
	["Home"] = "Beranda", ["Visuals"] = "Visual", ["Misc"] = "Lainnya", ["Config"] = "Konfigurasi",
	["Script information, links & redeem key"] = "Info script, link & redeem key",
	["Combat & killer tracking tools"] = "Alat tempur & pelacak killer",
	["Save presets, multi load & auto load"] = "Simpan preset, multi load & auto load",
	["OBJECTS"] = "OBJEK", ["KILLER COMBAT"] = "TEMPUR KILLER", ["KILLER TRACKING"] = "PELACAK KILLER",
	["CONFIG PRESETS (SAVE & MULTI LOAD)"] = "PRESET CONFIG (SIMPAN & MULTI LOAD)",
	["AUTO LOAD & WINDOW"] = "AUTO LOAD & JENDELA",
	["SESSION & QUICK ACTIONS"] = "SESI & AKSI CEPAT", ["Feature Status"] = "Feature Status",
	["Highlight survivor"] = "Tandai survivor", ["Show name & distance tag"] = "Tampilkan nama & jarak",
	["Status + hook count"] = "Status + jumlah hook", ["Isi transparan, outline"] = "Isi transparan, outline",
	["Highlight generator"] = "Tandai generator", ["Highlight pallet"] = "Tandai pallet",
	["Highlight vault"] = "Tandai vault", ["Highlight SCP objects"] = "Tandai objek SCP",
	["Highlight bear trap"] = "Tandai bear trap",
	["Skip camera animation when joining map • VIP"] = "Lewati animasi kamera waktu masuk map • VIP",
	["Cincin ganda • anti fake • anti miss"] = "Ring ganda • anti fake • anti miss",
	["Save Config"] = "Simpan Config", ["Load Config"] = "Muat Config",
	["Reset Position"] = "Reset Posisi", ["Copy Link"] = "Salin Link", ["Copy User ID"] = "Salin User ID",
	["Redeem VIP Key"] = "Redeem Key VIP", ["Close HANX HUB?"] = "Tutup HANX HUB?",
	["All active features and GUI will be unloaded."] = "Semua fitur aktif & GUI akan ditutup.",
	["No, Keep"] = "Tidak, Tetap", ["Yes, Close"] = "Ya, Tutup",
	["Search features..."] = "Cari fitur...", ["Center GUI on screen"] = "Center GUI on screen",
	["Status & Hooks"] = "Status & Hook", ["Anti AFK"] = "Anti AFK", 
	["Extreme graphics low, FPS up • FREE"] = "Grafis turun ekstrem, FPS naik • FREE",
	["Loading..."] = "Memuat...", ["Loading"] = "Memuat",
	["THANK YOU FOR USING HANX HUB"] = "TERIMA KASIH SUDAH PAKAI HANX HUB",
	["Time: 00:00 | VIP: --:--"] = "Waktu: 00:00 | VIP: --:--",
	["FREE"] = "GRATIS", ["ROLE: FREE"] = "ROLE: GRATIS",
	["Copied"] = "Tersalin", ["ID Copied"] = "ID Tersalin",
	["LOCKED • EXP "] = "TERKUNCI • EXP ", ["EXPIRING IN "] = "HABIS DALAM ",
	["LOCKED • SAVED VIP"] = "TERKUNCI • VIP TERSIMPAN", ["LOCKED • REDEEMED"] = "TERKUNCI • TERPAKAI",
	["Verifying..."] = "Memeriksa...", ["Checking ID bind, EXP & usage..."] = "Cek ikatan ID, EXP & penggunaan...",
	["Survivor ESP"] = "ESP Survivor", ["Survivor Color"] = "Warna Survivor",
	["Killer ESP"] = "ESP Killer", ["Killer Color"] = "Warna Killer",
	["Name & Distance"] = "Nama & Jarak", ["Outline Only"] = "Outline Saja",
	["Player Max Distance"] = "Jarak Maks Player", ["Show Progress Gen"] = "Tampilkan Progress Gen",
	["Generator Color"] = "Warna Generator", ["Pallet Color"] = "Warna Pallet",
	["Vault Color"] = "Warna Vault", ["SCP Color"] = "Warna SCP",
	["Bear Trap Color"] = "Warna Bear Trap", ["Object Distance"] = "Jarak Objek",
	["Fill Transparency"] = "Transparansi Isi",
	["Silent Aim Butcher (Free)"] = "Silent Aim Butcher (Gratis)",
	["Chain Throw auto aim • aim dasar"] = "Chain Throw auto aim • bidik dasar",
	["Silent Veil (Free)"] = "Silent Veil (Gratis)",
	["Terkunci"] = "Terkunci", ["Mode: terdekat"] = "Mode: terdekat", ["Mode: otomatis"] = "Mode: otomatis",
	["Belum ada survivor"] = "Belum ada survivor", ["Lepas Kunci"] = "Lepas Kunci",
	["SURVIVOR DI SERVER"] = "SURVIVOR DI SERVER", ["Daftar target gagal dimuat"] = "Daftar target gagal dimuat",
	["Drop"] = "Drop", ["Target Marker"] = "Penanda Target", ["Target Line"] = "Garis Target",
	["Target Box"] = "Kotak Target", ["Zigzag Brutal"] = "Zigzag Brutal", ["FOV Circle"] = "Lingkaran FOV",
	["SHORTCUTS"] = "PINTASAN", ["PREMIUM SUITE"] = "PREMIUM SUITE",
	["Show Indicator"] = "Tampilkan Indikator", ["Auto Face"] = "Auto Hadap",
	["Only When Attacking"] = "Hanya Saat Menyerang", ["Range"] = "Distance",
	["Survivor Tracker"] = "Pelacak Survivor",
	["Prediction"] = "Prediksi", ["Pred Multiplier"] = "Pengali Prediksi", ["Speed"] = "Kecepatan",
	["Aim Height Offset"] = "Offset Tinggi Bidik",
	["Deteksi maximal + pulse glow + ring jarak + smooth face"] = "Deteksi maksimal + pulse glow + ring jarak + hadap halus",
	["Show Range Ring"] = "Tampilkan Ring Jarak", ["Face Smooth"] = "Halus Hadap",
	["Pulse Speed"] = "Kecepatan Pulse", ["Fullbright"] = "Terang Penuh",
	["Free Cursor"] = "Kursor Bebas", ["Camera DBD"] = "Kamera DBD",
	["Camera DBD V2"] = "Kamera DBD V2",
	["Auto Dodge Crouch"] = "Auto Dodge Crouch", ["Auto Dodge Spear"] = "Auto Dodge Spear",
	["Crouch Range"] = "Jarak Crouch", ["Crouch Hold"] = "Tahan Crouch",
	["Spear Step"] = "Geser Tombak", ["Spear Hold"] = "Tahan Geser",
	["Config Name"] = "Nama Slot Config",
	["Active slot: "] = "Slot aktif: ", ["Load active slot on start"] = "Slot auto load",
	["Show Floating Button V2"] = "Tampilkan Tombol Melayang V2",
	["Show Floating Button V1"] = "Tampilkan Tombol Melayang V1",
	["V1 Spam Speed"] = "Kecepatan Spam V1", ["V1 Intensity"] = "Intensitas V1",
	["Show FOV Circle"] = "Tampilkan Lingkaran FOV", ["Show Aim Laser"] = "Tampilkan Laser Bidik",
	["Face Killer"] = "Hadap Killer", ["Face Sensitivity"] = "Sensitivitas Hadap",
	["Aggressive Slider"] = "Slider Agresif", ["Show Ring"] = "Tampilkan Ring",
	["Mode Fast (No Anim)"] = "Mode Fast (Tanpa Animasi)",
	["Skill Speed"] = "Kecepatan Skill",
	["Max Lock Range"] = "Jarak Maks Lock", ["Ignore FOV (360° Omni)"] = "Abaikan FOV (360° Omni)",
	["Lead Scale"] = "Skala Lead", ["Line Smooth"] = "Halus Garis",
	["Bullet Speed"] = "Kecepatan Peluru", ["Ping Comp"] = "Kompensasi Ping",
	["Laser Only When Aim"] = "Laser Hanya Saat Bidik", ["Laser Length"] = "Panjang Laser",
	["Laser Thickness"] = "Ketebalan Laser", ["Target Box ESP"] = "Kotak Target ESP",
	["HIT! Floating Tag"] = "Tag Melayang HIT!",
	["Reach Extend"] = "Tambah Jangkauan", ["Ping Compensation"] = "Kompensasi Ping",
	["Show VIP Dual Ring"] = "Tampilkan Dual Ring VIP",
	["Killer Warning Icon"] = "Ikon Peringatan Killer",
	["High Ping Mode (100ms+)"] = "Mode Ping Tinggi (100ms+)",
	["Detect New Anim"] = "Deteksi Anim Baru", ["Aggressive Mode"] = "Mode Agresif",
	["Player, killer & object ESP"] = "ESP player, killer & objek",
	["Server setting, anti lag & anti AFK"] = "Setting server, anti lag & anti AFK",
	["Fast Rejoin"] = "Rejoin Cepat", ["Server Low"] = "Server Sepi",
	["VIP SAVED • EXP: "] = "VIP TERSIMPAN • EXP: ",
	["TIER"] = "TIER", ["AUTO LOAD"] = "AUTO LOAD", ["USER ID"] = "ID PENGGUNA",
	["Copy"] = "Salin",
	["THANK YOU FOR CHOOSING HANX HUB — ALL UNLOCKED"] = "TERIMA KASIH SUDAH PILIH HANX HUB — SEMUA TERBUKA",
	["THANK YOU FOR USING HANX HUB — FREE + VIP TIERS"] = "TERIMA KASIH SUDAH PAKAI HANX HUB — TIER FREE + VIP",
	["Change Name"] = "Ganti Nama", ["Save"] = "Simpan", ["Cancel"] = "Batal",
	["Enter your name..."] = "Masukkan nama...",
	["Feature Status"] = "Status Fitur", ["Release Lock"] = "Lepas Kunci",
	["SURVIVORS IN SERVER"] = "SURVIVOR DI SERVER", ["Killer + real-time distance"] = "Killer + jarak real-time",
	["Track survivors on the map"] = "Lacak survivor di map", ["Aim to Head"] = "Aim ke Kepala",
	["CLICK"] = "KLIK",
	["Distance"] = "Jarak", ["Right Side"] = "Sisi Kanan",
	["Skip Animation"] = "Skip Animasi", ["Skip camera animation when joining map • VIP"] = "Lewati animasi kamera saat masuk map • VIP",
	["Config Name"] = "Nama Config", ["Type a name, then Save or Load it."] = "Tulis nama, lalu Simpan atau Muat.",
	["Saved Slots (tap one to Load):"] = "Slot Tersimpan (ketuk untuk Muat):",
	["No saved slots yet. Tap Save Config first."] = "Belum ada slot. Tekan Simpan Config dulu.",
	["Load active slot on start"] = "Muat slot aktif saat script mulai",
	["PC: hold Shift • Mobile: auto sprint button • FREE"] = "PC: tahan Shift • HP: tombol sprint otomatis • FREE",
	["Strict anti fake hit • close range • no miss dagger"] = "Anti fake hit ketat • jarak dekat • no miss dagger",
	["Server settings, FPS booster & anti AFK"] = "Setting server, FPS booster & anti AFK",
	["SKILL CHECK TRAPS"] = "SKILL CHECK TRAPS", ["Auto Skill Check Trap"] = "Auto Skill Check Trap",
	["SKILL CHECK GENERATOR"] = "SKILL CHECK GENERATOR", ["Auto SkillCheck Generator"] = "Auto SkillCheck Generator",
	["Mode Legit"] = "Mode Legit", ["Check Speed"] = "Kecepatan Check",
	["AUTO PALLET"] = "AUTO PALLET", ["Auto Pallet"] = "Auto Pallet", ["Killer Distance"] = "Jarak Killer",
	["Low HP Priority"] = "Prioritas HP Rendah", ["DBD style shoulder camera • FREE"] = "Kamera bahu ala DBD • FREE",
	["Side"] = "Samping", ["Height"] = "Tinggi", ["Lean"] = "Miring", ["Camera Delay"] = "Delay Kamera",
	["Move Smooth"] = "Halus Jalan", ["Look Smooth"] = "Halus Lihat", ["Sensitivity"] = "Sensitivitas",
	["Min Pitch"] = "Pitch Bawah", ["Max Pitch"] = "Pitch Atas",
	["Max graphics, textures & shadows • VIP"] = "Grafis, tekstur & bayangan maksimal • VIP",
	["Camera Lock (Optional)"] = "Kamera Lock (Opsional)",
	["HD Mode"] = "Mode HD", ["Auto Load Config"] = "Auto Load Config",
	["Music"] = "Musik", ["Music Player"] = "Pemutar Musik", ["Volume"] = "Volume",
	["Auto Play"] = "Putar Otomatis", ["Auto Replay"] = "Ulangi Otomatis", ["Auto Next"] = "Lagu Berikutnya",
	["Search song..."] = "Cari lagu...", ["Off"] = "Mati", ["Paused"] = "Dijeda",
	["Now playing"] = "Sedang diputar", ["Song not found."] = "Lagu tidak ditemukan.",
	["Aim FOV"] = "FOV Bidik", ["Zig-Zag Dodge"] = "Hindar Zig-Zag", ["Auto Run"] = "Lari Otomatis",
	["Anti Slow Vault"] = "Anti Vault Lambat", ["No Fall Damage"] = "Tanpa Damage Jatuh",
	["Attack-only + anti fake hit + anti miss + Killer FOV"] = "Hanya saat serang + anti fake hit + anti miss + FOV Killer",
	["Parry Delay"] = "Delay Parry", ["Range Circle"] = "Lingkaran Jarak", ["Behind Survivor"] = "Di Belakang Survivor",
	["Killer FOV Trace Line"] = "Garis Trace FOV Killer", ["Killer Threat Scope"] = "Lingkup Ancaman Killer",
	["Trace Length"] = "Panjang Trace", ["Fast Vault"] = "Vault Cepat",
	["Mode Always Vault"] = "Mode Selalu Vault", ["Unlimited Vault"] = "Vault Tanpa Batas",
	["Mode Legit"] = "Mode Legit", ["Mode Instant"] = "Mode Instan",
	["ESP Generator"] = "ESP Generator", ["ESP Pallet"] = "ESP Pallet", ["ESP Vault"] = "ESP Vault",
	["ESP SCP"] = "ESP SCP", ["ESP Bear Trap"] = "ESP Bear Trap",
	["FPS Booster"] = "FPS Booster", ["Ping Booster"] = "Ping Booster", ["Moonwalk V1"] = "Moonwalk V1",
	["Fake Perks"] = "Fake Perks", ["Perk Cooldown"] = "Cooldown Perk",
	["KILLER TOOLS"] = "ALAT KILLER", ["Anti Blind"] = "Anti Blind", ["Anti Looping"] = "Anti Looping",
	["Wall Hit (nabrak)"] = "Tabrak Dinding (Wall Hit)",
	["Stunned by auto parry dagger"] = "Stun karena auto parry dagger",
	["Max Distance"] = "Jarak Maksimal", ["Camera Smoothness"] = "Kehalusan Kamera",
	["Aim Head"] = "Bidik Kepala", ["Hold to Lock"] = "Tahan untuk Lock", ["Target Zombie/SCP"] = "Target Zombie/SCP",
	["Smoothness"] = "Kehalusan", ["Killer Perks Info"] = "Info Perk Killer",
	["Quick Recovery"] = "Quick Recovery", ["Perfect Landing"] = "Perfect Landing", ["Adrenaline Rush"] = "Adrenaline Rush",
	["Moonwalk V2"] = "Moonwalk V2", ["TOF FOV Aim"] = "TOF FOV Aim", ["Twist of Fate • Skill Check"] = "Twist of Fate • Skill Check",
	["TOF VIP Omni-Aim"] = "TOF VIP Omni-Aim", ["Auto Dagger"] = "Auto Dagger",
	["Silent Aim Butcher (VIP)"] = "Silent Aim Butcher (VIP)", ["Silent Veil (VIP)"] = "Silent Veil (VIP)",
	["SILENT VEIL"] = "SILENT VEIL", ["REDEEM KEY"] = "REDEEM KEY", ["VIP"] = "VIP",
	["HIT!"] = "HIT!", ["FOV"] = "FOV", ["HANX HUB"] = "HANX HUB",
	["Tap to open"] = "Ketuk untuk buka",
	["PLAYLIST"] = "DAFTAR LAGU", ["NOW PLAYING"] = "SEDANG DIPUTAR",
	["PLAYING"] = "DIPUTAR", ["PAUSED"] = "DIJEDA", ["LOADING"] = "MEMUAT", ["SELECTED"] = "DIPILIH",
	["ASSET ID"] = "ASSET ID", ["Music"] = "Musik",
	["Search song or genre..."] = "Cari lagu atau genre...",
	["Song ID (numbers)"] = "ID lagu (angka)", ["Name (optional)"] = "Nama (opsional)",
	["Wrong ID. Enter song ID numbers only."] = "ID salah. Masukkan angka ID lagu saja.",
	["Song added. Paste another ID if you want."] = "Lagu ditambah. Tempel ID lain kalau mau.",
	["No songs yet. Tap + to add an ID."] = "Belum ada lagu. Tekan + untuk tambah ID.",
	["No songs match your search."] = "Tidak ada lagu yang cocok.",
	["Loading your toolkit"] = "Memuat toolkit kamu",
	["Preparing interface"] = "Menyiapkan antarmuka",
	["Ready!"] = "Siap!",
	["No songs yet"] = "Belum ada lagu",
	["Pick a song from trending or search"] = "Pilih lagu dari trending atau cari lagu",
	["Search title / artist..."] = "Cari judul / artis...",
	["Search songs via Deezer (official 30s preview). Tracks without a preview are hidden."] = "Cari lagu lewat Deezer (preview resmi 30 detik). Track tanpa preview resmi tidak ditampilkan.",
	["0 songs"] = "0 lagu",
	["CLEAR"] = "HAPUS",
	["TRENDING PLAYER"] = "PEMUTAR TRENDING",
	["TRENDING SOURCES"] = "SUMBER TRENDING",
	["SEARCH SONGS"] = "CARI LAGU",
	["PLAYER & TAG"] = "PEMAIN & TAG",
	["TRAP & RANGE"] = "JEBAKAN & JARAK",
	["Auto aim spear throw • only inside FOV circle • anti zigzag"] = "Bidik otomatis lempar tombak • hanya di lingkaran FOV • anti zigzag",
	["KILLER AIM & TRACKING"] = "BIDIK & TRACKING KILLER",
	["Full: prediction • range • speed • aim height"] = "Lengkap: prediksi • jarak • kecepatan • tinggi bidik",
	["Floating target lock • long range any direction • anti zigzag"] = "Target lock melayang • jarak jauh segala arah • anti zigzag",
	["KILLER PROTECT"] = "PROTEKSI KILLER",
	["Block flashlight blind (Blinded) • FREE"] = "Blok efek buta senter (Blinded) • FREE",
	["Lock all map windows so looping is blocked • FREE"] = "Kunci semua window map agar looping diblokir • FREE",
	["Detect stun animation & keep moving • FREE"] = "Deteksi animasi stun & tetap bisa gerak • FREE",
	["Lock camera to chosen target • tap target panel • FREE"] = "Kunci kamera ke target pilihan • pilih lewat panel target • FREE",
	["Auto lock nearest survivor when preparing M2 Hidden • FREE"] = "Auto lock survivor terdekat saat prepare M2 Hidden • FREE",
	["Show killer perks panel • FREE"] = "Tampilkan panel perk killer • FREE",
	["SERVER SETTING"] = "PENGATURAN SERVER",
	["PERFORMANCE & COMFORT"] = "PERFORMA & KENYAMANAN",
	["DISPLAY & CURSOR"] = "TAMPILAN & KURSOR",
	["CAMERA DBD"] = "KAMERA DBD",
	["Remove textures, leaves & colors • objects stay • FREE"] = "Hapus tekstur, daun & warna • objek tetap • FREE",
	["Stabilize ping, less lag spike • FREE"] = "Stabilkan ping, lebih sedikit lag spike • FREE",
	["Anti kick idle • FREE"] = "Anti kick saat diam • FREE",
	["Full bright, no fog & shadows • FREE"] = "Full bright, tanpa kabut & bayangan • FREE",
	["Free mouse cursor • Right Shift key • FREE"] = "Kursor mouse bebas • tombol Right Shift • FREE",
	["DBD style shoulder camera • FREE"] = "Kamera bahu gaya DBD • FREE",
	["Free 360° camera • dist, height, pitch, FOV • FREE"] = "Kamera 360° bebas • jarak, tinggi, pitch, FOV • FREE",
	["Camera Distance"] = "Jarak Kamera",
	["Only push camera away from player • FREE"] = "Hanya jauhi kamera dari player • FREE",
	["CONFIG NAME"] = "NAMA CONFIG",
	["SAVED SLOTS"] = "SLOT TERSIMPAN",
	["No saved slots yet. Tap Save first."] = "Belum ada slot. Tekan Save dulu.",
	["Copy UserId • FREE"] = "Salin UserId • FREE",
	["AIM TARGET"] = "TARGET BIDIK",
	["Lock: -"] = "Kunci: -",
	["No survivors."] = "Tidak ada survivor.",
	["ON"] = "NYALA",
	["OFF"] = "MATI",
	["INVISIBLE GHOST (VIP)"] = "GHOST INVISIBLE (VIP)",
	["Invisible Ghost (VIP)"] = "Ghost Invisible (VIP)",
	["Hide underground + clean ghost clone • VIP"] = "Sembunyi bawah tanah + ghost clone rapi • VIP",
	["MOVEMENT"] = "GERAKAN",
	["Moonwalk glitch V2 + floating button • FREE"] = "Glitch moonwalk V2 + tombol melayang • FREE",
	["Classic moonwalk (B key) • FREE"] = "Moonwalk klasik (tombol B) • FREE",
	["Learned timing • hitbox detect • VIP only"] = "Timing belajar • deteksi hitbox • khusus VIP",
	["Parry Range"] = "Jarak Parry",
	["Parry Timing"] = "Timing Parry",
	["Auto Range (Ping)"] = "Jarak Otomatis (Ping)",
	["Auto Timing (Ping)"] = "Timing Otomatis (Ping)",
	["Ring Visual"] = "Visual Cincin",
	["Hitbox Detect"] = "Deteksi Hitbox",
	["Safe"] = "Aman",
	["Balanced"] = "Seimbang",
	["Aggressive"] = "Agresif",
	["Auto parry when killer attacks • animation scanner"] = "Auto parry saat killer menyerang • pemindai animasi",
	["Target killer in FOV • FREE"] = "Bidik killer di FOV • FREE",
	["Auto Run (PC Only)"] = "Lari Otomatis (Khusus PC)",
	["PC only: hold LeftShift. Not for mobile — do not turn on on phone. • FREE"] = "Khusus PC: tahan LeftShift. Bukan untuk HP — jangan nyalakan di HP. • FREE",
	["AUTO DODGE CROUCH"] = "AUTO HINDAR JONGKOK",
	["Auto crouch when killer plays attack animation • FREE"] = "Jongkok otomatis saat killer memainkan animasi serang • FREE",
	["AUTO DODGE SPEAR"] = "AUTO HINDAR TOMBAK",
	["Auto side step when Veil spear aims at you • FREE"] = "Geser samping otomatis saat tombak Veil mengarah ke kamu • FREE",
	["ANTI SLOW VAULT"] = "ANTI VAULT LAMBAT",
	["Remove slow vault effect, vault is always fast • FREE"] = "Hapus efek vault lambat, vault selalu cepat • FREE",
	["NO FALL DAMAGE"] = "TANPA DAMAGE JATUH",
	["Block fall damage (health stays full) • FREE"] = "Blok damage jatuh (darah tetap penuh) • FREE",
	["Simulate perk effects (cooldown + speed buff) • FREE"] = "Simulasi efek perk (cooldown + buff speed) • FREE",
	["FAST VAULT"] = "VAULT CEPAT",
	["Fast • Always • Unlimited"] = "Cepat • Selalu • Tanpa Batas",
	["Auto escape bear trap skillchecks • FREE"] = "Auto lolos skillcheck bear trap • FREE",
	["Omni 360° + killer precision"] = "Omni 360° + presisi killer",
	["Asset ID music player & playlist"] = "Asset ID pemutar musik & daftar lagu",
	["Saves all features, sliders, colors & modes"] = "Menyimpan semua fitur, slider, warna & mode",
	["Drop instantly when killer enters pallet area • FREE"] = "Drop instan saat killer masuk area pallet • FREE",
}

local function langTranslate(text)
	if LangState.Code ~= "ID" then return text end
	local t = ID_DICT[text]
	if t then return t end
	-- Pola pesan dinamis (slot, VIP, dll)
	local s = text
	s = string.gsub(s, "^Saved slot '(.+)' %(file%)$", "Tersimpan slot '%1' (file)")
	s = string.gsub(s, "^Saved slot '(.+)' %(session%)$", "Tersimpan slot '%1' (sesi)")
	s = string.gsub(s, "^Loaded slot '(.+)'$", "Dimuat slot '%1'")
	s = string.gsub(s, "^Slot '(.+)' not found$", "Slot '%1' tidak ada")
	s = string.gsub(s, "^Auto Load ON • Slot '(.+)'$", "Auto Load NYALA • Slot '%1'")
	s = string.gsub(s, "^Auto Load OFF$", "Auto Load MATI")
	s = string.gsub(s, "^Active slot: (.+)$", "Slot aktif: %1")
	s = string.gsub(s, "^Active slot: (.-) • Auto Load: (ON)$", "Slot aktif: %1 • Auto Load: NYALA")
	s = string.gsub(s, "^Active slot: (.-) • Auto Load: (OFF)$", "Slot aktif: %1 • Auto Load: MATI")
	s = string.gsub(s, "^VIP SAVED • EXP: ", "VIP TERSIMPAN • EXP: ")
	s = string.gsub(s, "^EXPIRING IN ", "HABIS DALAM ")
	s = string.gsub(s, "^LOCKED • EXP ", "TERKUNCI • EXP ")
	s = string.gsub(s, "^LOCKED • SAVED VIP$", "TERKUNCI • VIP TERSIMPAN")
	s = string.gsub(s, "^LOCKED • REDEEMED$", "TERKUNCI • TERPAKAI")
	s = string.gsub(s, "^(%d+) songs$", "%1 lagu")
	s = string.gsub(s, "^(%d+) / (%d+) songs$", "%1 / %2 lagu")
	s = string.gsub(s, "^Time: (.-) | VIP: (.*)$", "Waktu: %1 | VIP: %2")
	return s
end
SharedEnv.HanxLangTranslate = langTranslate

local function langApplyLabel(inst)
	if not (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then return end
	local base = inst:GetAttribute("HanxBase")
	local shown = inst:GetAttribute("HanxShown")
	if base == nil or inst.Text ~= shown then
		base = inst.Text
		inst:SetAttribute("HanxBase", base)
	end
	local target = base
	if LangState.Code == "ID" then target = langTranslate(base) end
	if inst.Text ~= target then
		inst.Text = target
		inst:SetAttribute("HanxShown", target)
	end
end

local function langApplyAll()
	if not GUIRefs.Root then return end
	for _, d in ipairs(GUIRefs.Root:GetDescendants()) do
		pcall(langApplyLabel, d)
	end
end

GUIRefs.LangBtn.MouseButton1Click:Connect(function()
	LangState.Code = (LangState.Code == "ID") and "EN" or "ID"
	GUIRefs.LangBtn.Text = LangState.Code
	GUIRefs.LangBtn:SetAttribute("HanxBase", LangState.Code)
	GUIRefs.LangBtn:SetAttribute("HanxShown", LangState.Code)
	langApplyAll()
end)

task.defer(function()
	if not GUIRefs.Root then return end
	langApplyAll()
	GUIRefs.Root.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			task.defer(function() pcall(langApplyLabel, d) end)
		end
	end)
end)

end)()

GUIRefs.HeaderDivider = make("Frame", {
	BackgroundColor3 = Theme.Stroke,
	BackgroundTransparency = 0.55,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 18, 0, 60),
	Size = UDim2.new(1, -36, 0, 1),
	ZIndex = 3,
}, GUIRefs.Right)

GUIRefs.Columns = make("Frame", {
	Name = "Columns",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(18, 70),
	Size = UDim2.new(1, -36, 1, -114),
	ClipsDescendants = true,
	ZIndex = 3,
}, GUIRefs.Right)

local function nextOrder(parent)
	if not parent then return 0 end
	local n = (tonumber(parent:GetAttribute("HanxOrder")) or 0) + 1
	parent:SetAttribute("HanxOrder", n)
	return n
end

-- Penyimpanan sementara saat halaman membangun kartu. Kartu lalu dipindah ke layout halaman aktif.
local columnStore = make("Frame", {
	Name = "ColumnStore",
	BackgroundTransparency = 1,
	Visible = false,
	Size = UDim2.new(1, 0, 0, 0),
}, GUIRefs.Right)
GUIRefs.LeftColumn = make("Frame", { Name = "Column1", BackgroundTransparency = 1, Visible = false, Size = UDim2.new(1, 0, 0, 0) }, columnStore)
GUIRefs.RightColumn = make("Frame", { Name = "Column2", BackgroundTransparency = 1, Visible = false, Size = UDim2.new(1, 0, 0, 0) }, columnStore)

-- Layout dibuat ulang untuk tiap halaman. Tiap kolom punya area scroll sendiri.
local ActiveLayout = nil

local function newColumnScroll(name, position, fullWidth)
	local scroll = make("ScrollingFrame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = position,
		Size = fullWidth and UDim2.new(1, 0, 1, 0) or UDim2.new(0.5, -7, 1, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Stroke,
		ScrollBarImageTransparency = 0.1,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true,
		ZIndex = 3,
	}, GUIRefs.Columns)
	pad(scroll, fullWidth and 4 or 2, fullWidth and 12 or 10, 2, fullWidth and 18 or 14)
	listLayout(scroll, Enum.FillDirection.Vertical, fullWidth and 15 or 12)
	return scroll
end

local function setupPageLayout(pageName)
	local layout = { page = pageName, pairs = {}, conns = {}, rowCount = 0 }
	if pageName == "Home" then
		-- Home: dua kolom tetap, tanpa scroll halaman.
		layout.mode = "home"
		layout.left = make("Frame", {
			Name = "HomeColumnLeft",
			BackgroundTransparency = 1,
			Size = UDim2.new(0.5, -7, 1, 0),
		}, GUIRefs.Columns)
		layout.right = make("Frame", {
			Name = "HomeColumnRight",
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 7, 0, 0),
			Size = UDim2.new(0.5, -7, 1, 0),
		}, GUIRefs.Columns)
		listLayout(layout.left, Enum.FillDirection.Vertical, 12)
		listLayout(layout.right, Enum.FillDirection.Vertical, 12)
	elseif pageName == "Misc" then
		-- Misc: selalu dua kolom, baik di HP maupun PC.
		layout.mode = "grid"
		layout.leftScroll = newColumnScroll("MiscLeftScroll", UDim2.new(0, 0, 0, 0))
		layout.rightScroll = newColumnScroll("MiscRightScroll", UDim2.new(0.5, 7, 0, 0))
	elseif pageName == "Music" then
		-- Music: satu panggung penuh, tanpa scroll halaman.
		layout.mode = "stage"
		layout.stage = make("Frame", {
			Name = "MusicStage",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 1, 0),
		}, GUIRefs.Columns)
	else
		-- Halaman lain: dua kolom scroll terpisah, baris tetap berpasangan.
		layout.mode = "grid"
		layout.leftScroll = newColumnScroll("PageLeftScroll", UDim2.new(0, 0, 0, 0))
		layout.rightScroll = newColumnScroll("PageRightScroll", UDim2.new(0.5, 7, 0, 0))
	end
	ActiveLayout = layout
	return layout
end

local function syncLayoutRows(layout)
	-- [RAPIKAN] Tiap kolom mengalir sendiri (AutomaticSize.Y), jadi tidak ada ruang kosong
	-- yang tersisa akibat menyamakan tinggi baris kiri/kanan.
	if true then return end
	layout = layout or ActiveLayout
	if not layout or layout.mode ~= "grid" then return end
	local sc = 1
	pcall(function() sc = (GUIRefs.UIScale and GUIRefs.UIScale.Scale) or 1 end)
	if not sc or sc <= 0 then sc = 1 end
	for _, pair in ipairs(layout.pairs) do
		-- Baris terakhir tidak perlu disamakan tingginya; tiap kolom berakhir sesuai kartunya.
		if pair ~= layout.lastPair then
			local lc, rc = pair.leftCell, pair.rightCell
			if lc and rc and lc.Parent and rc.Parent then
				local h = math.ceil(math.max(lc.AbsoluteSize.Y, rc.AbsoluteSize.Y) / sc)
				if h > 0 and pair.height ~= h then
					pair.height = h
					pair.leftSlot.AutomaticSize = Enum.AutomaticSize.None
					pair.rightSlot.AutomaticSize = Enum.AutomaticSize.None
					pair.leftSlot.Size = UDim2.new(1, 0, 0, h)
					pair.rightSlot.Size = UDim2.new(1, 0, 0, h)
				end
			end
		end
	end
end

local function scheduleSyncLayout(layout)
	layout = layout or ActiveLayout
	if not layout or layout.mode ~= "grid" or layout.syncing then return end
	layout.syncing = true
	task.defer(function()
		layout.syncing = false
		if ActiveLayout == layout then pcall(syncLayoutRows, layout) end
	end)
end

-- Buat satu baris berpasangan: sel kiri masuk scroll kiri, sel kanan masuk scroll kanan.
-- Tinggi slot disamakan supaya kartu FREE/VIP tetap sejajar di awal, tapi scroll tetap terpisah.
local function addModuleRow(leftList, rightList)
	local layout = ActiveLayout
	if not layout or (layout.mode ~= "grid" and layout.mode ~= "single") then return nil end
	if layout.mode == "single" then
		local stream = layout.scroll
		local function pushList(list)
			layout.rowCount = layout.rowCount + 1
			local order = layout.rowCount
			local slot = make("Frame", {
				Name = "MRow_" .. tostring(order) .. "_S",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ClipsDescendants = false,
				LayoutOrder = order,
			}, stream)
			local cell = make("Frame", {
				Name = "MCell_S",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
			}, slot)
			listLayout(cell, Enum.FillDirection.Vertical, 12)
			if type(list) == "table" then
				local n = 0
				for _, obj in ipairs(list) do
					if obj and obj.Parent then
						n = n + 1
						obj.Parent = cell
						obj.LayoutOrder = n
					end
				end
			end
		end
		pushList(leftList)
		if type(rightList) == "table" and #rightList > 0 then pushList(rightList) end
		return nil
	end
	layout.rowCount = layout.rowCount + 1
	local order = layout.rowCount
	local function buildSlot(scroll, side, list)
		local slot = make("Frame", {
			Name = "MRow_" .. tostring(order) .. "_" .. side,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ClipsDescendants = false,
			LayoutOrder = order,
		}, scroll)
		local cell = make("Frame", {
			Name = "MCell_" .. side,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
		}, slot)
		listLayout(cell, Enum.FillDirection.Vertical, 12)
		if type(list) == "table" then
			local n = 0
			for _, obj in ipairs(list) do
				if obj and obj.Parent then
					n = n + 1
					obj.Parent = cell
					obj.LayoutOrder = n
				end
			end
		end
		return slot, cell
	end
	local leftSlot, leftCell = buildSlot(layout.leftScroll, "L", leftList)
	local rightSlot, rightCell = buildSlot(layout.rightScroll, "R", rightList)
	local pair = { leftSlot = leftSlot, rightSlot = rightSlot, leftCell = leftCell, rightCell = rightCell, height = 0 }
	table.insert(layout.pairs, pair)
	for _, cell in ipairs({ leftCell, rightCell }) do
		table.insert(layout.conns, cell:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			scheduleSyncLayout(layout)
		end))
	end
	scheduleSyncLayout(layout)
	return pair
end

local function finishPageLayout()
	local layout = ActiveLayout
	if not layout then return end
	if layout.mode == "grid" then
		layout.lastPair = layout.pairs[#layout.pairs]
		if layout.lastPair then
			local pair = layout.lastPair
			pair.height = 0
			pair.leftSlot.AutomaticSize = Enum.AutomaticSize.Y
			pair.rightSlot.AutomaticSize = Enum.AutomaticSize.Y
			pair.leftSlot.Size = UDim2.new(1, 0, 0, 0)
			pair.rightSlot.Size = UDim2.new(1, 0, 0, 0)
		end
		syncLayoutRows(layout)
		task.defer(function()
			if ActiveLayout == layout then pcall(syncLayoutRows, layout) end
		end)
	end
end

-- FOOTER 3 PILL SEJAJAR
GUIRefs.FooterBar = make("Frame", {
	Name = "FooterBar",
	Position = UDim2.new(0, 18, 1, -36),
	Size = UDim2.new(1, -36, 0, 26),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 3,
}, GUIRefs.Right)

GUIRefs.FpsPill = make("Frame", {
	Position = UDim2.new(0, 0, 0, 0),
	Size = UDim2.new(0.24, -5, 1, 0),
	BackgroundColor3 = Theme.Section,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, GUIRefs.FooterBar)
corner(GUIRefs.FpsPill, 99)
stroke(GUIRefs.FpsPill, Theme.Stroke, 1, 0.42)
addIcon(GUIRefs.FpsPill, "gauge", 12, WHITE, UDim2.fromOffset(10, 7))
GUIRefs.FpsLabel = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(26, 0),
	Size = UDim2.new(1, -30, 1, 0),
	Text = "FPS: 60",
	TextColor3 = WHITE,
	TextSize = fsz(10),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, GUIRefs.FpsPill)

GUIRefs.PingPill = make("Frame", {
	Position = UDim2.new(0.24, 2.5, 0, 0),
	Size = UDim2.new(0.32, -5, 1, 0),
	BackgroundColor3 = Theme.Section,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, GUIRefs.FooterBar)
corner(GUIRefs.PingPill, 99)
stroke(GUIRefs.PingPill, Theme.Stroke, 1, 0.42)
addIcon(GUIRefs.PingPill, "activity", 12, WHITE, UDim2.fromOffset(10, 7))
GUIRefs.PingLabel = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(26, 0),
	Size = UDim2.new(1, -30, 1, 0),
	Text = "PING: 0ms",
	TextColor3 = WHITE,
	TextSize = fsz(10),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, GUIRefs.PingPill)

GUIRefs.RolePill = make("Frame", {
	Name = "RolePill",
	Position = UDim2.new(0.56, 2.5, 0, 0),
	Size = UDim2.new(0.44, -2.5, 1, 0),
	BackgroundColor3 = Theme.GoldSoft,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, GUIRefs.FooterBar)
corner(GUIRefs.RolePill, 99)
GUIRefs.RolePillStroke = stroke(GUIRefs.RolePill, Theme.Stroke, 1, 0.38)

GUIRefs.RolePillIcon = addIcon(GUIRefs.RolePill, "crown", 12, WHITE, UDim2.fromOffset(10, 7))
GUIRefs.RoleLabel = make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(26, 0),
	Size = UDim2.new(1, -32, 1, 0),
	Text = "ROLE: FREE",
	TextColor3 = WHITE,
	TextSize = fsz(10),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, GUIRefs.RolePill)

local DynamicVipHooks = {}
local PageSyncHooks = {}

local function refreshToggleVisuals()
	for _, fn in ipairs(PageSyncHooks) do
		pcall(fn)
	end
end
SharedEnv.HanxRefreshToggleVisuals = refreshToggleVisuals
local animTick = 0
local lastVipHookState = nil

--=====BASE ESP & KILLER TRACKER VIP======----
local EspHighlights = {}
local TrackerBillboard = nil

local function isKillerPlayer(plr)
	if not plr or plr == LocalPlayer then return false end
	local team = plr.Team and string.lower(safeToString(plr.Team.Name, "")) or ""
	if string.find(team, "killer", 1, true) then return true end
	local ch = plr.Character
	return ch and safeFind(ch, "Lookscriptkiller", true) ~= nil
end

local function clearAllEsp()
	for plr, hl in pairs(EspHighlights) do
		if hl then pcall(function() hl:Destroy() end) end
		EspHighlights[plr] = nil
	end
end

local function refreshEsp()
	-- ESP lama (outline putih) dimatikan; ESP berwarna ada di halaman Visuals.
	clearAllEsp()
end

local function ensureTrackerGui()
	if TrackerBillboard and TrackerBillboard.Parent then return TrackerBillboard end
	local bb = Instance.new("BillboardGui")
	bb.Name = "HanxHubV4_TrackerGui"
	bb.Size = UDim2.fromOffset(170, 28)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.AlwaysOnTop = true
	bb.Parent = GUIParent

	local lbl = make("TextLabel", {
		Name = "Info",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.25,
		Text = "",
		TextColor3 = WHITE,
		TextSize = fsz(11),
		Font = Enum.Font.GothamBold,
	}, bb)
	corner(lbl, 8)
	stroke(lbl, Theme.Stroke, 1, 0.35)
	TrackerBillboard = bb
	return bb
end

local trackerLastAt = 0
trackConn(RunService.Heartbeat:Connect(function()
	if unloaded or not isTokenValid() then return end

	if next(EspHighlights) ~= nil then
		clearAllEsp()
	end

	-- [FIX LAG] Nama + jarak survivor terdekat cukup diperbarui 5x/dtk.
	local nowTracker = os.clock()
	if (nowTracker - trackerLastAt) < (FeatureState.SlowMode and 0.4 or 0.2) then return end
	trackerLastAt = nowTracker

	if isVipUnlocked() and FeatureState.Tracker then
		local myHrp = LocalPlayer.Character and safeFind(LocalPlayer.Character, "HumanoidRootPart", false)
		local nearestChar, nearestDist = nil, math.huge
		if myHrp then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character and not isKillerPlayer(plr) then
					local hrp = safeFind(plr.Character, "HumanoidRootPart", false)
					local hum = plr.Character:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 then
						local dist = (hrp.Position - myHrp.Position).Magnitude
						if dist < nearestDist then
							nearestDist = dist
							nearestChar = plr.Character
						end
					end
				end
			end
		end
		local bb = ensureTrackerGui()
		local targetHrp = nearestChar and safeFind(nearestChar, "HumanoidRootPart", false)
		if targetHrp then
			bb.Adornee = targetHrp
			bb.Enabled = true
			local lbl = safeFind(bb, "Info", false)
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = string.format("%s • %.0fm", safeToString(nearestChar.Name, "Survivor"), nearestDist)
			end
		else
			bb.Enabled = false
		end
	elseif TrackerBillboard then
		TrackerBillboard.Enabled = false
	end

end))

--=====ANTI AFK FREE======----
trackConn(LocalPlayer.Idled:Connect(function()
	if not FeatureState.AntiAFK or unloaded then return end
	pcall(function()
		local cam = workspace.CurrentCamera
		VirtualUser:CaptureController()
		if cam then VirtualUser:ClickButton2(Vector2.zero, cam.CFrame) end
	end)
end))

local function applyVipVisuals(isVip, expiringSoon, remainingSec)
	animTick += 1
	local pulse = (animTick % 2 == 0)

	State.RoleText = isVip and "VIP" or "FREE"
	State.RedeemLocked = (isVip == true)

	local ratio = 0
	if isVip and remainingSec and remainingSec > 0 then
		if State.TotalDuration and State.TotalDuration > 0 then
			ratio = safeClamp(remainingSec / State.TotalDuration, 0, 1)
		else
			ratio = 1
		end
	elseif isVip then
		ratio = 1
	end

	local modeKey = tostring(isVip) .. "_" .. tostring(expiringSoon)
	if lastVipHookState ~= modeKey then
		lastVipHookState = modeKey
		setIconGlyph(GUIRefs.VipBadgeIcon, "crown", 13, WHITE)
		setIconGlyph(GUIRefs.RolePillIcon, "crown", 12, WHITE)
	end

	GUIRefs.VipBadgeLabel.Text = expiringSoon
		and string.format("%.1fs", math.max(0, remainingSec or 0))
		or (isVip and "VIP" or "FREE")
	GUIRefs.VipBadgeLabel.TextColor3 = WHITE
	GUIRefs.VipBadgeStroke.Color = Theme.Stroke
	GUIRefs.VipBadgeStroke.Transparency = expiringSoon and 0.18 or 0.32
	GUIRefs.VipBadge.BackgroundColor3 = isVip and Theme.AccentDeep or Theme.Control
	GUIRefs.VipExpBar.BackgroundColor3 = Theme.Accent
	tween(GUIRefs.VipExpBar, { Size = isVip and UDim2.new(ratio, 0, 1, 0) or UDim2.new(0, 0, 1, 0) }, 0.16)

	GUIRefs.SidebarOutline.Color = Theme.Stroke
	GUIRefs.SidebarOutline.Transparency = 0.32
	GUIRefs.RightOutline.Color = Theme.Stroke
	GUIRefs.RightOutline.Transparency = 0.32
	GUIRefs.RolePillStroke.Color = Theme.Stroke
	GUIRefs.RolePillStroke.Transparency = 0.38

	GUIRefs.RoleLabel.Text = expiringSoon
		and string.format("ROLE: VIP (%.1fs)", math.max(0, remainingSec or 0))
		or ("ROLE: " .. State.RoleText)
	GUIRefs.RoleLabel.TextColor3 = WHITE
	GUIRefs.RolePill.BackgroundColor3 = isVip and Theme.AccentDeep or Theme.Control

	GUIRefs.ProfileHandle.Text = "@" .. tostring(LocalPlayer.Name) .. " [" .. State.RoleText .. "]"

	local elapsedStr = formatDuration(os.clock() - (State.StartedAt or os.clock()))
	local vipStr = "--:--"
	if isVip and remainingSec and remainingSec > 0 then
		vipStr = formatDuration(remainingSec)
	elseif isVip then
		vipStr = "ALL"
	end
	GUIRefs.ProfileMeta.Text = (SharedEnv.HanxLangTranslate or function(x) return x end)("Time: " .. elapsedStr .. " | VIP: " .. vipStr)
	GUIRefs.ProfileMeta.TextColor3 = WHITE

	for _, fn in ipairs(DynamicVipHooks) do
		pcall(fn, isVip, expiringSoon, remainingSec, pulse)
	end
end

local TOFDowngradeHooks = {}
local TOFCleanupHooks = {}

local function tickVipState()
	local isVip = State.IsVip == true
	local expiringSoon = false
	local remSec = nil

	if isVip and State.ExpiresAt then
		remSec = State.ExpiresAt - os.clock()
		if remSec <= 0 then
			if State.Key and State.Key ~= "" then
				SharedEnv.HanxHubV4_UsedKeys[State.Key] = true
			end
			clearSavedVip()
			State.IsVip = false
			State.ExpiresAt = nil
			State.TotalDuration = nil
			State.ExpiringSoon = false
			State.RedeemLocked = false
			State.StatusMsg = "Key expired — VIP unsaved, FREE active"
			FeatureState.KillerOutline = false
			FeatureState.Tracker = false
			FeatureState.TofVipEnable = false
			isVip = false
			remSec = nil
			refreshEsp()
			for _, fn in ipairs(TOFDowngradeHooks) do
				pcall(fn)
			end
			invokeCallback("Home / VipExpired", { key = State.Key })
		else
			saveActiveVip(State.Key, State.ExpiresAt, State.TotalDuration)
			if remSec < 5 then
				expiringSoon = true
			end
		end
	elseif isVip then
		saveActiveVip(State.Key, nil, nil)
	end

	State.ExpiringSoon = expiringSoon
	applyVipVisuals(isVip, expiringSoon, remSec)
end

-- ================= SECTION CARD & FEATURE ROW =================
local function pulseLockedCard(card, lockIcon)
	if not card or not card.Parent then return end
	local cStroke = card:FindFirstChildOfClass("UIStroke")
	if cStroke then tween(cStroke, { Color = WHITE, Transparency = 0.15 }, 0.08) end
	if lockIcon then tween(lockIcon, { ImageColor3 = WHITE }, 0.08) end
	tween(card, { Position = card.Position + UDim2.fromOffset(4, 0) }, 0.06)
	task.delay(0.06, function()
		if card and card.Parent then
			tween(card, { Position = card.Position - UDim2.fromOffset(8, 0) }, 0.06)
			task.delay(0.06, function()
				if card and card.Parent then
					tween(card, { Position = card.Position + UDim2.fromOffset(4, 0) }, 0.06)
				end
				if cStroke and cStroke.Parent then
					tween(cStroke, { Color = Theme.Stroke, Transparency = 0.44 }, 0.18)
				end
			end)
		end
	end)
end

local function sectionCard(parent, titleText, accent)
	local cleanTitle = safeToString(titleText, "SECTION")
	local outer = make("Frame", {
		Name = "Section_" .. string.gsub(cleanTitle, "%W", ""),
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(parent),
	}, parent)
	corner(outer, 20)
	luxFill(outer, Color3.fromRGB(28, 28, 56), Color3.fromRGB(17, 17, 36))
	local pageCol = accent or Color3.fromRGB(236, 234, 246)
	stroke(outer, Theme.StrokeSoft, 1, 0.35)
	pad(outer, 14, 14, 13, 14)
	listLayout(outer, Enum.FillDirection.Vertical, 10)

	local head = make("Frame", {
		Name = "SectionHead",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18),
		LayoutOrder = 0,
	}, outer)
	make("Frame", {
		Name = "AccentBar",
		BackgroundColor3 = pageCol,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 3),
		Size = UDim2.fromOffset(3, 12),
	}, head)
	corner(head:FindFirstChild("AccentBar"), 99)
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -10, 1, 0),
		Text = string.upper(cleanTitle),
		TextColor3 = pageCol,
		TextTransparency = 0.1,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, head)

	return outer
end

local function addFeatureRow(parentSection, opts)
	local titleText = safeToString(opts.Title, "Feature")
	local subText = safeToString(opts.Subtitle, "")
	local iconName = safeToString(opts.Icon, "layers")
	local key = opts.Key or titleText
	local vipRequired = (opts.Vip == true)
	local defaultOn = (opts.Default == true)
	local subControls = opts.Controls or {}

	local alwaysOn = (opts.AlwaysOn == true)
	local enabled = alwaysOn

	local card = make("Frame", {
		Name = "Row_" .. string.gsub(titleText, "%W", ""),
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(parentSection),
	}, parentSection)
	corner(card, 16)
	luxFill(card, Color3.fromRGB(30, 30, 52), Color3.fromRGB(20, 20, 36))
	local cStroke = stroke(card, Theme.StrokeSoft, 1, 0.4)
	local cardGlow = stroke(card, Theme.Accent, 1.4, 1)
	listLayout(card, Enum.FillDirection.Vertical, 0)

	local topRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 62),
		LayoutOrder = 1,
	}, card)
	trackConn(topRow.MouseEnter:Connect(function()
		pcall(function() tween(cardGlow, { Transparency = 0.45 }, 0.16) end)
	end))
	trackConn(topRow.MouseLeave:Connect(function()
		pcall(function() tween(cardGlow, { Transparency = 1 }, 0.22) end)
	end))

	local iconChip = make("Frame", {
		Name = "IconChip",
		BackgroundColor3 = vipRequired and Color3.fromRGB(58, 48, 104) or Theme.AccentDeep,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 16),
		Size = UDim2.fromOffset(32, 32),
	}, topRow)
	corner(iconChip, 11)
	stroke(iconChip, vipRequired and Theme.Stroke or Theme.Accent, 1, 0.6)
	addIcon(iconChip, vipRequired and "crown" or iconName, 16, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

	local rowTitle = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(54, 11),
		Size = UDim2.new(1, -160, 0, 18),
		Text = titleText,
		TextColor3 = WHITE,
		TextSize = fsz(12),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
	}, topRow)
	make("UITextSizeConstraint", { MaxTextSize = fsz(12), MinTextSize = 7 }, rowTitle)

	local rowSub = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(54, 32),
		Size = UDim2.new(1, -160, 0, 16),
		Text = subText,
		TextColor3 = Theme.Muted,
		TextSize = fsz(9.5),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
	}, topRow)
	make("UITextSizeConstraint", { MaxTextSize = fsz(9.5), MinTextSize = 7 }, rowSub)

	local expandBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.25,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -68, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		Text = "",
	}, topRow)
	corner(expandBtn, 10)
	local expStroke = stroke(expandBtn, Theme.Stroke, 1, 0.42)
	addIcon(expandBtn, "sliders-horizontal", 12, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	addHover(expandBtn, Theme.Section, Theme.Hover, expStroke, WHITE)

	local pillBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = vipRequired and Theme.GoldSoft or Theme.FreePillBg,
		BackgroundTransparency = 0.22,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(58, 30),
		Text = "",
	}, topRow)
	corner(pillBtn, 99)
	local pillScale = make("UIScale", { Scale = 1 }, pillBtn)
	trackConn(pillBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(pillScale, { Scale = 0.94 }, 0.06) end)
		end
	end))
	trackConn(pillBtn.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(pillScale, { Scale = 1 }, 0.16) end)
		end
	end))
	local pillStroke = stroke(pillBtn, Theme.Stroke, 1, 0.35)
	local pillGlow = stroke(pillBtn, Theme.Accent, 2, 1)

	-- Ukuran genap + posisi bulat: ikon 11px di tengah 28px berada di setengah piksel dan terlihat berkedut di HP.
	local pillIcon = addIcon(pillBtn, vipRequired and "lock" or "sparkles", 12, WHITE, UDim2.fromOffset(7, 9))
	local pillLabel = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -24, 1, 0),
		Text = vipRequired and "VIP" or "FREE",
		TextColor3 = WHITE,
		TextSize = fsz(9.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, pillBtn)

	local drawer = make("Frame", {
		Name = "SubDrawer",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ClipsDescendants = true,
		LayoutOrder = 2,
	}, card)
	pad(drawer, 10, 10, 2, 10)
	listLayout(drawer, Enum.FillDirection.Vertical, 7)

	local powerRow = make("Frame", {
		Name = "PowerRow",
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.12,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = 0,
	}, drawer)
	corner(powerRow, 11)
	pad(powerRow, 10, 10, 0, 0)
	stroke(powerRow, Theme.Stroke, 1, 0.45)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -72, 1, 0),
		Text = "Feature Status",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, powerRow)

	local powerBtn = make("TextButton", {
		Name = "OnOffButton",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Off,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(48, 26),
		Text = "",
		TextColor3 = Theme.Muted,
		TextSize = fsz(10),
		Font = Enum.Font.GothamBold,
	}, powerRow)
	corner(powerBtn, 99)
	local powerScale = make("UIScale", { Scale = 1 }, powerBtn)
	trackConn(powerBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(powerScale, { Scale = 0.93 }, 0.06) end)
		end
	end))
	trackConn(powerBtn.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(powerScale, { Scale = 1 }, 0.16) end)
		end
	end))
	local powerStroke = stroke(powerBtn, Theme.Stroke, 1, 0.4)
	local powerGlow = stroke(powerBtn, Theme.Accent, 2, 1)
	if alwaysOn then powerRow.Visible = false end
	local powerKnob = make("Frame", {
		BackgroundColor3 = WHITE,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
	}, powerBtn)
	corner(powerKnob, 99)

	local function canUse()
		return (not vipRequired) or (State.IsVip == true)
	end

	local lastVisualKey = nil
	local function refreshStateVisual()
		local unlocked = canUse()
		-- Kalau status tidak berubah, jangan tween/ubah ikon lagi (biar tidak berkedip).
		local visKey = tostring(unlocked) .. "|" .. tostring(enabled)
		if lastVisualKey == visKey then return end
		lastVisualKey = visKey
		if vipRequired then
			cStroke.Color = Theme.Stroke
			cStroke.Transparency = unlocked and 0.34 or 0.48
							if unlocked then
					setIconGlyph(pillIcon, enabled and "check" or "crown", 12, WHITE)
					pillLabel.Text = enabled and "ON" or "VIP"
				pillLabel.TextColor3 = WHITE
				pillStroke.Color = WHITE
				tween(pillBtn, { BackgroundColor3 = enabled and Theme.Accent or Theme.GoldSoft }, 0.18)
							else
					setIconGlyph(pillIcon, "lock", 12, WHITE)
					pillLabel.Text = "VIP"
				pillLabel.TextColor3 = WHITE
				pillStroke.Color = Theme.Stroke
				tween(pillBtn, { BackgroundColor3 = Theme.GoldSoft }, 0.18)
				if enabled then
					enabled = false
					invokeCallback(key, false)
				end
			end
		else
			cStroke.Color = Theme.Stroke
			cStroke.Transparency = 0.44
			setIconGlyph(pillIcon, enabled and "check" or "sparkles", 12, WHITE)
			pillLabel.Text = enabled and "ON" or "FREE"
			pillLabel.TextColor3 = WHITE
			pillStroke.Color = Theme.Stroke
			tween(pillBtn, { BackgroundColor3 = enabled and Theme.AccentDeep or Theme.FreePillBg }, 0.18)
		end

		pillGlow.Transparency = (enabled and unlocked) and 0.5 or 1
		if enabled and unlocked then
			tween(powerBtn, { BackgroundColor3 = Theme.Accent }, 0.14)
			tween(powerKnob, { Position = UDim2.new(1, -22, 0.5, 0) }, 0.14)
			powerStroke.Color = WHITE
			powerStroke.Transparency = 0.55
			powerGlow.Transparency = 0.45
		else
			tween(powerBtn, { BackgroundColor3 = Theme.Off }, 0.14)
			tween(powerKnob, { Position = UDim2.new(0, 4, 0.5, 0) }, 0.14)
			powerStroke.Color = Theme.Stroke
			powerStroke.Transparency = 0.4
			powerGlow.Transparency = 1
		end
	end

	table.insert(DynamicVipHooks, refreshStateVisual)
	refreshStateVisual()

	local function setEnabled(v, silent)
		if alwaysOn then v = true end
		if not canUse() then
			if not silent then pulseLockedCard(card, pillIcon) end
			enabled = false
			refreshStateVisual()
			return
		end
		enabled = (v == true)
		refreshStateVisual()
		if type(opts.OnToggle) == "function" then
			pcall(opts.OnToggle, enabled)
		end
		if not silent then invokeCallback(key, enabled) end
	end

	if opts.SyncKey or opts.GetState then
		table.insert(PageSyncHooks, function()
			local curVal = opts.GetState and opts.GetState()
			if type(curVal) == "boolean" then
				enabled = curVal and canUse()
				refreshStateVisual()
			end
		end)
	end

	trackConn(pillBtn.MouseButton1Click:Connect(function()
		setEnabled(not enabled, false)
	end))

	trackConn(powerBtn.MouseButton1Click:Connect(function()
		setEnabled(not enabled, false)
	end))

	local drawerOpen = false
	trackConn(expandBtn.MouseButton1Click:Connect(function()
		if not canUse() then
			pulseLockedCard(card, pillIcon)
			return
		end
		drawerOpen = not drawerOpen
		drawer.Visible = drawerOpen
		if drawerOpen then
			tween(card, { BackgroundColor3 = Theme.Hover, BackgroundTransparency = 0.05 }, 0.18)
		else
			tween(card, { BackgroundColor3 = Theme.Control, BackgroundTransparency = 0.06 }, 0.18)
		end
	end))

	local toggleRefreshers = {}
	table.insert(PageSyncHooks, function()
		for _, fn in ipairs(toggleRefreshers) do pcall(fn) end
	end)

	for idx, ctrl in ipairs(subControls) do
		if ctrl.Type == "toggle" then
			local subRow = make("Frame", {
				BackgroundColor3 = Theme.Section,
				BackgroundTransparency = 0.12,
				Size = UDim2.new(1, 0, 0, 32),
				LayoutOrder = idx,
			}, drawer)
			corner(subRow, 10)
			pad(subRow, 10, 10, 0, 0)
			stroke(subRow, Theme.Stroke, 1, 0.45)

			make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -54, 1, 0),
				Text = safeToString(ctrl.Label, "Option"),
				TextColor3 = WHITE,
				TextSize = fsz(10.5),
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, subRow)

			local st = (ctrl.GetState and ctrl.GetState()) or (ctrl.Default == true)
			local tBtn = make("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = st and Theme.Accent or Theme.Off,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(46, 22),
				Text = "",
			}, subRow)
			corner(tBtn, 99)
			local tGlow = stroke(tBtn, Theme.Accent, 1.5, st and 0.4 or 1)

			local knob = make("Frame", {
				BackgroundColor3 = WHITE,
				Position = st and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(16, 16),
			}, tBtn)
			corner(knob, 99)

			local function drawToggle()
				tween(tBtn, { BackgroundColor3 = st and Theme.Accent or Theme.Off }, 0.14)
				tween(knob, { Position = st and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 0.14)
				tGlow.Transparency = st and 0.4 or 1
			end

			-- [UX FIX] satu kartu hanya boleh satu mode ON: setelah klik, semua toggle
			-- di kartu ini baca ulang state aslinya.
			table.insert(toggleRefreshers, function()
				local now = ctrl.GetState and ctrl.GetState()
				if type(now) == "boolean" and now ~= st then
					st = now
					drawToggle()
				end
			end)

			trackConn(tBtn.MouseButton1Click:Connect(function()
				if not canUse() then
					pulseLockedCard(card, pillIcon)
					return
				end
				st = not st
				drawToggle()
				invokeCallback(ctrl.Key, st)
				for _, refresh in ipairs(toggleRefreshers) do
					pcall(refresh)
				end
			end))
		elseif ctrl.Type == "slider" then
			local minV = tonumber(ctrl.Min) or 0
			local maxV = tonumber(ctrl.Max) or 100
			if minV > maxV then minV, maxV = maxV, minV end
			if maxV <= minV then maxV = minV + 1 end
			local initVal = (ctrl.GetState and ctrl.GetState()) or ctrl.Default or minV
			local curV = safeClamp(tonumber(initVal) or minV, minV, maxV)

			local sRow = make("Frame", {
				BackgroundColor3 = Theme.Section,
				BackgroundTransparency = 0.12,
				Size = UDim2.new(1, 0, 0, 44),
				LayoutOrder = idx,
			}, drawer)
			corner(sRow, 10)
			pad(sRow, 10, 10, 6, 6)
			stroke(sRow, Theme.Stroke, 1, 0.45)

			make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(0.65, 0, 0, 15),
				Text = safeToString(ctrl.Label, "Slider"),
				TextColor3 = WHITE,
				TextSize = fsz(10.5),
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, sRow)

			local vLbl = make("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = ctrl.StepButtons and UDim2.new(1, -62, 0, 0) or UDim2.new(1, 0, 0, 0),
				Size = ctrl.StepButtons and UDim2.new(0.5, 0, 0, 15) or UDim2.new(0.35, 0, 0, 15),
				Text = tostring(curV) .. safeToString(ctrl.Suffix, ""),
				TextColor3 = WHITE,
				TextSize = fsz(10),
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, sRow)

			local bar = make("TextButton", {
				AutoButtonColor = false,
				Text = "",
				BackgroundColor3 = Theme.Off,
				BackgroundTransparency = 0.22,
				Position = UDim2.fromOffset(0, 21),
				Size = UDim2.new(1, 0, 0, 8),
			}, sRow)
			corner(bar, 99)

			local ratio = safeClamp((curV - minV) / (maxV - minV), 0, 1)
			local fill = make("Frame", {
				BackgroundColor3 = Color3.fromRGB(128, 116, 190),
				Size = UDim2.new(ratio, 0, 1, 0),
				BorderSizePixel = 0,
			}, bar)
			corner(fill, 99)
			local fillGrad = Instance.new("UIGradient")
			fillGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(96, 84, 170)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(156, 138, 202)),
			})
			fillGrad.Parent = fill

			-- Pegangan bulat: slider hanya berubah kalau pegangan ini digeser (tidak gampang kepencet).
			local knobHit = make("TextButton", {
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Text = "",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(ratio, 0, 0.5, 0),
				Size = UDim2.fromOffset(36, 36),
				ZIndex = 3,
			}, bar)
			local knob = make("Frame", {
				BackgroundColor3 = WHITE,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				BorderSizePixel = 0,
				ZIndex = 4,
			}, knobHit)
			corner(knob, 99)
			local knobRing = stroke(knob, Color3.fromRGB(128, 116, 190), 2, 0.1)

			local dragging, grabOffset = false, 0
			local function applySliderVisual(r, animate)
				r = safeClamp(r, 0, 1)
				knobHit.Position = UDim2.new(r, 0, 0.5, 0)
				if animate then
					tween(fill, { Size = UDim2.new(r, 0, 1, 0) }, 0.08)
				else
					fill.Size = UDim2.new(r, 0, 1, 0)
				end
			end
			local function setCurVal(newVal)
				curV = safeClamp(newVal, minV, maxV)
				local r = safeClamp((curV - minV) / (maxV - minV), 0, 1)
				applySliderVisual(r, true)
				vLbl.Text = tostring(curV) .. safeToString(ctrl.Suffix, "")
				invokeCallback(ctrl.Key, curV)
			end
			-- Sinkronkan slider waktu load/auto load config (tanpa memanggil callback).
			table.insert(PageSyncHooks, function()
				local now = ctrl.GetState and ctrl.GetState()
				if now == nil then return end
				local nv = safeClamp(tonumber(now) or curV, minV, maxV)
				if nv ~= curV then
					curV = nv
					local r = safeClamp((curV - minV) / (maxV - minV), 0, 1)
					applySliderVisual(r, true)
					vLbl.Text = tostring(curV) .. safeToString(ctrl.Suffix, "")
				end
			end)
			local function valueFromX(x)
				local a = safeClamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
				local decMult = 10 ^ (tonumber(ctrl.Decimals) or 0)
				setCurVal(math.floor((minV + (maxV - minV) * a) * decMult + 0.5) / decMult)
			end

			-- [TOMBOL -/+] buat HP: ketuk untuk kurang/tambah, tidak perlu geser bar kecil.
			if ctrl.StepButtons then
				local step = tonumber(ctrl.Step) or 5
				local function mkStepBtn(txt, dx, delta)
					local b = make("TextButton", {
						AutoButtonColor = false,
						Text = txt,
						TextColor3 = WHITE,
						TextSize = fsz(14),
						Font = Enum.Font.GothamBold,
						BackgroundColor3 = Theme.Control,
						BackgroundTransparency = 0.15,
						Position = UDim2.new(1, dx, 0, -2),
						Size = UDim2.fromOffset(27, 20),
					}, sRow)
					corner(b, 7)
					stroke(b, Theme.Stroke, 1, 0.35)
					trackConn(b.Activated:Connect(function()
						if not canUse() then pulseLockedCard(card, pillIcon); return end
						setCurVal(curV + delta)
					end))
					return b
				end
				mkStepBtn("-", -58, -step)
				mkStepBtn("+", -29, step)
			end

			trackConn(knobHit.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					if not canUse() then pulseLockedCard(card, pillIcon); return end
					dragging = true
					local knobX = bar.AbsolutePosition.X + bar.AbsoluteSize.X * safeClamp((curV - minV) / (maxV - minV), 0, 1)
					grabOffset = inp.Position.X - knobX
					knobRing.Transparency = 0
					pcall(function() tween(knob, { Size = UDim2.fromOffset(20, 20) }, 0.1) end)
				end
			end))
			trackConn(UserInputService.InputChanged:Connect(function(inp)
				if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
					valueFromX(inp.Position.X - grabOffset)
				end
			end))
			trackConn(UserInputService.InputEnded:Connect(function(inp)
				if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
					dragging = false
					knobRing.Transparency = 0.1
					pcall(function() tween(knob, { Size = UDim2.fromOffset(16, 16) }, 0.12) end)
				end
			end))
		elseif ctrl.Type == "choice" then
			local options = ctrl.Options or {}
			local curVal = (ctrl.GetState and ctrl.GetState()) or ctrl.Default
			local cRow = make("Frame", {
				BackgroundColor3 = Theme.Section,
				BackgroundTransparency = 0.12,
				Size = UDim2.new(1, 0, 0, 32),
				LayoutOrder = idx,
			}, drawer)
			corner(cRow, 10)
			pad(cRow, 10, 10, 0, 0)
			stroke(cRow, Theme.Stroke, 1, 0.45)
			make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -124, 1, 0),
				Text = safeToString(ctrl.Label, "Option"),
				TextColor3 = WHITE,
				TextSize = fsz(10.5),
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, cRow)
			local holder = make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(math.max(#options, 1) * 58, 22),
			}, cRow)
			local choiceBtns = {}
			local function drawChoice()
				for i, b in ipairs(choiceBtns) do
					local sel = options[i].Value == curVal
					b.BackgroundColor3 = sel and Theme.Accent or Theme.Off
					b.TextColor3 = sel and WHITE or Color3.fromRGB(190, 195, 210)
				end
			end
			for i, opt in ipairs(options) do
				local b = make("TextButton", {
					AutoButtonColor = false,
					BackgroundColor3 = Theme.Off,
					Position = UDim2.fromOffset((i - 1) * 58, 0),
					Size = UDim2.fromOffset(54, 22),
					Text = safeToString(opt.Label, tostring(opt.Value)),
					TextColor3 = Color3.fromRGB(190, 195, 210),
					TextSize = fsz(9.5),
					Font = Enum.Font.GothamSemibold,
				}, holder)
				corner(b, 99)
				choiceBtns[i] = b
				trackConn(b.MouseButton1Click:Connect(function()
					if not canUse() then
						pulseLockedCard(card, pillIcon)
						return
					end
					curVal = opt.Value
					drawChoice()
					invokeCallback(ctrl.Key, opt.Value)
					for _, refresh in ipairs(toggleRefreshers) do
						pcall(refresh)
					end
				end))
			end
			drawChoice()
			table.insert(toggleRefreshers, function()
				local now = ctrl.GetState and ctrl.GetState()
				if now ~= nil and now ~= curVal then
					curVal = now
					drawChoice()
				end
			end)
		elseif ctrl.Type == "color" then
			local presets = ctrl.Presets or {
				Color3.fromRGB(36, 160, 255),
				Color3.fromRGB(130, 228, 255),
				Color3.fromRGB(255, 255, 255),
				Color3.fromRGB(255, 80, 80),
				Color3.fromRGB(255, 210, 80),
				Color3.fromRGB(90, 255, 170),
				Color3.fromRGB(180, 120, 255),
				Color3.fromRGB(255, 120, 210),
			}
			local curCol = (ctrl.GetState and ctrl.GetState()) or ctrl.Default or presets[1]
			if typeof(curCol) ~= "Color3" then curCol = ctrl.Default or presets[1] end
			local cRow = make("Frame", {
				BackgroundColor3 = Theme.Section,
				BackgroundTransparency = 0.12,
				Size = UDim2.new(1, 0, 0, 58),
				LayoutOrder = idx,
			}, drawer)
			corner(cRow, 10)
			pad(cRow, 10, 10, 6, 6)
			stroke(cRow, Theme.Stroke, 1, 0.45)
			make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(0.6, 0, 0, 15),
				Text = safeToString(ctrl.Label, "Color"),
				TextColor3 = WHITE,
				TextSize = fsz(10.5),
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, cRow)
			local cPrev = make("Frame", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 1),
				Size = UDim2.fromOffset(16, 16),
				BackgroundColor3 = curCol,
			}, cRow)
			corner(cPrev, 99)
			stroke(cPrev, WHITE, 1, 0.4)
			local swatchRow = make("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 0, 0, 22),
				Size = UDim2.new(1, 0, 0, 22),
			}, cRow)
			listLayout(swatchRow, Enum.FillDirection.Horizontal, 6)
			local swatches = {}
			local function drawColor()
				cPrev.BackgroundColor3 = curCol
				for _, sw in ipairs(swatches) do
					local active = sw.col == curCol
					sw.stroke.Color = active and WHITE or Theme.Stroke
					sw.stroke.Transparency = active and 0.05 or 0.5
				end
			end
			for _, pc in ipairs(presets) do
				local sw = make("TextButton", {
					AutoButtonColor = false,
					Text = "",
					BackgroundColor3 = pc,
					Size = UDim2.fromOffset(22, 22),
				}, swatchRow)
				corner(sw, 7)
				local swStroke = stroke(sw, Theme.Stroke, 1, 0.5)
				table.insert(swatches, { col = pc, stroke = swStroke })
				trackConn(sw.MouseButton1Click:Connect(function()
					if not canUse() then pulseLockedCard(card, pillIcon) return end
					curCol = pc
					drawColor()
					invokeCallback(ctrl.Key, pc)
				end))
			end
			drawColor()
			table.insert(toggleRefreshers, function()
				local nowCol = ctrl.GetState and ctrl.GetState()
				if typeof(nowCol) == "Color3" and nowCol ~= curCol then
					curCol = nowCol
					drawColor()
				end
			end)
		end
	end

	-- Sinkronkan semua toggle di kartu ini waktu load/auto load config.
	table.insert(PageSyncHooks, function()
		for _, refresh in ipairs(toggleRefreshers) do pcall(refresh) end
	end)

	if defaultOn and canUse() then
		setEnabled(true, false)
	end

	return card
end

local function addLinkCard(parent, titleText, iconName, linkText, key, accentColor)
	local cleanLink = safeToString(linkText, "")
	local accent = accentColor or Theme.AccentDeep
	local trLink = SharedEnv.HanxLangTranslate or function(x) return x end
	local card = make("Frame", {
		Name = "LinkCard",
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 54),
		LayoutOrder = nextOrder(parent),
	}, parent)
	corner(card, 16)
	luxFill(card, Color3.fromRGB(36, 29, 76), Color3.fromRGB(21, 19, 44))
	local cStroke = stroke(card, Theme.StrokeSoft, 1, 0.4)
	pad(card, 10, 10, 8, 8)

	local badge = make("Frame", {
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.fromOffset(0, 2),
	}, card)
	corner(badge, 11)
	stroke(badge, Color3.fromRGB(136, 130, 180), 1, 0.55)
	addIcon(badge, iconName or "link", 15, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(44, 1),
		Size = UDim2.new(1, -44 - 84, 0, 16),
		Text = safeToString(titleText, "LINK"),
		TextColor3 = WHITE,
		TextSize = fsz(11),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(44, 19),
		Size = UDim2.new(1, -44 - 84, 0, 13),
		Text = cleanLink,
		TextColor3 = Theme.Muted,
		TextSize = fsz(8),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)

	local copyBtn = make("TextButton", {
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(68, 28),
		BackgroundColor3 = Theme.Accent,
		Text = trLink("Copy"),
		TextColor3 = WHITE,
		TextSize = fsz(9.5),
		Font = Enum.Font.GothamBold,
	}, card)
	corner(copyBtn, 99)
	luxFill(copyBtn, Color3.fromRGB(108, 96, 184), Color3.fromRGB(68, 58, 128))
	local copyStroke = stroke(copyBtn, Color3.fromRGB(140, 134, 190), 1, 0.45)
	addHover(copyBtn, Theme.Accent, Theme.Hover, copyStroke, WHITE)

	trackConn(copyBtn.MouseButton1Click:Connect(function()
		copyToClip(cleanLink)
		copyBtn.Text = trLink("Copied")
		tween(copyBtn, { BackgroundColor3 = Theme.AccentDeep }, 0.16)
		invokeCallback(key or titleText, cleanLink)
		task.delay(1.2, function()
			if copyBtn and copyBtn.Parent then
				copyBtn.Text = trLink("Copy")
				tween(copyBtn, { BackgroundColor3 = Theme.Accent }, 0.2)
			end
		end)
	end))
	return card
end


local function clearColumns()
	table.clear(DynamicVipHooks)
	table.clear(PageSyncHooks)
	lastVipHookState = nil
	if ActiveLayout then
		for _, c in ipairs(ActiveLayout.conns or {}) do
			pcall(function() c:Disconnect() end)
		end
		if ActiveLayout.pairs then table.clear(ActiveLayout.pairs) end
	end
	ActiveLayout = nil
	for _, child in ipairs(GUIRefs.LeftColumn:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	for _, child in ipairs(GUIRefs.RightColumn:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	for _, child in ipairs(GUIRefs.Columns:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	GUIRefs.Columns:SetAttribute("HanxOrder", 0)
	GUIRefs.LeftColumn:SetAttribute("HanxOrder", 0)
	GUIRefs.RightColumn:SetAttribute("HanxOrder", 0)
end

local function activateVipSession(cleanedKey, expClock, msg, totalDurationOverride)
	if cleanedKey and cleanedKey ~= "" then
		SharedEnv.HanxHubV4_UsedKeys[cleanedKey] = true
		State.Key = cleanedKey
	end
	State.IsVip = true
	State.RedeemLocked = true
	if expClock and expClock > os.clock() then
		State.ExpiresAt = expClock
		State.TotalDuration = math.max(1, tonumber(totalDurationOverride) or (expClock - os.clock()))
	else
		State.ExpiresAt = nil
		State.TotalDuration = nil
	end
	saveActiveVip(State.Key, State.ExpiresAt, State.TotalDuration)
	State.StatusMsg = safeToString(msg, "VIP saved • FREE & VIP unlocked")
	refreshEsp()
	tickVipState()
end

local function restoreSavedVipIfValid()
	local saved = loadSavedVip()
	if saved then
		activateVipSession(saved.key, saved.expClock, "VIP saved • EXP active", saved.totalDuration)
		return true
	end
	-- fallback: cek Supabase jika simpanan lokal hilang
	local ok, data = supabaseRpc("hanx_get_active_key", {
		p_roblox_username = LocalPlayer.Name,
	})
	if ok and type(data) == "table" and data.ok == true and data.key_code then
		local expClock = nil
		if data.expires_at then
			local ts = parseIsoToUnix(data.expires_at)
			if ts then
				local diff = ts - os.time()
				if diff > 0 then expClock = os.clock() + diff end
			end
		end
		if expClock then
			activateVipSession(string.upper(data.key_code), expClock, "VIP restored from server", data.days or 1)
			return true
		end
	end
	return false
end

local function verifyKeyAgainstWeb(rawKey)
	if State.IsVip == true or State.RedeemLocked == true then
		return false, "Key already redeemed & locked"
	end

	local cleaned = string.upper(string.match(safeToString(rawKey, ""), "^%s*(.-)%s*$") or "")
	if cleaned == "" then return false, "Key cannot be empty" end
	if SharedEnv.HanxHubV4_UsedKeys[cleaned] == true then
		return false, "Key already used (double redeem blocked)"
	end

	if LOCAL_TEST_ENABLED and cleaned == string.upper(LOCAL_TEST_KEY) then
		activateVipSession(cleaned, os.clock() + LOCAL_TEST_SEC, "Redeemed & saved • EXP countdown started", LOCAL_TEST_SEC)
		return true, State.StatusMsg
	end

	local ok, data = supabaseRpc("hanx_redeem_key", {
		p_key_code = cleaned,
		p_roblox_username = LocalPlayer.Name,
		p_single_use = true,
	})
	-- fallback ke endpoint lama jika RPC gagal
	if not ok or type(data) ~= "table" then
		ok, data = httpRequestJson(HANX_ENDPOINTS.verify_key, {
			key = cleaned,
			userId = LocalPlayer.UserId,
			username = LocalPlayer.Name,
		})
	end

	if ok and type(data) == "table" then
		local boundId = data.boundUserId or data.bound_user_id or data.ownerId or data.owner_id or data.usedByUserId or data.used_by_user_id
		if boundId ~= nil and tonumber(boundId) ~= nil and tonumber(boundId) ~= LocalPlayer.UserId then
			return false, "Key bound to another ID (1 key = 1 ID)"
		end

		local boundName = data.boundUsername or data.bound_username or data.ownerUsername or data.owner_username or data.boundName or data.bound_name
		if type(boundName) == "string" and boundName ~= "" and string.lower(boundName) ~= string.lower(LocalPlayer.Name) then
			return false, "Key bound to another username (" .. boundName .. ")"
		end

		local usedFlag = (data.alreadyUsed == true) or (data.already_used == true) or (data.used == true) or (string.lower(safeToString(data.status, "")) == "used")
		if usedFlag and safeToString(data.boundUserId or data.usedBy, "") ~= tostring(LocalPlayer.UserId) then
			return false, safeToString(data.message, "Key already used — double redeem blocked")
		end

		local expClock = extractExpiryClock(data)
		if expClock == -1 or data.expired == true or string.lower(safeToString(data.status, "")) == "expired" then
			clearSavedVip()
			return false, safeToString(data.message, "Key expired — redeem failed")
		end

		if isPayloadVipSuccess(data) or data.ok == true then
			activateVipSession(cleaned, expClock, data.message or "VIP redeemed, saved & locked to ID")
			return true, State.StatusMsg
		end

		return false, safeToString(data.message or data.error, "Invalid / expired / used key")
	end

	return false, "Cannot verify key with server"
end

local function runAutoActivate()
	local hasSaved = restoreSavedVipIfValid()
	task.spawn(function()
		local ok, data = httpRequestJson(HANX_ENDPOINTS.auto_activate, {
			userId = LocalPlayer.UserId,
			username = LocalPlayer.Name,
		})
		if unloaded or not isTokenValid() then return end
		if ok and type(data) == "table" then
			local expClock = extractExpiryClock(data)
			if expClock == -1 or data.expired == true or string.lower(safeToString(data.status, "")) == "expired" then
				-- Jangan hapus sesi VIP lokal yang masih berlaku hanya karena
				-- server auto-activate gagal atau menjawab expired.
				if not hasSaved then
					clearSavedVip()
					if State.IsVip then
						State.ExpiresAt = os.clock()
						tickVipState()
					end
				end
				return
			end
			if isPayloadVipSuccess(data) then
				local k = (type(data.key) == "string" and data.key ~= "") and string.upper(data.key) or State.Key
				activateVipSession(k, expClock, data.message or "Auto-activated & saved to ID")
				invokeCallback("Home / AutoActivate", data)
			elseif not hasSaved and not State.IsVip then
				clearSavedVip()
			end
		end
	end)
end

-- ================= CALLBACK SEMUA FITUR TERISI =================
Callbacks["Visuals / ESP"] = function(v)
	FeatureState.PlayerESP = (v == true)
	refreshEsp()
end
Callbacks["Visuals / KillerOutline"] = function(v)
	FeatureState.KillerOutline = (v == true) and isVipUnlocked()
	refreshEsp()
end

Callbacks["Killer / Tracker"] = function(v)
	FeatureState.Tracker = (v == true) and isVipUnlocked()
	if not FeatureState.Tracker and TrackerBillboard then
		TrackerBillboard.Enabled = false
	end
end

Callbacks["Misc / AntiAFK"] = function(v)
	FeatureState.AntiAFK = (v == true)
end

local antiLagOff, setGraphicsQuality, fullbrightOff
;(function()
-- ===== FPS BOOSTER (FREE): hapus tekstur objek, daun, dan warna =====
-- Objek TIDAK dihapus dan collision tidak diubah (biar tidak nabrak objek tak terlihat).
local fpsSaved = setmetatable({}, { __mode = "k" })
local fpsQueue = {}
local fpsDone = setmetatable({}, { __mode = "k" })
local fpsConns = {}
local fpsLighting = {}
local fpsOn = false
local fpsQualitySaved = nil
local fpsUndo = {}

local FPS_DECOR = {
	"leaves", "leaf", "foliage", "canopy", "daun", "bush", "grass", "rumput",
	"plant", "flower", "shrub", "hedge", "weed", "fern", "moss", "ivy", "vine", "cactus",
}
local FPS_TRUNK = { "trunk", "batang", "stem", "wood", "kayu", "log" }

local function fpsRemember(inst, prop, value)
	if not inst then return end
	local ok, current = pcall(function() return inst[prop] end)
	if not ok then return end
	local list = fpsSaved[inst]
	if not list then
		list = {}
		fpsSaved[inst] = list
	end
	for i = 1, #list do
		if list[i].prop == prop then return end
	end
	list[#list + 1] = { prop = prop, value = current }
	pcall(function() inst[prop] = value end)
end

local function fpsGray(c)
	local g = (c.R * 0.299) + (c.G * 0.587) + (c.B * 0.114)
	return Color3.new(g, g, g)
end

local function fpsClean(inst)
	if not inst or fpsDone[inst] then return end
	local ok, className = pcall(function() return inst.ClassName end)
	if not ok or type(className) ~= "string" then return end
	if className == "Decal" or className == "Texture" or className == "SurfaceAppearance" then
		fpsDone[inst] = true
		if className ~= "SurfaceAppearance" then
			fpsRemember(inst, "Transparency", 1)
		else
			pcall(function() fpsRemember(inst, "Color", Color3.new(1, 1, 1)) end)
		end
		return
	end
	-- [ANTI LAG KUAT] Efek partikel, trail, beam, api, asap disembunyikan lewat properti
	-- Enabled = false. Objeknya TIDAK dihapus dan semua propertinya dikembalikan saat
	-- Boost FPS dimatikan.
	if className == "ParticleEmitter" or className == "Trail" or className == "Beam"
		or className == "Smoke" or className == "Fire" or className == "Sparkles" or className == "Explosion" then
		fpsDone[inst] = true
		pcall(function()
			if inst.Enabled ~= false then fpsRemember(inst, "Enabled", false) end
		end)
		return
	end
	if className ~= "Part" and className ~= "MeshPart" and className ~= "WedgePart"
		and className ~= "CornerWedgePart" and className ~= "TrussPart" and className ~= "UnionOperation" then
		return
	end
	fpsDone[inst] = true
	pcall(function()
		if inst.CastShadow ~= false then fpsRemember(inst, "CastShadow", false) end
	end)
	local lower = string.lower(safeToString(inst.Name, "") .. " " .. safeToString(inst.Parent and inst.Parent.Name or "", ""))
	local isTrunk = false
	for i = 1, #FPS_TRUNK do
		if string.find(lower, FPS_TRUNK[i], 1, true) then isTrunk = true break end
	end
	-- Part tinggi ramping (bentuk batang pohon) jangan disembunyikan.
	if not isTrunk then
		pcall(function()
			local sz = inst.Size
			if sz then
				local wide = math.max(sz.X, sz.Z)
				if sz.Y > wide * 1.5 then isTrunk = true end
			end
		end)
	end
	local isLeaf = false
	for i = 1, #FPS_DECOR do
		if string.find(lower, FPS_DECOR[i], 1, true) then isLeaf = true break end
	end
	if not isLeaf and not isTrunk then
		local okMat, mat = pcall(function() return inst.Material end)
		if okMat and (mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass) then isLeaf = true end
	end
	-- Pohon: hanya daun yang disembunyikan, batangnya tetap ada.
	-- Part yang bisa ditabrak (CanCollide) tidak disembunyikan.
	if isLeaf and not isTrunk and inst.CanCollide ~= true then
		pcall(function()
			if inst.Transparency < 1 then fpsRemember(inst, "Transparency", 1) end
		end)
	end
	-- Warna dihapus: semua part jadi abu-abu polos.
	pcall(function()
		local col = inst.Color
		if typeof(col) == "Color3" then
			local gray = fpsGray(col)
			if gray ~= col then fpsRemember(inst, "Color", gray) end
		end
	end)
	pcall(function()
		if inst.Reflectance ~= 0 then fpsRemember(inst, "Reflectance", 0) end
	end)
	-- [ANTI LAG KUAT] Material PBR (ForceField, Glass, Neon, dll) diganti plastik polos:
	-- jauh lebih murah dirender di HP. Dikembalikan saat Boost FPS dimatikan.
	pcall(function()
		if inst.Material ~= Enum.Material.SmoothPlastic then
			fpsRemember(inst, "Material", Enum.Material.SmoothPlastic)
		end
	end)
	-- Mesh berpoligon tinggi dirender versi performa (bentuk tetap sama).
	if className == "MeshPart" then
		pcall(function()
			if inst.RenderFidelity ~= Enum.RenderFidelity.Performance then
				fpsRemember(inst, "RenderFidelity", Enum.RenderFidelity.Performance)
			end
		end)
	end
end

local fpsEffectClean

local function fpsDrain()
	local i = 1
	local processed = 0
	while fpsOn and i <= #fpsQueue do
		local inst = fpsQueue[i]
		pcall(fpsClean, inst)
		pcall(fpsEffectClean, inst)
		i += 1
		processed += 1
		if processed % 150 == 0 then
			task.wait()
			if not fpsOn then return end
		end
	end
	fpsQueue = {}
end

local function fpsScan(root)
	if not root then return end
	local stack = { root }
	local count = 0
	while #stack > 0 and fpsOn do
		local node = table.remove(stack)
		local ok, kids = pcall(function() return node:GetChildren() end)
		if ok and type(kids) == "table" then
			for i = 1, #kids do
				local child = kids[i]
				fpsQueue[#fpsQueue + 1] = child
				stack[#stack + 1] = child
			end
		end
		count += 1
		if count % 60 == 0 then
			task.wait()
		end
	end
end

local function fpsLightingOn()
	local lighting = game:GetService("Lighting")
	if not lighting then return end
	for _, prop in ipairs({ "GlobalShadows", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }) do
		fpsLighting[#fpsLighting + 1] = { lighting, prop, lighting[prop] }
	end
	pcall(function()
		lighting.GlobalShadows = false
		lighting.EnvironmentDiffuseScale = 0
		lighting.EnvironmentSpecularScale = 0
	end)
end

-- [ANTI LAG KUAT] Efek pasca-render (bloom, blur, DOF, sun rays, color correction, clouds)
-- dan kabut atmosfer dimatikan lewat properti. Objek tetap ada, nilai lama disimpan
-- di fpsRemember dan dikembalikan saat Boost FPS dimatikan.
fpsEffectClean = function(inst)
	if not inst or fpsDone[inst] then return end
	local ok, cn = pcall(function() return inst.ClassName end)
	if not ok or type(cn) ~= "string" then return end
	if cn == "BloomEffect" or cn == "BlurEffect" or cn == "DepthOfFieldEffect"
		or cn == "SunRaysEffect" or cn == "ColorCorrectionEffect" or cn == "Clouds" then
		fpsDone[inst] = true
		pcall(function()
			if inst.Enabled ~= false then fpsRemember(inst, "Enabled", false) end
		end)
	elseif cn == "Atmosphere" then
		fpsDone[inst] = true
		pcall(function()
			if inst.Density ~= 0 then fpsRemember(inst, "Density", 0) end
			if inst.Glare ~= 0 then fpsRemember(inst, "Glare", 0) end
			if inst.Haze ~= 0 then fpsRemember(inst, "Haze", 0) end
		end)
	end
end

local function fpsTerrainOn()
	pcall(function()
		local t = workspace.Terrain
		if t then
			if t.Decoration ~= false then fpsRemember(t, "Decoration", false) end
			if t.WaterWaveSize ~= 0 then fpsRemember(t, "WaterWaveSize", 0) end
			if t.WaterReflectance ~= 0 then fpsRemember(t, "WaterReflectance", 0) end
		end
	end)
end

antiLagOff = function()
	if not fpsOn then return end
	fpsOn = false
	pcall(function()
		local s = settings()
		if s and s.Rendering and fpsQualitySaved then
			s.Rendering.QualityLevel = fpsQualitySaved
		end
	end)
	fpsQualitySaved = nil
	for _, conn in ipairs(fpsConns) do pcall(function() conn:Disconnect() end) end
	table.clear(fpsConns)
	fpsQueue = {}
	for inst, list in pairs(fpsSaved) do
		for _, item in ipairs(list) do
			pcall(function() inst[item.prop] = item.value end)
		end
	end
	table.clear(fpsSaved)
	table.clear(fpsDone)
	for _, item in ipairs(fpsLighting) do
		pcall(function() item[1][item[2]] = item[3] end)
	end
	table.clear(fpsLighting)
	for _, fn in ipairs(fpsUndo) do pcall(fn) end
	table.clear(fpsUndo)
end

setGraphicsQuality = function(level)
	pcall(function()
		local s = settings()
		if s and s.Rendering then s.Rendering.QualityLevel = level end
	end)
	pcall(function()
		UserSettings():GetService("UserGameSettings").SavedQualityLevel = level
	end)
end

local function fpsOnRun()
	if fpsOn then return end
	fpsOn = true
	pcall(function()
		local s = settings()
		if s and s.Rendering then fpsQualitySaved = s.Rendering.QualityLevel end
	end)
	setGraphicsQuality(Enum.QualityLevel.Level01)
	fpsLightingOn()
	fpsTerrainOn()
	fpsScan(workspace)
	if not fpsOn then return end
	-- Efek di Lighting + efek baru yang muncul (streaming) ikut dibersihkan otomatis.
	pcall(function()
		local lighting = game:GetService("Lighting")
		if lighting then
			local kids = lighting:GetChildren()
			for i = 1, #kids do fpsEffectClean(kids[i]) end
			table.insert(fpsConns, lighting.DescendantAdded:Connect(function(inst)
				if fpsOn then fpsQueue[#fpsQueue + 1] = inst end
			end))
		end
	end)
	table.insert(fpsConns, workspace.DescendantAdded:Connect(function(inst)
		if fpsOn then fpsQueue[#fpsQueue + 1] = inst end
	end))
	table.insert(fpsConns, task.spawn(function()
		while fpsOn and not unloaded do
			if #fpsQueue > 0 then pcall(fpsDrain) end
			task.wait(0.4)
		end
	end))
end

Callbacks["Misc / BoostFPS"] = function(v)
	FeatureState.BoostFPS = (v == true)
	if FeatureState.BoostFPS then
		if FeatureState.HDMode then
			FeatureState.HDMode = false
			invokeCallback("Misc / HDMode", false)
		end
		if refreshToggleVisuals then pcall(refreshToggleVisuals) end
		fpsOnRun()
	else
		if not FeatureState.HDMode then antiLagOff() end
	end
end

-- ===== PING BOOSTER (FREE): optimasi lokal nyata, bukan pengubah angka ping =====
-- Blok do..end membatasi local register supaya main chunk tetap di bawah limit 200 local.
do
-- Roblox tidak memberi API untuk mengatur rute jaringan, prioritas paket, atau packet loss.
-- Modul ini hanya mengurangi beban lokal yang bisa memicu hitch: streaming radius, GC, dan FPS cap.
local PING_STREAM_RADIUS = 192
local PING_GC_PAUSE = 300
local PING_FPS_CAP = 60
local pingBoosterOn = false
local pingBoosterTask = nil
local pingBoosterGen = 0
local pingSavedRadius = nil
local pingSavedPause = nil
local pingSavedFpsCap = nil
local pingStats = {
	Active = false,
	Samples = 0,
	AvgMs = 0,
	JitterMs = 0,
	MinMs = 0,
	MaxMs = 0,
	LastMs = 0,
	UpdatedAt = 0,
}
SharedEnv.HanxPingBoosterStats = pingStats

local function pingSampleMs()
	local ms = 0
	pcall(function()
		local item = Stats and Stats.Network and Stats.Network.ServerStatsItem and Stats.Network.ServerStatsItem["Data Ping"]
		if item and type(item.GetValue) == "function" then
			ms = tonumber(item:GetValue()) or 0
		end
	end)
	if ms <= 0 then
		pcall(function()
			ms = (tonumber(LocalPlayer:GetNetworkPing()) or 0) * 2000
		end)
	end
	if ms < 0 then ms = 0 end
	return ms
end

local function pingBoosterStopTask()
	pingBoosterGen += 1
	local th = pingBoosterTask
	pingBoosterTask = nil
	if th then pcall(function() task.cancel(th) end) end
end

local function pingBoosterStartTask()
	if pingBoosterTask ~= nil then return end
	pingBoosterGen += 1
	local gen = pingBoosterGen
	pingBoosterTask = task.spawn(function()
		while pingBoosterOn and not unloaded and gen == pingBoosterGen do
			local ms = pingSampleMs()
			if ms > 0 and gen == pingBoosterGen then
				local st = pingStats
				local prev = st.LastMs
				st.Samples = st.Samples + 1
				st.LastMs = ms
				if st.Samples == 1 then
					st.MinMs = ms
					st.MaxMs = ms
				else
					if ms < st.MinMs then st.MinMs = ms end
					if ms > st.MaxMs then st.MaxMs = ms end
					local d = math.abs(ms - prev)
					st.JitterMs = st.JitterMs + (d - st.JitterMs) / (st.Samples - 1)
				end
				st.AvgMs = st.AvgMs + (ms - st.AvgMs) / st.Samples
				st.UpdatedAt = os.time()
			end
			task.wait(1.5)
		end
		if gen == pingBoosterGen then
			pingBoosterTask = nil
		end
	end)
end

local function pingBoosterApply()
	-- 1) Streaming radius: hanya diturunkan jika radius saat ini lebih besar.
	pcall(function()
		if workspace.StreamingEnabled then
			local ok, cur = pcall(function() return workspace.StreamingTargetRadius end)
			if ok and type(cur) == "number" and cur > PING_STREAM_RADIUS then
				workspace.StreamingTargetRadius = PING_STREAM_RADIUS
				pingSavedRadius = cur
			end
		end
	end)
	-- 2) Jeda GC: nilai sedang, dan tidak menimpa bila pengaturan awal sudah lebih tinggi.
	pcall(function()
		local prev = collectgarbage("setpause", PING_GC_PAUSE)
		if type(prev) == "number" then
			if prev > PING_GC_PAUSE then
				collectgarbage("setpause", prev)
			elseif prev < PING_GC_PAUSE then
				pingSavedPause = prev
			end
		end
	end)
	-- 3) FPS cap: hanya bila executor mendukung dan nilai awal di atas target (atau 0 = tanpa batas).
	pcall(function()
		if type(setfpscap) == "function" and type(getfpscap) == "function" then
			local ok, cur = pcall(getfpscap)
			if ok and type(cur) == "number" and (cur == 0 or cur > PING_FPS_CAP) then
				local setOk = pcall(setfpscap, PING_FPS_CAP)
				if setOk then pingSavedFpsCap = cur end
			end
		end
	end)
	pingStats.Active = true
	pingBoosterStartTask()
end

local function pingBoosterRestore()
	pingBoosterOn = false
	pingStats.Active = false
	pingBoosterStopTask()
	pcall(function()
		if pingSavedRadius ~= nil and workspace.StreamingEnabled then
			workspace.StreamingTargetRadius = pingSavedRadius
		end
	end)
	pingSavedRadius = nil
	pcall(function()
		if pingSavedPause ~= nil then collectgarbage("setpause", pingSavedPause) end
	end)
	pingSavedPause = nil
	pcall(function()
		if pingSavedFpsCap ~= nil and type(setfpscap) == "function" then
			setfpscap(pingSavedFpsCap)
		end
	end)
	pingSavedFpsCap = nil
end

Callbacks["Misc / PingBooster"] = function(v)
	local want = (v == true)
	FeatureState.PingBooster = want
	if want then
		if pingBoosterOn then return end
		pingBoosterOn = true
		pingStats.Samples = 0
		pingStats.AvgMs = 0
		pingStats.JitterMs = 0
		pingStats.MinMs = 0
		pingStats.MaxMs = 0
		pingStats.LastMs = 0
		pingStats.UpdatedAt = 0
		pingBoosterApply()
	else
		pingBoosterRestore()
	end
end
end

-- ===== FULLBRIGHT (terang penuh, tanpa kabut & bayangan) =====
local fullbrightSaved = nil
local fullbrightOn = false
local fullbrightConns = {}

local function fullbrightHide(child)
	if not child or child.Parent == nil then return end
	if not fullbrightSaved then fullbrightSaved = {} end
	fullbrightSaved.hidden = fullbrightSaved.hidden or {}
	fullbrightSaved.hidden[#fullbrightSaved.hidden + 1] = child
	pcall(function() child.Parent = nil end)
end

local function fullbrightApply()
	local lighting = game:GetService("Lighting")
	if not lighting then return end
	if not fullbrightSaved then
		fullbrightSaved = {}
		for _, prop in ipairs({ "Brightness", "ClockTime", "TimeOfDay", "Ambient", "OutdoorAmbient",
			"FogEnd", "FogStart", "FogColor", "GlobalShadows", "EnvironmentDiffuseScale",
			"EnvironmentSpecularScale", "ExposureCompensation" }) do
			local ok, val = pcall(function() return lighting[prop] end)
			if ok then fullbrightSaved[prop] = val end
		end
	end
	pcall(function()
		lighting.Brightness = 2
		lighting.ClockTime = 14
		lighting.TimeOfDay = "14:00:00"
		lighting.Ambient = Color3.fromRGB(255, 255, 255)
		lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		lighting.FogEnd = 1e6
		lighting.FogStart = 0
		lighting.GlobalShadows = false
		lighting.EnvironmentDiffuseScale = 1
		lighting.EnvironmentSpecularScale = 1
		lighting.ExposureCompensation = 0
	end)
	for _, child in ipairs(lighting:GetChildren()) do
		local cn = child.ClassName
		if cn == "Atmosphere" or cn == "Clouds" or cn == "Sky" or cn == "BloomEffect"
			or cn == "BlurEffect" or cn == "DepthOfFieldEffect" or cn == "SunRaysEffect"
			or cn == "ColorCorrectionEffect" then
			fullbrightHide(child)
		end
	end
end

fullbrightOff = function()
	if not fullbrightOn then return end
	fullbrightOn = false
	for _, conn in ipairs(fullbrightConns) do pcall(function() conn:Disconnect() end) end
	table.clear(fullbrightConns)
	local lighting = game:GetService("Lighting")
	if lighting and fullbrightSaved then
		for prop, val in pairs(fullbrightSaved) do
			if prop ~= "hidden" then pcall(function() lighting[prop] = val end) end
		end
		if fullbrightSaved.hidden then
			for _, child in ipairs(fullbrightSaved.hidden) do
				pcall(function() if child.Parent == nil then child.Parent = lighting end end)
			end
		end
	end
	fullbrightSaved = nil
end

local FULLBRIGHT_HIDE_CLASSES = {
	Atmosphere = true,
	Clouds = true,
	Sky = true,
	BloomEffect = true,
	BlurEffect = true,
	DepthOfFieldEffect = true,
	SunRaysEffect = true,
	ColorCorrectionEffect = true,
}

Callbacks["Misc / Fullbright"] = function(v)
	FeatureState.Fullbright = (v == true)
	if FeatureState.Fullbright then
		fullbrightOn = true
		fullbrightApply()
		local lighting = game:GetService("Lighting")
		if lighting then
			table.insert(fullbrightConns, lighting.DescendantAdded:Connect(function(child)
				if not fullbrightOn then return end
				if FULLBRIGHT_HIDE_CLASSES[child.ClassName] then
					fullbrightHide(child)
				end
			end))
		end
	else
		fullbrightOff()
	end
end


end)()

-- ===== MUSIC PLAYER (FREE) =====
-- Satu Sound saja di SoundService, dibuat saat Music dinyalakan (hemat, tidak lag).
-- Ganti judul / ID lagu di tabel HanxMusicTracks. ID format: "rbxassetid://angka".
-- Semua lagu di HanxMusicTracks sudah dicek ke katalog Roblox (Des 2026):
-- aset ada, publik/published, dan durasi > 0 detik. Kategori = field Group.
-- Kategori: DJ Jedag Jedug, Slow Bass, Full Bass, Funkot, Breakbeat, Koplo, Hipdut, Santai.
local HanxMusicTracks = {
	-- === Lagu lama (tetap ada) ===
	{ Name = "DJ SO ASU SLOWED", Id = "rbxassetid://115832485029273", Group = "Slow Bass" },
	{ Name = "DJ MAMA MUDA", Id = "rbxassetid://134073539670673", Group = "Jedag Jedug" },
	{ Name = "MARI YETY MARI YO", Id = "rbxassetid://140638998570396", Group = "Jedag Jedug" },
	{ Name = "DJ MALU BOY", Id = "rbxassetid://110273485966406", Group = "Jedag Jedug" },
	{ Name = "DJ MAAF SULTAN GA PANDANG MISKIN", Id = "rbxassetid://92006998095665", Group = "Jedag Jedug" },
	{ Name = "DJ BREAKBEAT BARAT", Id = "rbxassetid://115153624060642", Group = "Breakbeat" },
	{ Name = "DJ POKEMON", Id = "rbxassetid://76818308184811", Group = "Jedag Jedug" },
	{ Name = "DJ CINNAMON GIRL", Id = "rbxassetid://135018311294635", Group = "Jedag Jedug" },
	{ Name = "DJ PHUT PHON", Id = "rbxassetid://85427648559465", Group = "Full Bass" },
	{ Name = "SPONE BOB", Id = "rbxassetid://138444813846419", Group = "Funkot" },
	-- === Daftar dari user (yang lolos cek) ===
	{ Name = "Tabola Bale", Id = "rbxassetid://104207837699519", Group = "Funkot" },
	{ Name = "Jamilah Itu Bukan Anunya Aisyah", Id = "rbxassetid://116255319981650", Group = "Funkot" },
	{ Name = "Kita Usahakan Lagi", Id = "rbxassetid://96077163288111", Group = "Santai" },
	{ Name = "Coba Coba", Id = "rbxassetid://77533933904801", Group = "Slow Bass" },
	{ Name = "Tantae", Id = "rbxassetid://116647235474599", Group = "Slow Bass" },
	{ Name = "Cikini Gondangdia", Id = "rbxassetid://122665842844850", Group = "Santai" },
	{ Name = "DJ Phut Hon Indo Full Bass", Id = "rbxassetid://85427648559465", Group = "Full Bass" },
	{ Name = "Aku Suka Jedag Jedug Full Bass", Id = "rbxassetid://100787734732008", Group = "Jedag Jedug" },
	{ Name = "Boomshakalakaboom", Id = "rbxassetid://101824470324116", Group = "Jedag Jedug" },
	{ Name = "Joget Lalalala", Id = "rbxassetid://79073283903510", Group = "Jedag Jedug" },
	{ Name = "Pargoy Cenat Cenut", Id = "rbxassetid://111530724718992", Group = "Jedag Jedug" },
	{ Name = "DJ Bahagiamu Sayang Funkot", Id = "rbxassetid://110691393637838", Group = "Funkot" },
	{ Name = "Funkot Tung Tung Sahur", Id = "rbxassetid://70860648654984", Group = "Funkot" },
	{ Name = "Janji Koplo", Id = "rbxassetid://107302164689882", Group = "Koplo" },
	-- === Tambahan viral (dicek, publik) ===
	{ Name = "Kick It", Id = "rbxassetid://117319879647586", Group = "Jedag Jedug" },
	{ Name = "Jedag Jedug Pecah", Id = "rbxassetid://85439184658669", Group = "Jedag Jedug" },
	{ Name = "Cinderella Jedag Jedug", Id = "rbxassetid://94299109467073", Group = "Jedag Jedug" },
	{ Name = "Funkot Stesu Stesu", Id = "rbxassetid://105935548669522", Group = "Funkot" },
	{ Name = "Pawai Horeg Agustusan", Id = "rbxassetid://103289113979478", Group = "Funkot" },
	{ Name = "Grebeg Horeg", Id = "rbxassetid://138571619618281", Group = "Funkot" },
	{ Name = "Janda Muda", Id = "rbxassetid://95373906477475", Group = "Hipdut" },
	{ Name = "Koplo Persatuan Kampungku", Id = "rbxassetid://87585997282125", Group = "Koplo" },
	{ Name = "Memendam Rasa", Id = "rbxassetid://115933072822345", Group = "Koplo" },
	{ Name = "Malaikat Cinta", Id = "rbxassetid://79791127438214", Group = "Koplo" },
	{ Name = "Bukan Boneka", Id = "rbxassetid://133439091957971", Group = "Koplo" },
	{ Name = "Berharap Tak Berpisah", Id = "rbxassetid://72820481079659", Group = "Koplo" },
	{ Name = "Joged Bareng Sayang", Id = "rbxassetid://108733665602479", Group = "Koplo" },
	{ Name = "Galau dan Sepi", Id = "rbxassetid://129008330358425", Group = "Santai" },
	{ Name = "Rindu Malam Ini", Id = "rbxassetid://106873300572062", Group = "Santai" },
	{ Name = "Hujan Air Mata", Id = "rbxassetid://116775202981479", Group = "Santai" },
	{ Name = "Kesalahan Besar", Id = "rbxassetid://74686230423502", Group = "Santai" },
	{ Name = "Bukan Aku Tak Percaya", Id = "rbxassetid://138631365846775", Group = "Santai" },
	{ Name = "Lelah Berharap", Id = "rbxassetid://90650312125003", Group = "Santai" },
	{ Name = "Galau", Id = "rbxassetid://134372988543154", Group = "Santai" },
	{ Name = "Lagu Jawa (Kowe Siji)", Id = "rbxassetid://83463789936127", Group = "Santai" },
	{ Name = "Udan Ning Atiku", Id = "rbxassetid://135480789776959", Group = "Santai" },
}
-- ID yang BELUM lolos cek (tidak publik / tidak ditemukan di katalog Roblox, Des 2026).
-- Tidak dimasukkan ke daftar aktif dan tidak diputar. Bisa dicoba lewat kolom tambah ID.
local HanxMusicUnverified = {
	{ Name = "Dirantai Digelangi Rindu Remix", Id = "rbxassetid://133065087432290", Group = "Koplo", Reason = "Tidak publik" },
	{ Name = "DJ Showtek x Bacotan", Id = "rbxassetid://73391432824022", Group = "Jedag Jedug", Reason = "Tidak publik" },
	{ Name = "DJ Indonesia Pusaka", Id = "rbxassetid://73718571639276", Group = "Jedag Jedug", Reason = "Tidak publik" },
	{ Name = "Berdansalah - Hindia", Id = "rbxassetid://139279461351475", Group = "Santai", Reason = "Tidak publik" },
	{ Name = "Everything U Are Koplo", Id = "rbxassetid://125096763916132", Group = "Koplo", Reason = "Tidak publik" },
	{ Name = "DJ Breakbeat Rindu Aku Rindu Kamu", Id = "rbxassetid://133512901677493", Group = "Breakbeat", Reason = "Tidak publik" },
	{ Name = "Pecinta Wanita (VJ)", Id = "rbxassetid://73127736858477", Group = "Hipdut", Reason = "Tidak publik" },
	{ Name = "DJ Indonesia (Ayish)", Id = "rbxassetid://7317839274", Group = "Full Bass", Reason = "Tidak publik" },
	{ Name = "DJ Indo Viral (Lord Alul)", Id = "rbxassetid://8103222734", Group = "Full Bass", Reason = "Tidak publik" },
	{ Name = "APT Koplo", Id = "rbxassetid://73922038429555", Group = "Koplo", Reason = "Tidak ditemukan" },
	{ Name = "DJ Pargoy Indonesia", Id = "rbxassetid://7426400095", Group = "Jedag Jedug", Reason = "Tidak ditemukan" },
	{ Name = "DJ TikTok Remix Jawa Koplo", Id = "rbxassetid://7260285371", Group = "Koplo", Reason = "Tidak ditemukan" },
	{ Name = "Slowmo Remix", Id = "rbxassetid://7049275890", Group = "Slow Bass", Reason = "Tidak ditemukan" },
	{ Name = "Hanya Rindu Remix", Id = "rbxassetid://6954815401", Group = "Slow Bass", Reason = "Tidak ditemukan" },
	{ Name = "DJ Akimilaku Slow Remix", Id = "rbxassetid://1849111662", Group = "Slow Bass", Reason = "Tidak ditemukan" },
	{ Name = "DJ Angklung Full Bass", Id = "rbxassetid://1842842268", Group = "Full Bass", Reason = "Tidak ditemukan" },
	{ Name = "DJ Hareudang Remix", Id = "rbxassetid://1848477856", Group = "Full Bass", Reason = "Tidak ditemukan" },
	{ Name = "Sayang - Via Vallen", Id = "rbxassetid://1214922908", Group = "Koplo", Reason = "Tidak ditemukan" },
	{ Name = "Jaran Goyang - Nella Kharisma", Id = "rbxassetid://1282766124", Group = "Koplo", Reason = "Tidak ditemukan" },
	{ Name = "Los Dol - Denny Caknan", Id = "rbxassetid://6869822315", Group = "Santai", Reason = "Tidak ditemukan" },
	{ Name = "Dalan Liyane - Happy Asmara", Id = "rbxassetid://6940647577", Group = "Koplo", Reason = "Tidak ditemukan" },
	{ Name = "DJ Horeg Indonesia Viral", Id = "rbxassetid://8742093021", Group = "Funkot", Reason = "Tidak ditemukan" },
}
local HanxMusic = { Sound = nil, Conn = nil, Paused = false, CurrentId = nil, PausedPos = 0, Token = 0 }

-- Daftar gabungan: lagu bawaan (DJ) + lagu yang ditambah sendiri (Custom).
local function hanxMusicList()
	local out = {}
	for _, t in ipairs(HanxMusicTracks) do
		out[#out + 1] = { Name = t.Name, Id = t.Id, Group = t.Group or "DJ" }
	end
	for i, t in ipairs(FeatureState.MusicCustom or {}) do
		if type(t) == "table" and type(t.Id) == "string" and t.Id ~= "" then
			out[#out + 1] = { Name = safeToString(t.Name, "Lagu " .. tostring(i)), Id = t.Id, Group = "Custom", CustomIndex = i }
		end
	end
	return out
end
local function hanxMusicCount()
	return #hanxMusicList()
end
local function hanxMusicAt(idx)
	local list = hanxMusicList()
	return list[idx], list
end
local function hanxMusicIndex()
	local list = hanxMusicList()
	local n = math.max(1, #list)
	return safeClamp(math.floor((tonumber(FeatureState.MusicTrack) or 1) + 0.5), 1, n)
end
do
local function hanxMusicNotify()
	local fn = SharedEnv.HanxMusicRefresh
	if type(fn) == "function" then pcall(fn) end
end
local function hanxMusicDestroy()
	if HanxMusic.Conn then pcall(function() HanxMusic.Conn:Disconnect() end) end
	HanxMusic.Conn = nil
	HanxMusic.Paused = false
	HanxMusic.PausedPos = 0
	HanxMusic.Token = (HanxMusic.Token or 0) + 1
	HanxMusic.CurrentId = nil
	if HanxMusic.Sound then
		local s = HanxMusic.Sound
		HanxMusic.Sound = nil
		pcall(function() s:Stop() end)
		pcall(function() s:Destroy() end)
	end
end
local function hanxMusicSync()
	local s = HanxMusic.Sound
	if not s then return end
	s.Volume = safeClamp(tonumber(FeatureState.MusicVolume) or 60, 0, 100) / 100
	s.Looped = (FeatureState.MusicAutoReplay == true)
end
local function hanxMusicEnsure()
	local s = HanxMusic.Sound
	if s and s.Parent then return s end
	s = Instance.new("Sound")
	s.Name = "HanxMusicSound"
	s.Archivable = false
	s.Parent = game:GetService("SoundService")
	HanxMusic.Sound = s
	HanxMusic.Conn = s.Ended:Connect(function()
		if not FeatureState.MusicEnabled then return end
		if FeatureState.MusicAutoReplay == true then
			pcall(function() s.TimePosition = 0; s:Play() end)
		elseif FeatureState.MusicAutoNext == true then
			local n = hanxMusicCount()
			invokeCallback("Misc / MusicTrack", (hanxMusicIndex() % n) + 1)
		else
			-- Habis tanpa ulang: berhenti dan mulai dari awal kalau diputar lagi
			HanxMusic.Paused = true
			HanxMusic.PausedPos = 0
			HanxMusic.Token = (HanxMusic.Token or 0) + 1
			hanxMusicNotify()
		end
	end)
	return s
end
-- Buat ulang Sound untuk lagu yang sama, lalu mulai tepat di detik terakhir.
-- Dipakai untuk Play (lagu baru) dan untuk lanjut setelah Pause.
local function hanxMusicRebuildAt(pos)
	local tr = hanxMusicAt(hanxMusicIndex())
	if not tr then return end
	HanxMusic.Token = (HanxMusic.Token or 0) + 1
	local token = HanxMusic.Token
	if HanxMusic.Conn then pcall(function() HanxMusic.Conn:Disconnect() end) end
	HanxMusic.Conn = nil
	local old = HanxMusic.Sound
	HanxMusic.Sound = nil
	HanxMusic.CurrentId = nil
	if old then
		pcall(function() old:Stop() end)
		pcall(function() old:Destroy() end)
	end
	local ns = hanxMusicEnsure()
	if not ns then return end
	hanxMusicSync()
	HanxMusic.Paused = false
	HanxMusic.CurrentId = tr.Id
	ns.SoundId = tr.Id
	pos = math.max(0, tonumber(pos) or 0)
	task.spawn(function()
		local waited = 0
		while ns.Parent and HanxMusic.Sound == ns and HanxMusic.Token == token and HanxMusic.Paused ~= true and waited < 5 do
			if ns.IsLoaded == true then
				if pos > 0 then pcall(function() ns.TimePosition = pos end) end
				pcall(function() ns.Paused = false end)
				pcall(function() ns:Play() end)
				break
			end
			task.wait(0.02)
			waited = waited + 0.02
		end
		hanxMusicNotify()
	end)
end

-- Pause: simpan detik terakhir, lalu hentikan suara total (bukan cuma Pause).
-- Dengan begitu tidak ada state suara yang bisa nyangkut.
local function hanxMusicPause()
	local s = HanxMusic.Sound
	local pos = tonumber(HanxMusic.PausedPos) or 0
	if s and s.Parent then
		local tp = tonumber(s.TimePosition) or 0
		if tp > 0 then pos = tp end
	end
	HanxMusic.PausedPos = math.max(0, pos)
	HanxMusic.Paused = true
	HanxMusic.Token = (HanxMusic.Token or 0) + 1
	if s and s.Parent then
		pcall(function() s:Stop() end)
	end
	return HanxMusic.PausedPos
end

-- Lanjutkan dari detik terakhir: selalu buat ulang Sound di posisi itu.
local function hanxMusicResume(s)
	local pos = tonumber(HanxMusic.PausedPos) or 0
	if pos <= 0 and s and s.Parent then
		local tp = tonumber(s.TimePosition) or 0
		if tp > 0 then pos = tp end
	end
	HanxMusic.Paused = false
	hanxMusicRebuildAt(pos)
	return true
end

-- Play: lanjut kalau sedang dijeda, atau mulai dari awal.
local function hanxMusicPlay(reset)
	if not FeatureState.MusicEnabled then return end
	local tr = hanxMusicAt(hanxMusicIndex())
	if not tr then return end
	if HanxMusic.Paused == true then
		hanxMusicResume(HanxMusic.Sound)
		return
	end
	local s = HanxMusic.Sound
	if s and s.Parent and (s.SoundId == tr.Id or HanxMusic.CurrentId == tr.Id) and s.IsPlaying == true and s.IsPaused ~= true then
		return
	end
	hanxMusicRebuildAt(0)
end

Callbacks["Misc / Music"] = function(v)
	FeatureState.MusicEnabled = (v == true)
	if FeatureState.MusicEnabled then
		hanxMusicPlay(false)
	else
		hanxMusicDestroy()
	end
	hanxMusicNotify()
end
Callbacks["Misc / MusicToggle"] = function(v)
	if v ~= true then return end
	if FeatureState.MusicEnabled ~= true then
		FeatureState.MusicEnabled = true
		HanxMusic.Paused = false
		HanxMusic.PausedPos = 0
		hanxMusicPlay(false)
		hanxMusicNotify()
		return
	end
	if HanxMusic.Paused == true then
		-- tombol Play: lanjut dari detik terakhir
		hanxMusicResume(HanxMusic.Sound)
	else
		-- tombol Pause (atau Play saat suara belum ada)
		local s = HanxMusic.Sound
		if s and s.Parent then
			hanxMusicPause()
		else
			HanxMusic.PausedPos = 0
			hanxMusicRebuildAt(0)
		end
	end
	hanxMusicNotify()
end
Callbacks["Misc / MusicVolume"] = function(v)
	FeatureState.MusicVolume = safeClamp(tonumber(v) or 60, 0, 100)
	hanxMusicSync()
	hanxMusicNotify()
end
Callbacks["Misc / MusicAutoPlay"] = function(v)
	FeatureState.MusicAutoPlay = (v == true)
	hanxMusicNotify()
end
Callbacks["Misc / MusicAutoReplay"] = function(v)
	FeatureState.MusicAutoReplay = (v == true)
	hanxMusicSync()
	hanxMusicNotify()
end
Callbacks["Misc / MusicAutoNext"] = function(v)
	FeatureState.MusicAutoNext = (v == true)
	hanxMusicNotify()
end
Callbacks["Misc / MusicTrack"] = function(v)
	local n = math.max(1, #hanxMusicList())
	local idx = safeClamp(math.floor((tonumber(v) or 1) + 0.5), 1, n)
	FeatureState.MusicTrack = idx
	if FeatureState.MusicEnabled then
		HanxMusic.Paused = false
		HanxMusic.PausedPos = 0
		hanxMusicRebuildAt(0)
	end
	hanxMusicNotify()
end
Callbacks["Misc / MusicStyle"] = function(v)
	FeatureState.MusicStyle = (v == "Neon") and "Neon" or "Modern"
	hanxMusicNotify()
end
Callbacks["Misc / MusicCustom"] = function(v)
	if type(v) ~= "table" then return end
	local clean = {}
	for _, t in ipairs(v) do
		if type(t) == "table" and type(t.Id) == "string" and t.Id ~= "" then
			local nm = safeToString(t.Name, "Lagu")
			clean[#clean + 1] = { Name = string.sub(nm, 1, 40), Id = t.Id }
		end
	end
	FeatureState.MusicCustom = clean
	local n = math.max(1, #hanxMusicList())
	local idx = safeClamp(math.floor((tonumber(FeatureState.MusicTrack) or 1) + 0.5), 1, n)
	if idx ~= FeatureState.MusicTrack then
		invokeCallback("Misc / MusicTrack", idx)
	end
	hanxMusicNotify()
end
local function hanxMusicStep(dir)
	local n = hanxMusicCount()
	local nextIdx = ((hanxMusicIndex() - 1 + dir) % n) + 1
	invokeCallback("Misc / MusicTrack", nextIdx)
end
Callbacks["Misc / MusicNext"] = function(v)
	if v == true then hanxMusicStep(1) end
end
Callbacks["Misc / MusicPrev"] = function(v)
	if v == true then hanxMusicStep(-1) end
end
table.insert(TOFCleanupHooks, function()
	FeatureState.MusicEnabled = false
	pcall(hanxMusicDestroy)
end)
end
-- ===== TRENDING MUSIC (isolated module) =====
-- Modul terpisah: tidak mengubah Music Player lama dan tidak menyentuh fitur inti.
-- Metadata trending & preview resmi dari Deezer public API (tanpa auth, tanpa scraping).
-- YouTube trending hanya lewat official YouTube Data API v3 bila API key disediakan.
-- TikTok tidak punya API trending publik resmi: tidak ada data palsu / scraping.
local HanxTrendingMusic = (function()
	local M = {}

	local ACCENT = Color3.fromRGB(186, 156, 130)
	local MUSIC_FOLDER = VIP_FOLDER_NAME
	local CHART_TTL = 600
	local SEARCH_TTL = 300
	local MAX_PLAYLIST = 100

	local state = {
		source = "Trend",
		lists = { Trend = {}, YouTube = {}, TikTok = {} },
		sourceStatus = {
			Trend = "Chart trending Deezer (global) • audio = preview resmi 30 detik.",
			YouTube = "Pilih tab YouTube lalu Refresh. Butuh API key resmi YouTube Data API v3.",
			TikTok = "TikTok tidak menyediakan API trending publik resmi. Tidak ada data yang diambil.",
		},
		playlist = {},
		queue = nil,
		queueIndex = 0,
		current = nil,
		playing = false,
		loading = false,
		fetching = false,
		ytFetching = false,
		searching = false,
		volume = 60,
		shuffle = false,
		repeatMode = "off",
		searchQuery = "",
		searchResults = {},
		status = "Siap.",
		errorMsg = "",
	}
	local ui = {}
	local sound = nil
	local heartbeat = nil
	local playToken = 0
	local savePending = false
	local destroyed = false
	local searchCache = {}

	local renderAll, renderPlayer, renderSources, renderSearch, renderPlaylist, onSoundEnded

	-- ===== UTIL =====
	local function fileIO()
		local ok = false
		pcall(function() ok = hasVipFileIO() and ensureVipFolder() end)
		return ok
	end

	local function hasCustomAsset()
		local ok, res = pcall(function() return type(getcustomasset) == "function" end)
		return ok and res == true
	end

	local function canPlay()
		return fileIO() and hasCustomAsset()
	end

	local function capabilityText()
		if destroyed then return "Modul dimatikan." end
		if canPlay() then
			return "Playback: executor mendukung getcustomasset + file IO. Audio preview diputar dari cache lokal; dukungan tetap tergantung executor."
		elseif fileIO() then
			return "Playback nonaktif: getcustomasset tidak tersedia di executor ini. Metadata, pencarian & playlist tetap jalan."
		end
		return "Playback & cache nonaktif: file IO executor tidak tersedia. Metadata tetap bisa dilihat."
	end

	local function httpsUrl(url, allowHosts)
		if type(url) ~= "string" then return nil end
		local host = string.match(url, "^https://([%w%.%-]+)")
		if not host then return nil end
		host = string.lower(host)
		if allowHosts then
			local okHost = false
			for _, suffix in ipairs(allowHosts) do
				if host == suffix or string.sub(host, -#suffix - 1) == "." .. suffix then
					okHost = true
					break
				end
			end
			if not okHost then return nil end
		end
		return url
	end

	local function urlEncode(s)
		return (tostring(s or ""):gsub("[^%w%-_%.~]", function(c)
			return string.format("%%%02X", string.byte(c))
		end))
	end

	local function decodeJSON(body)
		if type(body) ~= "string" or #body == 0 then return nil end
		local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
		if ok and type(data) == "table" then return data end
		return nil
	end

	local function httpFetch(url, noCache)
		local reqFn = nil
		pcall(function()
			if type(request) == "function" then
				reqFn = request
			elseif type(http_request) == "function" then
				reqFn = http_request
			elseif type(http) == "table" and type(http.request) == "function" then
				reqFn = http.request
			elseif type(syn) == "table" and type(syn.request) == "function" then
				reqFn = syn.request
			end
		end)
		if reqFn then
			local ok, res = pcall(reqFn, {
				Url = url,
				Method = "GET",
				Headers = { ["Accept"] = "*/*", ["User-Agent"] = "HanxHub-TrendingMusic/1.0" },
			})
			if ok and type(res) == "table" then
				local body = res.Body or res.body or res.Content
				local code = tonumber(res.StatusCode or res.status_code or res.Status or 200) or 200
				if type(body) == "string" then return body, code end
				return nil, code
			end
		end
		local ok2, body2 = pcall(function() return game:HttpGet(url) end)
		if ok2 and type(body2) == "string" then return body2, 200 end
		return nil, 0
	end

	local function cacheKeyFor(raw)
		raw = tostring(raw or "track")
		local h = 5381
		for i = 1, #raw do
			h = ((h * 33) + string.byte(raw, i)) % 2147483647
		end
		return tostring(h)
	end

	local function fmtTime(sec)
		sec = math.max(0, math.floor(tonumber(sec) or 0))
		return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
	end

	local function getSoundLen(s)
		if not s then return 0 end
		local len = 0
		pcall(function() len = tonumber(s.TimeLength) or 0 end)
		if len <= 0 then pcall(function() len = tonumber(s.Length) or 0 end) end
		return len or 0
	end

	local function cleanTrack(t)
		if type(t) ~= "table" then return nil end
		local id = safeToString(t.Id, "")
		local title = safeToString(t.Title, "")
		if id == "" or title == "" then return nil end
		local preview = httpsUrl(t.Preview, { "deezer.com", "dzcdn.net" })
		return {
			Id = string.sub(id, 1, 80),
			Title = string.sub(title, 1, 160),
			Artist = string.sub(safeToString(t.Artist, "Unknown artist"), 1, 120),
			Cover = httpsUrl(t.Cover, { "deezer.com", "dzcdn.net", "ytimg.com", "ggpht.com" }),
			Preview = preview,
			Duration = tonumber(t.Duration) or 30,
			Source = string.sub(safeToString(t.Source, "Trending"), 1, 40),
			Streamable = (t.Streamable == true and preview ~= nil),
		}
	end

	local function packTrack(t)
		return {
			Id = t.Id,
			Title = t.Title,
			Artist = t.Artist,
			Cover = t.Cover,
			Preview = t.Preview,
			Duration = t.Duration,
			Source = t.Source,
			Streamable = t.Streamable == true,
		}
	end

	-- ===== PENYIMPANAN =====
	local function stateFile()
		return MUSIC_FOLDER .. "/trending_state_" .. tostring(LocalPlayer.UserId) .. ".json"
	end

	local function chartFile()
		return MUSIC_FOLDER .. "/trending_chart_" .. tostring(LocalPlayer.UserId) .. ".json"
	end

	local function readJsonFile(path)
		if not fileIO() then return nil end
		local ok, raw = pcall(function()
			if isfile(path) then return readfile(path) end
			return nil
		end)
		if ok and type(raw) == "string" and #raw > 0 then
			return decodeJSON(raw)
		end
		return nil
	end

	local function writeJsonFile(path, data)
		if not fileIO() then return false end
		local ok = pcall(function() writefile(path, HttpService:JSONEncode(data)) end)
		return ok == true
	end

	local function loadState()
		local data = readJsonFile(stateFile())
		if type(data) ~= "table" then return end
		state.volume = safeClamp(tonumber(data.volume) or 60, 0, 100)
		state.shuffle = data.shuffle == true
		local rm = data.repeatMode
		state.repeatMode = (rm == "all" or rm == "one") and rm or "off"
		local pl = {}
		if type(data.playlist) == "table" then
			for _, item in ipairs(data.playlist) do
				if #pl >= MAX_PLAYLIST then break end
				local t = cleanTrack(item)
				if t then
					local dup = false
					for _, x in ipairs(pl) do
						if x.Id == t.Id then dup = true break end
					end
					if not dup then pl[#pl + 1] = t end
				end
			end
		end
		state.playlist = pl
	end

	local function saveState()
		if savePending then return end
		savePending = true
		task.delay(0.4, function()
			savePending = false
			if destroyed then return end
			local pl = {}
			for _, t in ipairs(state.playlist) do pl[#pl + 1] = packTrack(t) end
			writeJsonFile(stateFile(), {
				volume = state.volume,
				shuffle = state.shuffle,
				repeatMode = state.repeatMode,
				playlist = pl,
			})
		end)
	end

	local function loadChartCache(ignoreTTL)
		local data = readJsonFile(chartFile())
		if type(data) ~= "table" or type(data.tracks) ~= "table" then return nil end
		local savedAt = tonumber(data.savedAt) or 0
		if not ignoreTTL and math.abs(os.time() - savedAt) > CHART_TTL then return nil end
		local out = {}
		for _, item in ipairs(data.tracks) do
			local t = cleanTrack(item)
			if t and t.Streamable then out[#out + 1] = t end
		end
		if #out == 0 then return nil end
		return out, savedAt
	end

	local function saveChartCache(tracks)
		local packed = {}
		for _, t in ipairs(tracks) do packed[#packed + 1] = packTrack(t) end
		writeJsonFile(chartFile(), { savedAt = os.time(), tracks = packed })
	end

	-- ===== SUMBER TRENDING =====
	local function normalizeDeezer(raw, label)
		local out = {}
		local skipped = 0
		local items = type(raw) == "table" and type(raw.data) == "table" and raw.data or {}
		for _, item in ipairs(items) do
			local okItem = type(item) == "table"
			if okItem then
				local id = item.id and tostring(item.id) or ""
				local title = safeToString(item.title or item.title_short, "")
				local artist = type(item.artist) == "table" and safeToString(item.artist.name, "") or ""
				local album = type(item.album) == "table" and item.album or {}
				local cover = httpsUrl(album.cover_medium or album.cover_big or album.cover_small, { "deezer.com", "dzcdn.net" })
				local preview = httpsUrl(item.preview, { "deezer.com", "dzcdn.net" })
				if id ~= "" and title ~= "" and preview then
					out[#out + 1] = {
						Id = "dz:" .. id,
						Title = title,
						Artist = artist ~= "" and artist or "Unknown artist",
						Cover = cover,
						Preview = preview,
						Duration = tonumber(item.duration) or 30,
						Source = label or "Deezer Chart",
						Streamable = true,
					}
				else
					skipped = skipped + 1
				end
			end
		end
		return out, skipped
	end

	local function youtubeKey()
		local k = SharedEnv.HanxHub_TrendingYouTubeKey or SharedEnv.HANX_YOUTUBE_API_KEY
		if type(k) ~= "string" or k == "" then
			local cfg = SharedEnv.HanxHub_TrendingConfig
			if type(cfg) == "table" and type(cfg.YouTubeApiKey) == "string" then k = cfg.YouTubeApiKey end
		end
		if type(k) == "string" and k ~= "" then return k end
		return nil
	end

	local function initTikTok()
		state.lists.TikTok = {}
		state.sourceStatus.TikTok = "TikTok tidak punya API trending publik resmi. Tidak ada data yang diambil/di-scrape, jadi tidak ada lagu TikTok yang ditampilkan."
	end

	local function fetchTrend(force)
		if state.fetching then return end
		if not force then
			local cached = loadChartCache(false)
			if cached then
				state.lists.Trend = cached
				state.sourceStatus.Trend = string.format("Cache chart Deezer • %d lagu • preview resmi 30 detik", #cached)
				renderAll()
				return
			end
		end
		state.fetching = true
		state.sourceStatus.Trend = "Memuat chart trending Deezer..."
		renderSources()
		task.spawn(function()
			local body, code = httpFetch("https://api.deezer.com/chart/0/tracks?limit=25")
			local data = decodeJSON(body)
			local tracks, skipped = nil, 0
			if code >= 200 and code < 300 and data then
				tracks, skipped = normalizeDeezer(data, "Deezer Chart")
			end
			state.fetching = false
			if destroyed then return end
			if tracks and #tracks > 0 then
				state.lists.Trend = tracks
				state.sourceStatus.Trend = string.format(
					"%d lagu trending • preview resmi 30 detik%s",
					#tracks,
					skipped > 0 and (" • " .. tostring(skipped) .. " disaring tanpa preview") or ""
				)
				saveChartCache(tracks)
			else
				local cached = loadChartCache(true)
				if cached then
					state.lists.Trend = cached
					state.sourceStatus.Trend = "API Deezer gagal (HTTP " .. tostring(code) .. ") • memakai cache lama " .. tostring(#cached) .. " lagu."
				else
					state.sourceStatus.Trend = "Gagal memuat chart Deezer (HTTP " .. tostring(code) .. "). Coba Refresh."
				end
			end
			renderAll()
		end)
	end

	local function fetchYouTube(force)
		local key = youtubeKey()
		if not key then
			state.lists.YouTube = {}
			state.sourceStatus.YouTube = "Butuh API key resmi YouTube Data API v3. Set SharedEnv.HanxHub_TrendingYouTubeKey. Tanpa key, data tidak diambil dan tidak ada scraping."
			renderSources()
			return
		end
		if state.ytFetching then return end
		state.ytFetching = true
		state.sourceStatus.YouTube = "Memuat YouTube trending..."
		renderSources()
		task.spawn(function()
			local url = "https://www.googleapis.com/youtube/v3/videos?part=snippet&chart=mostPopular&videoCategoryId=10&maxResults=25&regionCode=US&key=" .. urlEncode(key)
			local body, code = httpFetch(url)
			local data = decodeJSON(body)
			local out = {}
			if code >= 200 and code < 300 and data and type(data.items) == "table" then
				for _, item in ipairs(data.items) do
					local sn = type(item) == "table" and type(item.snippet) == "table" and item.snippet or nil
					local id = type(item) == "table" and item.id and tostring(item.id) or ""
					if sn and id ~= "" then
						local thumbs = sn.thumbnails or {}
						local thumb = (type(thumbs.high) == "table" and thumbs.high.url)
							or (type(thumbs.medium) == "table" and thumbs.medium.url)
							or (type(thumbs.default) == "table" and thumbs.default.url)
						out[#out + 1] = {
							Id = "yt:" .. id,
							Title = safeToString(sn.title, "YouTube video"),
							Artist = safeToString(sn.channelTitle, "YouTube"),
							Cover = httpsUrl(thumb, { "ytimg.com", "ggpht.com" }),
							Preview = nil,
							Duration = 0,
							Source = "YouTube Music",
							Streamable = false,
						}
					end
				end
			end
			state.ytFetching = false
			if destroyed then return end
			if #out > 0 then
				state.lists.YouTube = out
				state.sourceStatus.YouTube = string.format("%d video trending resmi YouTube • metadata saja (tanpa audio preview)", #out)
			else
				state.sourceStatus.YouTube = "Gagal memuat YouTube trending (HTTP " .. tostring(code) .. "). Periksa API key / kuota."
			end
			renderSources()
		end)
	end

	local function searchDeezer(rawQuery)
		local query = string.match(safeToString(rawQuery, ""), "^%s*(.-)%s*$") or ""
		if query == "" then
			state.searchResults = {}
			state.searchQuery = ""
			state.status = "Ketik nama lagu untuk mencari."
			renderSearch()
			renderPlayer()
			return
		end
		if state.searching then return end
		local key = string.lower(query)
		local cached = searchCache[key]
		if cached and (os.time() - cached.at) <= SEARCH_TTL then
			state.searchResults = cached.tracks
			state.searchQuery = query
			state.status = "Hasil pencarian (cache): " .. query
			renderSearch()
			renderPlayer()
			return
		end
		state.searching = true
		state.status = "Mencari \"" .. query .. "\"..."
		renderPlayer()
		task.spawn(function()
			local body, code = httpFetch("https://api.deezer.com/search?q=" .. urlEncode(query) .. "&limit=25")
			local data = decodeJSON(body)
			local tracks = nil
			if code >= 200 and code < 300 and data then
				tracks = normalizeDeezer(data, "Deezer Search")
			end
			state.searching = false
			if destroyed then return end
			if tracks then
				state.searchResults = tracks
				state.searchQuery = query
				local count = 0
				for _ in pairs(searchCache) do count = count + 1 end
				if count >= 20 then searchCache = {} end
				searchCache[key] = { at = os.time(), tracks = tracks }
				state.status = #tracks > 0 and ("Ditemukan " .. tostring(#tracks) .. " lagu.") or "Tidak ada lagu dengan preview resmi yang cocok."
			else
				state.status = "Pencarian gagal (HTTP " .. tostring(code) .. "). Coba lagi."
			end
			renderSearch()
			renderPlayer()
		end)
	end

	-- ===== AUDIO PLAYER =====
	local function pauseHanxMusic()
		pcall(function()
			local old = HanxMusic and HanxMusic.Sound
			if old and old.Parent and old.IsPlaying == true then
				old:Pause()
			end
			if HanxMusic then HanxMusic.Paused = true end
			if type(SharedEnv.HanxMusicRefresh) == "function" then SharedEnv.HanxMusicRefresh() end
		end)
	end

	local function stopSoundOnly()
		if sound then pcall(function() sound:Stop() end) end
	end

	local function destroySound()
		if sound then
			local s = sound
			sound = nil
			pcall(function() s:Stop() end)
			pcall(function() s:Destroy() end)
		end
	end

	local function ensureSound()
		if not canPlay() then return nil end
		if sound and sound.Parent then return sound end
		local ok, s = pcall(function()
			local soundService = game:GetService("SoundService")
			local existing = soundService:FindFirstChild("HanxTrendingMusicSound")
			if existing then existing:Destroy() end
			local ns = Instance.new("Sound")
			ns.Name = "HanxTrendingMusicSound"
			ns.Archivable = false
			ns.Parent = soundService
			return ns
		end)
		if ok and s then
			sound = s
			pcall(function()
				s.Ended:Connect(function()
					if sound ~= s then return end
					pcall(onSoundEnded)
				end)
			end)
		end
		return sound
	end

	local function audioPathFor(track)
		return MUSIC_FOLDER .. "/trending_audio_" .. tostring(LocalPlayer.UserId) .. "_" .. cacheKeyFor(track.Id .. "|" .. tostring(track.Preview)) .. ".mp3"
	end

	local function coverPathFor(url)
		local ext = string.match(tostring(url or ""), "%.([%a%d]+)$") or "jpg"
		ext = string.lower(ext)
		if ext ~= "jpg" and ext ~= "jpeg" and ext ~= "png" and ext ~= "webp" then ext = "jpg" end
		return MUSIC_FOLDER .. "/trending_cover_" .. tostring(LocalPlayer.UserId) .. "_" .. cacheKeyFor(url) .. "." .. ext
	end

	local function ensureAudioFile(track)
		if not canPlay() then return nil, "getcustomasset/file IO tidak tersedia di executor ini" end
		local preview = httpsUrl(track.Preview, { "deezer.com", "dzcdn.net" })
		if not preview then return nil, "Tidak ada preview audio resmi untuk lagu ini" end
		local path = audioPathFor(track)
		local existed = false
		pcall(function() existed = isfile(path) end)
		if existed then
			local aok, asset = pcall(getcustomasset, path)
			if aok and type(asset) == "string" and asset ~= "" then return asset, nil end
			pcall(function()
				if type(delfile) == "function" and isfile(path) then delfile(path) end
			end)
		end
		local body, code = httpFetch(preview)
		if type(body) ~= "string" or #body < 1000 or code < 200 or code >= 300 then
			return nil, "Gagal mengunduh preview (HTTP " .. tostring(code) .. ")"
		end
		local first = body:byte(1)
		if not (body:sub(1, 3) == "ID3" or first == 0xFF) then
			return nil, "Data preview bukan file MP3 yang valid"
		end
		local wok = pcall(function() writefile(path, body) end)
		if not wok then return nil, "Gagal menyimpan cache audio" end
		local aok, asset = pcall(getcustomasset, path)
		if not aok or type(asset) ~= "string" or asset == "" then return nil, "getcustomasset gagal membuat asset audio" end
		return asset, nil
	end

	local function loadCover(track, imageLabel)
		if not imageLabel or type(track.Cover) ~= "string" or track.Cover == "" then return end
		local coverUrl = httpsUrl(track.Cover, { "deezer.com", "dzcdn.net", "ytimg.com", "ggpht.com" })
		if not coverUrl or not fileIO() or not hasCustomAsset() then return end
		local coverId = track.Id
		task.spawn(function()
			pcall(function()
				local path = coverPathFor(coverUrl)
				if not isfile(path) then
					local body, code = httpFetch(coverUrl)
					if type(body) ~= "string" or #body < 100 or code < 200 or code >= 300 then return end
					writefile(path, body)
				end
				local asset = getcustomasset(path)
				if type(asset) == "string" and asset ~= "" then
					if destroyed or not imageLabel.Parent then return end
					if state.current and state.current.Id == coverId and ui.coverImg == imageLabel then
						imageLabel.Image = asset
						imageLabel.Visible = true
						imageLabel.ImageTransparency = 0
					end
				end
			end)
		end)
	end

	local function activeList()
		if state.source == "YouTube" then return state.lists.YouTube end
		if state.source == "TikTok" then return state.lists.TikTok end
		return state.lists.Trend
	end

	local function playTrack(track, list, index)
		local clean = cleanTrack(track)
		if not clean then
			state.status = "Track tidak valid."
			renderPlayer()
			return
		end
		if not clean.Streamable then
			state.current = clean
			state.playing = false
			state.errorMsg = ""
			state.status = "Metadata saja: lagu ini tidak punya audio preview resmi yang bisa diputar."
			renderAll()
			return
		end
		if not canPlay() then
			state.current = clean
			state.playing = false
			state.errorMsg = ""
			state.status = "Playback nonaktif: executor tidak mendukung getcustomasset/file IO. Metadata tetap ditampilkan."
			renderAll()
			return
		end
		playToken = playToken + 1
		local myToken = playToken
		state.queue = list or state.queue or { clean }
		state.queueIndex = index or 1
		state.current = clean
		state.loading = true
		state.playing = false
		state.errorMsg = ""
		state.status = "Memuat audio preview: " .. clean.Title
		stopSoundOnly()
		renderAll()
		task.spawn(function()
			local asset, err = ensureAudioFile(clean)
			if destroyed or myToken ~= playToken then return end
			if not asset then
				state.loading = false
				state.errorMsg = err or "Audio tidak tersedia"
				state.status = "Gagal memutar: " .. state.errorMsg
				renderAll()
				return
			end
			pauseHanxMusic()
			local s = ensureSound()
			if not s then
				state.loading = false
				state.errorMsg = "SoundService tidak bisa membuat audio player"
				state.status = "Gagal memutar: " .. state.errorMsg
				renderAll()
				return
			end
			local ok = pcall(function()
				s:Stop()
				s.SoundId = asset
				s.Volume = safeClamp(state.volume, 0, 100) / 100
				s.Looped = (state.repeatMode == "one")
				s.TimePosition = 0
				s:Play()
			end)
			if not ok then
				state.loading = false
				state.errorMsg = "SoundId/Play gagal diterapkan"
				state.status = "Gagal memutar: " .. state.errorMsg
				renderAll()
				return
			end
			task.wait(1)
			if destroyed or myToken ~= playToken then return end
			state.loading = false
			if s.IsPlaying == true then
				state.playing = true
				state.status = "Memutar: " .. clean.Title .. " — " .. clean.Artist
			else
				state.playing = false
				state.errorMsg = "Executor tidak dapat memutar file audio ini"
				state.status = "Audio gagal diputar (format/asset tidak didukung executor)."
			end
			renderPlayer()
			renderSources()
			renderSearch()
			renderPlaylist()
		end)
	end

	local function moveTrack(step, auto)
		local queue = state.queue
		if type(queue) ~= "table" or #queue == 0 then
			queue = activeList()
			state.queue = queue
			state.queueIndex = 0
		end
		if #queue == 0 then
			state.status = "Belum ada daftar lagu. Muat trending atau cari dulu."
			renderPlayer()
			return
		end
		local idx = state.queueIndex or 0
		if idx < 1 or idx > #queue then idx = (step > 0) and 0 or 1 end
		local nidx
		if state.shuffle and #queue > 1 then
			nidx = idx
			for _ = 1, 10 do
				nidx = math.random(1, #queue)
				if nidx ~= idx then break end
			end
		else
			nidx = idx + step
		end
		if nidx > #queue then
			if auto and state.repeatMode == "off" and not state.shuffle then
				state.playing = false
				state.status = "Selesai memutar."
				destroySound()
				renderAll()
				return
			end
			nidx = 1
		elseif nidx < 1 then
			nidx = #queue
		end
		playTrack(queue[nidx], queue, nidx)
	end

	onSoundEnded = function()
		if not sound then return end
		state.playing = false
		if state.repeatMode == "one" and state.current and state.current.Streamable and canPlay() then
			pcall(function()
				sound.Looped = true
				sound.TimePosition = 0
				sound:Play()
			end)
			task.delay(0.2, function()
				if not destroyed and sound and sound.Parent then
					state.playing = (sound.IsPlaying == true)
					renderPlayer()
				end
			end)
			return
		end
		if state.repeatMode == "off" and not state.shuffle then
			local queue = state.queue
			if type(queue) ~= "table" or #queue == 0 or (state.queueIndex or 1) >= #queue then
				state.status = "Selesai memutar."
				destroySound()
				renderPlayer()
				return
			end
		end
		moveTrack(1, true)
	end

	local function togglePlay()
		if state.loading then return end
		if state.current and state.current.Streamable and sound and sound.Parent then
			if state.playing then
				pcall(function() sound:Pause() end)
				state.playing = false
				state.status = "Dijeda: " .. state.current.Title
				renderPlayer()
			else
				if not canPlay() then
					state.status = "Playback nonaktif: executor tidak mendukung getcustomasset/file IO."
					renderPlayer()
					return
				end
				pauseHanxMusic()
				pcall(function()
					sound.Looped = (state.repeatMode == "one")
					sound:Resume()
				end)
				task.delay(0.15, function()
					if destroyed or not sound or not sound.Parent then return end
					if sound.IsPlaying ~= true then
						pcall(function() sound:Play() end)
						task.wait(0.2)
					end
					if destroyed or not sound or not sound.Parent then return end
					state.playing = (sound.IsPlaying == true)
					if not state.playing then
						state.errorMsg = "Audio tidak bisa dilanjutkan"
						state.status = "Audio gagal dilanjutkan."
					end
					renderPlayer()
				end)
			end
			return
		end
		local list = activeList()
		if type(list) == "table" and #list > 0 then
			playTrack(list[1], list, 1)
		elseif #state.playlist > 0 then
			playTrack(state.playlist[1], state.playlist, 1)
		else
			state.status = "Belum ada lagu. Muat trending atau cari lagu dulu."
			renderPlayer()
		end
	end

	local function toggleShuffle()
		state.shuffle = not state.shuffle
		state.status = state.shuffle and "Shuffle aktif." or "Shuffle nonaktif."
		saveState()
		renderPlayer()
	end

	local function toggleRepeat()
		if state.repeatMode == "off" then
			state.repeatMode = "all"
		elseif state.repeatMode == "all" then
			state.repeatMode = "one"
		else
			state.repeatMode = "off"
		end
		if sound and sound.Parent then
			pcall(function() sound.Looped = (state.repeatMode == "one") end)
		end
		state.status = "Repeat: " .. (state.repeatMode == "off" and "OFF" or (state.repeatMode == "all" and "ALL" or "ONE"))
		saveState()
		renderPlayer()
	end

	local function setVolume(v)
		state.volume = safeClamp(tonumber(v) or 60, 0, 100)
		if sound and sound.Parent then
			pcall(function() sound.Volume = state.volume / 100 end)
		end
		if ui.playerSection and ui.playerSection.Parent then
			ui.volFill.Size = UDim2.new(state.volume / 100, 0, 1, 0)
			ui.volKnob.Position = UDim2.new(state.volume / 100, 0, 0.5, 0)
			ui.volPct.Text = tostring(math.floor(state.volume + 0.5)) .. "%"
		end
		saveState()
	end

	local function seekToRatio(ratio)
		if not sound or not sound.Parent then return end
		local len = getSoundLen(sound)
		if len <= 0 then return end
		pcall(function()
			sound.TimePosition = safeClamp(tonumber(ratio) or 0, 0, 1) * len
		end)
	end

	local function addToPlaylist(track)
		local t = cleanTrack(track)
		if not t then return false end
		for _, x in ipairs(state.playlist) do
			if x.Id == t.Id then
				state.status = "Sudah ada di playlist: " .. t.Title
				renderAll()
				return false
			end
		end
		if #state.playlist >= MAX_PLAYLIST then
			state.status = "Playlist penuh (maks " .. tostring(MAX_PLAYLIST) .. " lagu)."
			renderAll()
			return false
		end
		state.playlist[#state.playlist + 1] = t
		state.status = "Ditambah ke playlist: " .. t.Title
		saveState()
		renderAll()
		return true
	end

	local function removeFromPlaylist(index)
		local t = table.remove(state.playlist, index)
		if t then state.status = "Dihapus dari playlist: " .. t.Title end
		saveState()
		renderAll()
	end

	local function clearPlaylist()
		state.playlist = {}
		state.status = "Playlist dikosongkan."
		saveState()
		renderAll()
	end

	-- ===== UI HELPER =====
	local function glyphLabel(parent, name, size, color)
		return make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			Text = glyphFor(name),
			TextColor3 = color or WHITE,
			TextSize = math.max(8, math.floor(size * 0.78)),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
		}, parent)
	end

	local function rowButton(parent, iconName, size, rightOffset, accent, onClick)
		local b = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = accent and Color3.fromRGB(48, 42, 84) or Theme.Section,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, rightOffset, 0.5, 0),
			Size = UDim2.fromOffset(size, size),
			Text = "",
		}, parent)
		corner(b, math.floor(size * 0.3))
		local bStroke = stroke(b, accent and ACCENT or Theme.Stroke, 1, accent and 0.35 or 0.5)
		glyphLabel(b, iconName, math.floor(size * 0.58), WHITE)
		local bScale = make("UIScale", { Scale = 1 }, b)
		b.MouseEnter:Connect(function()
			pcall(function() tween(bStroke, { Transparency = 0.1 }, 0.14) end)
		end)
		b.MouseLeave:Connect(function()
			pcall(function() tween(bStroke, { Transparency = accent and 0.35 or 0.5 }, 0.18) end)
			pcall(function() tween(bScale, { Scale = 1 }, 0.16) end)
		end)
		b.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				pcall(function() tween(bScale, { Scale = 0.9 }, 0.06) end)
			end
		end)
		b.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				pcall(function() tween(bScale, { Scale = 1 }, 0.16) end)
			end
		end)
		b.MouseButton1Click:Connect(function()
			pcall(onClick)
		end)
		return b
	end

	local function iconButton(parent, iconName, size, accent, onClick)
		local b = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = accent and Color3.fromRGB(48, 42, 84) or Theme.Control,
			BackgroundTransparency = accent and 0.02 or 0.18,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(size, size),
			Text = "",
		}, parent)
		corner(b, math.floor(size * 0.32))
		local st = stroke(b, accent and ACCENT or Theme.Stroke, 1, accent and 0.25 or 0.45)
		local icon = addIcon(b, iconName, math.floor(size * 0.42), WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local bScale = make("UIScale", { Scale = 1 }, b)
		b.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				pcall(function() tween(bScale, { Scale = 0.9 }, 0.06) end)
			end
		end)
		b.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				pcall(function() tween(bScale, { Scale = 1 }, 0.16) end)
			end
		end)
		b.MouseButton1Click:Connect(function()
			pcall(onClick)
		end)
		return b, st, icon
	end

	-- ===== BUILD: PLAYER =====
	local function buildPlayerCard(sec)
		local np = make("Frame", {
			Name = "NowPlaying",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 74),
			LayoutOrder = nextOrder(sec),
		}, sec)
		local coverBox = make("Frame", {
			Name = "Cover",
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(72, 72),
		}, np)
		corner(coverBox, 14)
		stroke(coverBox, Theme.StrokeSoft, 1, 0.35)
		addIcon(coverBox, "music", 26, Theme.Muted, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local coverImg = make("ImageLabel", {
			Name = "CoverImage",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
			Image = "",
			ScaleType = Enum.ScaleType.Crop,
			Visible = false,
		}, coverBox)
		corner(coverImg, 14)
		local npTitle = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(84, 3),
			Size = UDim2.new(1, -84, 0, 18),
			Text = "No songs yet",
			TextColor3 = WHITE,
			TextSize = fsz(12),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, np)
		local npArtist = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(84, 24),
			Size = UDim2.new(1, -84, 0, 16),
			Text = "Pick a song from trending or search",
			TextColor3 = Theme.Muted,
			TextSize = fsz(10),
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, np)
		local npSource = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(84, 44),
			Size = UDim2.new(1, -84, 0, 14),
			Text = "",
			TextColor3 = ACCENT,
			TextSize = fsz(8.8),
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, np)

		local progWrap = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 32),
			LayoutOrder = nextOrder(sec),
		}, sec)
		local progBar = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.02,
			BorderSizePixel = 0,
			Text = "",
			Active = true,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, 0, 0, 8),
		}, progWrap)
		corner(progBar, 99)
		stroke(progBar, Theme.StrokeSoft, 1, 0.45)
		local progFill = make("Frame", {
			BackgroundColor3 = ACCENT,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 0, 1, 0),
		}, progBar)
		corner(progFill, 99)
		local progKnob = make("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(12, 12),
			ZIndex = 3,
		}, progBar)
		corner(progKnob, 99)
		local curTime = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 15),
			Size = UDim2.fromOffset(40, 16),
			Text = "0:00",
			TextColor3 = Theme.Muted,
			TextSize = fsz(8.8),
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, progWrap)
		local durTime = make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 15),
			Size = UDim2.fromOffset(40, 16),
			Text = "-:--",
			TextColor3 = Theme.Muted,
			TextSize = fsz(8.8),
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, progWrap)

		local seeking = false
		local function seekFromX(x)
			if not (sound and sound.Parent) then return end
			local ratio = safeClamp(((tonumber(x) or 0) - progBar.AbsolutePosition.X) / math.max(1, progBar.AbsoluteSize.X), 0, 1)
			seekToRatio(ratio)
		end
		progBar.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				seeking = true
				pcall(seekFromX, input.Position.X)
			end
		end)
		progBar.InputChanged:Connect(function(input)
			if seeking then
				local t = input.UserInputType
				if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
					pcall(seekFromX, input.Position.X)
				end
			end
		end)
		progBar.InputEnded:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				seeking = false
			end
		end)

		local controls = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 44),
			LayoutOrder = nextOrder(sec),
		}, sec)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, controls)
		local shuffleBtn, shuffleStroke = iconButton(controls, "shuffle", 34, false, toggleShuffle)
		shuffleBtn.LayoutOrder = 1
		local prevBtn = iconButton(controls, "skip-back", 38, false, function() moveTrack(-1, false) end)
		prevBtn.LayoutOrder = 2
		local playBtn, _, playIcon = iconButton(controls, "play", 46, true, togglePlay)
		playBtn.LayoutOrder = 3
		local nextBtn = iconButton(controls, "skip-forward", 38, false, function() moveTrack(1, false) end)
		nextBtn.LayoutOrder = 4
		local repeatBtn, repeatStroke, repeatIcon = iconButton(controls, "repeat", 34, false, toggleRepeat)
		repeatBtn.LayoutOrder = 5

		local volRow = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 24),
			LayoutOrder = nextOrder(sec),
		}, sec)
		addIcon(volRow, "volume-2", 14, Theme.Muted, UDim2.fromOffset(2, 5))
		local volBar = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.02,
			BorderSizePixel = 0,
			Text = "",
			Active = true,
			Position = UDim2.fromOffset(22, 8),
			Size = UDim2.new(1, -64, 0, 8),
		}, volRow)
		corner(volBar, 99)
		stroke(volBar, Theme.StrokeSoft, 1, 0.45)
		local volFill = make("Frame", {
			BackgroundColor3 = ACCENT,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Size = UDim2.new(0.6, 0, 1, 0),
		}, volBar)
		corner(volFill, 99)
		local volKnob = make("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.6, 0, 0.5, 0),
			Size = UDim2.fromOffset(11, 11),
			ZIndex = 3,
		}, volBar)
		corner(volKnob, 99)
		local volPct = make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(36, 16),
			Text = "60%",
			TextColor3 = Theme.Muted,
			TextSize = fsz(8.8),
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, volRow)
		local volDragging = false
		local function volFromX(x)
			local ratio = safeClamp(((tonumber(x) or 0) - volBar.AbsolutePosition.X) / math.max(1, volBar.AbsoluteSize.X), 0, 1)
			setVolume(ratio * 100)
		end
		volBar.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				volDragging = true
				pcall(volFromX, input.Position.X)
			end
		end)
		volBar.InputChanged:Connect(function(input)
			if volDragging then
				local t = input.UserInputType
				if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
					pcall(volFromX, input.Position.X)
				end
			end
		end)
		volBar.InputEnded:Connect(function(input)
			local t = input.UserInputType
			if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
				volDragging = false
			end
		end)

		local statusLabel = make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = state.status,
			TextColor3 = Theme.Muted,
			TextSize = fsz(9.2),
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = nextOrder(sec),
		}, sec)

		ui.coverImg = coverImg
		ui.npTitle = npTitle
		ui.npArtist = npArtist
		ui.npSource = npSource
		ui.progFill = progFill
		ui.progKnob = progKnob
		ui.curTime = curTime
		ui.durTime = durTime
		ui.playIcon = playIcon
		ui.shuffleStroke = shuffleStroke
		ui.repeatStroke = repeatStroke
		ui.repeatIcon = repeatIcon
		ui.volFill = volFill
		ui.volKnob = volKnob
		ui.volPct = volPct
		ui.statusLabel = statusLabel
		ui.coverTrackId = nil
	end

	-- ===== BUILD: SOURCES =====
	local function buildSourceCard(sec)
		local tabRow = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = nextOrder(sec),
		}, sec)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, tabRow)
		local function tabBtn(label, width, order)
			local b = make("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = Theme.Control,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(width, 28),
				Text = label,
				TextColor3 = WHITE,
				TextSize = fsz(8.4),
				Font = Enum.Font.GothamBold,
				LayoutOrder = order,
			}, tabRow)
			corner(b, 10)
			stroke(b, Theme.Stroke, 1, 0.45)
			return b
		end
		local tabTrend = tabBtn("TRENDING", 78, 1)
		local tabYT = tabBtn("YOUTUBE", 72, 2)
		local tabTT = tabBtn("TIKTOK", 64, 3)
		local refreshBtn = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(30, 28),
			Text = "",
			LayoutOrder = 4,
		}, tabRow)
		corner(refreshBtn, 10)
		stroke(refreshBtn, Theme.Stroke, 1, 0.45)
		glyphLabel(refreshBtn, "refresh-cw", 16, WHITE)

		tabTrend.MouseButton1Click:Connect(function()
			pcall(function()
				state.source = "Trend"
				if #state.lists.Trend == 0 then fetchTrend(false) end
				renderSources()
			end)
		end)
		tabYT.MouseButton1Click:Connect(function()
			pcall(function()
				state.source = "YouTube"
				if #state.lists.YouTube == 0 then fetchYouTube(false) end
				renderSources()
			end)
		end)
		tabTT.MouseButton1Click:Connect(function()
			pcall(function()
				state.source = "TikTok"
				initTikTok()
				renderSources()
			end)
		end)
		refreshBtn.MouseButton1Click:Connect(function()
			pcall(function()
				if state.source == "YouTube" then
					fetchYouTube(true)
				elseif state.source == "TikTok" then
					initTikTok()
					state.status = "TikTok: tidak ada API trending resmi."
					renderSources()
					renderPlayer()
				else
					fetchTrend(true)
				end
			end)
		end)

		local notice = make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = "",
			TextColor3 = Theme.Muted,
			TextSize = fsz(9),
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = nextOrder(sec),
		}, sec)

		local list = make("ScrollingFrame", {
			Name = "TrackList",
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 250),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Theme.Stroke,
			ScrollBarImageTransparency = 0.1,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			LayoutOrder = nextOrder(sec),
		}, sec)
		corner(list, 14)
		stroke(list, Theme.StrokeSoft, 1, 0.5)
		pad(list, 6, 8, 6, 8)
		listLayout(list, Enum.FillDirection.Vertical, 6)

		ui.tabTrend = tabTrend
		ui.tabYT = tabYT
		ui.tabTT = tabTT
		ui.sourceNotice = notice
		ui.sourceList = list
	end

	-- ===== BUILD: SEARCH =====
	local function buildSearchCard(sec)
		local searchRow = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = nextOrder(sec),
		}, sec)
		local box = make("TextBox", {
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			ClearTextOnFocus = false,
			PlaceholderText = "Search title / artist...",
			PlaceholderColor3 = Theme.Muted,
			Text = "",
			TextColor3 = WHITE,
			TextSize = fsz(10),
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -44, 1, 0),
		}, searchRow)
		corner(box, 10)
		stroke(box, Theme.StrokeSoft, 1, 0.5)
		pad(box, 30, 8, 0, 0)
		addIcon(searchRow, "search", 13, Theme.Muted, UDim2.fromOffset(9, 8))
		local searchBtn = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(48, 42, 84),
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(38, 30),
			Text = "",
		}, searchRow)
		corner(searchBtn, 10)
		stroke(searchBtn, ACCENT, 1, 0.4)
		addIcon(searchBtn, "search", 14, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		searchBtn.MouseButton1Click:Connect(function()
			pcall(function() searchDeezer(box.Text) end)
		end)
		box.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				pcall(function() searchDeezer(box.Text) end)
			end
		end)

		make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = "Search songs via Deezer (official 30s preview). Tracks without a preview are hidden.",
			TextColor3 = Theme.Muted,
			TextSize = fsz(9),
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = nextOrder(sec),
		}, sec)

		local list = make("ScrollingFrame", {
			Name = "SearchList",
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 220),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Theme.Stroke,
			ScrollBarImageTransparency = 0.1,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			LayoutOrder = nextOrder(sec),
		}, sec)
		corner(list, 14)
		stroke(list, Theme.StrokeSoft, 1, 0.5)
		pad(list, 6, 8, 6, 8)
		listLayout(list, Enum.FillDirection.Vertical, 6)

		ui.searchBox = box
		ui.searchList = list
	end

	-- ===== BUILD: PLAYLIST =====
	local function buildPlaylistCard(sec)
		local head = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 24),
			LayoutOrder = nextOrder(sec),
		}, sec)
		local countLbl = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, -64, 1, 0),
			Text = "0 songs",
			TextColor3 = Theme.Muted,
			TextSize = fsz(9.2),
			Font = Enum.Font.GothamSemibold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, head)
		local clearBtn = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(58, 22),
			Text = "CLEAR",
			TextColor3 = WHITE,
			TextSize = fsz(8.2),
			Font = Enum.Font.GothamBold,
		}, head)
		corner(clearBtn, 8)
		stroke(clearBtn, Theme.Stroke, 1, 0.45)
		clearBtn.MouseButton1Click:Connect(function()
			pcall(clearPlaylist)
		end)

		local list = make("ScrollingFrame", {
			Name = "PlaylistList",
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 180),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Theme.Stroke,
			ScrollBarImageTransparency = 0.1,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			LayoutOrder = nextOrder(sec),
		}, sec)
		corner(list, 14)
		stroke(list, Theme.StrokeSoft, 1, 0.5)
		pad(list, 6, 8, 6, 8)
		listLayout(list, Enum.FillDirection.Vertical, 6)

		ui.playlistCount = countLbl
		ui.playlistList = list
	end

	-- ===== RENDER =====
	local function renderTrackList(frame, list, mode)
		if not frame or not frame.Parent then return end
		for _, child in ipairs(frame:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		if type(list) ~= "table" or #list == 0 then
			local msg = "Belum ada lagu."
			if mode == "search" then
				msg = "Belum ada hasil. Cari lagu dengan preview resmi Deezer."
			elseif mode == "playlist" then
				msg = "Playlist kosong. Tambah lagu dengan tombol +."
			end
			make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = msg,
				TextColor3 = Theme.Muted,
				TextSize = fsz(9.2),
				Font = Enum.Font.Gotham,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
			}, frame)
			return
		end
		for i, track in ipairs(list) do
			local row = make("Frame", {
				Name = "Track_" .. tostring(i),
				BackgroundColor3 = Theme.Control,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 44),
				LayoutOrder = i,
			}, frame)
			corner(row, 12)
			local rowStroke = stroke(row, Theme.StrokeSoft, 1, 0.5)
			local isCurTrack = state.current and state.current.Id == track.Id
			local baseStrokeColor = isCurTrack and ACCENT or Theme.StrokeSoft
			local baseStrokeTrans = isCurTrack and 0.15 or 0.5
			if isCurTrack then
				rowStroke.Color = ACCENT
				rowStroke.Transparency = 0.15
			end
			row.MouseEnter:Connect(function()
				pcall(function() tween(rowStroke, { Color = ACCENT, Transparency = 0.12 }, 0.14) end)
			end)
			row.MouseLeave:Connect(function()
				pcall(function() tween(rowStroke, { Color = baseStrokeColor, Transparency = baseStrokeTrans }, 0.2) end)
			end)
			make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 5),
				Size = UDim2.new(1, -86, 0, 16),
				Text = tostring(i) .. ". " .. tostring(track.Title),
				TextColor3 = WHITE,
				TextSize = fsz(9.8),
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			local subText = tostring(track.Artist) .. " • " .. tostring(track.Source) .. (track.Streamable and " • 30s preview" or " • metadata saja")
			make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 23),
				Size = UDim2.new(1, -86, 0, 14),
				Text = subText,
				TextColor3 = track.Streamable and Theme.Muted or ACCENT,
				TextSize = fsz(8.2),
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			if mode == "playlist" then
				rowButton(row, "trash", 26, -6, false, function()
					removeFromPlaylist(i)
				end)
				if track.Streamable then
					rowButton(row, "play", 30, -36, true, function()
						playTrack(track, state.playlist, i)
					end)
				end
			else
				rowButton(row, "plus", 26, -6, false, function()
					addToPlaylist(track)
				end)
				if track.Streamable then
					rowButton(row, "play", 30, -36, true, function()
						playTrack(track, list, i)
					end)
				end
			end
		end
	end

	function renderPlayer()
		if not ui.playerSection or not ui.playerSection.Parent then return end
		pcall(function()
			local cur = state.current
			if cur then
				if ui.npTitle.Text ~= cur.Title then ui.npTitle.Text = cur.Title end
				if ui.npArtist.Text ~= cur.Artist then ui.npArtist.Text = cur.Artist end
				local srcText = cur.Source .. " • " .. (cur.Streamable and "preview resmi 30 detik" or "metadata saja")
				if ui.npSource.Text ~= srcText then ui.npSource.Text = srcText end
				if ui.coverTrackId ~= cur.Id then
					ui.coverTrackId = cur.Id
					ui.coverImg.Image = ""
					ui.coverImg.Visible = false
					if cur.Cover then loadCover(cur, ui.coverImg) end
				end
			else
				if ui.npTitle.Text ~= "No songs yet" then ui.npTitle.Text = "No songs yet" end
				if ui.npArtist.Text ~= "Pick a song from trending or search" then
					ui.npArtist.Text = "Pick a song from trending or search"
				end
				if ui.npSource.Text ~= "" then ui.npSource.Text = "" end
				if ui.coverTrackId ~= nil then
					ui.coverTrackId = nil
					ui.coverImg.Image = ""
					ui.coverImg.Visible = false
				end
			end
			setIconGlyph(ui.playIcon, state.playing and "pause" or "play", 20, WHITE)
			if ui.shuffleStroke then
				ui.shuffleStroke.Color = state.shuffle and ACCENT or Theme.Stroke
				ui.shuffleStroke.Transparency = state.shuffle and 0.15 or 0.45
			end
			if ui.repeatStroke then
				ui.repeatStroke.Color = (state.repeatMode ~= "off") and ACCENT or Theme.Stroke
				ui.repeatStroke.Transparency = (state.repeatMode ~= "off") and 0.15 or 0.45
			end
			local rIcon = state.repeatMode == "one" and "repeat-1" or "repeat"
			if ui.repeatIconName ~= rIcon then
				ui.repeatIconName = rIcon
				setIconGlyph(ui.repeatIcon, rIcon, 15, WHITE)
			end
			if ui.volFill then ui.volFill.Size = UDim2.new(state.volume / 100, 0, 1, 0) end
			if ui.volKnob then ui.volKnob.Position = UDim2.new(state.volume / 100, 0, 0.5, 0) end
			if ui.volPct then
				local vp = tostring(math.floor(state.volume + 0.5)) .. "%"
				if ui.volPct.Text ~= vp then ui.volPct.Text = vp end
			end
			if ui.statusLabel then
				local statusText = state.status
				if state.errorMsg and state.errorMsg ~= "" then
					statusText = statusText .. "\nError: " .. state.errorMsg
				end
				statusText = statusText .. "\n" .. capabilityText()
				if ui.statusLabel.Text ~= statusText then ui.statusLabel.Text = statusText end
			end
		end)
	end

	function renderSources()
		if not ui.sourceSection or not ui.sourceSection.Parent then return end
		pcall(function()
			local tabs = { Trend = ui.tabTrend, YouTube = ui.tabYT, TikTok = ui.tabTT }
			for key, btn in pairs(tabs) do
				if btn then
					local active = (state.source == key)
					btn.BackgroundColor3 = active and Theme.Hover or Theme.Control
					btn.BackgroundTransparency = active and 0.02 or 0.25
					local st = btn:FindFirstChildOfClass("UIStroke")
					if st then
						st.Color = active and ACCENT or Theme.Stroke
						st.Transparency = active and 0.2 or 0.45
					end
				end
			end
			if ui.sourceNotice then
				local note = state.sourceStatus[state.source] or ""
				if ui.sourceNotice.Text ~= note then ui.sourceNotice.Text = note end
			end
			renderTrackList(ui.sourceList, state.lists[state.source] or {}, "source")
		end)
	end

	function renderSearch()
		if not ui.searchSection or not ui.searchSection.Parent then return end
		pcall(function()
			renderTrackList(ui.searchList, state.searchResults, "search")
		end)
	end

	function renderPlaylist()
		if not ui.playlistSection or not ui.playlistSection.Parent then return end
		pcall(function()
			if ui.playlistCount then
				local n = #state.playlist
				local txt = tostring(n) .. " lagu"
				if ui.playlistCount.Text ~= txt then ui.playlistCount.Text = txt end
			end
			renderTrackList(ui.playlistList, state.playlist, "playlist")
		end)
	end

	renderAll = function()
		renderPlayer()
		renderSources()
		renderSearch()
		renderPlaylist()
	end

	local function updateProgressUI()
		if not ui.progFill or not ui.curTime then return end
		local len = getSoundLen(sound)
		local pos = 0
		if sound and sound.Parent and state.current then
			pos = tonumber(sound.TimePosition) or 0
		end
		local ratio = len > 0 and safeClamp(pos / len, 0, 1) or 0
		ui.progFill.Size = UDim2.new(ratio, 0, 1, 0)
		if ui.progKnob then ui.progKnob.Position = UDim2.new(ratio, 0, 0.5, 0) end
		local ct = fmtTime(pos)
		local dt = len > 0 and fmtTime(len) or "-:--"
		if ui.curTime.Text ~= ct then ui.curTime.Text = ct end
		if ui.durTime and ui.durTime.Text ~= dt then ui.durTime.Text = dt end
	end

	-- ===== HALAMAN =====
	function M.BuildPage()
		if destroyed then return end
		local playerSec = sectionCard(GUIRefs.LeftColumn, "TRENDING PLAYER", ACCENT)
		local sourceSec = sectionCard(GUIRefs.RightColumn, "TRENDING SOURCES", ACCENT)
		local searchSec = sectionCard(GUIRefs.LeftColumn, "SEARCH SONGS", ACCENT)
		local playlistSec = sectionCard(GUIRefs.RightColumn, "PLAYLIST", ACCENT)
		addModuleRow({ playerSec }, { sourceSec })
		addModuleRow({ searchSec }, { playlistSec })
		ui = {
			playerSection = playerSec,
			sourceSection = sourceSec,
			searchSection = searchSec,
			playlistSection = playlistSec,
		}
		buildPlayerCard(playerSec)
		buildSourceCard(sourceSec)
		buildSearchCard(searchSec)
		buildPlaylistCard(playlistSec)
		renderAll()
		if #state.lists.Trend == 0 then fetchTrend(false) end
		if state.source == "YouTube" and #state.lists.YouTube == 0 then fetchYouTube(false) end
	end

	function M.Destroy()
		destroyed = true
		playToken = playToken + 1
		if heartbeat then
			pcall(function() heartbeat:Disconnect() end)
			heartbeat = nil
		end
		destroySound()
		ui = {}
	end

	if hasVipFileIO() then pcall(loadState) end
	initTikTok()

	heartbeat = RunService.Heartbeat:Connect(function()
		if destroyed then return end
		pcall(function()
			if not ui.playerSection or not ui.playerSection.Parent then return end
			updateProgressUI()
			local busy = state.loading or state.fetching or state.searching or state.ytFetching
			if ui.statusLabel then
				if busy then
					local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5.0)
					local tr = 0.25 + 0.35 * pulse
					if math.abs(ui.statusLabel.TextTransparency - tr) > 0.02 then ui.statusLabel.TextTransparency = tr end
				elseif ui.statusLabel.TextTransparency ~= 0 then
					ui.statusLabel.TextTransparency = 0
				end
			end
			if state.playing and not state.loading then
				local old = HanxMusic and HanxMusic.Sound
				if old and old.Parent and old.IsPlaying == true then
					if sound and sound.Parent then pcall(function() sound:Stop() end) end
					state.playing = false
					state.status = "Trending Music berhenti: Music Player lama mulai memutar."
					renderPlayer()
				end
			end
		end)
	end)

	table.insert(TOFCleanupHooks, function()
		pcall(M.Destroy)
	end)

	return M
end)()

-- ===== HD MODE (VIP): kebalikan anti lag, semua tekstur & grafis maksimal =====

-- ============================================================================
-- HANX CAMERA DBD V2 -- kamera bebas penuh (jarak, tinggi, pitch, FOV, smooth)
-- ============================================================================
HanxCamDBDV2 = (function()
	local API = {
		On = false,
		yaw = 0,
		pitch = 0.12,
		lookInput = nil,
		lastPos = nil,
		conn = nil,
		chg = nil,
		beg = nil,
		endc = nil,
		charConn = nil,
		oldFOV = nil,
	}

	local function cam() return workspace.CurrentCamera end
	local function root()
		local c = LP.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	local function hum()
		local c = LP.Character
		return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function num(key, def, lo, hi)
		return safeClamp(tonumber(FeatureState[key]) or def, lo, hi)
	end

	function API.initYaw()
		local r = root()
		if not r then return end
		local v = r.CFrame.LookVector * Vector3.new(1, 0, 1)
		if v.Magnitude > 0.05 then
			API.yaw = math.atan2(-v.X, -v.Z)
		end
	end

	function API.stop()
		if API.conn then API.conn:Disconnect(); API.conn = nil end
		if API.chg then API.chg:Disconnect(); API.chg = nil end
		if API.beg then API.beg:Disconnect(); API.beg = nil end
		if API.endc then API.endc:Disconnect(); API.endc = nil end
		local cc = cam()
		if cc then
			cc.CameraType = Enum.CameraType.Custom
			if API.oldFOV then cc.FieldOfView = API.oldFOV end
		end
		API.lookInput = nil
		API.lastPos = nil
		API.oldFOV = nil
	end

	function API.start()
		API.stop()
		if not API.On then return end
		local cc = cam()
		if not cc then return end

		API.initYaw()
		API.oldFOV = cc.FieldOfView
		cc.CameraType = Enum.CameraType.Scriptable
		cc.FieldOfView = num("CamDBDV2FOV", 70, 50, 100)

		local h = hum()
		if h then h.AutoRotate = true end

		API.chg = UserInputService.InputChanged:Connect(function(input)
			if not API.On then return end
			local sens = num("CamDBDV2Sens", 0.55, 0.1, 2)
			local pMin = num("CamDBDV2PitchMin", -0.55, -1.2, 0)
			local pMax = num("CamDBDV2PitchMax", 0.45, 0, 1.2)
			if input.UserInputType == Enum.UserInputType.Touch then
				if input ~= API.lookInput then return end
				local p = input.Position
				if API.lastPos then
					API.yaw = API.yaw - (p.X - API.lastPos.X) * 0.011 * sens
					API.pitch = math.clamp(API.pitch - (p.Y - API.lastPos.Y) * 0.011 * sens, pMin, pMax)
				end
				API.lastPos = p
			elseif input.UserInputType == Enum.UserInputType.MouseMovement then
				local locked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
				if locked or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
					API.yaw = API.yaw - input.Delta.X * 0.004 * sens * 2
					API.pitch = math.clamp(API.pitch - input.Delta.Y * 0.004 * sens * 2, pMin, pMax)
				end
			end
		end)

		API.beg = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				local cc2 = cam()
				if cc2 and cc2.ViewportSize.X * 0.22 < input.Position.X then
					API.lookInput = input
					API.lastPos = input.Position
				end
			end
		end)

		API.endc = UserInputService.InputEnded:Connect(function(input)
			if input == API.lookInput then
				API.lookInput = nil
				API.lastPos = nil
			end
		end)

		API.conn = RunService.RenderStepped:Connect(function(dt)
			if unloaded or not API.On then return end
			local r = root()
			local cc2 = cam()
			if not (r and cc2) then return end
			local dist = num("CamDBDV2Distance", 13, 6, 20)
			local hgt = num("CamDBDV2Height", 4.2, 0, 8)
			local runS = num("CamDBDV2RunSmooth", 0.1, 0.02, 0.6)
			local lookS = num("CamDBDV2LookSmooth", 0.28, 0.02, 0.9)
			local fov = num("CamDBDV2FOV", 70, 50, 100)
			local pMin = num("CamDBDV2PitchMin", -0.55, -1.2, 0)
			local pMax = num("CamDBDV2PitchMax", 0.45, 0, 1.2)
			if pMax < pMin then pMax = pMin end
			API.pitch = math.clamp(API.pitch, pMin, pMax)
			cc2.FieldOfView = fov
			local dir = Vector3.new(
				math.sin(API.yaw) * math.cos(API.pitch),
				math.sin(API.pitch),
				math.cos(API.yaw) * math.cos(API.pitch)
			)
			local focus = r.Position + Vector3.new(0, 1.6, 0)
			local pos = focus - dir * dist + Vector3.new(0, hgt - 1.6, 0)
			local target = CFrame.lookAt(pos, focus)
			local sm = API.lookInput and lookS or runS
			local a = 1 - (1 - sm) ^ ((dt or 0.016) * 60)
			cc2.CFrame = cc2.CFrame:Lerp(target, a)
		end)
	end

	function API.Set(v)
		v = (v == true)
		API.On = v
		if v then API.start() else API.stop() end
	end

	if not API.charConn then
		API.charConn = LP.CharacterAdded:Connect(function()
			task.wait(0.6)
			if API.On then API.start() end
		end)
		trackConn(API.charConn)
	end

	table.insert(TOFCleanupHooks, function()
		API.On = false
		pcall(API.stop)
	end)

	SharedEnv.HanxCamDBDV2 = API
	return API
end)()

do
local camDBDState = { fov = nil, minZoom = nil, maxZoom = nil, mode = nil, lean = 0, lastYaw = nil, smoothFov = nil, smoothCF = nil, smoothPos = nil }
Callbacks["Misc / CamDBDFov"] = function(v)
	FeatureState.CamDBDFov = safeClamp(tonumber(v) or 75, 50, 100)
end
Callbacks["Misc / CamDBDZoom"] = function(v)
	FeatureState.CamDBDZoom = safeClamp(tonumber(v) or 9, 4, 20)
end
Callbacks["Misc / CamDBDSideOffset"] = function(v)
	FeatureState.CamDBDSideOffset = safeClamp(tonumber(v) or 2.6, 0, 6)
end
Callbacks["Misc / CamDBDHeight"] = function(v)
	FeatureState.CamDBDHeight = safeClamp(tonumber(v) or 1.2, -2, 4)
end
Callbacks["Misc / CamDBDSide"] = function(v)
	FeatureState.CamDBDSide = (v == true) and 1 or -1
end
Callbacks["Misc / CamDBDLean"] = function(v)
	FeatureState.CamDBDLean = safeClamp(tonumber(v) or 0.35, 0, 1)
end
Callbacks["Misc / CamDBDDelay"] = function(v)
	FeatureState.CamDBDDelay = safeClamp(tonumber(v) or 20, 5, 60)
end
Callbacks["Misc / CamDBDV2Distance"] = function(v)
	FeatureState.CamDBDV2Distance = safeClamp(tonumber(v) or 13, 6, 20)
end
Callbacks["Misc / CamDBDV2Height"] = function(v)
	FeatureState.CamDBDV2Height = safeClamp(tonumber(v) or 4.2, 0, 8)
end
Callbacks["Misc / CamDBDV2RunSmooth"] = function(v)
	FeatureState.CamDBDV2RunSmooth = safeClamp(tonumber(v) or 0.1, 0.02, 0.6)
end
Callbacks["Misc / CamDBDV2LookSmooth"] = function(v)
	FeatureState.CamDBDV2LookSmooth = safeClamp(tonumber(v) or 0.28, 0.02, 0.9)
end
Callbacks["Misc / CamDBDV2Sens"] = function(v)
	FeatureState.CamDBDV2Sens = safeClamp(tonumber(v) or 0.55, 0.1, 2)
end
Callbacks["Misc / CamDBDV2PitchMin"] = function(v)
	FeatureState.CamDBDV2PitchMin = safeClamp(tonumber(v) or -0.55, -1.2, 0)
end
Callbacks["Misc / CamDBDV2PitchMax"] = function(v)
	FeatureState.CamDBDV2PitchMax = safeClamp(tonumber(v) or 0.45, 0, 1.2)
end
Callbacks["Misc / CamDBDV2FOV"] = function(v)
	FeatureState.CamDBDV2FOV = safeClamp(tonumber(v) or 70, 50, 100)
end
Callbacks["Misc / CamDBDV2"] = function(v)
	FeatureState.CamDBDV2 = (v == true)
	if FeatureState.CamDBDV2 and FeatureState.CamDBD then
		FeatureState.CamDBD = false
		invokeCallback("Misc / CamDBD", false)
	end
	local api = SharedEnv.HanxCamDBDV2
	if type(api) == "table" and type(api.Set) == "function" then
		api.Set(FeatureState.CamDBDV2 == true)
	end
end
-- Kursor bebas dipaksa di render step paling akhir supaya tidak ditimpa script
-- kamera game (game sering mengunci mouse ke tengah tiap frame).
local FREECURSOR_BIND = "HanxFreeCursorForce"
local function forceFreeCursor()
	if unloaded or not FeatureState.CamDBDFreeCursor then return end
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
	pcall(function()
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
		local okM, m = pcall(function() return LP:GetMouse() end)
		if okM and m and m.Icon ~= "" then m.Icon = "" end
	end)
end
Callbacks["Misc / CamDBDFreeCursor"] = function(v)
	FeatureState.CamDBDFreeCursor = (v == true)
	pcall(function()
		if FeatureState.CamDBDFreeCursor then
			RunService:BindToRenderStep(FREECURSOR_BIND, 3000, forceFreeCursor)
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		else
			RunService:UnbindFromRenderStep(FREECURSOR_BIND)
			-- Saat dimatikan, kursor harus hilang lagi dan kembali ke tengah layar.
			UserInputService.MouseIconEnabled = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	end)
end

local function camDBDCapture()
	local lp = LP
	camDBDState.mode = lp.CameraMode
	camDBDState.minZoom = lp.CameraMinZoomDistance
	camDBDState.maxZoom = lp.CameraMaxZoomDistance
	local cam = workspace.CurrentCamera
	camDBDState.fov = cam and cam.FieldOfView or 70
	camDBDState.smoothFov = cam and cam.FieldOfView or 70
	camDBDState.lean, camDBDState.lastYaw = 0, nil
	camDBDState.smoothCF = nil
	camDBDState.smoothPos = nil
	camDBDState.extraYaw, camDBDState.extraPitch = 0, 0
	camDBDState.lastSetCF, camDBDState.lastCleanCF = nil, nil
	camDBDState.extraRot, camDBDState.prevBaseRot = nil, nil
	camDBDState.smoothRot = nil
	camDBDState.lastSetCF, camDBDState.lastBaseCF = nil, nil
end
local function camDBDRestore()
	pcall(function()
		LP.CameraMode = camDBDState.mode or Enum.CameraMode.Classic
		LP.CameraMinZoomDistance = camDBDState.minZoom or 0.5
		LP.CameraMaxZoomDistance = camDBDState.maxZoom or 400
		local cam = workspace.CurrentCamera
		if cam and camDBDState.fov then cam.FieldOfView = camDBDState.fov end
	end)
end
local CAMDBD_BIND = "HanxCamDBDFollow"
local function camDBDStep(dt)
	-- [HEMAT FRAME / LUA PROTECT] kalau dua fitur mati, jangan sentuh UIS tiap frame.
	if not FeatureState.CamDBDFreeCursor and not FeatureState.CamDBD then return end
	if FeatureState.CamDBDFreeCursor then
		-- Jangan paksa saat tahan klik kanan (untuk putar kamera) agar tidak macet.
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then UserInputService.MouseBehavior = Enum.MouseBehavior.Default end
			if not UserInputService.MouseIconEnabled then UserInputService.MouseIconEnabled = true end
		end
	end
	if unloaded or not FeatureState.CamDBD then return end
	local cam = workspace.CurrentCamera
	local char = LP.Character
	if not (cam and char) then return end
	pcall(function()
		LP.CameraMode = Enum.CameraMode.Classic
		local z = safeClamp(tonumber(FeatureState.CamDBDZoom) or 9, 4, 20)
		if LP.CameraMinZoomDistance ~= z then LP.CameraMinZoomDistance = z end
		if LP.CameraMaxZoomDistance ~= z then LP.CameraMaxZoomDistance = z end
		-- [FIX GETAR] Ambil kamera yang bersih. Kalau kamera game tidak sempat
		-- menimpa CFrame kita frame lalu, pakai base terakhir supaya offset
		-- tidak menumpuk tiap frame (ini penyebab kamera bergetar).
		local baseCF = cam.CFrame
		if camDBDState.lastSetCF and camDBDState.lastBaseCF
			and (baseCF.Position - camDBDState.lastSetCF.Position).Magnitude < 0.05 then
			baseCF = camDBDState.lastBaseCF
		end
		camDBDState.lastBaseCF = baseCF
		-- Ikuti FOV kamera player asli dengan sedikit jeda (smooth) supaya tidak kaget.
		local playerFov = cam.FieldOfView
		if camDBDState.lastFovSet and math.abs(playerFov - camDBDState.lastFovSet) < 0.05 and camDBDState.playerFov then
			playerFov = camDBDState.playerFov
		end
		camDBDState.playerFov = playerFov
		if not camDBDState.smoothFov then camDBDState.smoothFov = playerFov end
		local delayMul = safeClamp(tonumber(FeatureState.CamDBDDelay) or 20, 5, 60) / 10
		local stepDt = math.clamp(dt or 0.016, 0.001, 0.1)
		local alpha = math.clamp(stepDt * delayMul, 0, 1)
		camDBDState.smoothFov = camDBDState.smoothFov + (playerFov - camDBDState.smoothFov) * alpha
		local fovNow = safeClamp(camDBDState.smoothFov, 30, 120)
		cam.FieldOfView = fovNow
		camDBDState.lastFovSet = fovNow
		local lookVector = baseCF.LookVector
		local yaw = math.atan2(lookVector.X, lookVector.Z)
		if camDBDState.lastYaw then
			local delta = yaw - camDBDState.lastYaw
			if delta > math.pi then delta -= 2 * math.pi end
			if delta < -math.pi then delta += 2 * math.pi end
			-- [FIX GETAR] Redaman lean tidak tergantung FPS.
			local decay = 1 - math.min(1, stepDt * 9)
			local gain = delta * 6 * math.clamp(stepDt * 60, 0.25, 2)
			camDBDState.lean = camDBDState.lean * decay + gain
		end
		camDBDState.lastYaw = yaw
		local rightVec = baseCF.RightVector
		local upVec = baseCF.UpVector
		local side = (FeatureState.CamDBDSide == 1) and 1 or -1
		local offset = rightVec * (safeClamp(tonumber(FeatureState.CamDBDSideOffset) or 2.6, 0, 6) * side) + upVec * safeClamp(tonumber(FeatureState.CamDBDHeight) or 1.2, -2, 4)
		local leanRoll = math.clamp(camDBDState.lean, -1, 1) * math.rad(safeClamp(tonumber(FeatureState.CamDBDLean) or 0.35, 0, 1) * 4 * side)
		-- Delay hanya untuk POSISI kamera (kamera menyusul pelan).
		-- Arah pandang/geser layar tetap normal & mulus, tidak ikut delay.
		local targetPos = baseCF.Position + offset
		if not camDBDState.smoothPos then camDBDState.smoothPos = targetPos end
		local delayVal = safeClamp(tonumber(FeatureState.CamDBDDelay) or 20, 5, 60)
		local smoothAlpha = 1 - math.exp(-stepDt * (delayVal / 4))
		camDBDState.smoothPos = camDBDState.smoothPos:Lerp(targetPos, smoothAlpha)
		-- Arah/geser kamera pakai arah asli game apa adanya (normal, tidak ditahan/di-center-kan).
		local finalCF = CFrame.new(camDBDState.smoothPos) * (baseCF - baseCF.Position) * CFrame.Angles(0, 0, leanRoll)
		cam.CFrame = finalCF
		camDBDState.lastSetCF = finalCF
	end)
end
Callbacks["Misc / CamDBD"] = function(v)
	FeatureState.CamDBD = (v == true)
	if FeatureState.CamDBD and FeatureState.CamDBDV2 then
		FeatureState.CamDBDV2 = false
		invokeCallback("Misc / CamDBDV2", false)
	end
	if not FeatureState.CamDBD then
		camDBDState.smoothPos = nil
		camDBDState.smoothCF = nil
		camDBDState.extraYaw, camDBDState.extraPitch = 0, 0
		camDBDState.lastSetCF, camDBDState.lastCleanCF = nil, nil
		camDBDState.extraRot, camDBDState.prevBaseRot = nil, nil
		camDBDState.smoothRot = nil
		camDBDState.lastBaseCF = nil
		pcall(function() RunService:UnbindFromRenderStep(CAMDBD_BIND) end)
		camDBDRestore()
	else
		camDBDCapture()
		-- [FIX GETAR] Jalan SETELAH kamera game (priority Camera + 1)
		-- supaya tidak saling timpa CFrame tiap frame.
		pcall(function() RunService:BindToRenderStep(CAMDBD_BIND, Enum.RenderPriority.Camera.Value + 1, camDBDStep) end)
	end
end

table.insert(TOFCleanupHooks, function()
	FeatureState.CamDBDFreeCursor = false
	pcall(function() RunService:UnbindFromRenderStep(FREECURSOR_BIND) end)
	pcall(function() RunService:UnbindFromRenderStep(CAMDBD_BIND) end)
	camDBDState.lastSetCF, camDBDState.lastBaseCF = nil, nil
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end)
end

-- ===== CAMERA ZOOM OUT (hanya jauhi kamera dari player) =====
do
local camZoomState = { savedMin = nil, savedMax = nil }
Callbacks["Misc / CamZoomOutDistance"] = function(v)
	FeatureState.CamZoomOutDistance = safeClamp(tonumber(v) or 80, 10, 500)
end
Callbacks["Misc / CamZoomOut"] = function(v)
	FeatureState.CamZoomOut = (v == true)
	if FeatureState.CamZoomOut then
		if FeatureState.CamDBD then invokeCallback("Misc / CamDBD", false) end
		if FeatureState.CamDBDV2 then invokeCallback("Misc / CamDBDV2", false) end
		pcall(function()
			if LP then
				if camZoomState.savedMin == nil then camZoomState.savedMin = LP.CameraMinZoomDistance end
				if camZoomState.savedMax == nil then camZoomState.savedMax = LP.CameraMaxZoomDistance end
				LP.CameraMinZoomDistance = 0.5
				LP.CameraMaxZoomDistance = 2000
			end
		end)
	else
		pcall(function()
			if LP then
				if camZoomState.savedMin ~= nil then LP.CameraMinZoomDistance = camZoomState.savedMin end
				if camZoomState.savedMax ~= nil then LP.CameraMaxZoomDistance = camZoomState.savedMax end
			end
		end)
		camZoomState.savedMin, camZoomState.savedMax = nil, nil
	end
end
trackConn(RunService.RenderStepped:Connect(function()
	if unloaded or not FeatureState.CamZoomOut then return end
	if FeatureState.CamDBD or FeatureState.CamDBDV2 then return end
	local cam = workspace.CurrentCamera
	local char = LP and LP.Character
	if not (cam and char) then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local dist = safeClamp(tonumber(FeatureState.CamZoomOutDistance) or 80, 10, 500)
	local look = cam.CFrame.LookVector
	local focusPos = root.Position + Vector3.new(0, 1.6, 0)
	pcall(function()
		local subj = cam.CameraSubject
		if subj and subj:IsA("BasePart") then focusPos = subj.Position end
	end)
	pcall(function()
		cam.CFrame = CFrame.new(focusPos - look * dist, focusPos)
	end)
end))
table.insert(TOFCleanupHooks, function()
	FeatureState.CamZoomOut = false
end)
end
;(function()
local hdSavedLevel = nil
Callbacks["Misc / HDMode"] = function(v)
	FeatureState.HDMode = (v == true) and isVipUnlocked()
	if FeatureState.HDMode then
		antiLagOff()
		if FeatureState.BoostFPS then invokeCallback("Misc / BoostFPS", false) end
		if hdSavedLevel == nil then
			pcall(function()
				local s = settings()
				if s and s.Rendering then hdSavedLevel = s.Rendering.QualityLevel end
			end)
		end
		setGraphicsQuality(Enum.QualityLevel.Level10)
	else
		-- Saat HD Mode mati, kembalikan kualitas grafis seperti sebelumnya (bukan maksimal).
		if hdSavedLevel ~= nil then
			pcall(function()
				local s = settings()
				if s and s.Rendering then s.Rendering.QualityLevel = hdSavedLevel end
			end)
			hdSavedLevel = nil
		end
	end
end
end)()

table.insert(TOFCleanupHooks, function() antiLagOff() if fullbrightOff then fullbrightOff() end pcall(function() if type(Callbacks["Misc / PingBooster"]) == "function" then Callbacks["Misc / PingBooster"](false) end end) end)
;(function()
-- ===== SKIP LOADING (VIP) =====
FeatureState.SkipLoading = false
local skipHidden = {}
local skipBtnAt = {}
local skipScripts = {}
local function skipRestoreLoading()
	for inst, data in pairs(skipHidden) do
		pcall(function()
			if inst and inst.Parent then
				inst.Visible = data.visible
				inst.Enabled = data.enabled
			end
		end)
	end
	table.clear(skipHidden)
	for inst, wasEnabled in pairs(skipScripts) do
		pcall(function()
			if inst and inst.Parent then inst.Enabled = wasEnabled end
		end)
	end
	table.clear(skipScripts)
end

-- Script intro / cutscene dimatikan sementara saat skip aktif.
local function skipDisableIntroScripts()
	for _, root in ipairs({ LP:FindFirstChild("PlayerScripts"), LP:FindFirstChild("PlayerGui") }) do
		if root then
			pcall(function()
				for _, d in ipairs(root:GetDescendants()) do
					if d:IsA("LocalScript") and not skipScripts[d] then
						local n = string.lower(tostring(d.Name))
						if string.find(n, "intro", 1, true) or string.find(n, "cutscene", 1, true)
							or string.find(n, "cinematic", 1, true) or string.find(n, "splash", 1, true) then
							skipScripts[d] = d.Enabled
							d.Enabled = false
						end
					end
				end
			end)
		end
	end
end

-- Kamera dipegang hub tiap frame, jadi animasi kamera intro tidak bisa jalan.
local skipCamBound = false
local skipSpawnedAt = nil
local skipBindName = "HanxSkipCamera"
local skipTransUntil = 0
local skipLastPos = nil
local skipHadChar = false

local function skipCameraStep()
	if unloaded or not FeatureState.SkipLoading then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
	if not hum then
		skipSpawnedAt = nil
		skipLastPos = nil
		skipHadChar = false
		return
	end
	local now = os.clock()
	if not skipSpawnedAt then skipSpawnedAt = now end
	-- Karakter baru spawn -> anggap sedang transisi masuk map.
	if not skipHadChar then
		skipHadChar = true
		skipTransUntil = now + 8
	end
	if root then
		local pos = root.Position
		-- Teleport jauh (lobby -> map / antar map) = animasi transisi mulai lagi.
		if skipLastPos and (pos - skipLastPos).Magnitude > 60 then
			skipSpawnedAt = now
			skipTransUntil = now + 8
			pcall(skipDisableIntroScripts)
		end
		skipLastPos = pos
	end
	-- 8 detik pertama setelah spawn/teleport, kamera dipegang penuh supaya animasi kamera game tidak jalan.
	if root and (now - skipSpawnedAt) < 8 then
		cam.CameraType = Enum.CameraType.Scriptable
		local look = root.Position + Vector3.new(0, 1.2, 0)
		local dir = root.CFrame.LookVector
		cam.CFrame = CFrame.new(look - dir * 12 + Vector3.new(0, 3, 0), look)
		return
	end
	if cam.CameraSubject ~= hum then cam.CameraSubject = hum end
	if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
end

local function setSkipCamera(on)
	if on then
		if skipCamBound then return end
		skipCamBound = true
		skipSpawnedAt = nil
		pcall(function() RunService:UnbindFromRenderStep(skipBindName) end)
		pcall(function()
			RunService:BindToRenderStep(skipBindName, Enum.RenderPriority.Camera.Value + 20, skipCameraStep)
		end)
	elseif skipCamBound then
		skipCamBound = false
		skipSpawnedAt = nil
		pcall(function() RunService:UnbindFromRenderStep(skipBindName) end)
	end
end

Callbacks["Misc / SkipLoading"] = function(v)
	FeatureState.SkipLoading = (v == true) and isVipUnlocked()
	setSkipCamera(FeatureState.SkipLoading)
	if not FeatureState.SkipLoading then pcall(skipRestoreLoading) end
end

local SKIP_INTRO_KEYWORDS = {
	"load", "intro", "cinematic", "transition", "cutscene", "story",
	"location", "splash", "title", "mapname", "camera", "map",
	"info", "tip", "hint", "announce", "notif",
}
local SKIP_BUTTON_KEYWORDS = { "skip", "lewati", "continue" }
local SKIP_READY_KEYWORDS = { "ready", "start", "play" }
local SKIP_LOBBY_KEYWORDS = { "lobby", "intermission", "waiting", "ready", "vote" }

local function skipNameHasAny(text, list)
	for _, word in ipairs(list) do
		if string.find(text, word, 1, true) then return true end
	end
	return false
end

-- 1. sembunyikan layar loading / intro / cinematic yang menutup game
local function skipHideIntroGuis(pg, introTime)
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") then
			local n = string.lower(tostring(g.Name))
			local looksIntro = skipNameHasAny(n, SKIP_INTRO_KEYWORDS)
			local isOurs = string.find(n, "hanx", 1, true) ~= nil
			-- saat karakter belum muncul, semua HUD disembunyikan supaya tidak ada animasi
			if not isOurs and (looksIntro or introTime) then
				if not skipHidden[g] then
					skipHidden[g] = { visible = g.Visible, enabled = g.Enabled, intro = introTime }
				end
				g.Visible = false
				g.Enabled = false
			end
		end
	end
end

-- karakter sudah muncul: HUD yang tadi disembunyikan karena intro dikembalikan
local function skipRestoreIntroGuis()
	for inst, data in pairs(skipHidden) do
		if data.intro then
			pcall(function()
				if inst and inst.Parent then
					inst.Visible = data.visible
					inst.Enabled = data.enabled
				end
			end)
			skipHidden[inst] = nil
		end
	end
end

-- 1a. saat masih intro: tekan spasi dan klik, script intro dimatikan
local function skipIntroPress()
	local lastSpam = skipBtnAt.__spam or 0
	if (os.clock() - lastSpam) > 0.6 then
		skipBtnAt.__spam = os.clock()
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
			vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
		end)
		skipDisableIntroScripts()
	end
end

-- 1b. lewati animasi kamera: kamera langsung ikut karakter sendiri
local function skipResetCameraToCharacter()
	local cam = workspace.CurrentCamera
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if cam and hum then
		pcall(function()
			if cam.CameraSubject ~= hum then cam.CameraSubject = hum end
			if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
		end)
	end
end

-- 3. tombol Ready / Start / Play hanya di dalam GUI lobby / intermission
local function skipButtonInLobbyGui(d, pg)
	local par = d.Parent
	for _ = 1, 4 do
		if not par or par == pg then break end
		local pn = string.lower(tostring(par.Name))
		if skipNameHasAny(pn, SKIP_LOBBY_KEYWORDS) then return true end
		par = par.Parent
	end
	return false
end

local function skipClickButton(d)
	local lastAt = skipBtnAt[d] or 0
	if (os.clock() - lastAt) > 1.5 then
		skipBtnAt[d] = os.clock()
		pcall(function()
			local conns = getconnections(d.MouseButton1Click)
			for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
		end)
	end
end

-- 2. tekan tombol skip / lewati / continue di mana saja
-- 3. tekan tombol Ready / Start / Play, TAPI hanya di dalam GUI lobby / intermission
local function skipHandleButtons(pg)
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("TextButton") and d.Visible then
			local t = string.lower(tostring(d.Name) .. " " .. tostring(d.Text or ""))
			local isSkip = skipNameHasAny(t, SKIP_BUTTON_KEYWORDS)
			local isReady = (not isSkip) and skipNameHasAny(t, SKIP_READY_KEYWORDS) and skipButtonInLobbyGui(d, pg)
			if isSkip or isReady then
				skipClickButton(d)
			end
		end
	end
end

local function skipTickOnce()
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local charNow = LP.Character
	local humNow = charNow and charNow:FindFirstChildOfClass("Humanoid")
	local introTime = (humNow == nil) or (os.clock() < skipTransUntil)
	skipHideIntroGuis(pg, introTime)
	if not introTime then
		skipRestoreIntroGuis()
	end
	if introTime then
		skipIntroPress()
	end
	skipResetCameraToCharacter()
	skipHandleButtons(pg)
end

task.spawn(function()
	while not unloaded do
		task.wait(0.6)
		if FeatureState.SkipLoading and isVipUnlocked() then
			pcall(skipTickOnce)
		end
	end
end)
	
end)()

-- ===== FAST VAULT / ALWAYS VAULT / UNLIMITED VAULT =====
-- Logic saja; atur lewat toggle hub atau getgenv().HanxVault.Fast / .Always / .Unlimited.
;(function()
	local RS = game:GetService("ReplicatedStorage")
	local CS = game:GetService("CollectionService")

	local old = SharedEnv.HanxVault
	if old and old.Stop then pcall(old.Stop) end
	local S = {
		Enabled = FeatureState.VaultEnabled == true,
		Mode = FeatureState.VaultMode or "Fast",
		Unlimited = FeatureState.VaultUnlimited == true,
		Fast = false,
		Always = false,
	}
	SharedEnv.HanxVault = S
	-- Mode Fast dan Always tidak bisa aktif bersamaan; Unlimited ikut toggle utama.
	local function applyModes()
		local en = FeatureState.VaultEnabled == true
		local always = (FeatureState.VaultMode or "Fast") == "Always"
		S.Enabled = en
		S.Mode = FeatureState.VaultMode or "Fast"
		S.Fast = en and not always
		S.Always = en and always
		S.Unlimited = en and FeatureState.VaultUnlimited == true
	end
	applyModes()

	local patched, conn = {}, nil
	local function patch(tbl, key)
		if type(tbl) ~= "table" or type(tbl[key]) ~= "function" then return end
		for _, p in ipairs(patched) do
			if p.t == tbl and p.k == key then return end
		end
		local orig = tbl[key]
		tbl[key] = function(self, ...)
			if not (S.Fast or S.Always) then return orig(self, ...) end
			local ok, _, _, dist = pcall(orig, self, ...)
			if S.Always then return true, "ready", 5 end
			return true, "ready", (ok and dist) or 15
		end
		patched[#patched + 1] = { t = tbl, k = key, o = orig }
	end

	local function install()
		pcall(function()
			local sv = RS:WaitForChild("Modules", 5)
			sv = sv and sv:WaitForChild("Survivors", 5)
			if not sv then return end
			local vaultMod = sv:WaitForChild("SurvivorVault", 5)
			if vaultMod then patch(require(vaultMod), "evaluate") end
			local animMod = sv:WaitForChild("SurvivorAnimationsController", 5)
			if animMod then patch(require(animMod), "_validateFastVault") end
		end)
		if getgc then -- cadangan
			pcall(function()
				for _, t in ipairs(getgc(true)) do
					if type(t) == "table" and rawget(t, "evaluate") and rawget(t, "REPEAT_WINDOW_TIME") then
						patch(t, "evaluate")
					end
				end
			end)
		end
	end

	task.spawn(function()
		for _ = 1, 20 do
			if #patched >= 2 then break end
			install()
			task.wait(0.5)
		end
	end)

	-- Unlimited Vault: cabut tag Blocked yang ada + yang baru muncul
	conn = CS:GetInstanceAddedSignal("Blocked"):Connect(function(inst)
		if S.Unlimited then pcall(function() CS:RemoveTag(inst, "Blocked") end) end
	end)
	task.spawn(function()
		while SharedEnv.HanxVault == S do
			if S.Unlimited then
				for _, inst in ipairs(CS:GetTagged("Blocked")) do
					pcall(function() CS:RemoveTag(inst, "Blocked") end)
				end
			end
			task.wait(0.5)
		end
	end)

	-- Mode Fast: hapus animasi vault. Mode Always: animasi tetap jalan.
	local Players = game:GetService("Players")
	local animTask = task.spawn(function()
		local lp = Players.LocalPlayer
		local lastAnim, animConn = nil, nil
		local function stopVaultTrack(tr)
			local nm = ""
			pcall(function()
				local a = tr.Animation
				nm = string.lower(tostring((a and a.Name) or "") .. " " .. tostring(tr.Name or ""))
			end)
			if string.find(nm, "vault", 1, true) then pcall(function() tr:Stop(0) end) end
		end
		while SharedEnv.HanxVault == S do
			if S.Fast then
				local ch = lp and lp.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				if animator and animator ~= lastAnim then
					if animConn then pcall(function() animConn:Disconnect() end) end
					lastAnim = animator
					animConn = animator.AnimationPlayed:Connect(function(tr)
						if S.Fast then stopVaultTrack(tr) end
					end)
				end
				if animator then
					local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
					if ok and type(tracks) == "table" then
						for _, tr in ipairs(tracks) do stopVaultTrack(tr) end
					end
				end
				task.wait(0.03)
			else
				if animConn then pcall(function() animConn:Disconnect() end) end
				animConn, lastAnim = nil, nil
				task.wait(0.2)
			end
		end
		if animConn then pcall(function() animConn:Disconnect() end) end
	end)

	S.Stop = function()
		if conn then conn:Disconnect() end
		if animTask then pcall(task.cancel, animTask) end
		for _, p in ipairs(patched) do pcall(function() p.t[p.k] = p.o end) end
		patched = {}
		if SharedEnv.HanxVault == S then SharedEnv.HanxVault = nil end
	end

	-- Bridge toggle hub ke logic vault.
	Callbacks["Survivor / VaultFast"] = function(v)
		FeatureState.VaultEnabled = (v == true)
		applyModes()
		refreshToggleVisuals()
	end
	Callbacks["Survivor / VaultModeFast"] = function(v)
		if v == true then
			FeatureState.VaultMode = "Fast"
		elseif FeatureState.VaultMode == "Fast" then
			FeatureState.VaultMode = "Always"
		end
		applyModes()
		refreshToggleVisuals()
	end
	Callbacks["Survivor / VaultModeAlways"] = function(v)
		if v == true then
			FeatureState.VaultMode = "Always"
		elseif FeatureState.VaultMode == "Always" then
			FeatureState.VaultMode = "Fast"
		end
		applyModes()
		refreshToggleVisuals()
	end
	Callbacks["Survivor / VaultUnlimited"] = function(v)
		FeatureState.VaultUnlimited = (v == true)
		applyModes()
		refreshToggleVisuals()
	end
end)()

-- ===== SILENT AIM BUTCHER (CHAIN THROW) =====
-- Logic saja; atur lewat toggle hub atau getgenv().HanxButcher.Enabled / .Prediction / .PredMultiplier / .Range / .Speed / .AimHeightOffset.
;(function()
	local Players = game:GetService("Players")
	local CS = game:GetService("CollectionService")
	local Teams = game:GetService("Teams")
	local RunService = game:GetService("RunService")
	local LP = Players.LocalPlayer

	local old = SharedEnv.HanxButcher
	if old and old.Stop then pcall(old.Stop) end
	local Cfg = {
		Enabled = FeatureState.ButcherVipEnabled == true,
		FreeEnabled = FeatureState.ButcherFreeEnabled == true,
		Prediction = FeatureState.ButcherPrediction ~= false,
		PredMultiplier = tonumber(FeatureState.ButcherPredMult) or 1.0,
		Range = tonumber(FeatureState.ButcherRange) or 50,
		Speed = tonumber(FeatureState.ButcherSpeed) or 140,
		AimHeightOffset = tonumber(FeatureState.ButcherAimHeight) or 0.5,
		LowHp = FeatureState.ButcherLowHp == true,
		AimHead = FeatureState.ButcherAimHead == true,
	}
	SharedEnv.HanxButcher = Cfg

	-- kecepatan datar (XZ) dihaluskan biar prediksi stabil
	local velCache = setmetatable({}, { __mode = "k" })
	local function smoothVel(hrp)
		local raw = hrp.AssemblyLinearVelocity
		local flat = Vector3.new(raw.X, 0, raw.Z)
		if flat.Magnitude > 50 then flat = flat.Unit * 50 end
		local c = velCache[hrp]
		if not c then velCache[hrp] = { v = flat }; return flat end
		local v = c.v:Lerp(flat, 0.5)
		if v.Magnitude < 0.5 then v = Vector3.zero end
		c.v = v
		return v
	end

	-- target yang masih bisa dilempar chain
	local function canLatch(char)
		if not char or not char.Parent then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		for _, a in ipairs({ "Knocked", "IsHooked", "IsCarried", "IsCarrying", "Trapped" }) do
			if char:GetAttribute(a) then return false end
		end
		return true
	end

	local KILLER_WORDS = { "killer", "murderer", "hunter", "assassin", "slasher", "psycho", "enemy" }
	local function isSurvivor(plr)
		if plr == LP then return false end
		local team = plr.Team
		if team then
			local n = team.Name:lower()
			for _, w in ipairs(KILLER_WORDS) do
				if n:find(w, 1, true) then return false end
			end
			return true
		end
		return #Teams:GetTeams() > 0
	end

	local function getTarget(range, preferLowHp)
		local my = LP.Character
		local myRoot = my and my:FindFirstChild("HumanoidRootPart")
		if not myRoot then return nil end
		local best, bestD, bestHp = nil, range, math.huge
		local function check(char)
			if not char or char == my or not canLatch(char) then return end
			local root = char:FindFirstChild("HumanoidRootPart")
			if not root then return end
			local d = (root.Position - myRoot.Position).Magnitude
			if d > range then return end
			if preferLowHp then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local hp = hum and hum.Health or math.huge
				if hp < bestHp then best, bestD, bestHp = root, d, hp end
			elseif d < bestD then
				best, bestD = root, d
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if isSurvivor(p) then check(p.Character) end
		end
		for _, bot in ipairs(CS:GetTagged("SurvivorBot")) do check(bot) end
		return best
	end

	-- ubah argumen ChainThrow: arg1 = Vector3 arah, atau arg3 = tabel {Origin, Direction}
	-- VIP: pakai semua setting. Free: aim dasar saja (tanpa prediksi, range 50, speed 140).
	local function redirect(args, isVip)
		local range = isVip and Cfg.Range or 50
		local speed = isVip and Cfg.Speed or 140
		local aimOff = isVip and Cfg.AimHeightOffset or 0.5
		local usePred = isVip and Cfg.Prediction and Cfg.PredMultiplier > 0
		local lowHp = isVip and Cfg.LowHp
		local aimHead = isVip and Cfg.AimHead
		local target = getTarget(range, lowHp)
		if not target then return false end
		local head = LP.Character and (LP.Character:FindFirstChild("Head") or LP.Character:FindFirstChild("HumanoidRootPart"))
		if not head then return false end

		local origin = head.Position
		local basePos = target.Position
		if aimHead then
			local tHead = target.Parent and target.Parent:FindFirstChild("Head")
			if tHead then basePos = tHead.Position end
		end
		local aim = basePos + Vector3.new(0, aimOff, 0)
		if usePred then
			local vel = smoothVel(target)
			-- 2 pass: hitung waktu tempuh, lead, lalu hitung ulang biar makin akurat.
			for _ = 1, 2 do
				local travel = math.min((aim - origin).Magnitude / math.max(speed, 1), 0.8)
				local lead = vel * travel * Cfg.PredMultiplier
				if lead.Magnitude > 20 then lead = lead.Unit * 20 end
				aim = basePos + Vector3.new(0, aimOff, 0) + lead
			end
		end
		local v = aim - origin
		if v.Magnitude < 0.001 then return false end
		local dir = v.Unit

		if typeof(args[1]) == "Vector3" then
			args[1] = dir
			return true
		end
		if type(args[1]) == "table" then
			if typeof(args[1].Origin) == "Vector3" then args[1].Origin = origin end
			if typeof(args[1].Direction) == "Vector3" then
				args[1].Direction = dir
				return true
			end
		end
		if type(args[3]) == "table" then
			if typeof(args[3].Origin) == "Vector3" then args[3].Origin = origin end
			if typeof(args[3].Direction) == "Vector3" then
				args[3].Direction = dir
				return true
			end
		end
		return false
	end

	-- Highlight putih ke target (sama seperti logic referensi).
	local highlight = Instance.new("Highlight")
	highlight.Name = "HanxButcherHighlight"
	highlight.FillColor = Color3.fromRGB(255, 255, 255)
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.FillTransparency = 0.6
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Adornee = nil
	pcall(function() highlight.Parent = workspace.CurrentCamera end)

	local alive = true
	local hooked = false

	task.spawn(function()
		while alive and highlight and highlight.Parent do
			local on = (Cfg.Enabled and isVipUnlocked()) or Cfg.FreeEnabled
			if on and not unloaded then
				local range = (Cfg.Enabled and isVipUnlocked()) and Cfg.Range or 50
				local t = getTarget(range)
				highlight.Adornee = t and t.Parent or nil
				task.wait(0.05)
			else
				highlight.Adornee = nil
				task.wait(0.5)
			end
		end
	end)

	local function installHook()
		if hooked then return end
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
		local okHook = pcall(function()
			local original
			original = hookmetamethod(game, "__namecall", (newcclosure or function(f) return f end)(function(self, ...)
				-- [FIX LAG] Jalur cepat: kalau fitur mati, langsung teruskan tanpa pcall lambat.
				if not (alive and not unloaded and (Cfg.FreeEnabled == true or (Cfg.Enabled and isVipUnlocked()))) then
					return original(self, ...)
				end
				local mOk, method = pcall(getnamecallmethod)
				if not mOk then return original(self, ...) end
				local vipOn = Cfg.Enabled and isVipUnlocked()
				if (vipOn or Cfg.FreeEnabled) and method == "FireServer" then
					local okC, cls, nm = pcall(function() return self.ClassName, self.Name end)
					if okC and cls == "RemoteEvent" and nm == "ChainThrow" then
						local args = table.pack(...)
						local ok, changed = pcall(redirect, args, vipOn)
						if ok and changed then
							if setnamecallmethod then setnamecallmethod(method) end
							return original(self, table.unpack(args, 1, args.n))
						end
					end
				end
				if (alive and not unloaded and (vipOn or Cfg.FreeEnabled)) and setnamecallmethod then setnamecallmethod(method) end
				return original(self, ...)
			end))
		end)
		hooked = okHook
	end
	-- Hook baru dipasang saat fitur dinyalakan, supaya client yang tidak memakai tidak berat.

	Cfg.Stop = function()
		alive = false
		pcall(function() highlight:Destroy() end)
		for k in pairs(Cfg) do Cfg[k] = nil end
	end
	Cfg.Hooked = hooked

	-- Bridge toggle hub ke logic butcher.
	Callbacks["Killer / ButcherFree"] = function(v)
		Cfg.FreeEnabled = (v == true)
		FeatureState.ButcherFreeEnabled = Cfg.FreeEnabled
		if Cfg.FreeEnabled then installHook() end
	end
	Callbacks["Killer / ButcherVip"] = function(v)
		local on = (v == true) and isVipUnlocked()
		Cfg.Enabled = on
		FeatureState.ButcherVipEnabled = on
		if on then installHook() end
	end
	Callbacks["Killer / ButcherPredict"] = function(v)
		Cfg.Prediction = (v == true)
		FeatureState.ButcherPrediction = Cfg.Prediction
	end
	Callbacks["Killer / ButcherPredMult"] = function(v)
		Cfg.PredMultiplier = safeClamp(tonumber(v) or 10, 0, 30) / 10
		FeatureState.ButcherPredMult = Cfg.PredMultiplier
	end
	Callbacks["Killer / ButcherRange"] = function(v)
		Cfg.Range = safeClamp(tonumber(v) or 50, 10, 200)
		FeatureState.ButcherRange = Cfg.Range
	end
	Callbacks["Killer / ButcherSpeed"] = function(v)
		Cfg.Speed = safeClamp(tonumber(v) or 140, 50, 300)
		FeatureState.ButcherSpeed = Cfg.Speed
	end
	Callbacks["Killer / ButcherAimH"] = function(v)
		Cfg.AimHeightOffset = safeClamp((tonumber(v) or 1) / 2, -2, 3)
		FeatureState.ButcherAimHeight = Cfg.AimHeightOffset
	end
	Callbacks["Killer / ButcherLowHp"] = function(v)
		Cfg.LowHp = (v == true)
		FeatureState.ButcherLowHp = Cfg.LowHp
	end
	Callbacks["Killer / ButcherAimHead"] = function(v)
		Cfg.AimHead = (v == true) and isVipUnlocked()
		FeatureState.ButcherAimHead = Cfg.AimHead
	end
end)()

-- ===== SILENT VEIL (SPEAR THROW AUTO AIM) — FREE + VIP =====
-- Logic V1 penuh: history tracker, deteksi berdiri/interaksi, prediksi gerak,
-- solver ballistic 5 iterasi + gravitasi, charge time, viewDelay, trail, hook SpearThrow.
-- FREE : target hanya di dalam lingkaran FOV, prediksi zigzag dasar, ringan saat aktif.
-- VIP  : tanpa FOV, lock target via panel melayang (Auto / Nearest / pilih player),
--        tombak lebih cepat + prediksi agresif anti zigzag.
;(function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UIS = game:GetService("UserInputService")
	local LP = Players.LocalPlayer
	local wrap = (type(newcclosure) == "function") and newcclosure or function(f) return f end
	local tr = function(s)
		local f = SharedEnv.HanxLangTranslate
		if type(f) == "function" then return f(s) end
		return s
	end

	local old = SharedEnv.HanxVeil
	if old and old.Stop then pcall(old.Stop) end

	local Cfg = {
		Enabled = FeatureState.VeilVipEnabled == true,
		FreeEnabled = FeatureState.VeilFreeEnabled == true,
		Predict = FeatureState.VeilVipPredict ~= false,
		Zigzag = FeatureState.VeilVipZig ~= false,
		Range = tonumber(FeatureState.VeilVipRange) or 500,
		Fov = tonumber(FeatureState.VeilVipFov) or 230,
		Speed = tonumber(FeatureState.VeilVipSpeed) or 280,
		Drop = tonumber(FeatureState.VeilVipDrop) or 0.5,
		ShowMarker = FeatureState.VeilVipMarker ~= false,
		ShowLine = FeatureState.VeilVipLine ~= false,
		Mode = "auto",
		LockedUserId = nil,
		LockedChar = nil,
	}
	SharedEnv.HanxVeil = Cfg

	local BAL = {
		SpawnOffset = 3,
		MinChargeTime = 0.3,
		FullChargeTime = 1,
		YVelClamp = 14,
		VelMagCap = 32,
		FreeFov = 230,
		FreeRange = 420,
		FreeSpeed = 215,
		TrailLife = 1.3,
	}

	local alive = true
	local hooked = false
	local target = nil
	local targetInfo = nil
	local tracker = { char = nil, samples = {} }
	local cleanupConns = {}
	local function addConn(c)
		table.insert(cleanupConns, c)
		return c
	end

	local function getGravity()
		local g = math.max(0, tonumber(workspace.Gravity) or 196.2)
		return Vector3.new(0, -g * math.clamp(tonumber(Cfg.Drop) or 0.5, 0, 1), 0)
	end

	local function getPingHalf()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" and ping > 0 then
			return math.clamp(ping * 0.5, 0, 0.25)
		end
		return 0.035
	end

	local function clampVelY(v)
		return Vector3.new(v.X, math.clamp(v.Y, -BAL.YVelClamp, BAL.YVelClamp), v.Z)
	end

	local function isKillerChar(char)
		if char:GetAttribute("Role") == "Killer" or char:GetAttribute("IsKiller") == true or char:GetAttribute("IsMonster") == true then return true end
		local plr = Players:GetPlayerFromCharacter(char)
		if plr ~= nil then return plr.Team ~= nil and plr.Team.Name == "Killer" end
		local okT, tagged = pcall(function()
			local cs = game:GetService("CollectionService")
			return cs:HasTag(char, "Killer") or cs:HasTag(char, "KillerBot") or cs:HasTag(char, "Monster")
		end)
		if okT and tagged then return true end
		local killersFolder = workspace:FindFirstChild("Killers")
		if killersFolder and char:IsDescendantOf(killersFolder) then return true end
		local n = string.lower(safeToString(char.Name, ""))
		for _, kw in ipairs({ "killer", "zombie", "slasher", "stalker", "hunter", "monster", "abysswalker", "masked" }) do
			if string.find(n, kw, 1, true) then return true end
		end
		return false
	end

	local function isSurvivorBot(char)
		if not char or not char:IsA("Model") then return false end
		if isKillerChar(char) then return false end
		local okT, tagged = pcall(function()
			local cs = game:GetService("CollectionService")
			return cs:HasTag(char, "SurvivorBot") or cs:HasTag(char, "Survivor")
		end)
		if okT and tagged then return true end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		local n = string.lower(safeToString(char.Name, ""))
		if string.find(n, "killer", 1, true) then return false end
		return true
	end

	-- Cache bot/NPC: scan workspace maksimal tiap 0.7 detik supaya tidak lag saat fitur aktif.
	local botCache, botCacheAt = {}, 0
	local function refreshBots()
		local now = os.clock()
		if now - botCacheAt < 0.7 then return botCache end
		botCacheAt = now
		local list, seen = {}, {}
		local function add(d)
			if d and not seen[d] and isSurvivorBot(d) then
				seen[d] = true
				list[#list + 1] = d
			end
		end
		pcall(function()
			local cs = game:GetService("CollectionService")
			for _, bot in ipairs(cs:GetTagged("SurvivorBot")) do add(bot) end
		end)
		for _, folderName in ipairs({ "Characters", "NPCs", "Bots", "Entities", "Survivors" }) do
			local F = workspace:FindFirstChild(folderName)
			if F then
				for _, d in ipairs(F:GetChildren()) do add(d) end
			end
		end
		local count = 0
		for _, d in ipairs(workspace:GetChildren()) do
			if d:IsA("Model") and add(d) then
				count = count + 1
				if count >= 40 then break end
			end
		end
		botCache = list
		return list
	end

	local function candidates(isVip, range)
		local list = {}
		local camera = workspace.CurrentCamera
		if not camera then return list end
		local center = camera.ViewportSize / 2
		local myChar = LP.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return list end
		local fovRadius = isVip and math.huge or math.clamp(tonumber(Cfg.Fov) or BAL.FreeFov, 100, 420)
		local function check(char)
			if not char or char == myChar then return end
			if isKillerChar(char) then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not (hum and hum.Health > 0 and hrp) then return end
			if char:GetAttribute("Immobile") or char:GetAttribute("IsHooked") or char:GetAttribute("Knocked") then return end
			local dist = (hrp.Position - myHRP.Position).Magnitude
			if dist > range then return end
			local px, onScreen = 1e9, false
			local s, vis = camera:WorldToViewportPoint(hrp.Position)
			if vis and s.Z > 0 then
				onScreen = true
				px = (Vector2.new(s.X, s.Y) - center).Magnitude
			end
			if not isVip then
				if not onScreen then return end
				if px > fovRadius then return end
			end
			list[#list + 1] = { char = char, hrp = hrp, hum = hum, px = px, dist = dist, onScreen = onScreen }
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP then check(plr.Character) end
		end
		for _, bot in ipairs(refreshBots()) do check(bot) end
		return list
	end

	local function findLocked()
		local char = Cfg.LockedChar
		local uid = Cfg.LockedUserId
		if uid then
			local plr = Players:GetPlayerByUserId(uid)
			if plr then char = plr.Character end
		end
		if not (char and char.Parent) then return nil end
		if isKillerChar(char) then return nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not (hum and hum.Health > 0 and hrp) then return nil end
		return char, hrp, hum
	end

	local function pick(list, mode)
		local n = #list
		if n == 0 then return nil end
		local best
		if mode == "nearest" then
			best = list[1]
			for i = 2, n do
				if list[i].dist < best.dist then best = list[i] end
			end
		else
			local bestOn
			for i = 1, n do
				local c = list[i]
				if c.onScreen and (not bestOn or c.px < bestOn.px) then bestOn = c end
			end
			if bestOn then
				best = bestOn
			else
				best = list[1]
				for i = 2, n do
					if list[i].dist < best.dist then best = list[i] end
				end
			end
		end
		if target and target ~= best.char then
			for i = 1, n do
				local c = list[i]
				if c.char == target then
					local a = (mode == "nearest") and c.dist or (c.onScreen and c.px or 1e8)
					local b = (mode == "nearest") and best.dist or (best.onScreen and best.px or 1e8)
					if a <= b + 8 then return c end
					break
				end
			end
		end
		return best
	end

	local function trackTarget(char, hrp)
		local now = os.clock()
		if tracker.char ~= char then tracker.char, tracker.samples = char, {} end
		local smp = tracker.samples
		smp[#smp + 1] = { t = now, p = hrp.Position }
		while #smp > 2 and now - smp[1].t > 0.9 do table.remove(smp, 1) end
	end

	local function windowVelocity(smp, window)
		local last = smp[#smp]
		local first = smp[1]
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= window then first = smp[i]; break end
		end
		local dt = last.t - first.t
		if dt < 0.03 then return nil end
		return (last.p - first.p) / dt
	end

	local INTERACT_ATTR = { "repair", "generator", "heal", "unhook", "rescu", "gate", "interact", "opening", "working", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }
	local INTERACT_ANIM = { "repair", "generator", "heal", "unhook", "rescue", "gate", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }

	local function isInteracting(char)
		local okA, attrs = pcall(function() return char:GetAttributes() end)
		if okA and type(attrs) == "table" then
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
						for _, key in ipairs(INTERACT_ATTR) do
							if n:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okT and type(tracks) == "table" then
				for _, t in ipairs(tracks) do
					local label = ""
					pcall(function()
						label = string.lower(tostring(t.Name) .. " " .. tostring(t.Animation and t.Animation.Name or ""))
					end)
					if label ~= "" then
						for _, key in ipairs(INTERACT_ANIM) do
							if label:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		return false
	end

	local function stationaryByHistory(char)
		local smp = tracker.samples
		if tracker.char ~= char or #smp < 6 then return false end
		local last = smp[#smp]
		local first
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= 0.5 then first = smp[i]; break end
		end
		if not first then return false end
		local d = last.p - first.p
		return Vector3.new(d.X, 0, d.Z).Magnitude < 0.9
	end

	-- Prediksi gerak: gabungkan window history pendek/panjang + velocity langsung.
	-- Saat zigzag agresif, window pendek + velocity langsung lebih dominan.
	local function estimateVelocity(char, hrp, aggressive)
		local live = hrp.AssemblyLinearVelocity or Vector3.zero
		local liveFlat = Vector3.new(live.X, 0, live.Z)
		local smp = tracker.samples
		if tracker.char == char and #smp >= 4 then
			local vLong = windowVelocity(smp, aggressive and 0.20 or 0.30)
			local vShort = windowVelocity(smp, aggressive and 0.09 or 0.14)
			local vNow = windowVelocity(smp, aggressive and 0.06 or 0.10) or vShort
			if vLong and vShort and vNow then
				local flatLong = Vector3.new(vLong.X, 0, vLong.Z)
				local flatShort = Vector3.new(vShort.X, 0, vShort.Z)
				local flatNow = Vector3.new(vNow.X, 0, vNow.Z)
				local noInput = false
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					pcall(function() noInput = hum.MoveDirection.Magnitude < 0.05 end)
				end
				local vel
				if flatNow.Magnitude < 1.2 and liveFlat.Magnitude < 2 then
					vel = Vector3.zero
				elseif noInput and flatShort.Magnitude < 4 and liveFlat.Magnitude < 4 then
					vel = Vector3.zero
				elseif flatShort.Magnitude < flatLong.Magnitude * 0.45 and liveFlat.Magnitude < flatLong.Magnitude * 0.6 then
					vel = (vNow + live) * 0.5
				else
					local cosA = 1
					if flatLong.Magnitude > 1 and flatShort.Magnitude > 1 then
						cosA = flatLong.Unit:Dot(flatShort.Unit)
					end
					if aggressive then
						-- zigzag: ikuti arah terbaru secepat mungkin
						if liveFlat.Magnitude > 1 then
							vel = vNow * 0.35 + live * 0.65
						else
							vel = vLong * 0.15 + vShort * 0.85
						end
					elseif cosA < 0.5 and liveFlat.Magnitude > 1 and flatShort.Unit:Dot(liveFlat.Unit) > 0.5 then
						vel = (vNow + live) * 0.5
					else
						vel = vLong * 0.3 + vShort * 0.7
						if liveFlat.Magnitude > 2 then
							vel = vel * 0.6 + live * 0.4
						end
					end
				end
				if vel.Magnitude > BAL.VelMagCap then
					vel = vel.Unit * BAL.VelMagCap
				end
				return vel
			end
		end
		local fallback = live
		if fallback.Magnitude > BAL.VelMagCap then
			fallback = fallback.Unit * BAL.VelMagCap
		end
		return fallback
	end

	-- Solver ballistic: prediksi posisi target (termasuk zigzag), kompensasi ping,
	-- lalu hitung arah lempar dengan gravitasi map.
	-- Kecepatan lempar ditentukan server dari charge (maks sekitar 180). Arah saja yang kita kirim.
	-- Solver memakai model V1 yang sudah terbukti: maks 180, turun ke 150 saat jauh.
	local function solveThrow(targetChar, origin, chargeTime, isVip)
		local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end
		local dist = (hrp.Position - origin).Magnitude
		local farFactor = math.clamp((dist - 45) / 35, 0, 1)
		local baseSpeed
		if isVip then
			baseSpeed = math.clamp(tonumber(Cfg.Speed) or 180, 60, 180)
		else
			baseSpeed = math.clamp(BAL.FreeSpeed, 60, 180)
		end
		local speed = baseSpeed + (math.min(150, baseSpeed) - baseSpeed) * farFactor
		local launchSpeed = math.clamp((chargeTime or BAL.FullChargeTime) * speed, 1, speed)
		local gVec = getGravity()
		local gMag = math.abs(gVec.Y)
		local latency = getPingHalf() + 0.07 + 0.07 * farFactor
		local aimPoint = hrp.Position + Vector3.new(0, 0.2, 0)

		local vel = Vector3.zero
		local doPredict = isVip and (Cfg.Predict ~= false) or (not isVip)
		local aggressive = isVip and (Cfg.Zigzag ~= false)
		if doPredict and not (isInteracting(targetChar) or stationaryByHistory(targetChar)) then
			vel = estimateVelocity(targetChar, hrp, aggressive)
		end
		local predMult = 1.1 + 0.3 * farFactor
		local predVel = clampVelY(vel * predMult)
		if predVel.Magnitude > BAL.VelMagCap then
			predVel = predVel.Unit * BAL.VelMagCap
		end

		local rel = aimPoint + predVel * latency - origin
		local t = math.max(0.04, rel.Magnitude / launchSpeed)
		local ballisticOK = true
		for _ = 1, 5 do
			local toTarget = aimPoint + predVel * (t + latency) - origin
			local hMag = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
			local yOff = toTarget.Y
			local a = 0.25 * gMag * gMag
			local b = yOff * gMag - launchSpeed * launchSpeed
			local c = hMag * hMag + yOff * yOff
			local disc = b * b - 4 * a * c
			if gMag < 0.001 then
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
			elseif disc >= 0 then
				local r = (-b - math.sqrt(disc)) / (2 * a)
				if r > 0 then t = math.sqrt(r) else t = math.max(0.04, toTarget.Magnitude / launchSpeed) end
			else
				ballisticOK = false
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
				break
			end
		end

		local finalRel = (aimPoint + predVel * (t + latency)) - origin
		if not ballisticOK and gMag > 0.001 then
			local flat = Vector3.new(finalRel.X, 0, finalRel.Z)
			local flatDir = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
			local num = launchSpeed * launchSpeed - 2 * gMag * finalRel.Y
			local angle = num > 0 and math.atan(launchSpeed / math.sqrt(num)) or math.rad(45)
			local dir = (flatDir * math.cos(angle) + Vector3.new(0, math.sin(angle), 0)).Unit
			return dir, launchSpeed
		end
		local dirVec = (finalRel - 0.5 * gVec * t * t) / t
		if dirVec.Magnitude < 0.001 then return nil end
		return dirVec.Unit, launchSpeed
	end

	local function isSpearActive(char)
		if not char then return false end
		local morph = char:GetAttribute("MorphedKiller")
		if morph == "Veil" or char:GetAttribute("Veil") == true then return true end
		if char:GetAttribute("spearmode") == true or char:GetAttribute("VeilSpearEquipped") == true then return true end
		local spear = char:FindFirstChild("Spear")
		if spear then
			local inner = spear:FindFirstChild("Spear")
			if inner and inner:IsA("BasePart") then return inner.Transparency < 0.5 end
			return true
		end
		return false
	end

	local endAttackCache, endAttackAnims, endAttackSearched = nil, nil, false
	local function ensureChargeFn()
		local char = LP.Character
		local anims = char and char:FindFirstChild("Animations")
		if not anims then return end
		if type(getgc) ~= "function" or type(getupvalues) ~= "function" then return end
		if endAttackAnims ~= anims then
			endAttackAnims, endAttackCache, endAttackSearched = anims, nil, false
		end
		if endAttackCache or endAttackSearched then return end
		endAttackSearched = true
		pcall(function()
			for _, fn in ipairs(getgc()) do
				if type(fn) == "function" and (not islclosure or islclosure(fn)) then
					if debug.info(fn, "n") == "endAttack" and getfenv(fn).script == anims then
						endAttackCache = fn
						break
					end
				end
			end
		end)
	end

	local function getChargeTime()
		if not endAttackCache then return BAL.FullChargeTime end
		local ok, ups = pcall(getupvalues, endAttackCache)
		if ok and ups then
			local isThrown = ups[2] == true
			local startTime = tonumber(ups[9]) or 0
			if isThrown and startTime > 0 then
				return math.max(BAL.MinChargeTime, workspace:GetServerTimeNow() - startTime)
			end
		end
		return BAL.FullChargeTime
	end

	local viewDelayFn = nil
	task.spawn(function()
		for _ = 1, 16 do
			if not alive or unloaded or viewDelayFn then return end
			pcall(function()
				local mods = ReplicatedStorage:FindFirstChild("Modules")
				local world = mods and mods:FindFirstChild("World")
				local vis = world and world:FindFirstChild("ProjectileVisualsClient")
				if vis and vis:IsA("ModuleScript") then
					local m = require(vis)
					if m and type(m.viewDelay) == "function" then viewDelayFn = m.viewDelay end
				end
			end)
			task.wait(0.25)
		end
	end)

	-- Trail visual tombak (beam, hanya saat lempar).
	local function showTrail(origin, dir, speed)
		if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return end
		speed = tonumber(speed) or 200
		task.spawn(function()
			local gravity = getGravity()
			local v0 = dir.Unit * speed
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
			local ignore = {}
			if LP.Character then ignore[#ignore + 1] = LP.Character end
			params.FilterDescendantsInstances = ignore

			local points = { origin }
			local prev = origin
			local steps, dt = 120, 0.0175
			for i = 1, steps do
				local tt = i * dt
				local nxt = origin + v0 * tt + 0.5 * gravity * tt * tt
				local delta = nxt - prev
				local stop = false
				if delta.Magnitude > 0.01 then
					local hit = workspace:Raycast(prev, delta, params)
					if hit then nxt = hit.Position; stop = true end
				end
				points[#points + 1] = nxt
				prev = nxt
				if stop then break end
			end
			if #points < 2 then return end

			local folder = Instance.new("Folder")
			folder.Name = "Hanx_SpearTrail"
			folder.Parent = workspace
			local terrain = workspace.Terrain
			local p0, p3 = points[1], points[#points]
			local totalTime = (#points - 1) * dt
			local quadraticControl = origin + v0 * (totalTime * 0.5)
			local c0 = p0 + (quadraticControl - p0) * (2 / 3)
			local c1 = p3 + (quadraticControl - p3) * (2 / 3)
			local function frameAt(pos, direction)
				local right = direction.Magnitude > 0.001 and direction.Unit or Vector3.xAxis
				local refUp = math.abs(right:Dot(Vector3.yAxis)) > 0.98 and Vector3.xAxis or Vector3.yAxis
				local back = right:Cross(refUp).Unit
				local up = back:Cross(right).Unit
				return CFrame.fromMatrix(pos, right, up, back)
			end
			local a0 = Instance.new("Attachment")
			a0.Name = "TrailStart"
			a0.Parent = terrain
			a0.WorldCFrame = frameAt(p0, c0 - p0)
			local a1 = Instance.new("Attachment")
			a1.Name = "TrailEnd"
			a1.Parent = terrain
			a1.WorldCFrame = frameAt(p3, c1 - p3)
			local function makeBeam(name, color, w0, w1, trans, emission)
				local b = Instance.new("Beam")
				b.Name = name
				b.Attachment0, b.Attachment1 = a0, a1
				b.CurveSize0 = (c0 - p0).Magnitude
				b.CurveSize1 = (c1 - p3).Magnitude
				b.Color = ColorSequence.new(color)
				b.LightEmission = emission
				b.LightInfluence = 0
				b.FaceCamera = true
				b.Segments = 48
				b.Width0, b.Width1 = w0, w1
				b.Transparency = NumberSequence.new(trans)
				b.Parent = folder
				return b
			end
			local glow = makeBeam("VeilGlow", Color3.fromRGB(135, 55, 255), 2.8, 1.8, 0.55, 1)
			local outline = makeBeam("VeilOutline", Color3.fromRGB(8, 6, 14), 1.5, 1.0, 0.08, 0.7)
			local core = makeBeam("VeilCore", Color3.fromRGB(205, 135, 255), 1.25, 0.85, 0.03, 1)
			local started = os.clock()
			while folder.Parent and alive and not unloaded do
				local alpha = (os.clock() - started) / BAL.TrailLife
				if alpha >= 1 then break end
				local function fade(base) return NumberSequence.new(math.clamp(base + alpha * (1 - base), 0, 1)) end
				glow.Transparency = fade(0.55)
				outline.Transparency = fade(0.08)
				core.Transparency = fade(0.03)
				RunService.Heartbeat:Wait()
			end
			if folder.Parent then folder:Destroy() end
			a0:Destroy()
			a1:Destroy()
		end)
	end

	local function applyPayload(payload, origin, dir, speed)
		payload.Origin = origin
		payload.Direction = dir
		if payload.Velocity ~= nil then payload.Velocity = dir * speed end
		if viewDelayFn then pcall(function() payload.ViewDelay = viewDelayFn(origin, dir) end) end
	end

	local function handleSpear(args, isVip)
		local camera = workspace.CurrentCamera
		local char = LP.Character
		if not (camera and char and isSpearActive(char)) then return nil end
		local targetChar = target
		local payload = type(args[1]) == "table" and args[1] or nil
		local origin
		if payload and typeof(payload.Origin) == "Vector3" then
			origin = payload.Origin
		elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
			origin = args[1]
		elseif typeof(args[1]) == "Vector3" and type(args[2]) == "number" and typeof(args[3]) == "Vector3" then
			origin = args[3]
		else
			origin = camera.CFrame.Position + camera.CFrame.LookVector * BAL.SpawnOffset
		end

		local speedForm = payload == nil and typeof(args[1]) == "Vector3" and type(args[2]) == "number"
		local charge = speedForm and BAL.FullChargeTime or getChargeTime()
		local trailOrigin, trailDir, trailSpeed

		-- Free tidak boleh kena target di luar lingkaran FOV: cek ulang tepat sebelum lempar.
		local canHit = false
		if targetChar and targetChar.Parent then
			if isVip then
				canHit = true
			else
				local hrp = targetChar:FindFirstChild("HumanoidRootPart")
				if hrp then
					local s, vis = camera:WorldToViewportPoint(hrp.Position)
					if vis and s.Z > 0 then
						local fovR = math.clamp(tonumber(Cfg.Fov) or BAL.FreeFov, 100, 420)
						local px = (Vector2.new(s.X, s.Y) - camera.ViewportSize / 2).Magnitude
						canHit = px <= fovR
					end
				end
			end
		end

		if canHit then
			local dir, speed = solveThrow(targetChar, origin, charge, isVip)
			if dir then
				local redirected = false
				if payload then
					local ok = pcall(applyPayload, payload, origin, dir, speed)
					if ok then
						redirected = true
					else
						local clone = table.clone and table.clone(payload) or nil
						if clone and pcall(applyPayload, clone, origin, dir, speed) then
							args[1] = clone
							redirected = true
						end
					end
				elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
					args[1], args[2] = origin, dir
					redirected = true
				elseif speedForm then
					args[1], args[2] = dir, speed
					redirected = true
				elseif typeof(args[1]) == "Vector3" then
					args[1] = dir
					redirected = true
				end
				if redirected then
					trailOrigin, trailDir, trailSpeed = origin, dir, speed
				end
			end
		end

		if not trailOrigin then
			if payload and typeof(payload.Direction) == "Vector3" then
				trailOrigin = origin
				trailDir = payload.Direction
				trailSpeed = typeof(payload.Velocity) == "Vector3" and payload.Velocity.Magnitude or 200
			elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
				trailOrigin, trailDir = args[1], args[2]
				trailSpeed = 200
			end
		end
		return trailOrigin, trailDir, trailSpeed
	end

	local function installHook()
		if hooked then return end
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
		local okHook = pcall(function()
			local original
			original = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				-- [FIX LAG] Jalur cepat: kalau fitur mati, langsung teruskan tanpa pcall lambat.
				if not (alive and not unloaded and (Cfg.FreeEnabled == true or (Cfg.Enabled and isVipUnlocked()))) then
					return original(self, ...)
				end
				local mOk, method = pcall(getnamecallmethod)
				if not mOk then return original(self, ...) end
				local vipOn = Cfg.Enabled and isVipUnlocked()
				if (vipOn or Cfg.FreeEnabled) and method == "FireServer" then
					local okC, nm = pcall(function() return self.Name end)
					if okC and type(nm) == "string" and string.lower(nm) == "spearthrow" then
						local notCaller = true
						pcall(function() notCaller = not (checkcaller and checkcaller()) end)
						if notCaller then
							local args = table.pack(...)
							local tO, tD, tS
							pcall(function() tO, tD, tS = handleSpear(args, vipOn) end)
							if setnamecallmethod then pcall(setnamecallmethod, method) end
							local ret = original(self, table.unpack(args, 1, args.n))
							if tO then task.defer(showTrail, tO, tD, tS) end
							return ret
						end
					end
				end
				if setnamecallmethod then pcall(setnamecallmethod, method) end
				return original(self, ...)
			end))
		end)
		hooked = okHook
	end

	-- ===== VISUAL: marker, garis target, lingkaran FOV =====
	local guiParent
	pcall(function() guiParent = (gethui and gethui()) or game:GetService("CoreGui") end)
	guiParent = guiParent or LP:WaitForChild("PlayerGui")

	local sg = Instance.new("ScreenGui")
	sg.Name = "HanxVeilVisuals"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = guiParent

	local VEIL_COLOR = Color3.fromRGB(120, 140, 255)

	local line = Instance.new("Frame")
	line.Name = "TargetLine"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = VEIL_COLOR
	line.BackgroundTransparency = 0.25
	line.BorderSizePixel = 0
	line.Visible = false
	line.Parent = sg

	local marker = Instance.new("BillboardGui")
	marker.Name = "HanxVeilMarker"
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.ResetOnSpawn = false
	marker.Size = UDim2.fromOffset(48, 48)
	marker.Enabled = false
	local markerCircle = Instance.new("Frame")
	markerCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	markerCircle.Position = UDim2.fromScale(0.5, 0.5)
	markerCircle.Size = UDim2.fromScale(1, 1)
	markerCircle.BackgroundTransparency = 1
	markerCircle.BorderSizePixel = 0
	markerCircle.Parent = marker
	Instance.new("UICorner", markerCircle).CornerRadius = UDim.new(1, 0)
	local markerStroke = Instance.new("UIStroke")
	markerStroke.Color = VEIL_COLOR
	markerStroke.Thickness = 2
	markerStroke.Transparency = 0.05
	markerStroke.Parent = markerCircle
	local markerDot = Instance.new("Frame")
	markerDot.AnchorPoint = Vector2.new(0.5, 0.5)
	markerDot.Position = UDim2.fromScale(0.5, 0.5)
	markerDot.Size = UDim2.fromOffset(5, 5)
	markerDot.BackgroundColor3 = VEIL_COLOR
	markerDot.BorderSizePixel = 0
	markerDot.Parent = marker
	Instance.new("UICorner", markerDot).CornerRadius = UDim.new(1, 0)

	-- Kotak sudut untuk VIP: tengah kosong, hanya 4 bracket sudut (tanpa laser, tanpa lingkaran).
	local boxMarker = Instance.new("BillboardGui")
	boxMarker.Name = "HanxVeilBox"
	boxMarker.AlwaysOnTop = true
	boxMarker.LightInfluence = 0
	boxMarker.ResetOnSpawn = false
	boxMarker.Size = UDim2.fromOffset(56, 56)
	boxMarker.Enabled = false
	local function addBoxBar(anchor, pos, size)
		local bar = Instance.new("Frame")
		bar.AnchorPoint = anchor
		bar.Position = pos
		bar.Size = size
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = VEIL_COLOR
		bar.BackgroundTransparency = 0.05
		bar.Parent = boxMarker
		return bar
	end
	local BOX_LEN, BOX_THICK = 0.28, 2
	for _, corner in ipairs({
		{ Vector2.new(0, 0), UDim2.fromScale(0, 0) },
		{ Vector2.new(1, 0), UDim2.fromScale(1, 0) },
		{ Vector2.new(0, 1), UDim2.fromScale(0, 1) },
		{ Vector2.new(1, 1), UDim2.fromScale(1, 1) },
	}) do
		addBoxBar(corner[1], corner[2], UDim2.new(BOX_LEN, 0, 0, BOX_THICK))
		addBoxBar(corner[1], corner[2], UDim2.new(0, BOX_THICK, BOX_LEN, 0))
	end

	-- Lingkaran FOV untuk FREE
	local fovGui = Instance.new("ScreenGui")
	fovGui.Name = "HanxVeilFovCircle"
	fovGui.ResetOnSpawn = false
	fovGui.IgnoreGuiInset = true
	fovGui.DisplayOrder = 18
	fovGui.Parent = guiParent
	local fovRing = Instance.new("Frame")
	fovRing.Name = "FovRing"
	fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
	fovRing.Position = UDim2.fromScale(0.5, 0.5)
	fovRing.BackgroundTransparency = 1
	fovRing.BorderSizePixel = 0
	fovRing.Visible = false
	fovRing.Parent = fovGui
	Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke")
	fovStroke.Color = Color3.fromRGB(190, 115, 255)
	fovStroke.Thickness = 2
	fovStroke.Transparency = 0.15
	fovStroke.Parent = fovRing

	-- ===== FLOATING MINI LOCK TARGET (VIP, ramah HP, ikon Lucide/vektor) =====
	local lockState = { lockedName = nil, mode = "auto" }
	local lockGui = Instance.new("ScreenGui")
	lockGui.Name = "HanxVeilLock"
	lockGui.ResetOnSpawn = false
	lockGui.IgnoreGuiInset = true
	lockGui.DisplayOrder = 45
	lockGui.Parent = guiParent

	local PANEL_W, PANEL_H = 250, 332
	local floatBtn = Instance.new("TextButton")
	floatBtn.Name = "VeilFloatButton"
	floatBtn.AutoButtonColor = false
	floatBtn.Text = ""
	floatBtn.Size = UDim2.fromOffset(58, 58)
	floatBtn.BackgroundColor3 = Color3.fromRGB(24, 20, 42)
	floatBtn.BorderSizePixel = 0
	floatBtn.Visible = false
	floatBtn.Parent = lockGui
	Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(1, 0)
	local floatGrad = Instance.new("UIGradient")
	floatGrad.Color = ColorSequence.new(Color3.fromRGB(92, 84, 160), Color3.fromRGB(84, 104, 150))
	floatGrad.Rotation = 135
	floatGrad.Parent = floatBtn
	local floatStroke = Instance.new("UIStroke")
	floatStroke.Color = Color3.fromRGB(140, 134, 190)
	floatStroke.Thickness = 1.5
	floatStroke.Transparency = 0.25
	floatStroke.Parent = floatBtn
	if type(addIcon) == "function" then addIcon(floatBtn, "crosshair", 26, Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end
	local floatDot = Instance.new("Frame")
	floatDot.Name = "LockDot"
	floatDot.AnchorPoint = Vector2.new(0.5, 0.5)
	floatDot.Position = UDim2.new(1, -8, 1, -8)
	floatDot.Size = UDim2.fromOffset(13, 13)
	floatDot.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
	floatDot.BorderSizePixel = 0
	floatDot.Visible = false
	floatDot.Parent = floatBtn
	Instance.new("UICorner", floatDot).CornerRadius = UDim.new(1, 0)
	local floatDotStroke = Instance.new("UIStroke")
	floatDotStroke.Color = Color3.fromRGB(24, 20, 42)
	floatDotStroke.Thickness = 2
	floatDotStroke.Parent = floatDot

	local panel = Instance.new("Frame")
	panel.Name = "VeilLockPanel"
	panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
	panel.BackgroundColor3 = Color3.fromRGB(17, 14, 28)
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Active = true
	panel.Parent = lockGui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(120, 90, 230)
	panelStroke.Thickness = 1.2
	panelStroke.Transparency = 0.35
	panelStroke.Parent = panel
	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingTop = UDim.new(0, 10)
	panelPad.PaddingBottom = UDim.new(0, 10)
	panelPad.PaddingLeft = UDim.new(0, 10)
	panelPad.PaddingRight = UDim.new(0, 10)
	panelPad.Parent = panel

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 34)
	header.BackgroundTransparency = 1
	header.Parent = panel
	local headIcon = Instance.new("Frame")
	headIcon.Size = UDim2.fromOffset(26, 26)
	headIcon.BackgroundColor3 = Color3.fromRGB(45, 34, 82)
	headIcon.BorderSizePixel = 0
	headIcon.Parent = header
	Instance.new("UICorner", headIcon).CornerRadius = UDim.new(0, 8)
	if type(addIcon) == "function" then addIcon(headIcon, "crosshair", 16, Color3.fromRGB(200, 185, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end
	local headTitle = Instance.new("TextLabel")
	headTitle.BackgroundTransparency = 1
	headTitle.Position = UDim2.fromOffset(34, 0)
	headTitle.Size = UDim2.new(1, -70, 1, 0)
	headTitle.Text = "SILENT VEIL"
	headTitle.TextColor3 = Color3.fromRGB(240, 236, 255)
	headTitle.TextSize = 13
	headTitle.Font = Enum.Font.GothamBold
	headTitle.TextXAlignment = Enum.TextXAlignment.Left
	headTitle.Parent = header
	local closeBtn = Instance.new("TextButton")
	closeBtn.AutoButtonColor = false
	closeBtn.Text = ""
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(30, 30)
	closeBtn.BackgroundColor3 = Color3.fromRGB(32, 27, 52)
	closeBtn.BorderSizePixel = 0
	closeBtn.Parent = header
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 9)
	if type(addIcon) == "function" then addIcon(closeBtn, "x", 14, Color3.fromRGB(200, 195, 220), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end

	local statusLabel = Instance.new("TextLabel")
	statusLabel.BackgroundTransparency = 1
	statusLabel.Position = UDim2.fromOffset(0, 38)
	statusLabel.Size = UDim2.new(1, 0, 0, 20)
	statusLabel.Text = ""
	statusLabel.TextColor3 = Color3.fromRGB(160, 150, 200)
	statusLabel.TextSize = 11
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.Parent = panel

	local modeRow = Instance.new("Frame")
	modeRow.Position = UDim2.fromOffset(0, 64)
	modeRow.Size = UDim2.new(1, 0, 0, 40)
	modeRow.BackgroundTransparency = 1
	modeRow.Parent = panel

	local function makeModeButton(text, iconName, xPos, xSize)
		local b = Instance.new("TextButton")
		b.AutoButtonColor = false
		b.Text = ""
		b.Position = UDim2.fromOffset(xPos, 0)
		b.Size = UDim2.new(xSize, 0, 1, 0)
		b.BackgroundColor3 = Color3.fromRGB(30, 25, 48)
		b.BorderSizePixel = 0
		b.Parent = modeRow
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(70, 60, 110)
		st.Thickness = 1
		st.Parent = b
		if type(addIcon) == "function" then addIcon(b, iconName, 15, Color3.fromRGB(215, 208, 240), UDim2.fromOffset(12, 0), Vector2.new(0, 0.5)) end
		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(32, 0)
		lbl.Size = UDim2.new(1, -34, 1, 0)
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(235, 230, 250)
		lbl.TextSize = 12
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = b
		return b, st
	end
	local autoBtn, autoStroke = makeModeButton("Auto", "navigation", 0, 0.485)
	local nearBtn, nearStroke = makeModeButton("Nearest", "locate-fixed", 0.515, 0.485)

	local unlockBtn = Instance.new("TextButton")
	unlockBtn.AutoButtonColor = false
	unlockBtn.Text = ""
	unlockBtn.Position = UDim2.fromOffset(0, 110)
	unlockBtn.Size = UDim2.new(1, 0, 0, 34)
	unlockBtn.BackgroundColor3 = Color3.fromRGB(52, 30, 60)
	unlockBtn.BorderSizePixel = 0
	unlockBtn.Visible = false
	unlockBtn.Parent = panel
	Instance.new("UICorner", unlockBtn).CornerRadius = UDim.new(0, 10)
	local unlockStroke = Instance.new("UIStroke")
	unlockStroke.Color = Color3.fromRGB(190, 100, 170)
	unlockStroke.Thickness = 1
	unlockStroke.Transparency = 0.3
	unlockStroke.Parent = unlockBtn
	if type(addIcon) == "function" then addIcon(unlockBtn, "lock-open", 15, Color3.fromRGB(255, 190, 230), UDim2.fromOffset(12, 0), Vector2.new(0, 0.5)) end
	local unlockLbl = Instance.new("TextLabel")
	unlockLbl.BackgroundTransparency = 1
	unlockLbl.Position = UDim2.fromOffset(32, 0)
	unlockLbl.Size = UDim2.new(1, -34, 1, 0)
	unlockLbl.Text = "Release Lock"
	unlockLbl.TextColor3 = Color3.fromRGB(255, 220, 240)
	unlockLbl.TextSize = 12
	unlockLbl.Font = Enum.Font.GothamMedium
	unlockLbl.TextXAlignment = Enum.TextXAlignment.Left
	unlockLbl.Parent = unlockBtn

	local listLabel = Instance.new("TextLabel")
	listLabel.BackgroundTransparency = 1
	listLabel.Position = UDim2.fromOffset(2, 112)
	listLabel.Size = UDim2.new(1, -4, 0, 18)
	listLabel.Text = "SURVIVORS IN SERVER"
	listLabel.TextColor3 = Color3.fromRGB(135, 125, 180)
	listLabel.TextSize = 10
	listLabel.Font = Enum.Font.GothamBold
	listLabel.TextXAlignment = Enum.TextXAlignment.Left
	listLabel.Visible = true
	listLabel.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "TargetList"
	scroll.Position = UDim2.fromOffset(0, 134)
	scroll.Size = UDim2.new(1, 0, 1, -134)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(130, 100, 230)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarImageTransparency = 0.2
	scroll.Parent = panel
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 6)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scroll

	local lockConns = {}

	local function setPanelsVisible()
		local vipOn = Cfg.Enabled and isVipUnlocked()
		floatBtn.Visible = vipOn
		if not vipOn then panel.Visible = false end
	end

	local function positionPanel()
		local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
		local bx = floatBtn.Position.X.Offset
		local by = floatBtn.Position.Y.Offset
		local px = bx - PANEL_W - 10
		if px < 8 then px = bx + 58 + 10 end
		if px + PANEL_W > vp.X - 8 then px = math.max(8, vp.X - PANEL_W - 8) end
		local py = math.clamp(by + 29 - PANEL_H / 2, 8, math.max(8, vp.Y - PANEL_H - 8))
		panel.Position = UDim2.fromOffset(px, py)
	end

	local function updateLockUI()
		local locked = Cfg.LockedUserId or Cfg.LockedChar
		if locked then
			local nm = lockState.lockedName or "Target"
			statusLabel.Text = tr("Terkunci") .. ": " .. nm
		else
			statusLabel.Text = (Cfg.Mode == "nearest") and tr("Mode: terdekat") or tr("Mode: otomatis")
		end
		unlockBtn.Visible = locked ~= nil
		listLabel.Position = UDim2.fromOffset(2, locked and 148 or 112)
		scroll.Position = UDim2.fromOffset(0, locked and 170 or 134)
		scroll.Size = UDim2.new(1, 0, 1, locked and -170 or -134)
		local autoOn = Cfg.Mode ~= "nearest"
		autoBtn.BackgroundColor3 = autoOn and Color3.fromRGB(64, 42, 130) or Color3.fromRGB(30, 25, 48)
		autoStroke.Color = autoOn and Color3.fromRGB(138, 126, 194) or Color3.fromRGB(70, 60, 110)
		autoStroke.Transparency = autoOn and 0 or 0.4
		nearBtn.BackgroundColor3 = (not autoOn) and Color3.fromRGB(64, 42, 130) or Color3.fromRGB(30, 25, 48)
		nearStroke.Color = (not autoOn) and Color3.fromRGB(138, 126, 194) or Color3.fromRGB(70, 60, 110)
		nearStroke.Transparency = (not autoOn) and 0 or 0.4
		floatDot.Visible = locked ~= nil
		floatDot.BackgroundColor3 = locked and Color3.fromRGB(70, 230, 140) or Color3.fromRGB(90, 90, 110)
		floatDotStroke.Parent = floatDot
	end

	local refreshList
	local function lockTo(char, displayName)
		if char then
			local plr = Players:GetPlayerFromCharacter(char)
			Cfg.LockedChar = char
			Cfg.LockedUserId = plr and plr.UserId or nil
			lockState.lockedName = displayName or (plr and plr.DisplayName) or char.Name
		else
			Cfg.LockedChar = nil
			Cfg.LockedUserId = nil
			lockState.lockedName = nil
		end
		updateLockUI()
		pcall(refreshList)
	end

	local function rebuildList()
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
		end
		local myChar = LP.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local entries, seen = {}, {}
		local function consider(char)
			if not char or char == myChar or seen[char] then return end
			seen[char] = true
			if isKillerChar(char) then return end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not (hum and hum.Health > 0 and hrp) then return end
			local plr = Players:GetPlayerFromCharacter(char)
			local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude + 0.5) or 0
			entries[#entries + 1] = {
				char = char,
				name = plr and plr.DisplayName or char.Name,
				dist = dist,
			}
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP then consider(plr.Character) end
		end
		for _, bot in ipairs(refreshBots()) do consider(bot) end
		table.sort(entries, function(a, b) return a.dist < b.dist end)
		if #entries == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 40)
			empty.BackgroundTransparency = 1
			empty.Text = tr("Belum ada survivor")
			empty.TextColor3 = Color3.fromRGB(120, 112, 160)
			empty.TextSize = 11
			empty.Font = Enum.Font.Gotham
			empty.Parent = scroll
			return
		end
		local lockedChar = Cfg.LockedChar
		if Cfg.LockedUserId then
			local plr = Players:GetPlayerByUserId(Cfg.LockedUserId)
			lockedChar = plr and plr.Character or lockedChar
		end
		for i, e in ipairs(entries) do
			local selected = (e.char == lockedChar)
			local row = Instance.new("TextButton")
			row.AutoButtonColor = false
			row.Text = ""
			row.LayoutOrder = i
			row.Size = UDim2.new(1, -4, 0, 42)
			row.BackgroundColor3 = selected and Color3.fromRGB(58, 40, 110) or Color3.fromRGB(28, 24, 44)
			row.BorderSizePixel = 0
			row.Parent = scroll
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = selected and Color3.fromRGB(138, 126, 194) or Color3.fromRGB(55, 48, 82)
			rowStroke.Thickness = 1
			rowStroke.Transparency = selected and 0 or 0.5
			rowStroke.Parent = row
			local avatar = Instance.new("Frame")
			avatar.AnchorPoint = Vector2.new(0, 0.5)
			avatar.Position = UDim2.fromOffset(8, 0)
			avatar.Position = UDim2.new(0, 8, 0.5, 0)
			avatar.Size = UDim2.fromOffset(28, 28)
			avatar.BackgroundColor3 = selected and Color3.fromRGB(90, 60, 175) or Color3.fromRGB(42, 36, 66)
			avatar.BorderSizePixel = 0
			avatar.Parent = row
			Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
			if type(addIcon) == "function" then addIcon(avatar, "user", 15, Color3.fromRGB(220, 210, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end
			local nameLbl = Instance.new("TextLabel")
			nameLbl.BackgroundTransparency = 1
			nameLbl.Position = UDim2.fromOffset(44, 0)
			nameLbl.Size = UDim2.new(1, -86, 1, 0)
			nameLbl.Text = e.name
			nameLbl.TextColor3 = Color3.fromRGB(238, 234, 250)
			nameLbl.TextSize = 12
			nameLbl.Font = Enum.Font.GothamMedium
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.Parent = row
			local distLbl = Instance.new("TextLabel")
			distLbl.BackgroundTransparency = 1
			distLbl.AnchorPoint = Vector2.new(1, 0.5)
			distLbl.Position = UDim2.new(1, -8, 0.5, 0)
			distLbl.Size = UDim2.fromOffset(40, 20)
			distLbl.Text = tostring(e.dist) .. "m"
			distLbl.TextColor3 = selected and Color3.fromRGB(190, 235, 210) or Color3.fromRGB(150, 140, 190)
			distLbl.TextSize = 11
			distLbl.Font = Enum.Font.GothamBold
			distLbl.TextXAlignment = Enum.TextXAlignment.Right
			distLbl.Parent = row
			if selected then
				local check = Instance.new("Frame")
				check.AnchorPoint = Vector2.new(1, 0.5)
				check.Position = UDim2.new(1, -52, 0.5, 0)
				check.Size = UDim2.fromOffset(16, 16)
				check.BackgroundTransparency = 1
				check.Parent = row
				if type(addIcon) == "function" then addIcon(check, "check", 14, Color3.fromRGB(110, 240, 170), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)) end
			end
			row.MouseButton1Click:Connect(function()
				lockTo(e.char, e.name)
			end)
		end
	end

	refreshList = function()
		if not panel.Visible then return end
		local ok, err = pcall(rebuildList)
		if not ok then pcall(function() statusLabel.Text = tr("Daftar target gagal dimuat") end) end
	end

	local function togglePanel()
		panel.Visible = not panel.Visible
		if panel.Visible then
			positionPanel()
			updateLockUI()
			refreshList()
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
	autoBtn.MouseButton1Click:Connect(function()
		Cfg.Mode = "auto"
		if Cfg.LockedUserId or Cfg.LockedChar then lockTo(nil) end
		updateLockUI()
		refreshList()
	end)
	nearBtn.MouseButton1Click:Connect(function()
		Cfg.Mode = "nearest"
		if Cfg.LockedUserId or Cfg.LockedChar then lockTo(nil) end
		updateLockUI()
		refreshList()
	end)
	unlockBtn.MouseButton1Click:Connect(function()
		lockTo(nil)
	end)

	-- Drag tombol melayang (mouse + touch), tap = buka/tutup panel.
	local dragging, dragMoved, dragStart, startPos, placeInit = false, false, nil, nil, false
	floatBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragMoved = true, false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = floatBtn.Position
		end
	end)
	lockConns[#lockConns + 1] = UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - dragStart
			if delta.Magnitude > 8 then dragMoved = true end
			if dragMoved then
				local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
				local nx = math.clamp(startPos.X.Offset + delta.X, 6, math.max(6, vp.X - 64))
				local ny = math.clamp(startPos.Y.Offset + delta.Y, 6, math.max(6, vp.Y - 64))
				floatBtn.Position = UDim2.fromOffset(nx, ny)
				if panel.Visible then positionPanel() end
			end
		end
	end)
	lockConns[#lockConns + 1] = UIS.InputEnded:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			if not dragMoved then togglePanel() end
		end
	end)

	-- ===== LOOP UTAMA =====
	local lastListRefresh = 0
	local renderConn = RunService.RenderStepped:Connect(function()
		if not alive or unloaded then return end
		local camera = workspace.CurrentCamera
		if camera and not placeInit then
			placeInit = true
			local vp = camera.ViewportSize
			floatBtn.Position = UDim2.fromOffset(math.max(6, vp.X - 72), math.floor(vp.Y * 0.62))
		end
		local vipOn = Cfg.Enabled and isVipUnlocked()
		local freeOn = Cfg.FreeEnabled == true
		local active = vipOn or freeOn
		floatBtn.Visible = vipOn
		if not vipOn and panel.Visible then panel.Visible = false end
		fovRing.Visible = freeOn and not vipOn
		if fovRing.Visible then
			local size = math.clamp(tonumber(Cfg.Fov) or BAL.FreeFov, 100, 420) * 2
			fovRing.Size = UDim2.fromOffset(size, size)
		end
		if not active then
			if target or targetInfo then
				target, targetInfo = nil, nil
				marker.Enabled = false
				boxMarker.Enabled = false
				line.Visible = false
				tracker.char, tracker.samples = nil, {}
			end
			return
		end

		local isVip = vipOn
		local chosen
		if isVip then
			local lc, lhrp, lhum = findLocked()
			if (Cfg.LockedUserId or Cfg.LockedChar) and not lc then
				-- target lock hilang (mati/keluar): lepas otomatis
				Cfg.LockedUserId, Cfg.LockedChar, lockState.lockedName = nil, nil, nil
				updateLockUI()
				lc = nil
				if panel.Visible then refreshList() end
			end
			if lc then
				local myChar = LP.Character
				local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
				local dist = myHRP and (lhrp.Position - myHRP.Position).Magnitude or 0
				chosen = { char = lc, hrp = lhrp, hum = lhum, dist = dist, px = 0, onScreen = true }
			else
				local list = candidates(true, tonumber(Cfg.Range) or 500)
				chosen = pick(list, Cfg.Mode)
			end
		else
			local list = candidates(false, BAL.FreeRange)
			chosen = pick(list, "auto")
		end

		target = chosen and chosen.char or nil
		targetInfo = chosen
		if chosen then
			trackTarget(chosen.char, chosen.hrp)
			if isVip then
				-- VIP: kotak sudut, tengah kosong. Tanpa laser, tanpa lingkaran.
				marker.Enabled = false
				local bsize = math.clamp(46 + chosen.dist * 0.05, 46, 84)
				boxMarker.Size = UDim2.fromOffset(bsize, bsize)
				if boxMarker.Parent ~= chosen.hrp or boxMarker.Adornee ~= chosen.hrp then
					boxMarker.Parent = chosen.hrp
					boxMarker.Adornee = chosen.hrp
				end
				boxMarker.Enabled = Cfg.ShowMarker == true
			else
				boxMarker.Enabled = false
				local msize = math.clamp(42 + chosen.dist * 0.045, 42, 68)
				marker.Size = UDim2.fromOffset(msize, msize)
				if marker.Parent ~= chosen.hrp or marker.Adornee ~= chosen.hrp then
					marker.Parent = chosen.hrp
					marker.Adornee = chosen.hrp
				end
				marker.Enabled = true
			end
			line.Visible = false
		else
			marker.Enabled = false
			boxMarker.Enabled = false
			line.Visible = false
			tracker.char, tracker.samples = nil, {}
		end

		if panel.Visible then
			local now = os.clock()
			if now - lastListRefresh > 0.6 then
				lastListRefresh = now
				refreshList()
			end
		end
	end)

	-- ===== CALLBACKS =====
	Callbacks["Killer / VeilFree"] = function(v)
		Cfg.FreeEnabled = (v == true)
		FeatureState.VeilFreeEnabled = Cfg.FreeEnabled
		if Cfg.FreeEnabled then installHook() end
	end
	Callbacks["Killer / VeilVip"] = function(v)
		local on = (v == true) and isVipUnlocked()
		Cfg.Enabled = on
		FeatureState.VeilVipEnabled = on
		if on then installHook() end
		if not on then
			Cfg.LockedUserId, Cfg.LockedChar, lockState.lockedName = nil, nil, nil
			panel.Visible = false
			floatBtn.Visible = false
			updateLockUI()
		end
	end
	Callbacks["Killer / VeilPredict"] = function(v)
		Cfg.Predict = (v == true)
		FeatureState.VeilVipPredict = Cfg.Predict
	end
	Callbacks["Killer / VeilZig"] = function(v)
		Cfg.Zigzag = (v == true)
		FeatureState.VeilVipZig = Cfg.Zigzag
	end
	Callbacks["Killer / VeilRange"] = function(v)
		Cfg.Range = safeClamp(tonumber(v) or 500, 30, 800)
		FeatureState.VeilVipRange = Cfg.Range
	end
	Callbacks["Killer / VeilFov"] = function(v)
		Cfg.Fov = safeClamp(tonumber(v) or 230, 100, 420)
		FeatureState.VeilVipFov = Cfg.Fov
	end
	Callbacks["Killer / VeilSpeed"] = function(v)
		Cfg.Speed = safeClamp(tonumber(v) or 280, 60, 400)
		FeatureState.VeilVipSpeed = Cfg.Speed
	end
	Callbacks["Killer / VeilDrop"] = function(v)
		Cfg.Drop = safeClamp((tonumber(v) or 5) / 10, 0, 1)
		FeatureState.VeilVipDrop = Cfg.Drop
	end
	Callbacks["Killer / VeilMarker"] = function(v)
		Cfg.ShowMarker = (v == true)
		FeatureState.VeilVipMarker = Cfg.ShowMarker
	end
	Callbacks["Killer / VeilLine"] = function(v)
		Cfg.ShowLine = (v == true)
		FeatureState.VeilVipLine = Cfg.ShowLine
	end

	-- [FIX LAG] installHook() dulu dipanggil di sini saat script dimuat, jadi SEMUA
	-- namecall game lewat hook Lua padahal fitur Veil belum tentu dipakai. Sekarang
	-- hook baru dipasang saat Veil Free/VIP dinyalakan (lihat callback di atas).
	updateLockUI()
	setPanelsVisible()

	-- loop ringan: scan fungsi charge hanya saat fitur aktif
	task.spawn(function()
		while alive and not unloaded do
			if (Cfg.Enabled and isVipUnlocked()) or Cfg.FreeEnabled then
				local ok, err = pcall(ensureChargeFn)
			end
			task.wait(0.9)
		end
	end)

	Cfg.Hooked = hooked
	Cfg.Stop = function()
		alive = false
		if renderConn then pcall(function() renderConn:Disconnect() end) end
		for _, c in ipairs(lockConns) do pcall(function() c:Disconnect() end) end
		for _, c in ipairs(cleanupConns) do pcall(function() c:Disconnect() end) end
		pcall(function() marker:Destroy() end)
		pcall(function() boxMarker:Destroy() end)
		pcall(function() sg:Destroy() end)
		pcall(function() fovGui:Destroy() end)
		pcall(function() lockGui:Destroy() end)
		for k in pairs(Cfg) do Cfg[k] = nil end
	end
end)()

-- ===== AUTO SKILL CHECK TRAP (FREE) — Legit / Instant =====
-- Deteksi skillcheck trap (TrapPerfect / TrapGoal) lalu tekan tombol skillcheck
-- (AS_PressSkill / tombol "check" HP / Space PC). Mode Legit ikut jarum,
-- Instant langsung pas di target. Prompt trap punya frame sendiri.
do
	local PG = PlayerGui
	local VIM = nil
	pcall(function() VIM = game:GetService("VirtualInputManager") end)

	local TrapSkill = {
		Enabled   = FeatureState.TrapSkill == true,
		Mode      = (FeatureState.TrapSkillMode == "Instant") and "Instant" or "Legit",
		Busy      = false,
		LastLine  = nil,
		LastPress = 0,
		ForceLine = nil,
		ForceTarget = nil,
		InstantLock = nil,
	}
	local trapLoopConn = nil

	local function getPlayerGuiSafe()
		local lp = LocalPlayer
		if not lp then return nil end
		return lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui") or PG
	end

	local function syncToggleUI()
		if type(SharedEnv.HanxRefreshToggleVisuals) == "function" then pcall(SharedEnv.HanxRefreshToggleVisuals) end
	end

	local function selectTrapMode(mode)
		TrapSkill.Mode = (mode == "Instant") and "Instant" or "Legit"
		FeatureState.TrapSkillMode = TrapSkill.Mode
		TrapSkill.LastLine = nil
		TrapSkill.ForceLine, TrapSkill.ForceTarget = nil, nil
		TrapSkill.InstantLock = nil
	end

	-- Paksa jarum tetap di posisi target (dipakai mode Instant).
	local function angleInSpan(ang, sAng, eAng)
		ang = ang % 360
		sAng = sAng % 360
		eAng = eAng % 360
		if sAng <= eAng then
			return ang >= sAng and ang <= eAng
		end
		return ang >= sAng or ang <= eAng
	end

	local function applyInstantLock()
		local lk = TrapSkill.InstantLock
		if not lk then return false end
		local line, target = lk.line, lk.target
		if not line.Parent or not target.Parent or not target.Visible then
			TrapSkill.InstantLock = nil
			return false
		end
		pcall(function()
			line.Rotation = ((tonumber(target.Rotation) or 0) + 109) % 360
		end)
		return true
	end

	local function forceLineToTarget()
		local line, target = TrapSkill.ForceLine, TrapSkill.ForceTarget
		if not (line and target) then return false end
		if not line.Parent or not target.Parent or not target.Visible then
			TrapSkill.ForceLine, TrapSkill.ForceTarget = nil, nil
			return false
		end
		local tr = (tonumber(target.Rotation) or 0) % 360
		pcall(function()
			line.Rotation = (tr + 109) % 360
		end)
		return true
	end

	local function hasCrossedAngle(prevAngle, currAngle, startAngle, endAngle)
		if type(AS_Crossed) == "function" then
			local ok, res = pcall(AS_Crossed, prevAngle, currAngle, startAngle, endAngle)
			if ok and type(res) == "boolean" then
				return res
			end
		end
		if prevAngle == nil then return false end
		local a0 = prevAngle % 360
		local a1 = currAngle % 360
		local sAng = startAngle % 360
		local eAng = endAngle % 360

		local function inSpan(ang)
			if sAng <= eAng then
				return ang >= sAng and ang <= eAng
			end
			return ang >= sAng or ang <= eAng
		end

		if inSpan(a1) then
			return true
		end

		local diff = (a1 - a0) % 360
		if diff > 0 and diff < 180 then
			for i = 1, 8 do
				local sample = (a0 + (diff * (i / 8))) % 360
				if inSpan(sample) then
					return true
				end
			end
		end
		return false
	end

	local function pressTrapKey(delayAfter)
		if TrapSkill.Busy then return false end
		local now = os.clock()
		local cooldown = math.min(delayAfter or 0.14, 0.12)
		if now - TrapSkill.LastPress < cooldown then return false end

		TrapSkill.Busy = true
		TrapSkill.LastPress = now

		task.spawn(function()
			if type(AS_PressSkill) == "function" then
				pcall(AS_PressSkill)
			else
				-- HP: tekan tombol "check" yang muncul di layar.
				local pgNow = getPlayerGuiSafe()
				local okBtn, btn = false, nil
				if pgNow then okBtn, btn = pcall(function() return pgNow:FindFirstChild("check", true) end) end
				if okBtn and btn and btn:IsA("GuiButton") and btn.Visible then
					local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
					pcall(function()
						btn:Activate()
						if typeof(firesignal) == "function" then firesignal(btn.MouseButton1Click) end
					end)
					if VIM then
						pcall(function()
							local ins = game:GetService("GuiService"):GetGuiInset()
							local x, y = p.X + sz.X / 2 + ins.X, p.Y + sz.Y / 2 + ins.Y
							VIM:SendTouchEvent(8822, Enum.UserInputState.Begin.Value, x, y)
							task.wait(0.01)
							VIM:SendTouchEvent(8822, Enum.UserInputState.End.Value, x, y)
						end)
					end
				end
				-- PC: Space.
				if VIM then
					pcall(function()
						VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
						task.wait(0.01)
						VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
					end)
				end
			end
			task.wait(delayAfter or 0.08)
			TrapSkill.Busy = false
			TrapSkill.LastLine = nil
		end)
		return true
	end

	local function findTrapPrompt(pg)
		for _, guiName in ipairs({ "SkillCheckPromptGui", "SkillCheckPromptGui-con" }) do
			local prompt = pg:FindFirstChild(guiName, true)
			if prompt and prompt.Enabled ~= false then
				local check = prompt:FindFirstChild("Check", true)
				if check and check.Visible then
					local line = check:FindFirstChild("Line", true)
					local target = check:FindFirstChild("TrapPerfect", true)
					if not (target and target.Visible) then
						target = check:FindFirstChild("TrapGoal", true)
					end
					if line and target and target.Visible then
						return line, target
					end
				end
			end
		end
		return nil
	end

	local function runTrapInstant(pg)
		local line, target = findTrapPrompt(pg)
		if line and target then
			-- Mode Instant: versi dipercepat dari Legit. Game memvalidasi posisi
			-- jarum asli, jadi jangan diubah. Begitu jarum asli menyentuh area
			-- sukses trap, langsung tekan (tanpa nunggu lewat tengah).
			if not TrapSkill.InstantSeen or TrapSkill.InstantLine ~= line then
				TrapSkill.InstantSeen = true
				TrapSkill.InstantLine = line
				TrapSkill.LastLine = nil
				TrapSkill.LastTime = nil
			end
			local now = os.clock()
			local lr = (tonumber(line.Rotation) or 0) % 360
			local tr = (tonumber(target.Rotation) or 0) % 360
			local startA = (tr + 102) % 360
			local endA = (tr + 116) % 360
			local crossed = hasCrossedAngle(TrapSkill.LastLine, lr, startA, endA)
			local inside = (TrapSkill.LastLine ~= nil) and angleInSpan(lr, startA, endA)

			-- Perkiraan posisi jarum sedikit ke depan (kompensasi waktu kirim tombol),
			-- jadi tombol sudah ditekan pas jarum masuk area sukses.
			local predicted = false
			if not crossed and not inside and TrapSkill.LastLine ~= nil and TrapSkill.LastTime ~= nil then
				local dt = math.max(now - TrapSkill.LastTime, 0.001)
				if dt <= 0.2 then
					local d = lr - TrapSkill.LastLine
					if d > 180 then d -= 360 elseif d < -180 then d += 360 end
					local speed = d / dt
					-- batas aman: hanya untuk jarum yang bergerak wajar
					if math.abs(speed) > 1 and math.abs(speed) < 3000 then
						local ahead = (lr + speed * 0.02) % 360
						predicted = hasCrossedAngle(lr, ahead, startA, endA)
					end
				end
			end

			TrapSkill.LastLine = lr
			TrapSkill.LastTime = now
			if crossed or inside or predicted then
				pressTrapKey(0.10)
			end
			return true
		end
		TrapSkill.InstantSeen = false
		TrapSkill.InstantLine = nil
		TrapSkill.LastLine = nil
		TrapSkill.LastTime = nil

		for _, gui in ipairs(pg:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Enabled then
				local lowName = string.lower(gui.Name)
				if lowName:find("trap", 1, true) or lowName:find("skill", 1, true) then
					local needle = gui:FindFirstChild("Needle", true)
					local zone = gui:FindFirstChild("SuccessZone", true)
					if needle and zone then
						pcall(function()
							if needle:IsA("GuiObject") and zone:IsA("GuiObject") then
								needle.Position = zone.Position
							end
						end)
						pressTrapKey(0.35)
						return true
					end
				end
			end
		end

		return false
	end

	local function runTrapLegit(pg)
		local line, target = findTrapPrompt(pg)
		if line and target then
			local lr = (tonumber(line.Rotation) or 0) % 360
			local tr = (tonumber(target.Rotation) or 0) % 360
			local startAngle = (tr + 102) % 360
			local endAngle = (tr + 116) % 360
			local crossed = hasCrossedAngle(TrapSkill.LastLine, lr, startAngle, endAngle)
			TrapSkill.LastLine = lr
			if crossed then
				pressTrapKey(0.14)
			end
			return true
		end

		for _, gui in ipairs(pg:GetChildren()) do
			if gui:IsA("ScreenGui") and gui.Enabled then
				local lowName = string.lower(gui.Name)
				if lowName:find("trap", 1, true) or lowName:find("skill", 1, true) then
					local needle = gui:FindFirstChild("Needle", true)
					local zone = gui:FindFirstChild("SuccessZone", true)
					if needle and zone then
						local okDist, d = pcall(function()
							return (needle.AbsolutePosition - zone.AbsolutePosition).Magnitude
						end)
						if okDist and type(d) == "number" and d <= 18 then
							pressTrapKey(0.14)
						end
						return true
					end
				end
			end
		end

		TrapSkill.LastLine = nil
		return false
	end

	local function stopTrapLoop()
		if trapLoopConn then
			pcall(function() trapLoopConn:Disconnect() end)
			trapLoopConn = nil
		end
		TrapSkill.InstantLock = nil
	end

	local function startTrapLoop()
		stopTrapLoop()
		trapLoopConn = RunService.RenderStepped:Connect(function()
			if not TrapSkill.Enabled or TrapSkill.Busy then return end
			local pg = getPlayerGuiSafe()
			if not pg then
				TrapSkill.LastLine = nil
				return
			end
			if TrapSkill.Mode == "Instant" then
				runTrapInstant(pg)
			else
				runTrapLegit(pg)
			end
		end)
	end

	local API = { Enabled = TrapSkill.Enabled, Mode = TrapSkill.Mode }
	API.Stop = function()
		stopTrapLoop()
		TrapSkill.Enabled = false
	end
	SharedEnv.HanxTrap = API

	Callbacks["Survivor / TrapSkill"] = function(v)
		TrapSkill.Enabled = (v == true)
		FeatureState.TrapSkill = TrapSkill.Enabled
		TrapSkill.Busy = false
		TrapSkill.LastLine = nil
		TrapSkill.ForceLine, TrapSkill.ForceTarget = nil, nil
		TrapSkill.InstantLock = nil
		API.Enabled = TrapSkill.Enabled

		if not TrapSkill.Enabled then
			stopTrapLoop()
			return
		end
		startTrapLoop()
	end

	Callbacks["Survivor / TrapLegit"] = function(v)
		if v == true then
			selectTrapMode("Legit")
			syncToggleUI()
		elseif FeatureState.TrapSkillMode == "Legit" then
			selectTrapMode("Instant")
			syncToggleUI()
		end
	end

	Callbacks["Survivor / TrapInstant"] = function(v)
		if v == true then
			selectTrapMode("Instant")
			syncToggleUI()
		elseif FeatureState.TrapSkillMode == "Instant" then
			selectTrapMode("Legit")
			syncToggleUI()
		end
	end
end

--[[
    AUTO SKILL CHECK GENERATOR  + GANTI SUARA SKILLCHECK DBD
    Logic Auto Skill Check TIDAK diubah. Modul suara cuma:
      - membiarkan bunyi skillcheck saat muncul sebagai bunyi asli,
      - me-stop + mute bunyi great asli (pas tap kena),
      - memutar suara DBD (rbxassetid://131858408278304) pas tap kena.
    Blok suara berdiri sendiri (do ... end), tidak memakai variabel logic Auto Skill Check.
    Suara Normal dan Suara DBD dipisah lewat toggle di kartu hub.
--]]

-- ===== MODUL SUARA: pengganti suara skillcheck ke DBD =====
do
    local Players      = game:GetService("Players")
    local RunService   = game:GetService("RunService")
    local SoundService = game:GetService("SoundService")
    local LocalPlayer  = Players.LocalPlayer
    local PG           = LocalPlayer:WaitForChild("PlayerGui")

    local DBD_ID             = "rbxassetid://131858408278304"
    local DBD_VOLUME         = 1
    local BLOCK_IDS          = { "87743901561619" }
    local RETRO_WINDOW       = 0.35 -- detik ke belakang: bunyi great yang mulai sebelum sinyal tap
    local HIT_HOLD           = 0.3  -- detik setelah tap: bunyi great yang mulai sesudah sinyal tap
    local GREAT_AFTER_APPEAR = 0.2  -- detik setelah prompt terlihat: bunyi ID blokir baru dianggap bunyi great
    local GUI_NAMES          = { "SkillCheckPromptGui", "SkillCheckPromptGui-con" }

    local soundOn       = true
    local sndState      = SharedEnv.HanxSkillSound or { Normal = (FeatureState.GenSoundMode == "Normal"), Dbd = (FeatureState.GenSoundMode ~= "Normal") }
    SharedEnv.HanxSkillSound = sndState
    local function normalSoundOn() return sndState.Normal ~= false end
    local function dbdSoundOn() return sndState.Dbd ~= false end
    local function muteOriginalNeeded() return dbdSoundOn() or not normalSoundOn() end
    local skillGui      = nil
    local promptVisible = false
    local promptSince   = 0
    local lastDbdAt     = 0
    local blocked       = {}
    local originals     = setmetatable({}, { __mode = "k" })
    local mutedInsts    = setmetatable({}, { __mode = "k" })
    local registry      = setmetatable({}, { __mode = "k" })

    for _, id in ipairs(BLOCK_IDS) do
        local d = tostring(id):match("%d+")
        if d then blocked[d] = true end
    end

    local dbdPlayer = Instance.new("Sound")
    dbdPlayer.Name = "MiniHub_DBD_Skillcheck"
    dbdPlayer.SoundId = DBD_ID
    dbdPlayer.Volume = DBD_VOLUME
    dbdPlayer.Parent = SoundService

    local function digits(id)
        if type(id) ~= "string" then return "" end
        return id:match("%d+") or ""
    end

    local function idOf(inst)
        local ok, res = pcall(function()
            if inst.ClassName == "Sound" then return inst.SoundId end
            if inst.ClassName == "AudioPlayer" then return inst.Asset end
        end)
        if ok and res ~= nil then return tostring(res) end
        return ""
    end

    local function markOriginal(id)
        local d = digits(id)
        if d == "" or d == digits(DBD_ID) then return end
        if blocked[d] == nil then
            blocked[d] = true
        end
    end

    local function isDbdId(inst)
        return digits(idOf(inst)) == digits(DBD_ID)
    end

    local function isBlockedId(inst)
        local d = digits(idOf(inst))
        return d ~= "" and blocked[d] ~= nil and d ~= digits(DBD_ID)
    end

    local hitUntil = 0

    -- Objek suara yang jelas milik skillcheck (di dalam GUI skillcheck atau namanya mengandung skill/qte/great/perfect)
    local function isSkillObject(inst)
        if skillGui then
            local ok, res = pcall(inst.IsDescendantOf, inst, skillGui)
            if ok and res then return true end
        end
        local n = string.lower(inst.Name or "")
        return (n:find("skill") or n:find("qte") or n:find("great") or n:find("perfect")) ~= nil
    end

    -- Konteks skillcheck: HANYA saat tap kena (great) DAN hanya suara milik skillcheck.
    local function isSkillContext(inst)
        return hitUntil > os.clock() and isSkillObject(inst)
    end

    -- Jendela bunyi great pakai ID blokir: saat tap kena, ATAU saat prompt sudah terlihat
    -- cukup lama (jarum sudah jalan). Bunyi sebelum prompt muncul tidak kena mute.
    local function inGreatWindow(now)
        if hitUntil > now then return true end
        return promptVisible and (now - promptSince) >= GREAT_AFTER_APPEAR
    end

    local function isSkillSound(inst)
        if isDbdId(inst) then return false end
        if isSkillContext(inst) then
            markOriginal(idOf(inst))
            return true
        end
        return false
    end

    local function playDbd()
        if not soundOn or not dbdSoundOn() then return end
        local now = os.clock()
        if (now - lastDbdAt) < 0.08 then return end
        lastDbdAt = now
        pcall(function()
            dbdPlayer:Stop()
            dbdPlayer.TimePosition = 0
            dbdPlayer.Volume = DBD_VOLUME
            dbdPlayer:Play()
        end)
    end

    -- Matikan suara asli (stop + mute)
    local function handleSound(inst, source)
        if not soundOn then return end
        if not muteOriginalNeeded() then return end
        if isDbdId(inst) then return end
        local skill = isSkillSound(inst) or (isBlockedId(inst) and inGreatWindow(os.clock()))
        if not skill and not mutedInsts[inst] then return end

        local isNew = originals[inst] == nil
        if isNew then
            if inst.ClassName == "Sound" then
                originals[inst] = { id = inst.SoundId, volume = inst.Volume }
            else
                local ok, vol = pcall(function() return inst.Volume end)
                originals[inst] = { id = idOf(inst), volume = ok and vol or nil }
            end
        end
        mutedInsts[inst] = true
        pcall(function() inst:Stop() end)
        pcall(function() inst.Volume = 0 end)
    end

    -- Penangkapan bunyi great (pas tap kena). Bunyi saat prompt muncul tidak disentuh.
    local recentStarts = setmetatable({}, { __mode = "k" })
    local lastPlaying  = setmetatable({}, { __mode = "k" })

    local function noteStart(inst)
        if inst ~= dbdPlayer then recentStarts[inst] = os.clock() end
    end

    local function isLooping(inst)
        local ok, res = pcall(function()
            if inst.ClassName == "Sound" then return inst.Looped end
            return inst.Looping
        end)
        return ok and res == true
    end

    local function catchHitSounds(now)
        for inst in pairs(recentStarts) do
            local t = recentStarts[inst]
            if inst ~= dbdPlayer and (now - t) <= RETRO_WINDOW then
                recentStarts[inst] = nil
                -- hanya suara milik skillcheck; suara lain dibiarkan
                if isSkillObject(inst) and not isDbdId(inst) and not isLooping(inst) then
                    handleSound(inst, "retro")
                end
            end
        end
    end

    local lastHitAt = 0

    -- Bunyi DBD hanya saat tap/hit skillcheck (hasil keluar), bukan saat prompt muncul.
    local function onHitSignal(isSuccess, fromClient)
        if not soundOn or not isSuccess then return end
        if not muteOriginalNeeded() then return end
        local now = os.clock()
        local minGap = fromClient and 0.8 or 0.15
        if (now - lastHitAt) < minGap then return end
        lastHitAt = now
        hitUntil = now + HIT_HOLD
        catchHitSounds(now)
        playDbd()
    end

    -- Deteksi prompt skillcheck game (dua nama GUI dipakai game)
    task.spawn(function()
        while true do
            local gui = nil
            for _, gn in ipairs(GUI_NAMES) do
                gui = PG:FindFirstChild(gn) or PG:FindFirstChild(gn, true)
                if gui then break end
            end
            if gui ~= skillGui then skillGui = gui end
            task.wait(0.5)
        end
    end)

    RunService.RenderStepped:Connect(function()
        local check = nil
        if skillGui then
            check = skillGui:FindFirstChild("Check") or skillGui:FindFirstChild("Check", true)
        end
        local vis = false
        if check and check:IsA("GuiObject") then
            vis = check.Visible and skillGui.Enabled ~= false
        end
        if vis and not promptVisible then promptSince = os.clock() end
        promptVisible = vis
    end)

    -- Registri Sound/AudioPlayer untuk polling (jalan walau hook tidak tersedia)
    local function register(inst)
        if inst:IsA("Sound") or inst:IsA("AudioPlayer") then registry[inst] = true end
    end
    for _, d in ipairs(game:GetDescendants()) do register(d) end
    game.DescendantAdded:Connect(register)

    RunService.Heartbeat:Connect(function()
        if not soundOn or not muteOriginalNeeded() then return end
        for inst in pairs(registry) do
            if inst ~= dbdPlayer then
                local playing = false
                local ok = pcall(function()
                    if inst.ClassName == "Sound" then
                        playing = inst.Playing
                    else
                        playing = inst.IsPlaying
                    end
                end)
                if ok and playing then
                    if not lastPlaying[inst] then noteStart(inst) end
                    lastPlaying[inst] = true
                    if mutedInsts[inst] then
                        pcall(function() inst:Stop() end)
                        pcall(function() inst.Volume = 0 end)
                    elseif isSkillSound(inst) or (isBlockedId(inst) and inGreatWindow(os.clock())) then
                        handleSound(inst, "poll")
                    end
                else
                    lastPlaying[inst] = false
                end
            end
        end
    end)

    -- Fallback: SkillCheckResultEvent.OnClientEvent kalau hook FireServer tidak jalan
    task.spawn(function()
        local rs = game:FindFirstChild("ReplicatedStorage")
        local remotes = rs and rs:FindFirstChild("Remotes")
        local gen = remotes and remotes:FindFirstChild("Generator")
        local resultEvent = gen and gen:FindFirstChild("SkillCheckResultEvent")
        if not resultEvent then return end
        resultEvent.OnClientEvent:Connect(function(okArg)
            if soundOn then
                if not (type(okArg) == "boolean" and okArg == false) then
                    onHitSignal(true, true)
                end
            end
        end)
    end)

    -- Hook: FireServer skillcheck (hanya membaca, tidak mengubah argumen) + Play/SoundId/Plying
    local skipSoundHooks = type(getgenv) == "function" and getgenv().HanxSkipSoundHooks == true -- diagnostik: set sebelum execute hub
    if not skipSoundHooks and type(hookmetamethod) == "function" and type(newcclosure) == "function" and type(getnamecallmethod) == "function" then
        pcall(function()
            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if not (type(checkcaller) == "function" and checkcaller()) and typeof(self) == "Instance" then
                    local firstArg = ...
                    pcall(function()
                        if method == "Play" then
                            local cls = self.ClassName
                            if (cls == "Sound" or cls == "AudioPlayer") and soundOn and muteOriginalNeeded() then
                                noteStart(self)
                                handleSound(self, "play")
                            end
                        elseif method == "FireServer" then
                            local rName = self.Name
                            if rName == "SkillCheckResultEvent" or rName == "Skillcheckvalidated"
                                or rName == "KingScourgeHit" or rName == "SkillCheckFailEvent" then
                                local okArg = firstArg
                                if type(okArg) ~= "boolean" then okArg = true end
                                if rName == "SkillCheckFailEvent" then
                                    local sc = SharedEnv and SharedEnv.HanxGenSkillSC
                                    local st = sc and sc.State
                                    okArg = (st and st.Enabled and st.Mode == "Instant") and true or false
                                end
                                onHitSignal(okArg, false)
                            end
                        end
                
                    end)
                end
                return oldNamecall(self, ...)
            end))
        end)

        pcall(function()
            local oldNewIndex
            oldNewIndex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
                pcall(function()
                    if not (type(checkcaller) == "function" and checkcaller()) and soundOn and muteOriginalNeeded() and typeof(self) == "Instance" then
                        local cls = self.ClassName
                        if cls == "Sound" then
                            if key == "SoundId" then
                                local d = digits(value)
                                if d ~= "" and d ~= digits(DBD_ID) then
                                    if (blocked[d] ~= nil and inGreatWindow(os.clock())) or isSkillContext(self) then
                                        markOriginal(value)
                                        if originals[self] == nil then
                                            originals[self] = { id = tostring(value), volume = self.Volume }
                                        end
                                        mutedInsts[self] = true
                                        pcall(function() oldNewIndex(self, "Volume", 0) end)
                                    end
                                end
                            elseif key == "Playing" and value == true then
                                noteStart(self)
                                handleSound(self, "play")
                            end
                        elseif cls == "AudioPlayer" then
                            if key == "Playing" and value == true then
                                noteStart(self)
                                handleSound(self, "play")
                            elseif key == "Asset" or key == "AssetId" then
                                local d = digits(value)
                                if d ~= "" and d ~= digits(DBD_ID) then
                                    if (blocked[d] ~= nil and inGreatWindow(os.clock())) or isSkillContext(self) then
                                        markOriginal(value)
                                        if originals[self] == nil then
                                            local ok, vol = pcall(function() return self.Volume end)
                                            originals[self] = { id = tostring(value), volume = ok and vol or nil }
                                        end
                                        mutedInsts[self] = true
                                        pcall(function() oldNewIndex(self, "Volume", 0) end)
                                    end
                                end
                            end
                        end
                    end
                end)
                return oldNewIndex(self, key, value)
            end))
        end)
    end
end

-- ===== AUTO SKILL CHECK GENERATOR =====
-- Mode: Legit | Instant. Toggle, mode, dan speed lewat kartu hub; state disimpan di FeatureState.
do
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local VIM = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- re-execute: matikan instance lama dulu supaya koneksi/hook tidak dobel
if SharedEnv.HanxGenSkillStop then pcall(SharedEnv.HanxGenSkillStop) end

local function normGenMode(m)
    if m == "Instant" then return "Instant" end
    if m == "Legit" or m == "Perfect" then return "Legit" end
    return "Normal" -- default
end

local STATE = { Enabled = false, Mode = "Normal", Speed = 1 }
SharedEnv.HanxGenSkill = STATE
STATE.Enabled = FeatureState.GenSkill == true
STATE.Mode = normGenMode(FeatureState.GenSkillMode)
STATE.Speed = math.clamp(math.floor((tonumber(FeatureState.GenSkillSpeed) or 1) + 0.5), 1, 3)

local MasterConnections = {}
local function track(conn) table.insert(MasterConnections, conn); return conn end

-- ===== konstanta =====
local SC_TouchID = 8822
local SC_CENTER = 113.00
local SC_HALF = 7
local SC_LEAD = 0
local SC_INSTANT_OFFSET = SC_CENTER -- Instant: tengah zona perfect (bukan 109)
local SC_TRIGGER_DELAY = 0.035  -- jeda minimal antar trigger (untuk mencegah double trigger)
local GUI_NAMES = { "SkillCheckPromptGui", "SkillCheckPromptGui-con" }

local SC = {
    Busy = false,
    Locked = nil,
    PrevRot = nil,
    LastTrigger = 0,
    InstantFired = false,
    InstantPrompt = nil,
    rootCache = nil,
    rootAt = 0,
    -- speed
    speedChar = nil,
    speedOrig = nil,
    appliedSpd = nil,
    appliedChar = nil,
    lastApplySpeed = nil,
}
-- dibaca hook remote (selalu menunjuk state terbaru walau script di-execute ulang)
SharedEnv.HanxGenSkillSC = { State = STATE }

-- ===== pencarian prompt skill check =====
local function getCheck()
    local pg = (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")) or PlayerGui
    if not pg then return nil end
    local root = SC.rootCache
    if not (root and root.Parent) then
        root = nil
        local now = os.clock()
        if (now - SC.rootAt) >= 0.5 then
            SC.rootAt = now
            for _, gn in ipairs(GUI_NAMES) do
                local r = pg:FindFirstChild(gn) or pg:FindFirstChild(gn, true)
                if r then root = r; break end
            end
            SC.rootCache = root
        end
    end
    if not root or root.Enabled == false then return nil end
    local check = root:FindFirstChild("Check") or root:FindFirstChild("Check", true)
    if check and check.Visible then return check end
    return nil
end

-- Prompt trap punya frame sendiri (ditangani kartu TRAP). Generator tidak boleh menyentuhnya.
local function isTrapCheck(chk)
    if not chk then return false end
    local tp = chk:FindFirstChild("TrapPerfect", true)
    local tg = chk:FindFirstChild("TrapGoal", true)
    if tp and tp:IsA("GuiObject") and tp.Visible then return true end
    if tg and tg:IsA("GuiObject") and tg.Visible then return true end
    return false
end

-- ===== input (Legit) =====
local function SC_PressSpace()
    pcall(function()
        VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
        task.wait()
        VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
    end)
end

local SC_ActionPath = "Survivor-mob.Controls.action.check"
local function SC_GetActionTarget()
    local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pGui then return nil end
    local current = pGui
    for seg in string.gmatch(SC_ActionPath, "[^%.]+") do
        current = current and current:FindFirstChild(seg)
    end
    return current
end

local function SC_TriggerMobileButton()
    local b = SC_GetActionTarget()
    if b and b:IsA("GuiObject") then
        local p, sz = b.AbsolutePosition, b.AbsoluteSize
        local i = GuiService:GetGuiInset()
        local cx, cy = p.X + (sz.X / 2) + i.X, p.Y + (sz.Y / 2) + i.Y
        pcall(function()
            VIM:SendTouchEvent(SC_TouchID, 0, cx, cy)
            task.wait(0.01)
            VIM:SendTouchEvent(SC_TouchID, 2, cx, cy)
        end)
    end
end

local function SC_Click()
    if UserInputService.TouchEnabled then SC_TriggerMobileButton() else SC_PressSpace() end
end

-- ===== engine Instant : needle lock + action button) =====
local function SC_GetAction()
    local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local sm = pGui and pGui:FindFirstChild("Survivor-mob")
    local ctrl = sm and sm:FindFirstChild("Controls")
    return ctrl and ctrl:FindFirstChild("action")
end

local function SC_TriggerAction(line, snapRot)
    local now = os.clock()
    if (now - SC.LastTrigger) < SC_TRIGGER_DELAY then return false end
    SC.LastTrigger = now
    if snapRot and line and line.Parent then line.Rotation = snapRot end
    local action = SC_GetAction()
    if action and action.Parent then
        if typeof(firesignal) == "function" then
            pcall(function() firesignal(action.MouseButton1Down) end)
        elseif action:IsA("GuiButton") then
            pcall(function() action:Activate() end)
        end
    end
    task.spawn(function()
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.01)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
    end)
    return true
end

-- ===== hook remote skill check () — hanya aktif saat Auto SkillCheck ON + mode Instant =====
-- Dipasang sekali per executor session; state dibaca dari SharedEnv.HanxGenSkillSC.
local HOOK_VERSION = 2 -- v2: hook dibungkus newcclosure (v1 memakai Lua closure biasa)
local function installHook()
    if type(getgenv) == "function" and getgenv().HanxSkipGenHook == true then return end -- diagnostik
    if SharedEnv.HanxGenSkillHooked then
        if SharedEnv.HanxGenSkillHookVersion ~= HOOK_VERSION and not SharedEnv.HanxGenSkillHookWarned then
            SharedEnv.HanxGenSkillHookWarned = true
            warn("[HanxGenSkill] hook lama (tanpa newcclosure) masih terpasang di sesi ini. Rejoin game lalu execute ulang supaya hook baru yang dipakai.")
        end
        return
    end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" or type(newcclosure) ~= "function" then return end
    SharedEnv.HanxGenSkillHooked = true
    SharedEnv.HanxGenSkillHookVersion = HOOK_VERSION
    local okHook = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" and not (type(checkcaller) == "function" and checkcaller()) then
                local sc = SharedEnv.HanxGenSkillSC
                local st = sc and sc.State
                if st and st.Enabled and st.Mode == "Instant" then
                    local okN, rName = pcall(function() return self.Name end)
                    if okN then
                        if rName == "SkillCheckFailEvent" then
                            -- Instant: jangan kirim fail; paksa success lewat ResultEvent bila ada
                            local parent = self.Parent
                            local valid = parent and (parent:FindFirstChild("Skillcheckvalidated") or parent:FindFirstChild("SkillCheckResultEvent"))
                            if valid then
                                if setnamecallmethod then pcall(setnamecallmethod, method) end
                                return oldNamecall(valid, true)
                            end
                            return nil -- swallow fail (tidak meledak)
                        elseif rName == "SkillCheckResultEvent" or rName == "Skillcheckvalidated" then
                            local args = { ... }
                            args[1] = true
                            if setnamecallmethod then pcall(setnamecallmethod, method) end
                            return oldNamecall(self, table.unpack(args))
                        elseif rName == "KingScourgeHit" then
                            local args = { ... }
                            for i, v in ipairs(args) do
                                if type(v) == "boolean" then args[i] = true end
                            end
                            if setnamecallmethod then pcall(setnamecallmethod, method) end
                            return oldNamecall(self, table.unpack(args))
                        end
                    end
                end
            end
            return oldNamecall(self, ...)
        end))
    end)
    if not okHook then SharedEnv.HanxGenSkillHooked = nil; SharedEnv.HanxGenSkillHookVersion = nil end
end

-- ===== Check Speed (slider hub) =====
local function applySpeed(on)
    local char = LocalPlayer.Character
    if on and char then
        if SC.speedChar ~= char then
            if SC.speedChar and SC.speedOrig then
                pcall(function()
                    SC.speedChar:SetAttribute("skillcheckspeed", SC.speedOrig.lower)
                    SC.speedChar:SetAttribute("SkillCheckSpeed", SC.speedOrig.upper)
                end)
            end
            SC.speedChar = char
            SC.speedOrig = {
                lower = char:GetAttribute("skillcheckspeed"),
                upper = char:GetAttribute("SkillCheckSpeed"),
            }
        end
        local spd = math.clamp(tonumber(STATE.Speed) or 1, 1, 3)
        if SC.appliedSpd ~= spd or SC.appliedChar ~= char then
            SC.appliedSpd, SC.appliedChar = spd, char
            if spd <= 1 then
                pcall(function()
                    char:SetAttribute("skillcheckspeed", SC.speedOrig and SC.speedOrig.lower)
                    char:SetAttribute("SkillCheckSpeed", SC.speedOrig and SC.speedOrig.upper)
                end)
            else
                pcall(function() char:SetAttribute("skillcheckspeed", spd) end)
                pcall(function() char:SetAttribute("SkillCheckSpeed", spd) end)
            end
        end
    elseif SC.speedChar then
        local oldChar, oldVals = SC.speedChar, SC.speedOrig
        pcall(function()
            oldChar:SetAttribute("skillcheckspeed", oldVals and oldVals.lower)
            oldChar:SetAttribute("SkillCheckSpeed", oldVals and oldVals.upper)
        end)
        SC.speedChar, SC.speedOrig = nil, nil
        SC.appliedSpd, SC.appliedChar = nil, nil
    end
end

local function resetSC()
    SC.Busy = false
    SC.Locked = nil
    SC.PrevRot = nil
    SC.InstantFired = false
    SC.InstantPrompt = nil
end

-- ===== loop utama: Legit / Instant) =====
track(RunService.RenderStepped:Connect(function(dt)
    pcall(function()
        local on = STATE.Enabled == true
        if SC.lastApplySpeed ~= on then
            SC.lastApplySpeed = on
            applySpeed(on)
        end
        if not on then return end
        if STATE.Mode == "Instant" then installHook() end

        local check = getCheck()
        if not check then
            SC.PrevRot = nil
            SC.Locked = nil
            SC.InstantFired = false
            SC.InstantPrompt = nil
            SC.Busy = false
            return
        end
        if isTrapCheck(check) then return end -- skill check trap ditangani card TRAP
        local line = check:FindFirstChild("Line", true)
        local goal = check:FindFirstChild("Goal", true)
        if not line or not goal then return end

        if STATE.Mode == "Instant" then
            -- Instant (dari logic trap + hook remote force success):
            -- 1) Jangan spam: one-shot per prompt
            -- 2) Snap jarum ke TENGAH zona perfect (goal+SC_CENTER) sekali
            -- 3) Tekan action 1x; hook SkillCheckResultEvent memaksa true
            -- 4) Tahan lock sampai prompt hilang (cegah fail visual)
            if SC.InstantPrompt ~= check then
                SC.InstantPrompt = check
                SC.InstantFired = false
                SC.Busy = false
                SC.Locked = nil
            end
            local completeRot = ((tonumber(goal.Rotation) or 0) + SC_CENTER) % 360
            SC.Locked = completeRot
            pcall(function() line.Rotation = completeRot end)
            if SC.InstantFired or SC.Busy then
                return
            end
            SC.Busy = true
            SC.InstantFired = true
            task.spawn(function()
                -- 2 frame supaya Rotation terbaca client sebelum tekan
                for _ = 1, 2 do RunService.RenderStepped:Wait() end
                if not (STATE.Enabled and STATE.Mode == "Instant") then
                    SC.Busy = false
                    return
                end
                pcall(function()
                    if line and line.Parent then line.Rotation = completeRot end
                end)
                SC_TriggerAction(line, completeRot)
                -- backup Space/mobile click
                pcall(SC_Click)
                task.delay(0.12, function() SC.Busy = false end)
            end)
            return
        elseif STATE.Mode == "Normal" then
            -- Normal (default): lewati titik putih perfect, tekan di tepi zona sukses.
            -- Masih SUCCESS (tidak meledak), tapi bukan perfect center.
            local lr = line.Rotation % 360
            local gr = goal.Rotation % 360
            local prev = SC.PrevRot
            SC.PrevRot = lr
            if SC.Busy then return end
            local dirStep = 1
            if prev then
                local ds = ((lr - prev + 180) % 360) - 180
                if ds < 0 then dirStep = -1 end
            elseif line.Rotation >= 180 then
                dirStep = -1
            end
            -- Tepi zona putih (setelah lewat center): SC_HALF + 0.5 dari center
            local edgeOff = SC_HALF + 0.5
            local win = (gr + SC_CENTER + (dirStep >= 0 and edgeOff or -edgeOff)) % 360
            local band = 2.2
            local successN = math.abs(((lr - win + 180) % 360) - 180) <= band
            if not successN and prev and dt and dt > 0 then
                local step = ((lr - prev + 180) % 360) - 180
                if math.abs(step) < 120 then
                    local ahead = lr + (step / dt) * 0.03
                    successN = math.abs(((ahead - win + 180) % 360) - 180) <= band
                    if not successN then
                        local d = ((win - prev + 180) % 360) - 180
                        if step >= 0 then successN = d >= 0 and d <= step
                        else successN = d <= 0 and d >= step end
                    end
                end
            end
            if successN then
                SC.Busy = true
                task.spawn(function()
                    SC_Click()
                    task.wait(0.05)
                    SC.Busy = false
                end)
            end
        else
            -- Legit / Perfect: tekan di TENGAH zona putih
            local lr = line.Rotation % 360
            local gr = goal.Rotation % 360
            local prev = SC.PrevRot
            SC.PrevRot = lr
            if SC.Busy then return end
            local sR = (gr + SC_CENTER - SC_HALF) % 360
            local eR = (gr + SC_CENTER + SC_HALF) % 360
            local success = (sR > eR and (lr >= sR or lr <= eR)) or (lr >= sR and lr <= eR)
            if not success and prev and dt and dt > 0 then
                local step = ((lr - prev + 180) % 360) - 180
                if math.abs(step) < 120 then
                    local win = (gr + SC_CENTER) % 360
                    if SC_LEAD > 0 then
                        local ahead = lr + (step / dt) * SC_LEAD
                        success = math.abs(((ahead - win + 180) % 360) - 180) <= SC_HALF
                    end
                    if not success then
                        local d = ((win - prev + 180) % 360) - 180
                        if step >= 0 then success = d >= 0 and d <= step
                        else success = d <= 0 and d >= step end
                    end
                end
            end
            if success then
                SC.Busy = true
                task.spawn(function()
                    SC_Click()
                    task.wait(0.05)
                    SC.Busy = false
                end)
            end
        end
    end)
end))

local function setEnabled(state)
    STATE.Enabled = state == true
    resetSC()
    if STATE.Enabled and STATE.Mode == "Instant" then
        pcall(installHook)
    end
end

local function setMode(mode)
    STATE.Mode = normGenMode(mode)
    resetSC()
    if STATE.Enabled and STATE.Mode == "Instant" then
        pcall(installHook)
    end
end

getgenv().HanxGenSkill_SetEnabled = setEnabled
getgenv().HanxGenSkill_SetMode = setMode
SharedEnv.HanxGenSkill_SetEnabled = setEnabled
SharedEnv.HanxGenSkill_SetMode = setMode

	-- ===== Bridge hub (toggle, mode, speed, save/load) =====
	local function setGenMode(mode)
		mode = normGenMode(mode)
		FeatureState.GenSkillMode = (mode == "Legit") and "Perfect" or mode
		if STATE.Mode ~= mode then setMode(mode) end
		pcall(refreshToggleVisuals)
	end

	Callbacks["Survivor / GenSkill"] = function(v)
		FeatureState.GenSkill = (v == true)
		if FeatureState.GenSkill then
			setGenMode("Normal")
		end
		setEnabled(FeatureState.GenSkill)
	end
	Callbacks["Survivor / GenNormal"] = function(v)
		if v == true then
			setGenMode("Normal")
		elseif FeatureState.GenSkillMode == "Normal" then
			setGenMode("Legit")
		else
			pcall(refreshToggleVisuals)
		end
	end
	Callbacks["Survivor / GenLegit"] = function(v)
		if v == true then
			setGenMode("Legit")
		elseif FeatureState.GenSkillMode == "Legit" then
			setGenMode("Normal")
		else
			pcall(refreshToggleVisuals)
		end
	end
	Callbacks["Survivor / GenPerfect"] = Callbacks["Survivor / GenLegit"]
	Callbacks["Survivor / GenInstant"] = function(v)
		if v == true then
			setGenMode("Instant")
		elseif FeatureState.GenSkillMode == "Instant" then
			setGenMode("Legit")
		else
			pcall(refreshToggleVisuals)
		end
	end
	Callbacks["Survivor / GenSkillSpeed"] = function(v)
		local spd = math.clamp(math.floor((tonumber(v) or 1) + 0.5), 1, 3)
		FeatureState.GenSkillSpeed = spd
		STATE.Speed = spd
		pcall(refreshToggleVisuals)
	end

	local function stopGenSkill()
		STATE.Enabled = false
		FeatureState.GenSkill = false
		resetSC()
		applySpeed(false)
		for _, c in ipairs(MasterConnections) do pcall(function() c:Disconnect() end) end
		table.clear(MasterConnections)
		SharedEnv.HanxGenSkillStop = nil
	end
	SharedEnv.HanxGenSkillStop = stopGenSkill
end


-- ===== AUTO PALLET () =====
-- Killer masuk area pallet (dan beneran mendekat, bukan fake) -> pallet langsung di-drop lewat remote.
-- Default OFF. Toggle + slider "Killer Distance" ada di kartu AUTO PALLET (tab Survivor).
do
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local LP = Players.LocalPlayer

-- re-execute: matikan instance lama biar gak dobel
if SharedEnv.HanxAutoPalletStop then pcall(SharedEnv.HanxAutoPalletStop) end

local CFG = {
    Distance  = math.clamp(tonumber(FeatureState.AutoPalletDistance) or 9, 5, 60), -- killer masuk radius ini -> drop
    Method    = "Remote",
    Reach     = 12,    -- jarak maksimal lo ke pallet
    Cooldown  = 0,     -- 0 = tanpa delay antar drop
    PerPallet = 1.4,   -- jeda retry pada pallet yang SAMA (drop pertama tetap instan)
    MaxTries  = 4,
    Lead      = 0.1,   -- prediksi gerak killer (detik)
    AntiFake   = true, -- filter killer yang cuma fake (maju-mundur)
    FakeWindow = 0.12, -- killer harus terus mendekat selama X detik
    MinClose   = 1.0,  -- minimal jarak mendekat dalam window (studs)
}

local pallets, used, tries, prompts = {}, {}, {}, {}
local lastFire = 0
local active = false
local conns = {}

local function findPalletRoot(point)
    local anc = point.Parent
    while anc and anc ~= workspace do
        if anc:IsA("Model") or anc:IsA("Folder") then return anc end
        anc = anc.Parent
    end
    return point.Parent
end

local function addPallet(obj)
    if obj.Name == "PalletPoint" or obj.Name == "PalletPointSlide" then
        local root = findPalletRoot(obj)
        if root and not pallets[root] then pallets[root] = true end
    elseif (obj.Name == "Pallet" or obj.Name == "Palletwrong")
        and (obj:IsA("Model") or obj:IsA("Folder")) then
        if not pallets[obj] then pallets[obj] = true end
    end
end

local function scan()
    local map = workspace:FindFirstChild("Map") or workspace
    for _, obj in ipairs(map:GetDescendants()) do
        if not active then break end
        addPallet(obj)
    end
end

local function getPoint(pal)
    return pal:FindFirstChild("PalletPoint", true)
        or pal:FindFirstChild("PalletPointSlide", true)
        or pal:FindFirstChildWhichIsA("BasePart", true)
end

local function getSlidePoint(pal)
    return pal:FindFirstChild("PalletPointSlide", true)
        or pal:FindFirstChild("PalletPoint", true)
end

local function getPrompt(pal)
    if prompts[pal] and prompts[pal].Parent then return prompts[pal] end
    for _, obj in ipairs(pal:GetDescendants()) do
        if obj:IsA("ProximityPrompt") then prompts[pal] = obj; return obj end
    end
end

local HINTS = {
    "zombie", "slasher", "monster", "killer", "veil", "stalker",
    "masked", "abysswalker", "hunter", "butcher", "nina"
}

local function isKillerChar(char)
    if not char then return false end
    if not char:FindFirstChildOfClass("Humanoid") then return false end
    local ok1, role = pcall(function() return char:GetAttribute("Role") end)
    local ok2, isK = pcall(function() return char:GetAttribute("IsKiller") end)
    if (ok1 and role == "Killer") or (ok2 and isK == true) then return true end
    local okTag, tagged = pcall(CollectionService.HasTag, CollectionService, char, "Killer")
    if okTag and tagged then return true end
    local plr = Players:GetPlayerFromCharacter(char)
    if plr and plr.Team and string.lower(plr.Team.Name):find("killer", 1, true) then
        return true
    end
    local n = string.lower(char.Name)
    for _, kw in ipairs(HINTS) do
        if n:find(kw, 1, true) then return true end
    end
    return false
end

local killerCache, killerCacheAt = {}, 0
local function getKillers()
    local now = os.clock()
    if (now - killerCacheAt) < 0.25 then return killerCache end
    killerCacheAt = now
    local list = {}
    local function push(model, hrp)
        if not hrp then return end
        for _, e in ipairs(list) do if e.hrp == hrp then return end end
        list[#list + 1] = { hrp = hrp, name = model.Name }
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP and player.Character and isKillerChar(player.Character) then
            push(player.Character, player.Character:FindFirstChild("HumanoidRootPart"))
        end
    end
    local K = workspace:FindFirstChild("Killers")
    if K then
        for _, d in ipairs(K:GetDescendants()) do
            if d:IsA("Model") and isKillerChar(d) then
                push(d, d:FindFirstChild("HumanoidRootPart"))
            end
        end
    end
    for _, c in ipairs(workspace:GetChildren()) do
        if c:IsA("Model") and not Players:GetPlayerFromCharacter(c) and isKillerChar(c) then
            push(c, c:FindFirstChild("HumanoidRootPart"))
        end
    end
    killerCache = list
    return list
end

-- riwayat posisi killer buat deteksi fake (maju-mundur)
local hist = setmetatable({}, { __mode = "k" })

local function recordKillers()
    local now = os.clock()
    for _, entry in ipairs(getKillers()) do
        local hrp = entry.hrp
        if hrp and hrp.Parent then
            local h = hist[hrp]
            if not h then h = {}; hist[hrp] = h end
            h[#h + 1] = { t = now, pos = hrp.Position }
            while #h > 1 and now - h[1].t > 0.6 do table.remove(h, 1) end
        end
    end
end

-- true kalau killer beneran commit: jaraknya ke pallet terus mengecil selama window
local function isCommitted(hrp, point)
    if not CFG.AntiFake or CFG.FakeWindow <= 0 then return true end
    local h = hist[hrp]
    if not h or #h < 3 then return false end
    local W = CFG.FakeWindow
    local pp = point.Position
    local newest = h[#h]
    local dNow = (newest.pos - pp).Magnitude
    local prevD = dNow
    local oldestT, oldestD = newest.t, dNow
    for i = #h - 1, 1, -1 do
        local sm = h[i]
        if newest.t - sm.t > W then break end
        local d = (sm.pos - pp).Magnitude
        if d < prevD - 0.3 then return false end
        prevD = d
        oldestT, oldestD = sm.t, d
    end
    if newest.t - oldestT < W * 0.6 then return false end
    return (oldestD - dNow) >= CFG.MinClose
end

-- killer masuk area pallet (radius slider) DAN beneran mendekat
local function killerEntering(point)
    for _, entry in ipairs(getKillers()) do
        local hrp = entry.hrp
        if hrp and hrp.Parent then
            local vel = hrp.AssemblyLinearVelocity or Vector3.zero
            local pos = hrp.Position + vel * CFG.Lead
            if (pos - point.Position).Magnitude <= CFG.Distance and isCommitted(hrp, point) then
                return true
            end
        end
    end
    return false
end

local function dropPallet(pal)
    local fired = false
    if CFG.Method ~= "Prompt" then
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local folder = remotes and remotes:FindFirstChild("Pallet")
        local event = folder and folder:FindFirstChild("PalletDropEvent")
        local target = getSlidePoint(pal)
        if event and target then
            fired = pcall(function() event:FireServer(target) end)
        end
    end
    if CFG.Method ~= "Remote" then
        local prompt = getPrompt(pal)
        if prompt and typeof(fireproximityprompt) == "function" then
            local ok = pcall(fireproximityprompt, prompt)
            fired = fired or ok
        end
    end
    return fired
end

local function step()
    if not active or os.clock() - lastFire < CFG.Cooldown then return end

    -- kalau lo sendiri killer, jangan jalan
    local myTeam = LP.Team
    if myTeam and string.lower(myTeam.Name):find("killer", 1, true) then return end

    local char = LP.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return end
    if #getKillers() == 0 then return end
    recordKillers()

    local best, bestDist = nil, CFG.Reach
    for pal in pairs(pallets) do
        if not pal.Parent then
            pallets[pal] = nil
        elseif not used[pal] or os.clock() - used[pal] >= CFG.PerPallet then
            local point = getPoint(pal)
            local destroyed = pal:GetAttribute("Destroyed") or pal:GetAttribute("Broken")
            if point and not destroyed and (tries[pal] or 0) < CFG.MaxTries then
                local playerDist = (root.Position - point.Position).Magnitude
                if playerDist < bestDist then
                    if killerEntering(point) then
                        best, bestDist = pal, playerDist
                    end
                end
            end
        end
    end

    if best then
        lastFire = os.clock()
        used[best] = lastFire
        tries[best] = (tries[best] or 0) + 1
        dropPallet(best)
    end
end

local function stop()
    active = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    pallets, used, tries = {}, {}, {}
    hist = setmetatable({}, { __mode = "k" })
end

local function start()
    if active then return end
    active = true
    scan()
    conns[#conns + 1] = workspace.DescendantAdded:Connect(addPallet)
    conns[#conns + 1] = RunService.Heartbeat:Connect(function() pcall(step) end)
    conns[#conns + 1] = LP.CharacterAdded:Connect(function() used, tries = {}, {} end)
end

SharedEnv.HanxAutoPalletStop = function()
    stop()
    FeatureState.AutoPallet = false
    SharedEnv.HanxAutoPalletStop = nil
end

-- ===== Bridge hub =====
Callbacks["Survivor / AutoPallet"] = function(v)
    FeatureState.AutoPallet = (v == true)
    if FeatureState.AutoPallet then
        local okS, errS = pcall(start)
        if not okS then
            active = false
            warn("[HANX] Auto Pallet gagal start: " .. tostring(errS))
        end
    else
        stop()
    end
end
Callbacks["Survivor / AutoPalletDistance"] = function(v)
    local d = math.clamp(tonumber(v) or 9, 5, 60)
    FeatureState.AutoPalletDistance = d
    CFG.Distance = d
    pcall(refreshToggleVisuals)
end
end

-- ===== REJOIN / SERVER HOP (FREE) =====
do
local rejoinBusy = false

-- Notifikasi "Teleport Failed" dari Roblox disembunyikan kalau bisa diakses.
local function hideTeleportPopup(duration)
	task.spawn(function()
		local stopAt = os.clock() + (duration or 12)
		while os.clock() < stopAt and not unloaded do
			pcall(function()
				local coreGui = game:GetService("CoreGui")
				for _, gui in ipairs(coreGui:GetChildren()) do
					if gui:IsA("ScreenGui") or gui:IsA("Folder") then
						local found = false
						for _, d in ipairs(gui:GetDescendants()) do
							if d:IsA("TextLabel") then
								local t = string.lower(safeToString(d.Text, ""))
								if string.find(t, "teleport failed", 1, true)
									or string.find(t, "attempted to teleport", 1, true) then
									found = true
									break
								end
							end
						end
						if found then
							pcall(function() gui.Enabled = false end)
							pcall(function() gui.Visible = false end)
						end
					end
				end
			end)
			task.wait(0.25)
		end
	end)
end

-- Cara 1: teleport ke server yang sama. Cara 2 dipakai kalau cara 1 ditolak game.
local function teleportToServer(jobId)
	if rejoinBusy then return end
	rejoinBusy = true
	hideTeleportPopup(14)
	local startJob = game.JobId
	if jobId and jobId ~= "" then
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, LocalPlayer)
		end)
	end
	task.delay(5, function()
		if game.JobId ~= startJob then
			rejoinBusy = false
			return
		end
		-- game menolak teleport ke server tertentu, coba teleport biasa
		pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
		task.delay(5, function() rejoinBusy = false end)
	end)
end

Callbacks["Misc / Rejoin"] = function(v)
	if v ~= true then return end
	teleportToServer(game.JobId)
end

local function fetchPublicServers()
	local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
		.. "/servers/Public?sortOrder=Desc&limit=100&excludeFullGames=true"
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if not ok or type(body) ~= "string" or #body == 0 then return {} end
	local decOk, data = pcall(function() return HttpService:JSONDecode(body) end)
	if not decOk or type(data) ~= "table" or type(data.data) ~= "table" then return {} end
	local list = {}
	for _, srv in ipairs(data.data) do
		if type(srv) == "table" and type(srv.id) == "string"
			and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 0) then
			table.insert(list, srv)
		end
	end
	return list
end

Callbacks["Misc / ServerHop"] = function(v)
	if v ~= true then return end
	task.spawn(function()
		local servers = fetchPublicServers()
		if #servers == 0 then
			teleportToServer(nil)
			return
		end
		teleportToServer(servers[math.random(1, #servers)].id)
	end)
end

Callbacks["Misc / ServerLow"] = function(v)
	if v ~= true then return end
	task.spawn(function()
		local servers = fetchPublicServers()
		if #servers == 0 then
			teleportToServer(nil)
			return
		end
		table.sort(servers, function(a, b) return (a.playing or 0) < (b.playing or 0) end)
		teleportToServer(servers[1].id)
	end)
end
end

Callbacks["Config / ResetPos"] = function()
	GUIRefs.Root.Position = UDim2.fromScale(0.5, 0.5)
	lockRootInsideScreen()
end
Callbacks["Config / CopyUserId"] = function()
	copyToClip(tostring(LocalPlayer.UserId))
end
Callbacks["Config / CopyBuyUrl"] = function()
	copyToClip(HANX_ENDPOINTS.website)
end

-- ============================================================================
-- -- HOME --
-- ============================================================================
--=====HOME & REDEEM KEY FREE/VIP======----
local function buildHome()
	local function goToPage(pageName)
		if type(GUIRefs.SelectPage) ~= "function" then return end
		for _, p in ipairs(GUIRefs.Pages or {}) do
			if p.Name == pageName then
				pcall(GUIRefs.SelectPage, p)
				return
			end
		end
	end

	local function trHome(text)
		if type(SharedEnv.HanxLangTranslate) == "function" then
			return SharedEnv.HanxLangTranslate(text)
		end
		return text
	end

	local function addChip(parent, text, width, bgColor, order)
		local chip = make("Frame", {
			BackgroundColor3 = bgColor or Color3.fromRGB(40, 38, 70),
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(width, 20),
			LayoutOrder = order or 0,
		}, parent)
		corner(chip, 99)
		stroke(chip, Color3.fromRGB(136, 130, 180), 1, 0.5)
		local lbl = make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = text,
			TextColor3 = WHITE,
			TextSize = fsz(9.5),
			Font = Enum.Font.GothamBold,
		}, chip)
		return chip, lbl
	end

	-- ===== HERO =====
	local heroCard = make("Frame", {
		Name = "HomeHero",
		BackgroundColor3 = Color3.fromRGB(26, 24, 48),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		LayoutOrder = nextOrder(GUIRefs.LeftColumn),
	}, GUIRefs.LeftColumn)
	corner(heroCard, 22)
	stroke(heroCard, Color3.fromRGB(104, 98, 160), 1, 0.35)
	pad(heroCard, 12, 12, 10, 10)

	local heroGrad = Instance.new("UIGradient")
	heroGrad.Rotation = 22
	heroGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 40, 86)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(28, 26, 56)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 15, 30)),
	})
	heroGrad.Parent = heroCard
	do
		local ti = TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
		local t = TweenService:Create(heroGrad, ti, { Rotation = heroGrad.Rotation + 360 })
		t:Play()
	end

	local heroRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 0,
	}, heroCard)

	local heroGlow = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(100, 92, 160),
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(92, 92),
		Position = UDim2.new(1, -86, 0.5, -46),
	}, heroRow)
	corner(heroGlow, 999)
	local heroGlowSmall = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(140, 110, 150),
		BackgroundTransparency = 0.95,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(38, 38),
		Position = UDim2.new(1, -44, 0.5, 12),
	}, heroRow)
	corner(heroGlowSmall, 999)

	local heroLogo = createLogoBadge(heroRow, UDim2.fromOffset(46, 46), UDim2.fromOffset(0, 0), 13, HANX_ASSETS.logo_id)
	heroLogo.AnchorPoint = Vector2.new(0, 0.5)
	heroLogo.Position = UDim2.new(0, 0, 0.5, 0)

	local heroText = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.new(1, -56, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 2,
	}, heroRow)
	listLayout(heroText, Enum.FillDirection.Vertical, 3)

	GUIRefs.HeroTitleLabel = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "HANX HUB",
		TextColor3 = WHITE,
		TextSize = fsz(21),
		Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 0,
	}, heroText)
	make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 16 }, GUIRefs.HeroTitleLabel)
	GUIRefs.HeroTitleGradient = Instance.new("UIGradient")
	GUIRefs.HeroTitleGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 168, 200)),
		ColorSequenceKeypoint.new(0.32, Color3.fromRGB(194, 192, 216)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 240, 248)),
		ColorSequenceKeypoint.new(0.68, Color3.fromRGB(194, 192, 216)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 168, 200)),
	})
	GUIRefs.HeroTitleGradient.Offset = Vector2.new(-0.6, 0)
	GUIRefs.HeroTitleGradient.Parent = GUIRefs.HeroTitleLabel

	local heroSub = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = trHome(State.IsVip and "THANK YOU FOR CHOOSING HANX HUB — ALL UNLOCKED" or "THANK YOU FOR USING HANX HUB — FREE + VIP TIERS"),
		TextColor3 = Color3.fromRGB(212, 210, 228),
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = 1,
	}, heroText)
	make("UITextSizeConstraint", { MaxTextSize = 11, MinTextSize = 8.5 }, heroSub)

	local chipRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = 2,
	}, heroText)
	local chipLayout = listLayout(chipRow, Enum.FillDirection.Horizontal, 5)
	chipLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	addChip(chipRow, "v4.0", 42, Color3.fromRGB(42, 40, 76), 0)
	local tierChip, tierChipLbl = addChip(chipRow, State.IsVip and "VIP" or trHome("FREE"), 58, State.IsVip and Theme.AccentDeep or Color3.fromRGB(36, 34, 64), 1)
	addChip(chipRow, "HANX HUB", 76, Color3.fromRGB(32, 30, 58), 2)

	local heroMeta = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = "Place ID: " .. tostring(game.PlaceId) .. " • Engine: Hanx Hub",
		TextColor3 = Color3.fromRGB(168, 164, 198),
		TextSize = fsz(9),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		LayoutOrder = 3,
	}, heroText)
	make("UITextSizeConstraint", { MaxTextSize = 9.5, MinTextSize = 7.5 }, heroMeta)

	-- ===== SESSION & QUICK ACTIONS =====
	local quickCard = make("Frame", {
		Name = "HomeQuickActions",
		BackgroundColor3 = Color3.fromRGB(24, 22, 46),
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ClipsDescendants = true,
		LayoutOrder = nextOrder(GUIRefs.LeftColumn),
	}, GUIRefs.LeftColumn)
	corner(quickCard, 22)
	stroke(quickCard, Color3.fromRGB(92, 86, 146), 1, 0.45)
	pad(quickCard, 12, 12, 10, 10)
	listLayout(quickCard, Enum.FillDirection.Vertical, 7)

	local quickGrad = Instance.new("UIGradient")
	quickGrad.Rotation = 25
	quickGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 32, 66)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 17, 36)),
	})
	quickGrad.Parent = quickCard
	do
		local ti = TweenInfo.new(10, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
		local t = TweenService:Create(quickGrad, ti, { Rotation = quickGrad.Rotation + 360 })
		t:Play()
	end

	local quickTitleRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 24),
		LayoutOrder = 0,
	}, quickCard)
	local quickTitleLayout = listLayout(quickTitleRow, Enum.FillDirection.Horizontal, 7)
	quickTitleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	local quickBadge = make("Frame", {
		BackgroundColor3 = Theme.AccentDeep,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(22, 22),
		LayoutOrder = 0,
	}, quickTitleRow)
	corner(quickBadge, 8)
	stroke(quickBadge, Color3.fromRGB(130, 124, 180), 1, 0.45)
	addIcon(quickBadge, "sparkles", 11, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local quickTitle = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -30, 1, 0),
		Text = "SESSION & QUICK ACTIONS",
		TextColor3 = WHITE,
		TextSize = fsz(12),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, quickTitleRow)
	make("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 10 }, quickTitle)

	local statsRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 50),
		LayoutOrder = 1,
	}, quickCard)

	local function makeStatTile(titleText, iconName, pos, sizeX)
		local tile = make("Frame", {
			BackgroundColor3 = Color3.fromRGB(34, 32, 60),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			Position = pos,
			Size = UDim2.new(sizeX, -4, 1, 0),
		}, statsRow)
		corner(tile, 12)
		stroke(tile, Color3.fromRGB(88, 82, 140), 1, 0.5)
		addIcon(tile, iconName, 10, Color3.fromRGB(160, 156, 196), UDim2.fromOffset(7, 7))
		make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(21, 6),
			Size = UDim2.new(1, -24, 0, 10),
			Text = titleText,
			TextColor3 = Color3.fromRGB(160, 156, 192),
			TextSize = fsz(8),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, tile)
		local val = make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(7, 19),
			Size = UDim2.new(1, -12, 0, 20),
			Text = "-",
			TextColor3 = WHITE,
			TextSize = fsz(12),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, tile)
		return tile, val
	end

	local tierTile, tierVal = makeStatTile("TIER", "crown", UDim2.fromOffset(0, 0), 0.333)
	local autoTile, autoVal = makeStatTile("AUTO LOAD", "zap", UDim2.new(0.333, 2, 0, 0), 0.333)
	local idTile, idVal = makeStatTile("USER ID", "copy", UDim2.new(0.667, 4, 0, 0), 0.333)
	idVal.Text = tostring(LocalPlayer.UserId)
	idVal.TextSize = fsz(10)

	local idCopyBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
	}, idTile)
	trackConn(idCopyBtn.MouseButton1Click:Connect(function()
		copyToClip(tostring(LocalPlayer.UserId))
		idVal.Text = trHome("ID Copied")
		idVal.TextColor3 = Color3.fromRGB(150, 190, 170)
		task.delay(1.1, function()
			if idVal and idVal.Parent then
				idVal.Text = tostring(LocalPlayer.UserId)
				idVal.TextColor3 = WHITE
			end
		end)
	end))

	table.insert(DynamicVipHooks, function(isVip)
		if heroSub and heroSub.Parent then
			heroSub.Text = trHome(isVip and "THANK YOU FOR CHOOSING HANX HUB — ALL UNLOCKED" or "THANK YOU FOR USING HANX HUB — FREE + VIP TIERS")
		end
		if tierChipLbl and tierChipLbl.Parent and tierChip and tierChip.Parent then
			tierChipLbl.Text = isVip and "VIP" or trHome("FREE")
			tierChip.BackgroundColor3 = isVip and Theme.AccentDeep or Color3.fromRGB(36, 34, 64)
		end
		if tierVal and tierVal.Parent then
			tierVal.Text = isVip and "VIP" or trHome("FREE")
			tierVal.TextColor3 = isVip and Color3.fromRGB(206, 188, 144) or WHITE
		end
		if autoVal and autoVal.Parent then
			local on = FeatureState.AutoLoadEnabled and true or false
			autoVal.Text = on and ("ON • " .. tostring(safeToString(FeatureState.AutoLoadSlotName, "default"))) or "OFF"
			autoVal.TextColor3 = on and Color3.fromRGB(150, 190, 170) or WHITE
		end
	end)

	local shortcutLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 12),
		Text = "SHORTCUTS",
		TextColor3 = Color3.fromRGB(168, 164, 198),
		TextSize = fsz(9),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	}, quickCard)

	local function addShortcut(parent, pageName, size, pos, order)
		local pageObj
		for _, pg in ipairs(GUIRefs.Pages or {}) do
			if pg.Name == pageName then pageObj = pg break end
		end
		if not pageObj then return end
		local accent = pageObj.Color or Color3.fromRGB(150, 142, 190)
		local btn = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(30, 28, 54),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			Size = size,
			Position = pos,
			LayoutOrder = order or 0,
			Text = "",
		}, parent)
		corner(btn, 10)
		local st = stroke(btn, accent, 1, 0.55)
		local chip = make("Frame", {
			BackgroundColor3 = accent,
			BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.fromOffset(7, 5),
		}, btn)
		corner(chip, 8)
		addIcon(chip, pageObj.Icon or "star", 12, accent, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -48, 1, 0),
			Text = pageName,
			TextColor3 = WHITE,
			TextSize = fsz(10.5),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, btn)
		addIcon(btn, "chevron-right", 10, Color3.fromRGB(140, 136, 176), UDim2.new(1, -14, 0.5, 0), Vector2.new(0, 0.5))
		trackConn(btn.MouseEnter:Connect(function()
			tween(btn, { BackgroundTransparency = 0 }, 0.14)
			st.Transparency = 0.25
		end))
		trackConn(btn.MouseLeave:Connect(function()
			tween(btn, { BackgroundTransparency = 0.25 }, 0.18)
			st.Transparency = 0.55
		end))
		trackConn(btn.MouseButton1Click:Connect(function()
			goToPage(pageName)
		end))
	end

	local rowA = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3 }, quickCard)
	addShortcut(rowA, "Survivor", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0))
	addShortcut(rowA, "Visuals", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0))

	local rowB = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4 }, quickCard)
	addShortcut(rowB, "Killer", UDim2.new(0.5, -3, 1, 0), UDim2.fromOffset(0, 0))
	addShortcut(rowB, "Misc", UDim2.new(0.5, -3, 1, 0), UDim2.new(0.5, 3, 0, 0))

	local rowC = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 5 }, quickCard)
	addShortcut(rowC, "Config", UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 0))

	-- ===== REDEEM KEY =====
	local redeemCard = make("Frame", {
		Name = "HomeRedeem",
		BackgroundColor3 = Color3.fromRGB(28, 26, 54),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(GUIRefs.RightColumn),
	}, GUIRefs.RightColumn)
	corner(redeemCard, 22)
	local redeemStroke = stroke(redeemCard, Theme.Stroke, 1, 0.4)
	pad(redeemCard, 12, 12, 10, 10)
	listLayout(redeemCard, Enum.FillDirection.Vertical, 8)

	local redeemGrad = Instance.new("UIGradient")
	redeemGrad.Rotation = 25
	redeemGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 36, 76)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 19, 40)),
	})
	redeemGrad.Parent = redeemCard
	do
		local ti = TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true)
		local t = TweenService:Create(redeemGrad, ti, { Rotation = redeemGrad.Rotation + 360 })
		t:Play()
	end

	local redeemTitleRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = 0,
	}, redeemCard)
	local redeemTitleLayout = listLayout(redeemTitleRow, Enum.FillDirection.Horizontal, 8)
	redeemTitleLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	local redeemBadge = make("Frame", {
		BackgroundColor3 = Theme.AccentDeep,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(28, 28),
		LayoutOrder = 0,
	}, redeemTitleRow)
	corner(redeemBadge, 9)
	stroke(redeemBadge, Color3.fromRGB(130, 124, 180), 1, 0.4)
	addIcon(redeemBadge, "key-round", 14, WHITE, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

	local redeemTitle = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -36, 1, 0),
		Text = "REDEEM KEY",
		TextColor3 = WHITE,
		TextSize = fsz(13),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	}, redeemTitleRow)
	make("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 11 }, redeemTitle)

	local keyWrap = make("Frame", {
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = 1,
	}, redeemCard)
	corner(keyWrap, 10)
	local keyWrapStroke = stroke(keyWrap, Theme.Stroke, 1, 0.42)
	addIcon(keyWrap, "key-round", 13, Color3.fromRGB(160, 156, 194), UDim2.new(0, 10, 0.5, 0), Vector2.new(0, 0.5))

	local keyInput = make("TextBox", {
		ClearTextOnFocus = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -40, 1, 0),
		PlaceholderText = "HANX-XXXX-XXXX",
		PlaceholderColor3 = Theme.Muted,
		Text = State.Key,
		TextColor3 = WHITE,
		TextSize = fsz(12),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextEditable = not State.RedeemLocked,
	}, keyWrap)

	trackConn(keyInput.Focused:Connect(function()
		tween(keyWrap, { BackgroundColor3 = Theme.Hover }, 0.16)
		tween(keyWrapStroke, { Color = WHITE, Transparency = 0.2 }, 0.16)
	end))
	trackConn(keyInput.FocusLost:Connect(function()
		tween(keyWrap, { BackgroundColor3 = Theme.Control }, 0.2)
		tween(keyWrapStroke, { Color = Theme.Stroke, Transparency = 0.42 }, 0.2)
	end))

	local redeemBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = State.RedeemLocked and Theme.AccentDeep or Theme.Accent,
		Size = UDim2.new(1, 0, 0, 38),
		Text = trHome(State.RedeemLocked and "LOCKED • REDEEMED" or "Redeem VIP Key"),
		TextColor3 = WHITE,
		TextSize = fsz(13),
		Font = Enum.Font.GothamBold,
		LayoutOrder = 2,
	}, redeemCard)
	corner(redeemBtn, 11)
	luxFill(redeemBtn, Color3.fromRGB(108, 96, 184), Color3.fromRGB(68, 58, 128))

	local statusBox = make("Frame", {
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 3,
	}, redeemCard)
	corner(statusBox, 10)
	stroke(statusBox, Theme.Stroke, 1, 0.55)
	pad(statusBox, 9, 9, 6, 6)

	local statusSub = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = trHome(State.StatusMsg),
		TextColor3 = Color3.fromRGB(190, 188, 212),
		TextSize = fsz(10),
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, statusBox)
	make("UITextSizeConstraint", { MaxTextSize = 10.5, MinTextSize = 8 }, statusSub)

	local isBusy = false
	local function syncHomeVip(isVip, expiringSoon, remSec, pulse)
		if not redeemCard or not redeemCard.Parent then return end
		keyInput.TextEditable = (not State.RedeemLocked) and (not isBusy)
		if expiringSoon then
			local secLabel = string.format("%.1fs", math.max(0, remSec or 0))
			redeemStroke.Color = WHITE
			redeemBtn.BackgroundColor3 = pulse and Theme.Accent or Theme.AccentDeep
			redeemBtn.TextColor3 = WHITE
			redeemBtn.Text = trHome("LOCKED • EXP " .. secLabel)
			statusSub.Text = trHome("EXPIRING IN " .. secLabel)
			statusSub.TextColor3 = WHITE
		elseif isVip then
			redeemStroke.Color = WHITE
			tween(redeemBtn, { BackgroundColor3 = Theme.AccentDeep }, 0.2)
			redeemBtn.TextColor3 = WHITE
			redeemBtn.Text = trHome("LOCKED • SAVED VIP")
			statusSub.Text = trHome((remSec and remSec > 0) and ("VIP SAVED • EXP: " .. formatDuration(remSec)) or State.StatusMsg)
			statusSub.TextColor3 = WHITE
		elseif not isBusy then
			redeemStroke.Color = Theme.Stroke
			tween(redeemBtn, { BackgroundColor3 = Theme.Accent }, 0.2)
			redeemBtn.TextColor3 = WHITE
			redeemBtn.Text = trHome("Redeem VIP Key")
			statusSub.Text = trHome(State.StatusMsg)
			statusSub.TextColor3 = Color3.fromRGB(212, 204, 242)
		end
	end

	table.insert(DynamicVipHooks, syncHomeVip)
	syncHomeVip(State.IsVip, State.ExpiringSoon, State.ExpiresAt and (State.ExpiresAt - os.clock()) or nil, true)

	trackConn(redeemBtn.MouseButton1Click:Connect(function()
		if State.IsVip == true or State.RedeemLocked == true or isBusy then return end
		isBusy = true
		local raw = keyInput.Text or ""
		redeemBtn.Text = trHome("Verifying...")
		statusSub.Text = trHome("Checking ID bind, EXP & usage...")
		statusSub.TextColor3 = WHITE
		task.spawn(function()
			local ok, msg = verifyKeyAgainstWeb(raw)
			isBusy = false
			if not redeemBtn or not redeemBtn.Parent then return end
			State.StatusMsg = msg
			if not ok then
				statusSub.Text = trHome(msg)
				statusSub.TextColor3 = WHITE
				redeemBtn.Text = trHome("Redeem VIP Key")
				tween(redeemBtn, { BackgroundColor3 = Theme.Accent }, 0.2)
				redeemBtn.TextColor3 = WHITE
			else
				tickVipState()
			end
			invokeCallback("Home / RedeemKey", { key = State.Key, valid = ok, message = msg })
		end)
	end))

	-- ===== LINKS =====
	local linkYt = addLinkCard(GUIRefs.RightColumn, "YOUTUBE", "play-circle", HANX_ENDPOINTS.youtube, "Home / CopyYoutube", Color3.fromRGB(160, 44, 62))
	local linkDiscord = addLinkCard(GUIRefs.RightColumn, "DISCORD", "message-square", HANX_ENDPOINTS.discord, "Home / CopyDiscord", Color3.fromRGB(64, 78, 170))
	local linkWebsite = addLinkCard(GUIRefs.RightColumn, "WEBSITE", "globe", HANX_ENDPOINTS.website, "Home / CopyWebsite", Color3.fromRGB(44, 102, 150))

	-- Home: dua kolom tersusun rapat tanpa baris kosong dan tanpa scroll.
	local homeLayout = ActiveLayout
	if homeLayout and homeLayout.mode == "home" then
		for i, obj in ipairs({ heroCard, quickCard }) do
			obj.Parent = homeLayout.left
			obj.LayoutOrder = i
		end
		for i, obj in ipairs({ redeemCard, linkYt, linkDiscord, linkWebsite }) do
			obj.Parent = homeLayout.right
			obj.LayoutOrder = i
		end
	end
end
-- ======= HANX HUB: FULL VISUALS (ACCURATE GEN + SPECTRUM COLOR + MERGED) =====
-- ============================================================================
--=====FULL VISUALS & ESP FREE======----
local Workspace = workspace

local HanxFullVisuals = {
	SurvivorEsp     = false,
	KillerEsp       = false,
	ShowNameDist    = true,
	ShowStatusHooks = false,
	OutlineOnly     = true,
	PlayerMaxDist   = 500,
	SurvivorColor   = Color3.fromRGB(64, 224, 208),
	KillerColor     = Color3.fromRGB(255, 55, 55),

	GeneratorEsp    = true,
	ShowGenProgress = true,
	GenColor        = Color3.fromRGB(255, 255, 255),

	Pallet          = false,
	Vault           = false,
	SCP             = false,
	BearTrap        = false,
	Distance        = 500,
	Transparency    = 0.7,

	Colors = {
		Pallet   = Color3.fromRGB(60, 255, 255),
		Window   = Color3.fromRGB(60, 255, 255),
		SCP      = Color3.fromRGB(255, 0, 255),
		BearTrap = Color3.fromRGB(180, 120, 255),
	},

	PlayerHighlights = {},
	PlayerTags       = {},
	GenHighlights    = setmetatable({}, { __mode = "k" }),
	GenLabels        = setmetatable({}, { __mode = "k" }),
	GenLabelData     = setmetatable({}, { __mode = "k" }),
	CachedGenerators = {},
	ESPObjects       = {},
	CachedSCP        = {},
	CachedPallet     = {},
	CachedTrap       = {},
	CachedGift       = {},
	GiftEsp          = false,
	GiftColor        = Color3.fromRGB(255, 140, 30),
	GiftLastScan     = 0,
	WindowObjects    = {},
	TrapHighlights   = setmetatable({}, { __mode = "k" }),

	CacheReady   = false,
	Elapsed      = 0,
	LastScan     = 0,
	GenLastScan  = 0,
	TrapLastScan = 0,
	Initialized  = false,
	PlayerElapsed = 0,
	KeepUntil     = {},
}
SharedEnv.HanxFullVisuals = HanxFullVisuals

local _VisualConnections = {}
local function trackVisualConn(conn)
	if conn then
		table.insert(_VisualConnections, conn)
	end
	return conn
end

local function isVisualStale()
	return unloaded or not isTokenValid()
end

local function destroySafe(inst)
	if inst and inst.Parent then
		pcall(function() inst:Destroy() end)
	end
end

local function isValidObj(obj)
	return typeof(obj) == "Instance" and obj.Parent ~= nil
end

local function isInsideMap(inst)
	if not isValidObj(inst) then return false end
	local map = Workspace:FindFirstChild("Map")
	if not map then return inst:IsDescendantOf(Workspace) end
	return inst:IsDescendantOf(map)
end

local function isBearTrapObj(obj)
	if not isValidObj(obj) then return false end
	local name = string.lower(safeToString(obj.Name, ""))
	name = string.gsub(name, "[%s_%-]", "")
	return name == "beartrap" or name == "beartrapmodel" or string.find(name, "beartrap", 1, true) ~= nil
end

local function getCharacterRoot(char)
	if not char or not char.Parent then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char.PrimaryPart
end

local function getGeneratorCorePart(obj)
	if not isValidObj(obj) or not isInsideMap(obj) then return nil end

	if obj:IsA("BasePart") then
		if obj.Name == "Generator" then
			return obj
		end
		local parentGen = obj:FindFirstAncestorWhichIsA("Model")
		if parentGen and parentGen.Name == "Generator" then
			return obj
		end
		return nil
	end

	if obj:IsA("Model") or obj:IsA("Folder") then
		if obj.Name ~= "Generator" then return nil end

		local hasGenSignature = false
		if obj:GetAttribute("RepairProgress") ~= nil
			or obj:GetAttribute("ProgressRepair") ~= nil
			or obj:GetAttribute("Progress") ~= nil
			or obj:GetAttribute("Repair") ~= nil
			or obj:GetAttribute("Completed") ~= nil
			or obj:GetAttribute("Repaired") ~= nil then
			hasGenSignature = true
		end

		local genPart = obj:FindFirstChild("Generator", true)
		local genPoint = obj:FindFirstChild("GeneratorPoint", true)
		local hookPoint = obj:FindFirstChild("HookPoint", true)

		if genPart or genPoint or hookPoint then
			hasGenSignature = true
		end

		if not hasGenSignature then
			for _, desc in ipairs(obj:GetDescendants()) do
				if string.find(desc.Name, "GeneratorPoint", 1, true)
					or desc.Name == "RepairProgress"
					or desc.Name == "ProgressRepair"
					or desc.Name == "Progress"
					or desc.Name == "Repair" then
					hasGenSignature = true
					break
				end
			end
		end

		if not hasGenSignature then return nil end

		if genPart and genPart:IsA("BasePart") then return genPart end
		if genPoint and genPoint:IsA("BasePart") then return genPoint end
		if obj:IsA("Model") and obj.PrimaryPart and obj.PrimaryPart:IsA("BasePart") then
			return obj.PrimaryPart
		end
		for _, child in ipairs(obj:GetChildren()) do
			if child:IsA("BasePart") and child.Name ~= "Hitbox" and child.Name ~= "inviswall" then
				return child
			end
		end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end

	return nil
end

local function cacheObject(obj)
	if not obj then return end
	local ln = string.lower(safeToString(obj.Name, ""))
	if string.find(ln, "scp", 1, true) then
		HanxFullVisuals.CachedSCP[obj] = true
	end
	if obj.Name == "Pallet" or obj.Name == "Palletwrong" then
		HanxFullVisuals.CachedPallet[obj] = true
	end
	if isBearTrapObj(obj) then
		HanxFullVisuals.CachedTrap[obj] = true
	end
end

local function removeESP(obj)
	if not obj then return end
	local h = HanxFullVisuals.ESPObjects[obj]
	if h then
		destroySafe(h)
		HanxFullVisuals.ESPObjects[obj] = nil
	end
end

local function createESP(obj, color)
	if not isValidObj(obj) then return end
	local h = HanxFullVisuals.ESPObjects[obj]
	if h and h.Parent then
		h.FillColor = color
		h.OutlineColor = color
		h.FillTransparency = HanxFullVisuals.Transparency
		return
	end

	local hl = Instance.new("Highlight")
	hl.Name = "__HanxObjectESP__"
	hl.FillColor = color
	hl.OutlineColor = color
	hl.FillTransparency = HanxFullVisuals.Transparency
	hl.OutlineTransparency = 0.3
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = obj
	HanxFullVisuals.ESPObjects[obj] = hl

	trackVisualConn(obj.AncestryChanged:Connect(function(_, parent)
		if not parent then
			removeESP(obj)
		end
	end))
end

local function getObjectPosition(obj)
	if not isValidObj(obj) then return nil end
	if obj.Name == "Generator" then
		local core = getGeneratorCorePart(obj)
		if core then return core.Position end
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.Position
	end
	if obj:IsA("Model") then
		local ok, pivot = pcall(function() return obj:GetPivot().Position end)
		if ok then return pivot end
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		return part and part.Position or nil
	end
	local part = obj:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or nil
end

local function removeWindowESP(model)
	if not model then return end
	local data = HanxFullVisuals.WindowObjects[model]
	if data then
		destroySafe(data.highlight)
		destroySafe(data.box)
		if data.bottomPart and data.bottomPart.Parent then
			pcall(function()
				local original = data.bottomPart:GetAttribute("ESP_OrigTrans")
				if original ~= nil then
					data.bottomPart.Transparency = original
					data.bottomPart:SetAttribute("ESP_OrigTrans", nil)
				end
			end)
		end
		HanxFullVisuals.WindowObjects[model] = nil
	end
end

local function handleWindowObject(child)
	if not HanxFullVisuals.Vault or not child or child.Name ~= "VaultTrigger" then return end
	local model = child.Parent
	if not model or not model:IsA("Model") or HanxFullVisuals.WindowObjects[model] then return end

	local bottomPart = model:FindFirstChild("Bottom")
	if not bottomPart or not bottomPart:IsA("BasePart") then
		local bestSize = 0
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") and part.Name ~= "VaultTrigger" and part.Name ~= "inviswall" and part.Size.Magnitude > bestSize then
				bestSize = part.Size.Magnitude
				bottomPart = part
			end
		end
	end
	if not bottomPart then return end

	if bottomPart:GetAttribute("ESP_OrigTrans") == nil then
		bottomPart:SetAttribute("ESP_OrigTrans", bottomPart.Transparency)
	end
	if bottomPart.Transparency > 0.5 then
		bottomPart.Transparency = 0.5
	end

	local box = Instance.new("BoxHandleAdornment")
	box.Name = "HanxWindowBox"
	box.Adornee = bottomPart
	box.Size = bottomPart.Size
	box.Color3 = HanxFullVisuals.Colors.Window
	box.Transparency = 0.3
	box.AlwaysOnTop = true
	box.ZIndex = 5
	box.Parent = bottomPart

	local hl = Instance.new("Highlight")
	hl.Name = "HanxWindowHighlight"
	hl.Adornee = model
	hl.FillColor = HanxFullVisuals.Colors.Window
	hl.FillTransparency = HanxFullVisuals.Transparency
	hl.OutlineColor = HanxFullVisuals.Colors.Window
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = model

	HanxFullVisuals.WindowObjects[model] = {
		highlight = hl,
		box = box,
		bottomPart = bottomPart,
	}
end

local function scanAllWindows()
	if not HanxFullVisuals.Vault then return end
	local map = Workspace:FindFirstChild("Map")
	if not map then return end
	for _, obj in ipairs(map:GetDescendants()) do
		if obj.Name == "VaultTrigger" then
			handleWindowObject(obj)
		end
	end
end

local function clearAllBearTrapESP()
	for obj, h in pairs(HanxFullVisuals.TrapHighlights) do
		destroySafe(h)
		if obj then
			destroySafe(obj:FindFirstChild("__HanxBearTrapLabel"))
		end
		HanxFullVisuals.TrapHighlights[obj] = nil
	end
end

local function applyBearTrapESP(obj, root)
	if not isBearTrapObj(obj) then return end
	local adornee = obj:IsA("BasePart") and obj
		or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)))
		or obj:FindFirstChildWhichIsA("BasePart", true)
	if not adornee or not root then return end
	if (adornee.Position - root.Position).Magnitude > HanxFullVisuals.Distance then
		local existing = HanxFullVisuals.TrapHighlights[obj]
		if existing then
			destroySafe(existing)
			HanxFullVisuals.TrapHighlights[obj] = nil
		end
		return
	end

	local h = HanxFullVisuals.TrapHighlights[obj]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.Name = "Hanx_BearTrap_ESP"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.OutlineTransparency = 0
		h.Parent = obj
		HanxFullVisuals.TrapHighlights[obj] = h
	end
	h.Adornee = obj
	h.FillColor = HanxFullVisuals.Colors.BearTrap
	h.OutlineColor = HanxFullVisuals.Colors.BearTrap
	h.FillTransparency = HanxFullVisuals.Transparency
	h.Enabled = true
end

local function normalizeGenPercent(raw)
	local num = tonumber(raw)
	if not num then return nil end
	if num >= 0 and num <= 1 then
		return math.floor(safeClamp(num * 100, 0, 100) + 0.5)
	end
	return math.floor(safeClamp(num, 0, 100) + 0.5)
end

local GEN_DONE_NAMES = {
	Completed = true, Complete = true, Repaired = true, RepairDone = true,
	Done = true, Finished = true, IsCompleted = true, IsRepaired = true, IsDone = true,
}
local GEN_PROGRESS_KEYS = { "RepairProgress", "ProgressRepair", "Progress", "Repair", "CurrentProgress", "Percent", "GeneratorProgress" }

local function isGenFlagTrue(v)
	if v == true then return true end
	if typeof(v) == "number" then return v == 1 end
	if typeof(v) == "string" then
		local low = string.lower(string.match(v, "^%s*(.-)%s*$") or "")
		return low == "true" or low == "1" or low == "done" or low == "completed" or low == "repaired" or low == "finished"
	end
	return false
end

local function isGenProgressFullValue(v)
	local num = tonumber(v)
	if not num then return false end
	if num >= 99.5 and num <= 100 then return true end
	if num >= 0.995 and num <= 1 then return true end
	return false
end

local function isGeneratorProgressFull(model)
	if not isValidObj(model) then return false end
	for _, k in ipairs(GEN_PROGRESS_KEYS) do
		local a = model:GetAttribute(k)
		if (typeof(a) == "number" or typeof(a) == "string") and isGenProgressFullValue(a) then return true end
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("NumberValue") or desc:IsA("IntValue") or desc:IsA("StringValue") then
			for _, k in ipairs(GEN_PROGRESS_KEYS) do
				if desc.Name == k and isGenProgressFullValue(desc.Value) then return true end
			end
		elseif desc:IsA("BoolValue") and GEN_DONE_NAMES[desc.Name] and desc.Value == true then
			return true
		end
	end
	return false
end

local function computeGeneratorProgress(model)
	if not isValidObj(model) then return 0 end
	for _, k in ipairs({ "Completed", "Repaired", "Done", "Finished", "Complete" }) do
		if isGenFlagTrue(model:GetAttribute(k)) then return 100 end
	end
	if isGeneratorProgressFull(model) then return 100 end

	local keys = GEN_PROGRESS_KEYS
	for _, k in ipairs(keys) do
		local attr = model:GetAttribute(k)
		if typeof(attr) == "number" then
			return normalizeGenPercent(attr) or 0
		elseif typeof(attr) == "string" then
			local p = normalizeGenPercent(string.match(attr, "[%d%.]+"))
			if p then return p end
		end
	end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BoolValue") and (desc.Name == "Completed" or desc.Name == "Repaired") and desc.Value == true then
			return 100
		end
		if desc:IsA("NumberValue") or desc:IsA("IntValue") then
			for _, k in ipairs(keys) do
				if desc.Name == k then
					return normalizeGenPercent(desc.Value) or 0
				end
			end
		elseif desc:IsA("StringValue") then
			for _, k in ipairs(keys) do
				if desc.Name == k then
					local p = normalizeGenPercent(string.match(safeToString(desc.Value, ""), "[%d%.]+"))
					if p then return p end
				end
			end
		end
	end

	local totalPts, donePts = 0, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and string.find(d.Name, "GeneratorPoint", 1, true) then
			totalPts += 1
			local done = (d:GetAttribute("Completed") == true) or (d:GetAttribute("Repaired") == true)
			local flag = d:FindFirstChild("Completed") or d:FindFirstChild("Repaired")
			if flag and flag:IsA("BoolValue") and flag.Value then done = true end
			if done then donePts += 1 end
		end
	end
	if totalPts > 0 then
		return math.floor((donePts / totalPts) * 100)
	end

	return 0
end

-- ===== [GEN PROGRESS] Label bar neon di atas tiap generator (world ESP) =====
local GEN_LBL_GREEN = Color3.fromRGB(85, 255, 190)
local GEN_LBL_GLOW = Color3.fromRGB(40, 245, 175)
local GEN_LBL_FAIL = Color3.fromRGB(255, 90, 105)
local GEN_LBL_FILL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 150, 112)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(22, 250, 150)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(75, 255, 200)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 238, 255)),
})
local GEN_LBL_FILL_DONE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 215, 150)),
	ColorSequenceKeypoint.new(0.48, Color3.fromRGB(80, 255, 195)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 245, 255)),
})
local GEN_LBL_FAIL_FILL = ColorSequence.new(GEN_LBL_FAIL)

local function isGeneratorDoneStrict(model)
	if not isValidObj(model) then return false end
	for _, k in ipairs({ "Completed", "Repaired", "Done", "Finished", "Complete" }) do
		if isGenFlagTrue(model:GetAttribute(k)) then return true end
	end
	if isGeneratorProgressFull(model) then return true end
	local totalPts, donePts = 0, 0
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BoolValue") and GEN_DONE_NAMES[desc.Name] and desc.Value == true then
			return true
		end
		if desc:IsA("BasePart") and string.find(desc.Name, "GeneratorPoint", 1, true) then
			totalPts += 1
			local done = false
			for _, k in ipairs({ "Completed", "Repaired", "Done", "Finished" }) do
				if isGenFlagTrue(desc:GetAttribute(k)) then done = true break end
			end
			if not done then
				for _, flag in ipairs(desc:GetChildren()) do
					if flag:IsA("BoolValue") and GEN_DONE_NAMES[flag.Name] and flag.Value then done = true break end
				end
			end
			if done then donePts += 1 end
		end
	end
	return totalPts > 0 and donePts >= totalPts
end

local function isGeneratorFailedStrict(model)
	if not isValidObj(model) then return true end
	local failAttrs = { "Failed", "Fail", "Error", "Broken" }
	for _, k in ipairs(failAttrs) do
		local a = model:GetAttribute(k)
		if a == true then return true end
		if typeof(a) == "string" then
			local low = string.lower(string.match(a, "^%s*(.-)%s*$") or "")
			if low ~= "" and low ~= "false" and low ~= "none" and low ~= "0" then return true end
		end
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BoolValue") and (desc.Name == "Failed" or desc.Name == "Broken" or desc.Name == "Error") and desc.Value == true then
			return true
		end
	end
	return false
end

local function createGenProgressLabel(corePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Hanx_GenProgress"
	gui.Adornee = corePart
	gui.Size = UDim2.fromOffset(126, 18)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 500
	gui.ResetOnSpawn = false
	gui.Parent = corePart

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Color3.fromRGB(8, 15, 26)
	bar.BackgroundTransparency = 0.22
	bar.BorderSizePixel = 0
	bar.Parent = gui
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = bar
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = GEN_LBL_GREEN
	barStroke.Thickness = 1.1
	barStroke.Transparency = 0.35
	barStroke.Parent = bar

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 2
	fill.Parent = bar
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(1, 0)
	fc.Parent = fill
	local grad = Instance.new("UIGradient")
	grad.Color = GEN_LBL_FILL
	grad.Parent = fill
	local fillStroke = Instance.new("UIStroke")
	fillStroke.Color = Color3.fromRGB(200, 255, 240)
	fillStroke.Thickness = 0.8
	fillStroke.Transparency = 0.55
	fillStroke.Parent = fill

	local streak = Instance.new("Frame")
	streak.Name = "Streak"
	streak.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	streak.BackgroundTransparency = 0.72
	streak.BorderSizePixel = 0
	streak.Size = UDim2.new(0.12, 0, 1, 0)
	streak.Position = UDim2.new(-0.3, 0, 0, 0)
	streak.ZIndex = 3
	streak.Parent = bar
	local sg = Instance.new("UIGradient")
	sg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	sg.Parent = streak

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Percent"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Text = "0%"
	lbl.TextColor3 = Color3.fromRGB(240, 255, 250)
	lbl.TextStrokeColor3 = Color3.fromRGB(2, 10, 20)
	lbl.TextStrokeTransparency = 0.55
	lbl.TextSize = 11
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBold
	lbl.ZIndex = 4
	lbl.Parent = bar
	local lblSize = Instance.new("UITextSizeConstraint")
	lblSize.MaxTextSize = 11
	lblSize.MinTextSize = 6
	lblSize.Parent = lbl

	return {
		gui = gui,
		bar = bar,
		barStroke = barStroke,
		fill = fill,
		grad = grad,
		fillStroke = fillStroke,
		streak = streak,
		lbl = lbl,
		shown = 0,
		target = 0,
		failed = false,
		failText = "GAGAL",
		completed = false,
		lastText = "",
		phase = 0,
		pulse = 0,
		corePart = corePart,
		lastScale = -1,
	}
end

local function updateGeneratorLabels(dt)
	local data = HanxFullVisuals.GenLabelData
	if not data or next(data) == nil then return end
	dt = math.clamp(tonumber(dt) or 0.016, 0.001, 0.1)
	for genObj, st in pairs(data) do
		local gui = st.gui
		if not isValidObj(genObj) or not gui or not gui.Parent then
			destroySafe(gui)
			data[genObj] = nil
			if HanxFullVisuals.GenLabels[genObj] == gui then HanxFullVisuals.GenLabels[genObj] = nil end
		else
			-- Skala ikut jarak: makin jauh makin kecil supaya layar tidak penuh.
			local part = st.corePart or gui.Adornee
			local cam = workspace.CurrentCamera
			if cam and part and part.Position then
				local dist = (cam.CFrame.Position - part.Position).Magnitude
				local sc = math.clamp(26 / math.max(dist, 14), 0.36, 1.0)
				if st.lastScale < 0 or math.abs(sc - st.lastScale) >= 0.02 then
					st.lastScale = sc
					gui.Size = UDim2.fromOffset(math.floor(126 * sc + 0.5), math.floor(18 * sc + 0.5))
				end
			end
			if not st.failed then
				local target = st.target
				if math.abs(target - st.shown) < 0.12 then
					st.shown = target
				else
					local speed = st.completed and 4.6 or ((target < st.shown) and 11 or 7)
					st.shown = st.shown + (target - st.shown) * (1 - math.exp(-dt * speed))
					if st.shown < 0 then st.shown = 0 end
					if target < 100 and st.shown > target then st.shown = target end
				end
				if st.completed and target >= 100 and st.shown >= 99.2 then st.shown = 100 end
			end
			st.pulse += dt
			local done = (not st.failed) and st.completed and st.target >= 100 and st.shown >= 99.5
			local pulse = 0.5 + 0.5 * math.sin(st.pulse * (done and 2.2 or 3.2))
			st.fill.Size = UDim2.fromScale(safeClamp(st.shown / 100, 0, 1), 1)
			if st.failed then
				st.grad.Color = GEN_LBL_FAIL_FILL
				st.barStroke.Color = GEN_LBL_FAIL
				st.barStroke.Transparency = 0.12 + pulse * 0.14
				st.fillStroke.Color = GEN_LBL_FAIL
				st.fillStroke.Transparency = 0.4
				st.streak.Visible = false
			else
				st.grad.Color = done and GEN_LBL_FILL_DONE or GEN_LBL_FILL
				st.barStroke.Color = done and Color3.fromRGB(150, 255, 220) or GEN_LBL_GREEN
				st.barStroke.Transparency = done and (0.06 + pulse * 0.18) or (0.3 + pulse * 0.16)
				st.barStroke.Thickness = done and (1.2 + pulse * 0.5) or 1.1
				st.fillStroke.Color = done and Color3.fromRGB(225, 255, 248) or Color3.fromRGB(200, 255, 240)
				st.fillStroke.Transparency = done and (0.15 + pulse * 0.2) or 0.55
				st.streak.Visible = true
				st.streak.BackgroundTransparency = done and 0.55 or 0.72
				st.phase = (st.phase + dt * (done and 0.55 or 0.4)) % 1.45
				st.streak.Position = UDim2.new(st.phase - 0.5, 0, 0, 0)
			end
			local txt
			if st.failed then
				txt = st.failText
				st.lbl.TextColor3 = Color3.fromRGB(255, 205, 210)
			else
				local val = math.floor(st.shown + 0.5)
				if val >= 100 then
					val = (st.completed and st.target >= 100) and 100 or 99
				elseif val < 0 then
					val = 0
				end
				txt = tostring(val) .. "%"
				st.lbl.TextColor3 = (val >= 100) and Color3.fromRGB(235, 255, 245) or Color3.fromRGB(246, 255, 250)
			end
			if txt ~= st.lastText then
				st.lastText = txt
				st.lbl.Text = txt
				if done then
					st.lbl.TextColor3 = Color3.fromRGB(230, 255, 246)
				end
			end
		end
	end
end

local function clearGeneratorESP()
	for obj, h in pairs(HanxFullVisuals.GenHighlights) do
		destroySafe(h)
		HanxFullVisuals.GenHighlights[obj] = nil
	end
	for obj, gui in pairs(HanxFullVisuals.GenLabels) do
		destroySafe(gui)
		HanxFullVisuals.GenLabels[obj] = nil
	end
	if HanxFullVisuals.GenLabelData then
		table.clear(HanxFullVisuals.GenLabelData)
	end
end

local function updateGeneratorESP(root, now)
	if not HanxFullVisuals.GeneratorEsp then
		clearGeneratorESP()
		return
	end

	if #HanxFullVisuals.CachedGenerators == 0 or (now - HanxFullVisuals.GenLastScan) >= (FeatureState.SlowMode and 40 or 20) then
		HanxFullVisuals.GenLastScan = now
		table.clear(HanxFullVisuals.CachedGenerators)
		local scanRoot = Workspace:FindFirstChild("Map") or Workspace
		for _, obj in ipairs(scanRoot:GetDescendants()) do
			if obj.Name == "Generator" and (obj:IsA("Model") or obj:IsA("Folder") or obj:IsA("BasePart")) then
				if getGeneratorCorePart(obj) ~= nil then
					table.insert(HanxFullVisuals.CachedGenerators, obj)
				end
			end
		end
		table.sort(HanxFullVisuals.CachedGenerators, function(a, b)
			local pa = getObjectPosition(a) or Vector3.zero
			local pb = getObjectPosition(b) or Vector3.zero
			if math.abs(pa.X - pb.X) > 2 then return pa.X < pb.X end
			return pa.Z < pb.Z
		end)
	end

	local activeGens = {}
	local idx = 0
	for _, genObj in ipairs(HanxFullVisuals.CachedGenerators) do
		local corePart = getGeneratorCorePart(genObj)
		if isValidObj(genObj) and corePart and corePart.Parent then
			local pos = corePart.Position
			if (pos - root.Position).Magnitude <= HanxFullVisuals.Distance then
				idx += 1
				activeGens[genObj] = true

				local pct = computeGeneratorProgress(genObj)
				local col = (pct >= 100) and Color3.fromRGB(0, 255, 0) or HanxFullVisuals.GenColor

				local h = HanxFullVisuals.GenHighlights[genObj]
				if not h or not h.Parent then
					h = Instance.new("Highlight")
					h.Name = "Hanx_Gen_ESP"
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.OutlineTransparency = 0.2
					h.Parent = genObj
					HanxFullVisuals.GenHighlights[genObj] = h
				end
				h.Adornee = genObj
				h.FillColor = col
				h.OutlineColor = col
				h.FillTransparency = HanxFullVisuals.Transparency
				h.Enabled = true

				if HanxFullVisuals.ShowGenProgress then
					local gui = HanxFullVisuals.GenLabels[genObj]
					local st = HanxFullVisuals.GenLabelData[genObj]
					if not gui or not gui.Parent or not st or st.gui ~= gui or gui.Adornee ~= corePart then
						if gui then destroySafe(gui) end
						st = createGenProgressLabel(corePart)
						gui = st.gui
						HanxFullVisuals.GenLabelData[genObj] = st
						HanxFullVisuals.GenLabels[genObj] = gui
					end
					st.corePart = corePart
					local offY = 1.9
					pcall(function()
						-- Cari puncak gene dari part yang kelihatan saja.
						-- Part kotak trigger / transparan besar tidak ikut dihitung,
						-- supaya bar tidak melayang jauh di atas gene.
						local topY = nil
						for _, d in ipairs(genObj:GetDescendants()) do
							if d:IsA("BasePart") then
								local okP, tr = pcall(function() return d.Transparency end)
								local okS, sz = pcall(function() return d.Size end)
								local visible = okP and (tonumber(tr) or 0) < 0.95
								local notHuge = okS and sz and math.max(sz.X, sz.Y, sz.Z) < 30
								if visible and notHuge then
									local t = d.Position.Y + d.Size.Y * 0.5
									if topY == nil or t > topY then topY = t end
								end
							end
						end
						if not topY then
							local bbCF, bbSize = genObj:GetBoundingBox()
							topY = bbCF.Position.Y + bbSize.Y * 0.5
						end
						offY = math.clamp(topY - corePart.Position.Y + 0.45, 1.2, 2.8)
					end)
					if st.lastOffY == nil or math.abs(st.lastOffY - offY) >= 0.1 then
						st.lastOffY = offY
						gui.StudsOffsetWorldSpace = Vector3.new(0, offY, 0)
					end
					gui.MaxDistance = math.max(80, HanxFullVisuals.Distance)
					local failed = isGeneratorFailedStrict(genObj)
					local done = isGeneratorDoneStrict(genObj)
					local p = safeClamp(tonumber(pct) or 0, 0, 100)
					if p >= 100 and not done then p = 99 end
					if done then p = 100 end
					local nt = math.floor(p + 0.5)
					st.failed = failed
					st.completed = done and (not failed)
					st.failText = "GAGAL"
					-- Reset animasi saat generator mulai dari awal lagi.
					if st.target >= 50 and nt <= 10 then
						st.shown = 0
					elseif nt < st.target - 20 then
						st.shown = nt
					end
					st.target = nt
				end
			end
		end
	end

	for obj, h in pairs(HanxFullVisuals.GenHighlights) do
		if not activeGens[obj] then
			destroySafe(h)
			HanxFullVisuals.GenHighlights[obj] = nil
		end
	end
	for obj, gui in pairs(HanxFullVisuals.GenLabels) do
		if not activeGens[obj] or not HanxFullVisuals.ShowGenProgress then
			destroySafe(gui)
			HanxFullVisuals.GenLabels[obj] = nil
			HanxFullVisuals.GenLabelData[obj] = nil
		end
	end
end

local function isKillerPlayerVisual(plr)
	if not plr or plr == LocalPlayer then return false end
	local okTeam, tName = pcall(function()
		return plr.Team and string.lower(safeToString(plr.Team.Name, "")) or ""
	end)
	if okTeam and string.find(tName, "killer", 1, true) then
		return true
	end
	local char = plr.Character
	if char and char.Parent then
		if char:GetAttribute("IsKiller") == true then return true end
		if char:FindFirstChild("Lookscriptkiller") ~= nil then return true end
	end
	return false
end

local function getSurvivorStatus(char)
	if not char then return nil end
	if char:GetAttribute("IsHooked") == true then return "HOOKED" end
	if char:GetAttribute("Knocked") == true then return "DOWN" end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
		return "INJURED"
	end
	return nil
end

local function clearPlayerESP()
	for plr, h in pairs(HanxFullVisuals.PlayerHighlights) do
		destroySafe(h)
		HanxFullVisuals.PlayerHighlights[plr] = nil
	end
	for plr, tag in pairs(HanxFullVisuals.PlayerTags) do
		destroySafe(tag)
		HanxFullVisuals.PlayerTags[plr] = nil
	end
	table.clear(HanxFullVisuals.KeepUntil)
end

local function isBotCharacter(char)
	if not char or not char.Parent or not char:IsA("Model") then return false end
	if Players:GetPlayerFromCharacter(char) then return false end

	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = getCharacterRoot(char)
	if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 then
		return false
	end

	if LocalPlayer.Character and char == LocalPlayer.Character then
		return false
	end

	local n = string.lower(safeToString(char.Name, ""))
	if string.find(n, "bot", 1, true)
		or string.find(n, "npc", 1, true)
		or string.find(n, "dummy", 1, true)
		or string.find(n, "survivor", 1, true)
		or string.find(n, "killer", 1, true)
		or string.find(n, "ai", 1, true) then
		return true
	end

	local attrBot = char:GetAttribute("IsBot") or char:GetAttribute("Bot") or char:GetAttribute("NPC") or char:GetAttribute("IsNPC")
	if attrBot == true then
		return true
	end

	local role = char:GetAttribute("Role") or char:GetAttribute("role")
	if type(role) == "string" then
		local lr = string.lower(role)
		if lr == "survivor" or lr == "killer" or lr == "bot" then
			return true
		end
	end

	local parentName = char.Parent and string.lower(safeToString(char.Parent.Name, "")) or ""
	if string.find(parentName, "bot", 1, true)
		or string.find(parentName, "npc", 1, true)
		or string.find(parentName, "survivor", 1, true)
		or string.find(parentName, "killer", 1, true)
		or string.find(parentName, "ai", 1, true) then
		return true
	end

	if char:FindFirstChildOfClass("Animator") or char:FindFirstChild("Animate") then
		return true
	end

	return false
end

local function isKillerCharacter(char)
	if not char then return false end
	local plr = Players:GetPlayerFromCharacter(char)
	if plr then
		local ok, res = pcall(isKillerPlayerVisual, plr)
		if ok and res == true then return true end
	end

	local role = char:GetAttribute("Role") or char:GetAttribute("role")
	if type(role) == "string" and string.lower(role) == "killer" then
		return true
	end
	if char:GetAttribute("IsKiller") == true or char:GetAttribute("Killer") == true then
		return true
	end
	if char:FindFirstChild("Lookscriptkiller") ~= nil then
		return true
	end

	local n = string.lower(safeToString(char.Name, ""))
	if string.find(n, "killer", 1, true) then
		return true
	end

	return false
end

-- [FIX CARRY] Atribut yang dipakai game saat killer mengangkat/menggendong survivor.
-- Dipakai hanya untuk menjaga klasifikasi killer dan memberi masa tenggang (grace)
-- supaya Highlight tidak dihapus saat status karakter berubah sesaat.
local CARRYING_ATTRS = { "IsCarrying", "Carrying", "IsGrabbing", "Grabbing", "Carry", "Dragging", "IsDragging" }
local CARRIED_ATTRS = { "IsCarried", "Carried", "BeingCarried" }
local function hasTrueAttr(inst, names)
	if not inst then return false end
	for _, n in ipairs(names) do
		local ok, v = pcall(function() return inst:GetAttribute(n) end)
		if ok and v == true then return true end
	end
	return false
end
local function isCarryingState(char, plrRef)
	return hasTrueAttr(char, CARRYING_ATTRS) or hasTrueAttr(plrRef, CARRYING_ATTRS)
end
local function isCarriedState(char, plrRef)
	return hasTrueAttr(char, CARRIED_ATTRS) or hasTrueAttr(plrRef, CARRIED_ATTRS)
end

local function updatePlayerESP(camPos)
	if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then
		clearPlayerESP()
		return
	end

	local active = {}

	local function applyEsp(key, char, killer, displayName, plrRef)
		if not char or not char.Parent then return end
		local root = getCharacterRoot(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local carryGrace = isCarryingState(char, plrRef) or isCarriedState(char, plrRef)
		if not root or not root:IsA("BasePart") or not hum or hum.Health <= 0 then
			-- Saat angkat/gendong, struktur karakter bisa berubah sesaat.
			-- Jangan langsung hapus ESP; beri tenggang supaya muncul lagi di tick berikutnya.
			if carryGrace then
				HanxFullVisuals.KeepUntil[key] = os.clock() + 2.5
			end
			return
		end

		local allowed = (killer and HanxFullVisuals.KillerEsp)
			or ((not killer) and HanxFullVisuals.SurvivorEsp)
		if not allowed then return end

		local dist = (camPos - root.Position).Magnitude
		if dist > (HanxFullVisuals.PlayerMaxDist or 500) then return end

		active[key] = true
		HanxFullVisuals.KeepUntil[key] = nil
		local col = killer and HanxFullVisuals.KillerColor or HanxFullVisuals.SurvivorColor

		local h = HanxFullVisuals.PlayerHighlights[key]
		if not h or not h.Parent then
			h = Instance.new("Highlight")
			h.Name = "Hanx_Player_ESP"
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.Parent = char
			HanxFullVisuals.PlayerHighlights[key] = h
		end
		h.Adornee = char
		h.FillColor = col
		h.OutlineColor = col
		h.FillTransparency = HanxFullVisuals.OutlineOnly and 1 or (HanxFullVisuals.Transparency or 0.5)
		h.OutlineTransparency = 0
		h.Enabled = true

		local tag = HanxFullVisuals.PlayerTags[key]
		if not tag or not tag.Parent then
			tag = Instance.new("BillboardGui")
			tag.Name = "Hanx_Player_Tag"
			tag.Size = UDim2.fromOffset(150, 24)
			tag.StudsOffset = Vector3.new(0, 1.4, 0)
			tag.AlwaysOnTop = true
			tag.Parent = char

			local lbl = Instance.new("TextLabel")
			lbl.Name = "TagLbl"
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = fsz(9.5)
			lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
			lbl.TextStrokeTransparency = 0.25
			lbl.RichText = true
			lbl.Parent = tag

			HanxFullVisuals.PlayerTags[key] = tag
		end

		local headOrRoot = char:FindFirstChild("Head") or root
		if tag.Adornee ~= headOrRoot then
			tag.Adornee = headOrRoot
		end

		local lbl = tag:FindFirstChild("TagLbl")
		if lbl and lbl:IsA("TextLabel") then
			local parts = {}
			if HanxFullVisuals.ShowStatusHooks and not killer then
				if type(getSurvivorStatus) == "function" then
					local okS, st = pcall(getSurvivorStatus, char)
					if okS and st then
						table.insert(parts, string.format('<font color="#FFD166">[%s]</font>', safeToString(st, "")))
					end
				end
				local hc = tonumber(char:GetAttribute("HookCount"))
					or (plrRef and tonumber(plrRef:GetAttribute("HookCount")))
					or 0
				if hc > 0 then
					table.insert(parts, string.format('<font color="#FF5555">[H:%d]</font>', hc))
				end
				if char:GetAttribute("IsHooked") == true
					or char:GetAttribute("Hooked") == true
					or char:GetAttribute("OnHook") == true then
					table.insert(parts, '<font color="#FF5555">[HOOKED]</font>')
				end
			end
			if HanxFullVisuals.ShowNameDist then
				table.insert(parts, safeToString(displayName or char.Name, "Player"))
				table.insert(parts, string.format('<font color="#80FFB0">[%dm]</font>', math.floor(dist + 0.5)))
			end
			if not plrRef then
				table.insert(parts, '<font color="#9AD0FF">[BOT]</font>')
			end
			lbl.TextColor3 = col
			lbl.Text = table.concat(parts, " ")
		end
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Parent and plr.Character then
			local killer = false
			local okK, resK = pcall(isKillerPlayerVisual, plr)
			killer = okK and resK == true
			if not killer and isCarryingState(plr.Character, plr) then killer = true end
			applyEsp(plr, plr.Character, killer, plr.Name, plr)
		end
	end

	if HanxFullVisuals.SurvivorEsp or HanxFullVisuals.KillerEsp then
		-- [FIX LAG2] Workspace:GetDescendants() + cek Humanoid itu berat dan dulu jalan
		-- tiap 0.75 dtk. Sekarang daftar model bot di-cache dan di-scan ulang berkala.
		local nowB = os.clock()
		local botScanEvery = FeatureState.SlowMode and 20 or 10
		if not HanxFullVisuals.BotCache or (nowB - (HanxFullVisuals.BotScanAt or 0)) >= botScanEvery then
			HanxFullVisuals.BotScanAt = nowB
			local bots = {}
			local scanned = 0
			for _, inst in ipairs(Workspace:GetDescendants()) do
				scanned += 1
				if scanned > 6000 then break end
				if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then
					if not Players:GetPlayerFromCharacter(inst) and isBotCharacter(inst) then
						bots[#bots + 1] = inst
					end
				end
			end
			HanxFullVisuals.BotCache = bots
		end
		for _, inst in ipairs(HanxFullVisuals.BotCache) do
			if inst.Parent then
				local botKiller = isKillerCharacter(inst) or isCarryingState(inst, nil)
				applyEsp(inst, inst, botKiller, inst.Name, nil)
			end
		end
	end

	local keepNow = os.clock()
	for key, h in pairs(HanxFullVisuals.PlayerHighlights) do
		if active[key] then
			HanxFullVisuals.KeepUntil[key] = nil
		elseif (HanxFullVisuals.KeepUntil[key] or 0) <= keepNow then
			destroySafe(h)
			HanxFullVisuals.PlayerHighlights[key] = nil
			destroySafe(HanxFullVisuals.PlayerTags[key])
			HanxFullVisuals.PlayerTags[key] = nil
			HanxFullVisuals.KeepUntil[key] = nil
		end
	end
end

local function ensureObjectCache()
	if HanxFullVisuals.CacheReady then return end
	HanxFullVisuals.CacheReady = true
	local descendants = Workspace:GetDescendants()
	for i = 1, #descendants do
		cacheObject(descendants[i])
	end
end

local function updatePalletAndSCP(root)
	if HanxFullVisuals.Pallet then
		for obj in pairs(HanxFullVisuals.CachedPallet) do
			if obj and obj.Parent then
				local pos = getObjectPosition(obj)
				if pos and (pos - root.Position).Magnitude <= HanxFullVisuals.Distance then
					createESP(obj, HanxFullVisuals.Colors.Pallet)
				else
					removeESP(obj)
				end
			else
				HanxFullVisuals.CachedPallet[obj] = nil
				removeESP(obj)
			end
		end
	end

	if HanxFullVisuals.SCP then
		for obj in pairs(HanxFullVisuals.CachedSCP) do
			if obj and obj.Parent then
				local pos = getObjectPosition(obj)
				if pos and (pos - root.Position).Magnitude <= HanxFullVisuals.Distance then
					createESP(obj, HanxFullVisuals.Colors.SCP)
				else
					removeESP(obj)
				end
			else
				HanxFullVisuals.CachedSCP[obj] = nil
				removeESP(obj)
			end
		end
	end
end

local function updateBearTrapPass(root, now)
	if not HanxFullVisuals.BearTrap then return end
	if (now - HanxFullVisuals.TrapLastScan) >= (FeatureState.SlowMode and 60 or 30) then
		HanxFullVisuals.TrapLastScan = now
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if isBearTrapObj(obj) then
				HanxFullVisuals.CachedTrap[obj] = true
			end
		end
	end

	for obj in pairs(HanxFullVisuals.CachedTrap) do
		if obj and obj.Parent then
			pcall(applyBearTrapESP, obj, root)
		else
			HanxFullVisuals.CachedTrap[obj] = nil
			local h = HanxFullVisuals.TrapHighlights[obj]
			if h then
				destroySafe(h)
				HanxFullVisuals.TrapHighlights[obj] = nil
			end
		end
	end
end

-- ===== ESP KADO (event) =====
-- "Gift" = nama objek yang terbaca di build yang sedang dimainkan (26 Des 2026)
HanxFullVisuals.IsGift = function(obj)
	if obj.Name ~= "Gift" or not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
	local node = obj.Parent
	while node and node ~= Workspace do
		if node.Name == "Gift" or node:IsA("Tool") or node:FindFirstChildOfClass("Humanoid") then
			return false
		end
		node = node.Parent
	end
	return node == Workspace
end

HanxFullVisuals.ScanGift = function()
	for _, d in ipairs(Workspace:GetDescendants()) do
		if HanxFullVisuals.IsGift(d) then HanxFullVisuals.CachedGift[d] = true end
	end
end

HanxFullVisuals.ClearGift = function()
	for obj in pairs(HanxFullVisuals.CachedGift) do removeESP(obj) end
end

-- Roblox membatasi jumlah Highlight, jadi hanya kado terdekat yang ditandai
HanxFullVisuals.UpdateGift = function(root)
	if not HanxFullVisuals.GiftEsp or not root then return end
	if (os.clock() - HanxFullVisuals.GiftLastScan) >= (FeatureState.SlowMode and 15 or 6) then
		HanxFullVisuals.GiftLastScan = os.clock()
		HanxFullVisuals.ScanGift()
	end
	local list = {}
	for obj in pairs(HanxFullVisuals.CachedGift) do
		if not obj.Parent or not HanxFullVisuals.IsGift(obj) then
			removeESP(obj)
			HanxFullVisuals.CachedGift[obj] = nil
		else
			local pos
			if obj:IsA("BasePart") then
				pos = obj.Position
			else
				local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
				pos = part and part.Position
			end
			local dist = pos and (pos - root.Position).Magnitude
			if dist and dist <= HanxFullVisuals.Distance then
				list[#list + 1] = { obj = obj, dist = dist }
			else
				removeESP(obj)
			end
		end
	end
	table.sort(list, function(a, b) return a.dist < b.dist end)
	for i, e in ipairs(list) do
		if i <= 15 then
			createESP(e.obj, HanxFullVisuals.GiftColor)
		else
			removeESP(e.obj)
		end
	end
end

local function ensureVisualRuntime()
	if HanxFullVisuals.Initialized then return end
	HanxFullVisuals.Initialized = true

	trackVisualConn(Workspace.DescendantAdded:Connect(function(obj)
		if isVisualStale() then return end
		if HanxFullVisuals.CacheReady or HanxFullVisuals.Pallet or HanxFullVisuals.SCP or HanxFullVisuals.BearTrap then
			cacheObject(obj)
		end
		if HanxFullVisuals.GiftEsp and obj.Name == "Gift" and HanxFullVisuals.IsGift(obj) then
			HanxFullVisuals.CachedGift[obj] = true
		end
		if obj.Name == "VaultTrigger" and HanxFullVisuals.Vault then
			task.defer(function()
				if not isVisualStale() then
					handleWindowObject(obj)
				end
			end)
		end
	end))

	trackVisualConn(Workspace.DescendantRemoving:Connect(function(obj)
		HanxFullVisuals.CachedSCP[obj] = nil
		HanxFullVisuals.CachedPallet[obj] = nil
		HanxFullVisuals.CachedTrap[obj] = nil
		HanxFullVisuals.CachedGift[obj] = nil
		removeESP(obj)
		if HanxFullVisuals.TrapHighlights[obj] then
			destroySafe(HanxFullVisuals.TrapHighlights[obj])
			HanxFullVisuals.TrapHighlights[obj] = nil
		end
		if HanxFullVisuals.WindowObjects[obj] then
			removeWindowESP(obj)
		end
	end))

	trackVisualConn(RunService.RenderStepped:Connect(function(dt)
		if isVisualStale() then return end
		updateGeneratorLabels(dt)
	end))

	trackVisualConn(RunService.Heartbeat:Connect(function(dt)
		if isVisualStale() then return end
		HanxFullVisuals.Elapsed += dt
		HanxFullVisuals.PlayerElapsed = (HanxFullVisuals.PlayerElapsed or 0) + dt

		local cam = Workspace.CurrentCamera
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

		-- [FIX VISIBILITAS] ESP pemain (killer/survivor) diperbarui lebih cepat
		-- supaya posisi jauh tetap terlihat konsisten; objek tetap memakai interval lama.
		if HanxFullVisuals.PlayerElapsed >= (FeatureState.SlowMode and 0.45 or 0.25) then
			HanxFullVisuals.PlayerElapsed = 0
			local camPos = cam and cam.CFrame.Position or (root and root.Position or Vector3.zero)
			pcall(updatePlayerESP, camPos)
		end

		if HanxFullVisuals.Elapsed < (FeatureState.SlowMode and 1.3 or 0.75) then return end
		HanxFullVisuals.Elapsed = 0

		local now = os.clock()
		if not root then return end
		pcall(HanxFullVisuals.UpdateGift, root)

		local anyObj = HanxFullVisuals.Pallet or HanxFullVisuals.Vault or HanxFullVisuals.SCP or HanxFullVisuals.BearTrap or HanxFullVisuals.GeneratorEsp
		if not anyObj then return end

		ensureObjectCache()
		if (now - HanxFullVisuals.LastScan) >= (FeatureState.SlowMode and 45 or 25) then
			HanxFullVisuals.LastScan = now
			if HanxFullVisuals.Vault then
				scanAllWindows()
			end
		end

		updatePalletAndSCP(root)
		updateBearTrapPass(root, now)
		updateGeneratorESP(root, now)
	end))
end

local function addSpectrumBoxColorControl(parentContainer, opts)
	if not parentContainer then return end
	local initCol = opts.Default or Color3.fromRGB(255, 255, 255)
	local hInit, sInit, vInit = Color3.toHSV(initCol)
	local hue = hInit or 0
	local sat = sInit or 1
	local val = safeClamp(vInit or 1, 0.08, 1)

	local expanded = false
	local collapsedHeight = 34
	local expandedHeight = 148

	local function buildColor()
		return Color3.fromHSV(hue, sat, val)
	end

	local function formatHex(col)
		local r = math.floor(safeClamp(col.R * 255, 0, 255) + 0.5)
		local g = math.floor(safeClamp(col.G * 255, 0, 255) + 0.5)
		local b = math.floor(safeClamp(col.B * 255, 0, 255) + 0.5)
		return string.format("#%02X%02X%02X", r, g, b)
	end

	local ctrlBg = Theme.Control
	local strokeCol = Theme.Stroke
	local textCol = Theme.Text
	local mutedCol = Theme.Muted

	local card = make("Frame", {
		Size = UDim2.new(1, 0, 0, collapsedHeight),
		BackgroundColor3 = ctrlBg,
		BackgroundTransparency = 0.56,
		ClipsDescendants = true,
		Visible = true,
		ZIndex = 10,
	}, parentContainer)
	corner(card, 11)
	stroke(card, strokeCol, 1, 0.42)

	local headerBtn = make("TextButton", {
		Size = UDim2.new(1, 0, 0, collapsedHeight),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 12,
	}, card)

	local swatch = make("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(9, 9),
		BackgroundColor3 = buildColor(),
		BorderSizePixel = 0,
		ZIndex = 13,
	}, headerBtn)
	corner(swatch, 5)
	stroke(swatch, Color3.new(1, 1, 1), 1, 0.25)

	make("TextLabel", {
		Size = UDim2.new(1, -96, 0, 18),
		Position = UDim2.fromOffset(31, 8),
		BackgroundTransparency = 1,
		Text = safeToString(opts.Title, "Box Color"),
		TextColor3 = textCol,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamBold,
		TextSize = fsz(9.5),
		ZIndex = 13,
	}, headerBtn)

	local hexLbl = make("TextLabel", {
		Size = UDim2.fromOffset(56, 18),
		Position = UDim2.new(1, -78, 0, 8),
		BackgroundTransparency = 1,
		Text = formatHex(buildColor()),
		TextColor3 = mutedCol,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBold,
		TextSize = fsz(8.8),
		ZIndex = 13,
	}, headerBtn)

	local arrowLbl = make("TextLabel", {
		Size = UDim2.fromOffset(16, 18),
		Position = UDim2.new(1, -21, 0, 8),
		BackgroundTransparency = 1,
		Text = "▾",
		TextColor3 = textCol,
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
		TextSize = fsz(11),
		ZIndex = 13,
	}, headerBtn)

	local pickerPanel = make("Frame", {
		Size = UDim2.new(1, 0, 0, expandedHeight - collapsedHeight),
		Position = UDim2.fromOffset(0, collapsedHeight),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 11,
	}, card)

	local specBtn = make("TextButton", {
		Size = UDim2.new(1, -34, 0, 96),
		Position = UDim2.fromOffset(8, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 12,
	}, pickerPanel)
	corner(specBtn, 4)
	stroke(specBtn, Color3.fromRGB(48, 48, 60), 1, 0.15)

	make("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
		}),
	}, specBtn)

	local satOverlay = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(165, 165, 175),
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, specBtn)
	corner(satOverlay, 4)

	local crossHolder = make("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromScale(hue, safeClamp(1 - sat, 0.04, 0.96)),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 15,
	}, specBtn)

	make("Frame", {
		Size = UDim2.fromOffset(14, 2),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 15,
	}, crossHolder)
	make("Frame", {
		Size = UDim2.fromOffset(2, 14),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 15,
	}, crossHolder)

	local valBar = make("TextButton", {
		Size = UDim2.fromOffset(10, 96),
		Position = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 12,
	}, pickerPanel)
	corner(valBar, 3)
	stroke(valBar, Color3.fromRGB(48, 48, 60), 1, 0.15)

	local valGrad = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.50, buildColor()),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(16, 16, 20)),
		}),
	}, valBar)

	local valArrow = make("Frame", {
		Size = UDim2.fromOffset(6, 6),
		Position = UDim2.new(1, 3, safeClamp(1 - val, 0.04, 0.96), 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Rotation = 45,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 14,
	}, valBar)

	local function pushColor(fireCb)
		local colNow = buildColor()
		swatch.BackgroundColor3 = colNow
		hexLbl.Text = formatHex(colNow)
		crossHolder.Position = UDim2.fromScale(hue, safeClamp(1 - sat, 0.04, 0.96))
		valArrow.Position = UDim2.new(1, 3, safeClamp(1 - val, 0.04, 0.96), 0)
		valGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.50, Color3.fromHSV(hue, sat, 1)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(16, 16, 20)),
		})
		if fireCb ~= false and type(opts.Callback) == "function" then
			pcall(opts.Callback, colNow)
		end
	end

	local pickingSpec = false
	local pickingVal = false

	if type(opts.Get) == "function" then
		table.insert(PageSyncHooks, function()
			local gc = opts.Get()
			if typeof(gc) ~= "Color3" then return end
			local gh, gs, gv = Color3.toHSV(gc)
			gh, gs, gv = gh or 0, gs or 1, safeClamp(gv or 1, 0.08, 1)
			if gh == hue and gs == sat and gv == val then return end
			hue, sat, val = gh, gs, gv
			swatch.BackgroundColor3 = gc
			hexLbl.Text = formatHex(gc)
			crossHolder.Position = UDim2.fromScale(hue, safeClamp(1 - sat, 0.04, 0.96))
			valArrow.Position = UDim2.new(1, 3, safeClamp(1 - val, 0.04, 0.96), 0)
			valGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.50, Color3.fromHSV(hue, sat, 1)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(16, 16, 20)),
			})
		end)
	end

	local function setExpanded(openState)
		expanded = (openState == true)
		pickerPanel.Visible = expanded
		card.Size = UDim2.new(1, 0, 0, expanded and expandedHeight or collapsedHeight)
		arrowLbl.Text = expanded and "▴" or "▾"
		if not expanded then
			pickingSpec = false
			pickingVal = false
		end
	end

	trackVisualConn(headerBtn.MouseButton1Click:Connect(function()
		setExpanded(not expanded)
	end))

	local function updateSpecAt(px, py)
		local w = math.max(specBtn.AbsoluteSize.X, 1)
		local h = math.max(specBtn.AbsoluteSize.Y, 1)
		local rx = safeClamp((px - specBtn.AbsolutePosition.X) / w, 0, 1)
		local ry = safeClamp((py - specBtn.AbsolutePosition.Y) / h, 0, 1)
		hue = rx
		sat = safeClamp(1 - (ry * 0.72), 0.15, 1)
		pushColor(true)
	end

	trackVisualConn(specBtn.InputBegan:Connect(function(inp)
		if not expanded then return end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pickingSpec = true
			updateSpecAt(inp.Position.X, inp.Position.Y)
		end
	end))

	local function updateValAt(py)
		local h = math.max(valBar.AbsoluteSize.Y, 1)
		local ry = safeClamp((py - valBar.AbsolutePosition.Y) / h, 0, 1)
		val = safeClamp(1 - ry, 0.08, 1)
		pushColor(true)
	end

	trackVisualConn(valBar.InputBegan:Connect(function(inp)
		if not expanded then return end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pickingVal = true
			updateValAt(inp.Position.Y)
		end
	end))

	trackVisualConn(UserInputService.InputChanged:Connect(function(inp)
		if not expanded then return end
		if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
			if pickingSpec then
				updateSpecAt(inp.Position.X, inp.Position.Y)
			elseif pickingVal then
				updateValAt(inp.Position.Y)
			end
		end
	end))

	trackVisualConn(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pickingSpec = false
			pickingVal = false
		end
	end))

	return card
end

local function addVisualSliderControl(parentContainer, opts)
	if not parentContainer then return end
	local minVal = tonumber(opts.Min) or 0
	local maxVal = tonumber(opts.Max) or 100
	if minVal > maxVal then minVal, maxVal = maxVal, minVal end
	if maxVal <= minVal then maxVal = minVal + 1 end
	local step = math.max(0.01, tonumber(opts.Step) or 1)
	local curVal = safeClamp(tonumber(opts.Default) or minVal, minVal, maxVal)
	local suffix = safeToString(opts.Suffix, "")

	local function snapVal(v)
		local snapped = minVal + math.floor(((v - minVal) / step) + 0.5) * step
		return safeClamp(math.floor(snapped * 100 + 0.5) / 100, minVal, maxVal)
	end

	local function formatVal(v)
		if step >= 1 and math.floor(v) == v then
			return tostring(math.floor(v)) .. suffix
		end
		return tostring(v) .. suffix
	end

	local ctrlBg = Theme.Control
	local strokeCol = Theme.Stroke
	local textCol = Theme.Text
	local accentCol = Theme.Accent

	local card = make("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = ctrlBg,
		BackgroundTransparency = 0.56,
		Visible = true,
		ZIndex = 10,
	}, parentContainer)
	corner(card, 10)
	stroke(card, strokeCol, 1, 0.42)

	make("TextLabel", {
		Size = UDim2.new(0.65, -8, 0, 16),
		Position = UDim2.fromOffset(10, 5),
		BackgroundTransparency = 1,
		Text = safeToString(opts.Title, "Slider"),
		TextColor3 = textCol,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Font = Enum.Font.GothamBold,
		TextSize = fsz(9.5),
		ZIndex = 11,
	}, card)

	local valLbl = make("TextLabel", {
		Size = UDim2.new(0.35, -10, 0, 16),
		Position = UDim2.new(0.65, 0, 0, 5),
		BackgroundTransparency = 1,
		Text = formatVal(curVal),
		TextColor3 = accentCol,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBold,
		TextSize = fsz(9.5),
		ZIndex = 11,
	}, card)

	local track = make("TextButton", {
		Size = UDim2.new(1, -20, 0, 8),
		Position = UDim2.fromOffset(10, 27),
		BackgroundColor3 = Color3.fromRGB(20, 18, 30),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 11,
	}, card)
	corner(track, 4)

	local fill = make("Frame", {
		Size = UDim2.fromScale(safeClamp((curVal - minVal) / (maxVal - minVal), 0, 1), 1),
		BackgroundColor3 = accentCol,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, track)
	corner(fill, 4)

	local dragging = false
	local function setFromPos(px)
		local w = math.max(track.AbsoluteSize.X, 1)
		local ratio = safeClamp((px - track.AbsolutePosition.X) / w, 0, 1)
		curVal = snapVal(minVal + ratio * (maxVal - minVal))
		local fillRatio = safeClamp((curVal - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.fromScale(fillRatio, 1)
		valLbl.Text = formatVal(curVal)
		if type(opts.Callback) == "function" then
			pcall(opts.Callback, curVal)
		end
	end

	if type(opts.Get) == "function" then
		table.insert(PageSyncHooks, function()
			local nv = snapVal(tonumber(opts.Get()) or curVal)
			if nv == curVal then return end
			curVal = nv
			fill.Size = UDim2.fromScale(safeClamp((curVal - minVal) / (maxVal - minVal), 0, 1), 1)
			valLbl.Text = formatVal(curVal)
		end)
	end

	trackVisualConn(track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromPos(inp.Position.X)
		end
	end))

	trackVisualConn(UserInputService.InputChanged:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			setFromPos(inp.Position.X)
		end
	end))

	trackVisualConn(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	return card
end

-- Bridge Save/Load untuk halaman Visuals (toggle, slider, warna).
Callbacks["Visuals / SurvivorESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.SurvivorEsp = (v == true)
	FeatureState.PlayerESP = HanxFullVisuals.SurvivorEsp or HanxFullVisuals.KillerEsp
	if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then clearPlayerESP() end
end
Callbacks["Visuals / KillerESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.KillerEsp = (v == true)
	FeatureState.PlayerESP = HanxFullVisuals.SurvivorEsp or HanxFullVisuals.KillerEsp
	FeatureState.KillerOutline = HanxFullVisuals.KillerEsp
	if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then clearPlayerESP() end
end
Callbacks["Visuals / NameDist"] = function(v) HanxFullVisuals.ShowNameDist = (v == true) end
Callbacks["Visuals / StatusHooks"] = function(v) HanxFullVisuals.ShowStatusHooks = (v == true) end
Callbacks["Visuals / OutlineOnly"] = function(v) HanxFullVisuals.OutlineOnly = (v == true) end
Callbacks["Visuals / ShowGenProgress"] = function(v)
	HanxFullVisuals.ShowGenProgress = (v == true)
	if not HanxFullVisuals.ShowGenProgress then
		for _, gui in pairs(HanxFullVisuals.GenLabels) do destroySafe(gui) end
		table.clear(HanxFullVisuals.GenLabels)
		if HanxFullVisuals.GenLabelData then table.clear(HanxFullVisuals.GenLabelData) end
	end
end
Callbacks["Visuals / GeneratorESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.GeneratorEsp = (v == true)
	if HanxFullVisuals.GeneratorEsp then
		ensureObjectCache()
		HanxFullVisuals.GenLastScan = 0
	else
		clearGeneratorESP()
	end
end
Callbacks["Visuals / PalletESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.Pallet = (v == true)
	if HanxFullVisuals.Pallet then
		ensureObjectCache()
	else
		for obj in pairs(HanxFullVisuals.CachedPallet) do removeESP(obj) end
	end
end
Callbacks["Visuals / VaultESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.Vault = (v == true)
	if HanxFullVisuals.Vault then
		ensureObjectCache()
		scanAllWindows()
	else
		for model in pairs(HanxFullVisuals.WindowObjects) do removeWindowESP(model) end
	end
end
Callbacks["Visuals / SCPESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.SCP = (v == true)
	if HanxFullVisuals.SCP then
		ensureObjectCache()
	else
		for obj in pairs(HanxFullVisuals.CachedSCP) do removeESP(obj) end
	end
end
Callbacks["Visuals / BearTrapESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.BearTrap = (v == true)
	if HanxFullVisuals.BearTrap then
		ensureObjectCache()
		HanxFullVisuals.TrapLastScan = 0
	else
		clearAllBearTrapESP()
	end
end
Callbacks["Visuals / GiftESP"] = function(v)
	ensureVisualRuntime()
	HanxFullVisuals.GiftEsp = (v == true)
	if HanxFullVisuals.GiftEsp then
		HanxFullVisuals.GiftLastScan = 0
	else
		HanxFullVisuals.ClearGift()
	end
end
Callbacks["Visuals / C_Gift"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.GiftColor = c end end
Callbacks["Visuals / PlayerMaxDist"] = function(v) HanxFullVisuals.PlayerMaxDist = safeClamp(tonumber(v) or 500, 50, 2000) end
Callbacks["Visuals / ObjectDistance"] = function(v) HanxFullVisuals.Distance = safeClamp(tonumber(v) or 500, 50, 1000) end
Callbacks["Visuals / FillTransparency"] = function(v) HanxFullVisuals.Transparency = safeClamp(tonumber(v) or 0.7, 0.1, 0.95) end
Callbacks["Visuals / C_Survivor"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.SurvivorColor = c end end
Callbacks["Visuals / C_Killer"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.KillerColor = c end end
Callbacks["Visuals / C_Gen"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.GenColor = c end end
Callbacks["Visuals / C_Pallet"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.Colors.Pallet = c end end
Callbacks["Visuals / C_Vault"] = function(c)
	if typeof(c) == "Color3" then
		HanxFullVisuals.Colors.Window = c
		for _, data in pairs(HanxFullVisuals.WindowObjects) do
			if data.highlight then data.highlight.FillColor = c; data.highlight.OutlineColor = c end
			if data.box then data.box.Color3 = c end
		end
	end
end
Callbacks["Visuals / C_SCP"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.Colors.SCP = c end end
Callbacks["Visuals / C_BearTrap"] = function(c) if typeof(c) == "Color3" then HanxFullVisuals.Colors.BearTrap = c end end

local function buildVisuals()
	ensureVisualRuntime()

	-- satu fitur ESP per kartu, dipasangkan kiri-kanan supaya sejajar
	local vSurv = sectionCard(GUIRefs.LeftColumn, "SURVIVOR")
	local vKiller = sectionCard(GUIRefs.RightColumn, "KILLER")
	local vGen = sectionCard(GUIRefs.LeftColumn, "GENERATOR")
	local vGift = sectionCard(GUIRefs.RightColumn, "KADO EVENT")
	local vPallet = sectionCard(GUIRefs.LeftColumn, "PALLET")
	local vVault = sectionCard(GUIRefs.RightColumn, "VAULT")
	local vSCP = sectionCard(GUIRefs.LeftColumn, "SCP")
	local vTrap = sectionCard(GUIRefs.RightColumn, "BEAR TRAP")
	local vPlayer = sectionCard(GUIRefs.LeftColumn, "PLAYER & TAG")
	local vSet = sectionCard(GUIRefs.RightColumn, "PENGATURAN ESP")

	addFeatureRow(vSurv, {
		Title = "Survivor ESP",
		Subtitle = "Highlight survivor",
		Icon = "eye",
		Key = "Visuals / SurvivorESP",
		Vip = false,
		SyncKey = "PlayerESP",
		GetState = function()
			return HanxFullVisuals.SurvivorEsp or (FeatureState and FeatureState.PlayerESP == true)
		end,
		OnToggle = function(v)
			HanxFullVisuals.SurvivorEsp = (v == true)
			if typeof(FeatureState) == "table" then
				FeatureState.PlayerESP = HanxFullVisuals.SurvivorEsp or HanxFullVisuals.KillerEsp
			end
			if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then
				clearPlayerESP()
			end
		end,
	})
	addSpectrumBoxColorControl(vSurv, {
		Title = "Survivor Color",
		Default = HanxFullVisuals.SurvivorColor,
		Get = function() return HanxFullVisuals.SurvivorColor end,
		Callback = function(col) HanxFullVisuals.SurvivorColor = col end,
	})

	addFeatureRow(vKiller, {
		Title = "Killer ESP",
		Subtitle = "Killer + real-time distance",
		Icon = "flame",
		Key = "Visuals / KillerESP",
		Vip = false,
		SyncKey = "KillerOutline",
		GetState = function()
			return HanxFullVisuals.KillerEsp or (FeatureState and FeatureState.KillerOutline == true)
		end,
		OnToggle = function(v)
			HanxFullVisuals.KillerEsp = (v == true)
			if typeof(FeatureState) == "table" then
				FeatureState.KillerOutline = HanxFullVisuals.KillerEsp
			end
			if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then
				clearPlayerESP()
			end
		end,
	})
	addSpectrumBoxColorControl(vKiller, {
		Title = "Killer Color",
		Default = HanxFullVisuals.KillerColor,
		Get = function() return HanxFullVisuals.KillerColor end,
		Callback = function(col) HanxFullVisuals.KillerColor = col end,
	})

	addFeatureRow(vPlayer, {
		Title = "Name & Distance",
		Subtitle = "Show name & distance tag",
		Icon = "eye",
		Key = "Visuals / NameDist",
		Vip = false,
		GetState = function() return HanxFullVisuals.ShowNameDist end,
		OnToggle = function(v) HanxFullVisuals.ShowNameDist = (v == true) end,
	})
	addFeatureRow(vPlayer, {
		Title = "Status & Hooks",
		Subtitle = "Status + hook count",
		Icon = "flame",
		Key = "Visuals / StatusHooks",
		Vip = false,
		GetState = function() return HanxFullVisuals.ShowStatusHooks end,
		OnToggle = function(v) HanxFullVisuals.ShowStatusHooks = (v == true) end,
	})
	addFeatureRow(vPlayer, {
		Title = "Outline Only",
		Subtitle = "Isi transparan, outline",
		Icon = "eye",
		Key = "Visuals / OutlineOnly",
		Vip = false,
		GetState = function() return HanxFullVisuals.OutlineOnly end,
		OnToggle = function(v) HanxFullVisuals.OutlineOnly = (v == true) end,
	})
	addVisualSliderControl(vSet, {
		Title = "Player Max Distance",
		Min = 50,
		Max = 2000,
		Step = 25,
		Default = HanxFullVisuals.PlayerMaxDist,
		Suffix = "m",
		Get = function() return HanxFullVisuals.PlayerMaxDist end,
		Callback = function(v) HanxFullVisuals.PlayerMaxDist = tonumber(v) or 500 end,
	})

	addFeatureRow(vGen, {
		Title = "ESP Generator",
		Subtitle = "Highlight generator",
		Icon = "flame",
		Key = "Visuals / GeneratorESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.GeneratorEsp end,
		OnToggle = function(v)
			HanxFullVisuals.GeneratorEsp = (v == true)
			if HanxFullVisuals.GeneratorEsp then
				ensureObjectCache()
				HanxFullVisuals.GenLastScan = 0
			else
				clearGeneratorESP()
			end
		end,
	})
	addSpectrumBoxColorControl(vGen, {
		Title = "Generator Color",
		Default = HanxFullVisuals.GenColor,
		Get = function() return HanxFullVisuals.GenColor end,
		Callback = function(col) HanxFullVisuals.GenColor = col end,
	})

	addFeatureRow(vPallet, {
		Title = "ESP Pallet",
		Subtitle = "Highlight pallet",
		Icon = "eye",
		Key = "Visuals / PalletESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.Pallet end,
		OnToggle = function(v)
			HanxFullVisuals.Pallet = (v == true)
			if HanxFullVisuals.Pallet then
				ensureObjectCache()
			else
				for obj in pairs(HanxFullVisuals.CachedPallet) do removeESP(obj) end
			end
		end,
	})
	addSpectrumBoxColorControl(vPallet, {
		Title = "Pallet Color",
		Default = HanxFullVisuals.Colors.Pallet,
		Get = function() return HanxFullVisuals.Colors.Pallet end,
		Callback = function(col) HanxFullVisuals.Colors.Pallet = col end,
	})

	addFeatureRow(vVault, {
		Title = "ESP Vault",
		Subtitle = "Highlight vault",
		Icon = "eye",
		Key = "Visuals / VaultESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.Vault end,
		OnToggle = function(v)
			HanxFullVisuals.Vault = (v == true)
			if HanxFullVisuals.Vault then
				ensureObjectCache()
				scanAllWindows()
			else
				for model in pairs(HanxFullVisuals.WindowObjects) do removeWindowESP(model) end
			end
		end,
	})
	addSpectrumBoxColorControl(vVault, {
		Title = "Vault Color",
		Default = HanxFullVisuals.Colors.Window,
		Get = function() return HanxFullVisuals.Colors.Window end,
		Callback = function(col)
			HanxFullVisuals.Colors.Window = col
			for _, data in pairs(HanxFullVisuals.WindowObjects) do
				if data.highlight then data.highlight.FillColor = col; data.highlight.OutlineColor = col end
				if data.box then data.box.Color3 = col end
			end
		end,
	})

	addFeatureRow(vSCP, {
		Title = "ESP SCP",
		Subtitle = "Highlight SCP objects",
		Icon = "flame",
		Key = "Visuals / SCPESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.SCP end,
		OnToggle = function(v)
			HanxFullVisuals.SCP = (v == true)
			if HanxFullVisuals.SCP then
				ensureObjectCache()
			else
				for obj in pairs(HanxFullVisuals.CachedSCP) do removeESP(obj) end
			end
		end,
	})
	addSpectrumBoxColorControl(vSCP, {
		Title = "SCP Color",
		Default = HanxFullVisuals.Colors.SCP,
		Get = function() return HanxFullVisuals.Colors.SCP end,
		Callback = function(col) HanxFullVisuals.Colors.SCP = col end,
	})

	addFeatureRow(vTrap, {
		Title = "ESP Bear Trap",
		Subtitle = "Highlight bear trap",
		Icon = "flame",
		Key = "Visuals / BearTrapESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.BearTrap end,
		OnToggle = function(v)
			HanxFullVisuals.BearTrap = (v == true)
			if HanxFullVisuals.BearTrap then
				ensureObjectCache()
				HanxFullVisuals.TrapLastScan = 0
			else
				clearAllBearTrapESP()
			end
		end,
	})
	addSpectrumBoxColorControl(vTrap, {
		Title = "Bear Trap Color",
		Default = HanxFullVisuals.Colors.BearTrap,
		Get = function() return HanxFullVisuals.Colors.BearTrap end,
		Callback = function(col) HanxFullVisuals.Colors.BearTrap = col end,
	})

	addVisualSliderControl(vSet, {
		Title = "Object Distance",
		Min = 50,
		Max = 1000,
		Step = 25,
		Default = HanxFullVisuals.Distance,
		Suffix = "m",
		Get = function() return HanxFullVisuals.Distance end,
		Callback = function(v) HanxFullVisuals.Distance = tonumber(v) or 500 end,
	})
	addVisualSliderControl(vSet, {
		Title = "Fill Transparency",
		Min = 0.1,
		Max = 0.95,
		Step = 0.05,
		Default = HanxFullVisuals.Transparency,
		Suffix = "",
		Get = function() return HanxFullVisuals.Transparency end,
		Callback = function(v) HanxFullVisuals.Transparency = tonumber(v) or 0.7 end,
	})

	addFeatureRow(vGift, {
		Title = "ESP Kado",
		Subtitle = "Highlight kado event",
		Icon = "eye",
		Key = "Visuals / GiftESP",
		Vip = false,
		GetState = function() return HanxFullVisuals.GiftEsp end,
		OnToggle = function(v) Callbacks["Visuals / GiftESP"](v == true) end,
	})
	addSpectrumBoxColorControl(vGift, {
		Title = "Kado Color",
		Default = HanxFullVisuals.GiftColor,
		Get = function() return HanxFullVisuals.GiftColor end,
		Callback = function(col) HanxFullVisuals.GiftColor = col end,
	})

	addModuleRow({ vSurv }, { vKiller })
	addModuleRow({ vGen }, { vGift })
	addModuleRow({ vPallet }, { vVault })
	addModuleRow({ vSCP }, { vTrap })
	addModuleRow({ vPlayer }, { vSet })
end


-- ============================================================================
-- -- MOONWALK (Hanx) -- floating button = kotak panjang rounded --
-- ============================================================================
HanxMoonwalk = (function()
	local MW1 = { On = false, Spam = 35, Intensity = 30, Float = nil, MoveConn = nil }
	local MW2 = { On = false, Float = nil, MoveConn = nil, CharConn = nil }
	local HANX_SIDE_SPEED, HANX_BACK_SPEED = 1.3, 1.5
	local HANX_INTERVAL, HANX_ROT_INTENSITY = 0.07, 0.9

	local function stopV1()
		if MW1.MoveConn then MW1.MoveConn:Disconnect(); MW1.MoveConn = nil end
		local c = LocalPlayer.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum then hum.AutoRotate = true end
	end
	local function startV1()
		stopV1()
		MW1.MoveConn = RunService.RenderStepped:Connect(function()
			if not MW1.On then return end
			local c = LocalPlayer.Character
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			local hrp = c and c:FindFirstChild("HumanoidRootPart")
			local cam = workspace.CurrentCamera
			if not hum or not hrp or not cam or hum.Health <= 0 then return end
			local st = c:GetAttribute("State")
			if st == "Downed" or st == "Dead" then return end
			if hum.AutoRotate ~= false then hum.AutoRotate = false end
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			local unit = Vector3.new(look.X, 0, look.Z)
			if unit.Magnitude > 0.001 then unit = unit.Unit end
			local unit2 = Vector3.new(right.X, 0, right.Z)
			if unit2.Magnitude > 0.001 then unit2 = unit2.Unit end
			local sw = math.sin(tick() * MW1.Spam)
			local face = CFrame.Angles(0, math.rad(MW1.Intensity * sw), 0) * unit
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + face)
			hum:Move(-unit * 1.2 + unit2 * (sw * 1.05), false)
		end)
	end
	local function setV1(v)
		MW1.On = v == true
		if MW1.On then startV1() else stopV1() end
		if MW1.Float and MW1.Float.SetText then MW1.Float.SetText(MW1.On and "MOON V1 ON" or "MOON V1 OFF") end
	end

	local function stopV2()
		if MW2.MoveConn then MW2.MoveConn:Disconnect(); MW2.MoveConn = nil end
		local c = LocalPlayer.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hum then hum.AutoRotate = true end
		if hrp then
			local gyro = hrp:FindFirstChild("Hanx_MoonwalkV2Gyro")
			if gyro then gyro:Destroy() end
		end
	end
	local function startV2()
		stopV2()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end
		local lastSwitch, direction = 0, 1
		MW2.MoveConn = RunService.RenderStepped:Connect(function()
			if not MW2.On then return end
			local c = LocalPlayer.Character
			local root = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if not root or not h or h.Health <= 0 then return end
			local moveDir = h.MoveDirection
			if moveDir.Magnitude > 0 then
				h.AutoRotate = false
				local gyro = root:FindFirstChild("Hanx_MoonwalkV2Gyro")
				if not gyro then
					gyro = Instance.new("BodyGyro")
					gyro.Name = "Hanx_MoonwalkV2Gyro"
					gyro.MaxTorque = Vector3.new(0, 100000, 0)
					gyro.P = 50000
					gyro.Parent = root
				end
				local now = tick()
				if now - lastSwitch >= HANX_INTERVAL then
					direction = -direction
					lastSwitch = now
				end
				local baseLook = CFrame.lookAt(root.Position, root.Position - moveDir)
				local glitchAngle = math.atan2(HANX_SIDE_SPEED, HANX_BACK_SPEED) * HANX_ROT_INTENSITY
				gyro.CFrame = baseLook * CFrame.Angles(0, direction * glitchAngle, 0)
				local forwardGlitch = moveDir * HANX_BACK_SPEED
				local sideGlitch = baseLook.RightVector * (direction * HANX_SIDE_SPEED)
				h:Move(forwardGlitch + sideGlitch, false)
			else
				h.AutoRotate = true
				local gyro = root:FindFirstChild("Hanx_MoonwalkV2Gyro")
				if gyro then gyro:Destroy() end
			end
		end)
	end
	local function setV2(v)
		MW2.On = v == true
		if MW2.On then startV2() else stopV2() end
		if MW2.Float and MW2.Float.SetText then MW2.Float.SetText(MW2.On and "MOON V2 ON" or "MOON V2 OFF") end
	end

	-- floating button: kotak panjang rounded (bukan lancip)
	local function makeFloatButton(text, onClick)
		local btn = make("TextButton", {
			Name = "HanxMoonwalkFloat",
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromOffset(18, 140),
			Size = UDim2.fromOffset(150, 40),
			BackgroundColor3 = Theme.Sidebar,
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			Text = text or "MOON",
			TextColor3 = WHITE,
			TextSize = fsz(11),
			Font = Enum.Font.GothamBold,
			ZIndex = 60,
		}, GUIRefs.ScreenGui)
		corner(btn, 12)
		stroke(btn, WHITE, 1.2, 0.25)
		local dragging, dragStart, startPos = false, nil, nil
		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = btn.Position
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				btn.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
			end
		end)
		btn.MouseButton1Click:Connect(function()
			if onClick then onClick() end
		end)
		return {
			SetText = function(t) if btn and btn.Parent then btn.Text = t end end,
			Destroy = function() if btn and btn.Parent then btn:Destroy() end end,
		}
	end

	local function setFloatV1(on)
		if MW1.Float then MW1.Float.Destroy(); MW1.Float = nil end
		if on then
			MW1.Float = makeFloatButton(MW1.On and "MOON V1 ON" or "MOON V1 OFF", function()
				setV1(not MW1.On)
				if MW1.Float then MW1.Float.SetText(MW1.On and "MOON V1 ON" or "MOON V1 OFF") end
			end)
		end
	end
	local function setFloatV2(on)
		if MW2.Float then MW2.Float.Destroy(); MW2.Float = nil end
		if on then
			MW2.Float = makeFloatButton(MW2.On and "MOON V2 ON" or "MOON V2 OFF", function()
				setV2(not MW2.On)
				if MW2.Float then MW2.Float.SetText(MW2.On and "MOON V2 ON" or "MOON V2 OFF") end
			end)
		end
	end

	local charConnV1 = LocalPlayer.CharacterAdded:Connect(function()
		if MW1.On then task.wait(0.5); if MW1.On then startV1() end end
	end)
	local charConnV2 = LocalPlayer.CharacterAdded:Connect(function()
		if MW2.On then task.wait(0.5); if MW2.On then startV2() end end
	end)
	trackConn(charConnV1); trackConn(charConnV2)

	trackConn(UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.B then
			setV1(not MW1.On)
			if MW1.Float then MW1.Float.SetText(MW1.On and "MOON V1 ON" or "MOON V1 OFF") end
		end
	end))

	return {
		V1 = MW1, V2 = MW2,
		SetV1 = setV1, SetV2 = setV2,
		SetV1Float = setFloatV1, SetV2Float = setFloatV2,
		SetV1Spam = function(v) MW1.Spam = tonumber(v) or 35 end,
		SetV1Intensity = function(v) MW1.Intensity = tonumber(v) or 30 end,
		Destroy = function()
			stopV1(); stopV2()
			if MW1.Float then MW1.Float.Destroy(); MW1.Float = nil end
			if MW2.Float then MW2.Float.Destroy(); MW2.Float = nil end
		end,
	}
end)()

-- ============================================================================
-- -- KILLER --
-- ============================================================================
--=====KILLER COMBAT & TRACKER VIP======----
local function buildKiller()
	local kButcherFree = sectionCard(GUIRefs.LeftColumn, "SILENT AIM BUTCHER (FREE)")
	local kVeilFree = sectionCard(GUIRefs.LeftColumn, "SILENT VEIL (FREE)")

	addFeatureRow(kButcherFree, {
		Title = "Silent Aim Butcher (Free)",
		Subtitle = "Chain Throw auto aim • aim dasar",
		Icon = "target",
		Key = "Killer / ButcherFree",
		Vip = false,
		SyncKey = "ButcherFreeEnabled",
		GetState = function() return FeatureState.ButcherFreeEnabled == true end,
	})

	addFeatureRow(kVeilFree, {
		Title = "Silent Veil (Free)",
		Subtitle = "Auto aim spear throw • only inside FOV circle • anti zigzag",
		Icon = "target",
		Key = "Killer / VeilFree",
		Vip = false,
		SyncKey = "VeilFreeEnabled",
		GetState = function() return FeatureState.VeilFreeEnabled == true end,
		Controls = {
			{ Type = "slider", Label = "FOV Circle", Key = "Killer / VeilFov", Min = 100, Max = 420, Default = 230, Suffix = "px",
			  GetState = function() return FeatureState.VeilVipFov or 230 end },
		},
	})


	local kButcherVip = sectionCard(GUIRefs.RightColumn, "SILENT AIM BUTCHER (VIP)")
	local kVeilVip = sectionCard(GUIRefs.RightColumn, "SILENT VEIL (VIP)")
	local kAim = sectionCard(GUIRefs.RightColumn, "KILLER AIM & TRACKING")
	addFeatureRow(kAim, {
		Title = "Survivor Tracker",
		Subtitle = "Track survivors on the map",
		Icon = "radar",
		Key = "Killer / Tracker",
		Vip = true,
		SyncKey = "Tracker",
		GetState = function() return FeatureState.Tracker end,
	})

	addFeatureRow(kButcherVip, {
		Title = "Silent Aim Butcher (VIP)",
		Subtitle = "Full: prediction • range • speed • aim height",
		Icon = "crown",
		Key = "Killer / ButcherVip",
		Vip = true,
		SyncKey = "ButcherVipEnabled",
		GetState = function() return isVipUnlocked() and FeatureState.ButcherVipEnabled == true end,
		Controls = {
			{ Type = "toggle", Label = "Prediction", Key = "Killer / ButcherPredict", Default = true,
			  GetState = function() return FeatureState.ButcherPrediction ~= false end },
			{ Type = "slider", Label = "Pred Multiplier", Key = "Killer / ButcherPredMult", Min = 0, Max = 30, Default = 10, Suffix = "x",
			  GetState = function() return math.floor((tonumber(FeatureState.ButcherPredMult) or 1) * 10 + 0.5) end },
			{ Type = "slider", Label = "Range", Key = "Killer / ButcherRange", Min = 10, Max = 200, Default = 50, Suffix = "m",
			  GetState = function() return FeatureState.ButcherRange or 50 end },
			{ Type = "slider", Label = "Speed", Key = "Killer / ButcherSpeed", Min = 50, Max = 300, Default = 140, Suffix = "",
			  GetState = function() return FeatureState.ButcherSpeed or 140 end },
			{ Type = "slider", Label = "Aim Height Offset", Key = "Killer / ButcherAimH", Min = -4, Max = 6, Default = 1, Suffix = "",
			  GetState = function() return math.floor((tonumber(FeatureState.ButcherAimHeight) or 0.5) * 2 + 0.5) end },
			{ Type = "toggle", Label = "Low HP Priority", Key = "Killer / ButcherLowHp", Default = false,
			  GetState = function() return FeatureState.ButcherLowHp == true end },
			{ Type = "toggle", Label = "Aim to Head", Key = "Killer / ButcherAimHead", Default = false,
			  GetState = function() return FeatureState.ButcherAimHead == true end },
		},
	})

	addFeatureRow(kVeilVip, {
		Title = "Silent Veil (VIP)",
		Subtitle = "Floating target lock • long range any direction • anti zigzag",
		Icon = "crown",
		Key = "Killer / VeilVip",
		Vip = true,
		SyncKey = "VeilVipEnabled",
		GetState = function() return isVipUnlocked() and FeatureState.VeilVipEnabled == true end,
		Controls = {
			{ Type = "toggle", Label = "Prediction", Key = "Killer / VeilPredict", Default = true,
			  GetState = function() return FeatureState.VeilVipPredict ~= false end },
			{ Type = "toggle", Label = "Zigzag Brutal", Key = "Killer / VeilZig", Default = true,
			  GetState = function() return FeatureState.VeilVipZig ~= false end },
			{ Type = "slider", Label = "Range", Key = "Killer / VeilRange", Min = 30, Max = 800, Default = 500, Suffix = "m",
			  GetState = function() return FeatureState.VeilVipRange or 500 end },
			{ Type = "slider", Label = "Speed", Key = "Killer / VeilSpeed", Min = 60, Max = 400, Default = 280, Suffix = "",
			  GetState = function() return FeatureState.VeilVipSpeed or 280 end },
			{ Type = "slider", Label = "Drop", Key = "Killer / VeilDrop", Min = 0, Max = 10, Default = 5, Suffix = "x",
			  GetState = function() return math.floor((tonumber(FeatureState.VeilVipDrop) or 0.5) * 10 + 0.5) end },
			{ Type = "toggle", Label = "Target Box", Key = "Killer / VeilMarker", Default = true,
			  GetState = function() return FeatureState.VeilVipMarker ~= false end },
		},
	})

	-- ===== KILLER TOOLS (Anti Blind, Anti Looping, Aimlock M1/M2, Killer Perks Info) =====
	local kProtect = sectionCard(GUIRefs.LeftColumn, "KILLER PROTECT")
	addFeatureRow(kProtect, {
		Title = "Anti Blind",
		Subtitle = "Block flashlight blind (Blinded) • FREE",
		Icon = "eye",
		Key = "Killer / AntiBlind",
		Vip = false,
		SyncKey = "KillerAntiBlind",
		GetState = function() return FeatureState.KillerAntiBlind == true end,
	})
	addFeatureRow(kProtect, {
		Title = "Anti Looping",
		Subtitle = "Lock all map windows so looping is blocked • FREE",
		Icon = "lock",
		Key = "Killer / AntiLoop",
		Vip = false,
		SyncKey = "KillerAntiLoop",
		GetState = function() return FeatureState.KillerAntiLoop == true end,
	})

	addFeatureRow(kProtect, {
		Title = "Anti Stun",
		Subtitle = "Detect stun animation & keep moving • FREE",
		Icon = "shield",
		Key = "Killer / AntiStun",
		Vip = false,
		SyncKey = "KillerAntiStun",
		GetState = function() return FeatureState.KillerAntiStun == true end,
		Controls = {
			{ Type = "toggle", Label = "Pallet", Default = true, Key = "Killer / AntiStunPallet",
			  GetState = function() return FeatureState.KillerAntiStunPallet ~= false end },
			{ Type = "toggle", Label = "Auto Parry (Dagger)", Default = true, Key = "Killer / AntiStunParry",
			  GetState = function() return FeatureState.KillerAntiStunParry ~= false end },
			{ Type = "toggle", Label = "Twist of Fate", Default = true, Key = "Killer / AntiStunTof",
			  GetState = function() return FeatureState.KillerAntiStunTof ~= false end },
			{ Type = "toggle", Label = "Wall Hit (nabrak)", Default = true, Key = "Killer / AntiStunWall",
			  GetState = function() return FeatureState.KillerAntiStunWall ~= false end },
		},
	})

	addFeatureRow(kAim, {
		Title = "Aimlock M1 Killer",
		Subtitle = "Lock camera to chosen target • tap target panel • FREE",
		Icon = "crosshair",
		Key = "Killer / AimM1",
		Vip = false,
		SyncKey = "KillerAimM1",
		GetState = function() return FeatureState.KillerAimM1 == true end,
		Controls = {
			{ Type = "slider", Label = "Max Distance", Min = 20, Max = 700, Decimals = 0, Default = 120, Suffix = "m", Key = "Killer / AimM1Distance",
			  GetState = function() return FeatureState.KillerAimM1Distance or 120 end },
			{ Type = "slider", Label = "Camera Smoothness", Min = 0.01, Max = 0.5, Decimals = 2, Default = 0.25, Suffix = "", Key = "Killer / AimM1Smooth",
			  GetState = function() return FeatureState.KillerAimM1Smooth or 0.25 end },
			{ Type = "toggle", Label = "Aim Head", Default = false, Key = "Killer / AimM1Head",
			  GetState = function() return FeatureState.KillerAimM1Head == true end },
			{ Type = "toggle", Label = "Hold to Lock", Default = false, Key = "Killer / AimM1Hold",
			  GetState = function() return FeatureState.KillerAimM1Hold == true end },
			{ Type = "toggle", Label = "Target Zombie/SCP", Default = false, Key = "Killer / AimM1Zombie",
			  GetState = function() return FeatureState.KillerAimM1Zombie == true end },
		},
	})

	addFeatureRow(kAim, {
		Title = "Aimlock M2 Skill Hidden",
		Subtitle = "Auto lock nearest survivor when preparing M2 Hidden • FREE",
		Icon = "target",
		Key = "Killer / AimM2",
		Vip = false,
		SyncKey = "KillerAimM2",
		GetState = function() return FeatureState.KillerAimM2 == true end,
		Controls = {
			{ Type = "slider", Label = "Smoothness", Min = 0.05, Max = 0.5, Decimals = 2, Default = 0.35, Suffix = "", Key = "Killer / AimM2Smooth",
			  GetState = function() return FeatureState.KillerAimM2Smooth or 0.35 end },
		},
	})

	addFeatureRow(kAim, {
		Title = "Killer Perks Info",
		Subtitle = "Show killer perks panel • FREE",
		Icon = "info",
		Key = "Killer / PerksInfo",
		Vip = false,
		SyncKey = "KillerPerksInfo",
		GetState = function() return FeatureState.KillerPerksInfo == true end,
	})

	addModuleRow({ kButcherFree }, { kButcherVip })
	addModuleRow({ kVeilFree }, { kVeilVip })
	addModuleRow({ kProtect }, { kAim })
end

-- ============================================================================
-- -- MISC --
-- ============================================================================
--=====MISC FREE & REJOIN & VIP======----
local function addActionRow(parentSection, titleText, subText, iconName, onClick)
	local btn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 48),
		Text = "",
		LayoutOrder = nextOrder(parentSection),
	}, parentSection)
	corner(btn, 14)
	local bStroke = stroke(btn, Theme.Stroke, 1, 0.44)

	addIcon(btn, iconName, 14, WHITE, UDim2.fromOffset(12, 24), Vector2.new(0, 0.5))
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(34, 7),
		Size = UDim2.new(1, -92, 0, 17),
		Text = titleText,
		TextColor3 = WHITE,
		TextSize = fsz(11.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, btn)
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(34, 26),
		Size = UDim2.new(1, -92, 0, 15),
		Text = subText,
		TextColor3 = Theme.Muted,
		TextSize = fsz(9.5),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, btn)
	make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(52, 16),
		Text = "CLICK",
		TextColor3 = WHITE,
		TextSize = fsz(9),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, btn)

	addHover(btn, Theme.Control, Theme.Hover, bStroke, WHITE)
	local rowScale = make("UIScale", { Scale = 1 }, btn)
	trackConn(btn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(rowScale, { Scale = 0.985 }, 0.06) end)
		end
	end))
	trackConn(btn.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(rowScale, { Scale = 1 }, 0.16) end)
		end
	end))
	trackConn(btn.MouseButton1Click:Connect(function()
		pcall(onClick)
	end))
	return btn
end

local function buildMisc()
	local mServer = sectionCard(GUIRefs.LeftColumn, "SERVER SETTING")
	local mPerf = sectionCard(GUIRefs.RightColumn, "PERFORMANCE & COMFORT")
	local mDisplay = sectionCard(GUIRefs.LeftColumn, "DISPLAY & CURSOR")
	local mCamera = sectionCard(GUIRefs.RightColumn, "CAMERA DBD")

	addActionRow(mServer, "Fast Rejoin", "Masuk lagi ke server ini • FREE", "refresh-cw", function()
		Callbacks["Misc / Rejoin"](true)
	end)
	addActionRow(mServer, "Server Hop", "Pindah ke server lain • FREE", "shuffle", function()
		Callbacks["Misc / ServerHop"](true)
	end)
	addActionRow(mServer, "Server Low", "Pindah ke server paling sepi • FREE", "users", function()
		Callbacks["Misc / ServerLow"](true)
	end)

	addFeatureRow(mPerf, {
		Title = "FPS Booster",
		Subtitle = "Remove textures, leaves & colors • objects stay • FREE",
		Icon = "gauge",
		Key = "Misc / BoostFPS",
		Vip = false,
		SyncKey = "BoostFPS",
		GetState = function() return FeatureState.BoostFPS == true end,
	})
	addFeatureRow(mPerf, {
		Title = "Ping Booster",
		Subtitle = "Stabilize ping, less lag spike • FREE",
		Icon = "activity",
		Key = "Misc / PingBooster",
		Vip = false,
		SyncKey = "PingBooster",
		GetState = function() return FeatureState.PingBooster == true end,
	})
	addFeatureRow(mPerf, {
		Title = "Anti AFK",
		Subtitle = "Anti kick idle • FREE",
		Icon = "clock",
		Key = "Misc / AntiAFK",
		Vip = false,
		SyncKey = "AntiAFK",
		GetState = function() return FeatureState.AntiAFK == true end,
	})

	addFeatureRow(mDisplay, {
		Title = "Fullbright",
		Subtitle = "Full bright, no fog & shadows • FREE",
		Icon = "sun",
		Key = "Misc / Fullbright",
		Vip = false,
		SyncKey = "Fullbright",
		GetState = function() return FeatureState.Fullbright == true end,
	})
	addFeatureRow(mDisplay, {
		Title = "Free Cursor",
		Subtitle = "Free mouse cursor • Right Shift key • FREE",
		Icon = "mouse-pointer",
		Key = "Misc / CamDBDFreeCursor",
		Vip = false,
		SyncKey = "CamDBDFreeCursor",
		GetState = function() return FeatureState.CamDBDFreeCursor == true end,
	})

	addFeatureRow(mCamera, {
		Title = "Camera DBD",
		Subtitle = "DBD style shoulder camera • FREE",
		Icon = "camera",
		Key = "Misc / CamDBD",
		Vip = false,
		SyncKey = "CamDBD",
		GetState = function() return FeatureState.CamDBD == true end,
		Controls = {
			{ Type = "slider", Label = "Distance", Min = 4, Max = 20, Default = FeatureState.CamDBDZoom or 9, Suffix = "m", Key = "Misc / CamDBDZoom", GetState = function() return FeatureState.CamDBDZoom end },
			{ Type = "slider", Label = "Side", Min = 0, Max = 6, Default = FeatureState.CamDBDSideOffset or 2.6, Suffix = "m", Key = "Misc / CamDBDSideOffset", GetState = function() return FeatureState.CamDBDSideOffset end },
			{ Type = "slider", Label = "Height", Min = -2, Max = 4, Default = FeatureState.CamDBDHeight or 1.2, Suffix = "m", Key = "Misc / CamDBDHeight", GetState = function() return FeatureState.CamDBDHeight end },
			{ Type = "toggle", Label = "Right Side", Default = true, Key = "Misc / CamDBDSide", GetState = function() return FeatureState.CamDBDSide == 1 end },
			{ Type = "slider", Label = "Lean", Min = 0, Max = 1, Default = FeatureState.CamDBDLean or 0.35, Suffix = "", Key = "Misc / CamDBDLean", GetState = function() return FeatureState.CamDBDLean end },
			{ Type = "slider", Label = "Camera Delay", Min = 5, Max = 60, Default = FeatureState.CamDBDDelay or 20, Suffix = "", Key = "Misc / CamDBDDelay", GetState = function() return FeatureState.CamDBDDelay or 20 end },
		},
	})
	addFeatureRow(mCamera, {
		Title = "Camera DBD V2",
		Subtitle = "Free 360° camera • dist, height, pitch, FOV • FREE",
		Icon = "orbit",
		Key = "Misc / CamDBDV2",
		Vip = false,
		SyncKey = "CamDBDV2",
		GetState = function() return FeatureState.CamDBDV2 == true end,
		Controls = {
			{ Type = "slider", Label = "Distance", Min = 6, Max = 20, Default = FeatureState.CamDBDV2Distance or 13, Suffix = "m", Decimals = 0, Key = "Misc / CamDBDV2Distance", GetState = function() return FeatureState.CamDBDV2Distance end },
			{ Type = "slider", Label = "Height", Min = 0, Max = 8, Default = FeatureState.CamDBDV2Height or 4.2, Suffix = "m", Decimals = 1, Key = "Misc / CamDBDV2Height", GetState = function() return FeatureState.CamDBDV2Height end },
			{ Type = "slider", Label = "Move Smooth", Min = 0.02, Max = 0.6, Default = FeatureState.CamDBDV2RunSmooth or 0.1, Suffix = "", Decimals = 2, Key = "Misc / CamDBDV2RunSmooth", GetState = function() return FeatureState.CamDBDV2RunSmooth end },
			{ Type = "slider", Label = "Look Smooth", Min = 0.02, Max = 0.9, Default = FeatureState.CamDBDV2LookSmooth or 0.28, Suffix = "", Decimals = 2, Key = "Misc / CamDBDV2LookSmooth", GetState = function() return FeatureState.CamDBDV2LookSmooth end },
			{ Type = "slider", Label = "Sensitivity", Min = 0.1, Max = 2, Default = FeatureState.CamDBDV2Sens or 0.55, Suffix = "", Decimals = 2, Key = "Misc / CamDBDV2Sens", GetState = function() return FeatureState.CamDBDV2Sens end },
			{ Type = "slider", Label = "Min Pitch", Min = -1.2, Max = 0, Default = FeatureState.CamDBDV2PitchMin or -0.55, Suffix = "", Decimals = 2, Key = "Misc / CamDBDV2PitchMin", GetState = function() return FeatureState.CamDBDV2PitchMin end },
			{ Type = "slider", Label = "Max Pitch", Min = 0, Max = 1.2, Default = FeatureState.CamDBDV2PitchMax or 0.45, Suffix = "", Decimals = 2, Key = "Misc / CamDBDV2PitchMax", GetState = function() return FeatureState.CamDBDV2PitchMax end },
			{ Type = "slider", Label = "FOV", Min = 50, Max = 100, Default = FeatureState.CamDBDV2FOV or 70, Suffix = "", Decimals = 0, Key = "Misc / CamDBDV2FOV", GetState = function() return FeatureState.CamDBDV2FOV end },
		},
	})
	addFeatureRow(mCamera, {
		Title = "Camera Distance",
		Subtitle = "Only push camera away from player • FREE",
		Icon = "orbit",
		Key = "Misc / CamZoomOut",
		Vip = false,
		SyncKey = "CamZoomOut",
		GetState = function() return FeatureState.CamZoomOut == true end,
		Controls = {
			{ Type = "slider", Label = "Distance", Min = 10, Max = 500, Default = FeatureState.CamZoomOutDistance or 80, Suffix = "m", Decimals = 0, Key = "Misc / CamZoomOutDistance", GetState = function() return FeatureState.CamZoomOutDistance end },
		},
	})

	addModuleRow({ mServer }, { mPerf })
	addModuleRow({ mDisplay }, { mCamera })

	-- Music Player dipindah ke tab Music (full page).
end

HanxTrendingMusic.BuildHanxMusicPlayer = function(parentTarget, orderIndex)
	local host = parentTarget or GUIRefs.LeftColumn

	local musicPal = {
		Void = Color3.fromRGB(9, 5, 19),
		Deep = Color3.fromRGB(16, 9, 34),
		Panel = Color3.fromRGB(23, 13, 46),
		PanelHi = Color3.fromRGB(42, 25, 78),
		Card = Color3.fromRGB(31, 19, 60),
		CardHi = Color3.fromRGB(58, 37, 104),
		Violet = Color3.fromRGB(168, 132, 255),
		VioletDeep = Color3.fromRGB(112, 80, 202),
		Pink = Color3.fromRGB(234, 128, 222),
		Lilac = Color3.fromRGB(226, 212, 255),
		Text = Color3.fromRGB(246, 242, 255),
		Soft = Color3.fromRGB(214, 206, 238),
		Dim = Color3.fromRGB(162, 150, 196),
		Faint = Color3.fromRGB(104, 90, 142),
		Gold = Color3.fromRGB(228, 198, 148),
		BarOff = Color3.fromRGB(66, 48, 106),
	}

	local refreshers = {}
	local function trText(base)
		local out = base
		pcall(function()
			local fn = SharedEnv.HanxLangTranslate
			if type(fn) == "function" then out = fn(base) end
		end)
		return out
	end
	local function setMusicLabel(lbl, base)
		local txt = trText(base)
		if lbl.Text ~= txt then lbl.Text = txt end
		pcall(function()
			lbl:SetAttribute("HanxBase", base)
			lbl:SetAttribute("HanxShown", txt)
		end)
	end

	-- ===== ROOT =====
	local app = make("ScrollingFrame", {
		Name = "HanxMusicApp",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = musicPal.Violet,
		ScrollBarImageTransparency = 0.3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		ClipsDescendants = true,
		LayoutOrder = orderIndex or 1,
	}, host)

	local canvas = make("Frame", {
		Name = "Canvas",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
	}, app)

	local bgCard = make("Frame", {
		Name = "Backdrop",
		BackgroundColor3 = musicPal.Deep,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
	}, canvas)
	corner(bgCard, 18)
	local bgGrad = luxFill(bgCard, Color3.fromRGB(28, 15, 58), musicPal.Void, 128)
	local bgStroke = stroke(bgCard, musicPal.Violet, 1, 0.6)

	-- ===== AURORA (animated ambient light, ringan tanpa blur) =====
	local aurora = {}
	local function mkAurora(col, sizePx, alpha, bx, by, ax, ay, sp)
		local f = make("Frame", {
			Name = "Aurora",
			BackgroundColor3 = col,
			BackgroundTransparency = alpha,
			BorderSizePixel = 0,
			Position = UDim2.new(bx, 0, by, 0),
			Size = UDim2.fromOffset(sizePx, sizePx),
			ZIndex = 1,
		}, bgCard)
		corner(f, 999)
		make("UIGradient", {
			Rotation = 40,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.55, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, f)
		table.insert(aurora, { frame = f, bx = bx, by = by, ax = ax, ay = ay, sp = sp })
	end
	mkAurora(Color3.fromRGB(124, 70, 255), 260, 0.80, 0.02, 0.05, 0.10, 0.08, { 0.31, 0.24, 0.0, 0.6, 6 })
	mkAurora(Color3.fromRGB(226, 90, 200), 210, 0.86, 0.62, 0.42, 0.12, 0.12, { 0.23, 0.30, 1.7, 0.2, -5 })
	mkAurora(Color3.fromRGB(70, 110, 255), 230, 0.87, 0.40, 0.10, 0.16, 0.10, { 0.19, 0.21, 0.9, 2.2, 4 })

	-- ===== NOW PLAYING PANEL =====
	local nowCard = make("Frame", {
		Name = "NowPlaying",
		BackgroundColor3 = musicPal.Panel,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		ZIndex = 2,
		ClipsDescendants = false,
	}, bgCard)
	corner(nowCard, 16)
	luxFill(nowCard, musicPal.PanelHi, musicPal.Deep, 145)
	local nowStroke = stroke(nowCard, musicPal.Violet, 1.2, 0.62)

	local statusPill = make("Frame", {
		Name = "StatusPill",
		BackgroundColor3 = musicPal.Deep,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(100, 18),
	}, nowCard)
	corner(statusPill, 99)
	stroke(statusPill, musicPal.Violet, 1, 0.6)
	local statusDot = make("Frame", {
		BackgroundColor3 = musicPal.Violet,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 9, 0.5, 0),
		Size = UDim2.fromOffset(5, 5),
	}, statusPill)
	corner(statusDot, 99)
	local statusLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.new(1, -22, 1, 0),
		Text = "Off",
		TextColor3 = musicPal.Lilac,
		TextSize = fsz(7.6),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, statusPill)

	local idBadge = make("Frame", {
		Name = "AssetBadge",
		BackgroundColor3 = musicPal.Gold,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(66, 18),
	}, nowCard)
	corner(idBadge, 99)
	stroke(idBadge, musicPal.Gold, 1, 0.55)
	addIcon(idBadge, "sparkles", 9, musicPal.Gold, UDim2.fromOffset(6, 4))
	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(17, 0),
		Size = UDim2.new(1, -19, 1, 0),
		Text = "ASSET ID",
		TextColor3 = musicPal.Gold,
		TextSize = fsz(7.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, idBadge)

	-- Artwork piringan hitam (berputar saat lagu diputar)
	local artGlow = make("Frame", {
		BackgroundColor3 = musicPal.VioletDeep,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
	}, nowCard)
	corner(artGlow, 999)
	local artSpin = make("Frame", {
		Name = "Artwork",
		BackgroundColor3 = musicPal.Deep,
		BorderSizePixel = 0,
	}, nowCard)
	corner(artSpin, 999)
	luxFill(artSpin, Color3.fromRGB(44, 26, 86), Color3.fromRGB(12, 7, 26), 60)
	stroke(artSpin, musicPal.Violet, 1.5, 0.35)
	for i = 1, 3 do
		local inset = 0.10 + i * 0.09
		local ring = make("Frame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1 - inset * 2, 1 - inset * 2),
		}, artSpin)
		corner(ring, 999)
		stroke(ring, Color3.fromRGB(196, 176, 255), 1, 0.82)
	end
	local artLabel = make("Frame", {
		BackgroundColor3 = musicPal.Violet,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.52, 0.52),
		ZIndex = 2,
		ClipsDescendants = true,
	}, artSpin)
	corner(artLabel, 999)
	luxFill(artLabel, Color3.fromRGB(208, 178, 255), Color3.fromRGB(112, 74, 214), 40)
	stroke(artLabel, musicPal.Lilac, 1, 0.45)
	make("ImageLabel", {
		Name = "HanxLogo",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -4, 1, -4),
		Image = HANX_ASSETS.logo_id,
		ImageColor3 = Color3.new(1, 1, 1),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 3,
	}, artLabel)
	local artDot = make("Frame", {
		BackgroundColor3 = musicPal.Lilac,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(3, 3),
		ZIndex = 3,
	}, artSpin)
	corner(artDot, 99)
	local artScale = make("UIScale", { Scale = 1 }, artSpin)

	-- Judul & artis
	local titleLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = "Music",
		TextColor3 = musicPal.Text,
		TextSize = fsz(13.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(12, 150),
		Size = UDim2.new(1, -24, 0, 20),
	}, nowCard)
	local artistLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = "HANX MUSIC",
		TextColor3 = musicPal.Violet,
		TextSize = fsz(8.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(12, 170),
		Size = UDim2.new(1, -24, 0, 12),
	}, nowCard)

	-- Waveform / equalizer
	local WAVE_N = 30
	local waveBox = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 188),
		Size = UDim2.new(1, -28, 0, 24),
	}, nowCard)
	local waveBars = {}
	for i = 1, WAVE_N do
		local b = make("Frame", {
			BackgroundColor3 = musicPal.BarOff,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new((i - 1) / WAVE_N, 1, 0.5, 0),
			Size = UDim2.new(1 / WAVE_N, -2.5, 0, 5),
		}, waveBox)
		corner(b, 99)
		waveBars[i] = b
	end

	-- Progress bar (bisa diklik / digeser)
	local seekHit = make("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		Position = UDim2.fromOffset(14, 218),
		Size = UDim2.new(1, -28, 0, 14),
	}, nowCard)
	local progressTrack = make("Frame", {
		BackgroundColor3 = musicPal.Card,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 3),
	}, seekHit)
	corner(progressTrack, 99)
	local progressFill = make("Frame", {
		BackgroundColor3 = musicPal.Violet,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
	}, progressTrack)
	corner(progressFill, 99)
	luxFill(progressFill, musicPal.Lilac, musicPal.Violet, 0)
	local progressKnob = make("Frame", {
		BackgroundColor3 = musicPal.Lilac,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(11, 11),
		Visible = false,
	}, progressTrack)
	corner(progressKnob, 99)
	stroke(progressKnob, musicPal.Violet, 1, 0.15)
	local seekKnobScale = make("UIScale", { Scale = 1 }, progressKnob)
	local curTimeLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 234),
		Size = UDim2.fromOffset(64, 12),
		Text = "0:00",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, nowCard)
	local durTimeLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 234),
		Size = UDim2.fromOffset(64, 12),
		Text = "--:--",
		TextColor3 = musicPal.Dim,
		TextSize = fsz(8),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, nowCard)

	-- Kontrol utama
	local playGlow = make("Frame", {
		BackgroundColor3 = musicPal.Violet,
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(58, 58),
	}, nowCard)
	corner(playGlow, 99)
	local loadingRing = make("Frame", {
		Name = "MusicLoadingRing",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(48, 48),
		Visible = false,
	}, nowCard)
	corner(loadingRing, 999)
	local loadingStroke = stroke(loadingRing, musicPal.Lilac, 2, 0.35)
	local function mkCtrl(iconName, sizePx, primary)
		local b = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = primary and musicPal.Violet or musicPal.Card,
			BackgroundTransparency = primary and 0 or 0.08,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(sizePx, sizePx),
			Text = "",
		}, nowCard)
		corner(b, 99)
		local st = stroke(b, musicPal.Violet, primary and 1.4 or 1, primary and 0.1 or 0.55)
		local ic = addIcon(b, iconName, math.floor(sizePx * 0.44), primary and musicPal.Deep or musicPal.Lilac, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local sc = make("UIScale", { Scale = 1 }, b)
		return b, ic, st, sc
	end
	local prevBtn, prevIcon, prevStroke, prevScale = mkCtrl("skip-back", 32, false)
	local playBtn, playIcon, playStroke, playScale = mkCtrl("play", 42, true)
	local nextBtn, nextIcon, nextStroke, nextScale = mkCtrl("skip-forward", 32, false)
	luxFill(playBtn, Color3.fromRGB(205, 184, 255), musicPal.VioletDeep, 35)
	local function ctrlFx(btn, scaleObj, st, isPrimary)
		local baseBg = isPrimary and musicPal.Violet or musicPal.Card
		trackConn(btn.MouseEnter:Connect(function()
			tween(btn, { BackgroundColor3 = isPrimary and musicPal.Lilac or musicPal.CardHi }, 0.12)
			tween(scaleObj, { Scale = 1.07 }, 0.12)
			if st then tween(st, { Transparency = 0.15 }, 0.12) end
		end))
		trackConn(btn.MouseLeave:Connect(function()
			tween(btn, { BackgroundColor3 = baseBg }, 0.16)
			tween(scaleObj, { Scale = 1 }, 0.18)
			if st then tween(st, { Transparency = isPrimary and 0.1 or 0.55 }, 0.16) end
		end))
		trackConn(btn.MouseButton1Down:Connect(function() tween(scaleObj, { Scale = 0.9 }, 0.06) end))
		trackConn(btn.MouseButton1Up:Connect(function() tween(scaleObj, { Scale = 1.05 }, 0.14) end))
	end
	ctrlFx(prevBtn, prevScale, prevStroke, false)
	ctrlFx(playBtn, playScale, playStroke, true)
	ctrlFx(nextBtn, nextScale, nextStroke, false)
	trackConn(prevBtn.MouseButton1Click:Connect(function()
		invokeCallback("Misc / MusicPrev", true)
		if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
	end))
	trackConn(playBtn.MouseButton1Click:Connect(function()
		invokeCallback("Misc / MusicToggle", true)
		if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
	end))
	trackConn(nextBtn.MouseButton1Click:Connect(function()
		invokeCallback("Misc / MusicNext", true)
		if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
	end))

	-- Volume
	local volIcon = addIcon(nowCard, "volume-2", 13, musicPal.Dim, UDim2.new(0, 14, 0, 300), Vector2.new(0, 0.5))
	local volBar = make("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 38, 0, 300),
		Size = UDim2.new(1, -90, 0, 18),
	}, nowCard)
	local volTrack = make("Frame", {
		BackgroundColor3 = musicPal.Card,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 5),
	}, volBar)
	corner(volTrack, 99)
	local volFill = make("Frame", {
		BackgroundColor3 = musicPal.Violet,
		BorderSizePixel = 0,
		Size = UDim2.new(0.6, 0, 1, 0),
	}, volTrack)
	corner(volFill, 99)
	luxFill(volFill, musicPal.Lilac, musicPal.Violet, 0)
	local volKnob = make("Frame", {
		BackgroundColor3 = musicPal.Lilac,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.6, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
	}, volTrack)
	corner(volKnob, 99)
	stroke(volKnob, musicPal.Violet, 1, 0.1)
	local volKnobScale = make("UIScale", { Scale = 1 }, volKnob)
	local volVal = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0, 300),
		Size = UDim2.fromOffset(36, 16),
		Text = "60%",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, nowCard)

	-- ===== STATE =====
	local rowH, rowGap = 40, 5
	local pageSize = 5
	local listPage = 1
	local lastShownIdx = -1
	local trackSig = ""
	local filterText = ""
	local layoutCompact = false
	local waveBoxMax = 24
	local musicChips = {}
	local titleBasePos = UDim2.fromOffset(12, 150)
	local artistBasePos = UDim2.fromOffset(12, 170)

	-- ===== PLAYLIST PANEL =====
	local playCard = make("Frame", {
		Name = "PlaylistPanel",
		BackgroundColor3 = musicPal.Panel,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, bgCard)
	corner(playCard, 16)
	luxFill(playCard, musicPal.PanelHi, musicPal.Deep, 145)
	local playStroke = stroke(playCard, musicPal.Violet, 1.1, 0.66)

	local plTitle = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -110, 0, 15),
		Text = "PLAYLIST",
		TextColor3 = musicPal.Lilac,
		TextSize = fsz(11),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, playCard)
	local plCount = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -48, 0, 12),
		Size = UDim2.fromOffset(150, 12),
		Text = "",
		TextColor3 = musicPal.Dim,
		TextSize = fsz(7.8),
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, playCard)

	local addToggle = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = musicPal.Card,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0, 18),
		Size = UDim2.fromOffset(26, 22),
		Text = "",
	}, playCard)
	corner(addToggle, 8)
	local addToggleStroke = stroke(addToggle, musicPal.Violet, 1, 0.45)
	local addToggleIcon = addIcon(addToggle, "plus", 12, musicPal.Lilac, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local addToggleScale = make("UIScale", { Scale = 1 }, addToggle)
	trackConn(addToggle.MouseEnter:Connect(function()
		tween(addToggle, { BackgroundColor3 = musicPal.CardHi }, 0.12)
		tween(addToggleStroke, { Transparency = 0.15 }, 0.12)
	end))
	trackConn(addToggle.MouseLeave:Connect(function()
		tween(addToggle, { BackgroundColor3 = musicPal.Card }, 0.16)
		tween(addToggleStroke, { Transparency = 0.45 }, 0.16)
		tween(addToggleScale, { Scale = 1 }, 0.14)
	end))
	trackConn(addToggle.MouseButton1Down:Connect(function() tween(addToggleScale, { Scale = 0.9 }, 0.06) end))
	trackConn(addToggle.MouseButton1Up:Connect(function() tween(addToggleScale, { Scale = 1.05 }, 0.14) end))

	local searchWrap = make("Frame", {
		Name = "MusicSearch",
		BackgroundColor3 = musicPal.Void,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 32),
		Size = UDim2.new(1, -24, 0, 26),
	}, playCard)
	corner(searchWrap, 10)
	local searchStroke = stroke(searchWrap, musicPal.CardHi, 1, 0.25)
	addIcon(searchWrap, "search", 12, musicPal.Dim, UDim2.new(0, 9, 0.5, 0), Vector2.new(0, 0.5))
	local searchBox = make("TextBox", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		PlaceholderText = "Search song or genre...",
		PlaceholderColor3 = musicPal.Faint,
		Text = "",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8.6),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.new(0, 25, 0, 0),
		Size = UDim2.new(1, -48, 1, 0),
	}, searchWrap)
	local searchClear = make("TextButton", {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		Visible = false,
	}, searchWrap)
	local searchClearIcon = addIcon(searchClear, "x", 10, musicPal.Dim, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

	local listFrame = make("ScrollingFrame", {
		Name = "MusicTracks",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 88),
		Size = UDim2.new(1, -24, 0, 100),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = musicPal.Violet,
		ScrollBarImageTransparency = 0.25,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Always,
		ClipsDescendants = true,
	}, playCard)

	local footer = make("Frame", {
		Name = "PlaylistFooter",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 300),
		Size = UDim2.new(1, 0, 0, 30),
	}, playCard)

	local function mkHeadBtn(iconName)
		local b = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = musicPal.Card,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(24, 22),
			Text = "",
		}, footer)
		corner(b, 8)
		local st = stroke(b, musicPal.CardHi, 1, 0.45)
		local ic = addIcon(b, iconName, 11, musicPal.Soft, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local sc = make("UIScale", { Scale = 1 }, b)
		b.MouseEnter:Connect(function()
			tween(b, { BackgroundColor3 = musicPal.CardHi }, 0.12)
			tween(st, { Transparency = 0.15 }, 0.12)
		end)
		b.MouseLeave:Connect(function()
			tween(b, { BackgroundColor3 = musicPal.Card }, 0.16)
			tween(st, { Transparency = 0.45 }, 0.16)
			tween(sc, { Scale = 1 }, 0.14)
		end)
		b.MouseButton1Down:Connect(function() tween(sc, { Scale = 0.9 }, 0.06) end)
		b.MouseButton1Up:Connect(function() tween(sc, { Scale = 1.05 }, 0.14) end)
		return b, ic, st
	end
	local prevPageBtn, prevPageIcon, prevPageStroke = mkHeadBtn("chevron-left")
	prevPageBtn.Position = UDim2.new(0, 12, 0.5, 0)
	local pageLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 42, 0.5, 0),
		Size = UDim2.fromOffset(54, 16),
		Text = "1 / 1",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, footer)
	local nextPageBtn, nextPageIcon, nextPageStroke = mkHeadBtn("chevron-right")
	nextPageBtn.Position = UDim2.new(0, 102, 0.5, 0)

	-- Toggle Auto Play / Auto Replay / Auto Next (kanan footer)
	local function mkChip(order, labelText, iconName, key, getState)
		local chip = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = musicPal.Card,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Position = UDim2.new((order - 1) / 3, order == 1 and 12 or (order == 2 and 4 or -4), 0, 64),
			Size = UDim2.new(1 / 3, -8, 0, 24),
			Text = "",
		}, playCard)
		corner(chip, 8)
		local cStroke = stroke(chip, musicPal.CardHi, 1, 0.45)
		local ic = addIcon(chip, iconName, 10, musicPal.Dim, UDim2.new(0, 10, 0.5, 0), Vector2.new(0, 0.5))
		local lbl = make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 25, 0.5, 0),
			Size = UDim2.new(1, -29, 0, 12),
			Text = labelText,
			TextColor3 = musicPal.Dim,
			TextSize = fsz(7.6),
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, chip)
		lbl:SetAttribute("HanxBase", labelText)
		lbl:SetAttribute("HanxShown", labelText)
		local chipScale = make("UIScale", { Scale = 1 }, chip)
		table.insert(musicChips, { chip = chip, lbl = lbl, ic = ic, base = labelText })
		local st = (getState() == true)
		local function draw()
			chip.BackgroundColor3 = st and Color3.fromRGB(82, 54, 152) or musicPal.Card
			chip.BackgroundTransparency = st and 0.02 or 0.1
			cStroke.Color = st and musicPal.Violet or musicPal.CardHi
			cStroke.Transparency = st and 0.15 or 0.45
			if ic then pcall(function() setIconGlyph(ic, iconName, 10, st and musicPal.Lilac or musicPal.Dim) end) end
			lbl.TextColor3 = st and musicPal.Lilac or musicPal.Dim
		end
		draw()
		trackConn(chip.MouseButton1Click:Connect(function()
			st = not st
			draw()
			invokeCallback(key, st)
		end))
		trackConn(chip.MouseButton1Down:Connect(function() tween(chipScale, { Scale = 0.94 }, 0.06) end))
		trackConn(chip.MouseButton1Up:Connect(function() tween(chipScale, { Scale = 1.03 }, 0.14) end))
		trackConn(chip.MouseEnter:Connect(function()
			if not st then
				chip.BackgroundColor3 = musicPal.CardHi
				cStroke.Transparency = 0.2
			end
		end))
		trackConn(chip.MouseLeave:Connect(function()
			tween(chipScale, { Scale = 1 }, 0.14)
			draw()
		end))
		table.insert(refreshers, function()
			local now = (getState() == true)
			if now ~= st then
				st = now
				draw()
			end
		end)
	end
	mkChip(1, "Auto Play", "play-circle", "Misc / MusicAutoPlay", function() return FeatureState.MusicAutoPlay == true end)
	mkChip(2, "Auto Replay", "repeat", "Misc / MusicAutoReplay", function() return FeatureState.MusicAutoReplay == true end)
	mkChip(3, "Auto Next", "skip-forward", "Misc / MusicAutoNext", function() return FeatureState.MusicAutoNext == true end)

	-- Sheet tambah ID lagu (asset ID Roblox)
	local addSheet = make("Frame", {
		Name = "MusicAddSheet",
		BackgroundColor3 = musicPal.Deep,
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 46),
		Visible = false,
		ZIndex = 20,
	}, playCard)
	corner(addSheet, 12)
	stroke(addSheet, musicPal.Violet, 1, 0.35)
	local idBox = make("TextBox", {
		BackgroundColor3 = musicPal.Void,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		PlaceholderText = "Song ID (numbers)",
		PlaceholderColor3 = musicPal.Faint,
		Text = "",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8.4),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.new(0.55, -45, 0, 30),
		ClipsDescendants = true,
		ZIndex = 21,
	}, addSheet)
	corner(idBox, 9)
	stroke(idBox, musicPal.CardHi, 1, 0.2)
	local nameBox = make("TextBox", {
		BackgroundColor3 = musicPal.Void,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		PlaceholderText = "Name (optional)",
		PlaceholderColor3 = musicPal.Faint,
		Text = "",
		TextColor3 = musicPal.Soft,
		TextSize = fsz(8.4),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.55, -40, 0.5, 0),
		Size = UDim2.new(0.45, -45, 0, 30),
		ClipsDescendants = true,
		ZIndex = 21,
	}, addSheet)
	corner(nameBox, 9)
	stroke(nameBox, musicPal.CardHi, 1, 0.2)
	local addBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = musicPal.Violet,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -38, 0.5, 0),
		Size = UDim2.fromOffset(28, 30),
		Text = "",
		ZIndex = 21,
	}, addSheet)
	corner(addBtn, 9)
	stroke(addBtn, musicPal.Lilac, 1, 0.4)
	addIcon(addBtn, "plus", 13, musicPal.Deep, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local addBtnScale = make("UIScale", { Scale = 1 }, addBtn)
	trackConn(addBtn.MouseButton1Down:Connect(function() tween(addBtnScale, { Scale = 0.88 }, 0.06) end))
	trackConn(addBtn.MouseButton1Up:Connect(function() tween(addBtnScale, { Scale = 1.06 }, 0.14, Enum.EasingStyle.Back) end))
	trackConn(addBtn.MouseLeave:Connect(function() tween(addBtnScale, { Scale = 1 }, 0.14) end))
	local addClose = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = musicPal.Card,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -5, 0.5, 0),
		Size = UDim2.fromOffset(28, 30),
		Text = "",
		ZIndex = 21,
	}, addSheet)
	corner(addClose, 9)
	stroke(addClose, musicPal.CardHi, 1, 0.3)
	addIcon(addClose, "x", 12, musicPal.Dim, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local addOpen = false
	local function setAddOpen(open)
		addOpen = open == true
		if addOpen then
			addSheet.Visible = true
			addSheet.Position = UDim2.new(0, 8, 1, -2)
			addSheet.BackgroundTransparency = 0.4
			tween(addSheet, { Position = UDim2.new(0, 8, 1, -8), BackgroundTransparency = 0.03 }, 0.22)
		else
			addSheet.Visible = false
		end
		pcall(function() setIconGlyph(addToggleIcon, addOpen and "x" or "plus", 12, addOpen and musicPal.Gold or musicPal.Lilac) end)
	end
	trackConn(addToggle.MouseButton1Click:Connect(function()
		setAddOpen(not addOpen)
	end))
	trackConn(addClose.MouseButton1Click:Connect(function()
		setAddOpen(false)
	end))
	trackConn(listFrame.InputBegan:Connect(function(inp)
		if addOpen and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			setAddOpen(false)
		end
	end))
	local function normalizeMusicId(raw)
		local s = string.gsub(safeToString(raw, ""), "%s+", "")
		if s == "" then return nil end
		local digits = string.match(s, "id=(%d+)") or string.match(s, "(%d+)")
		if not digits or #digits < 6 then return nil end
		return "rbxassetid://" .. digits
	end
	trackConn(addBtn.MouseButton1Click:Connect(function()
		local id = normalizeMusicId(idBox.Text)
		if not id then
			idBox.PlaceholderText = trText("Wrong ID. Enter song ID numbers only.")
			return
		end
		local nm = string.match(safeToString(nameBox.Text, ""), "^%s*(.-)%s*$") or ""
		local list = {}
		for _, t in ipairs(FeatureState.MusicCustom or {}) do
			list[#list + 1] = { Name = t.Name, Id = t.Id }
		end
		if nm == "" then nm = "Lagu " .. tostring(#list + 1) end
		list[#list + 1] = { Name = string.sub(nm, 1, 40), Id = id }
		invokeCallback("Misc / MusicCustom", list)
		idBox.Text = ""
		nameBox.Text = ""
		idBox.PlaceholderText = trText("Song added. Paste another ID if you want.")
		if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
	end))

	-- ===== PLAYLIST ROWS =====
	local trackBtns, rowConns = {}, {}
	local seqIdle = ColorSequence.new({ ColorSequenceKeypoint.new(0, musicPal.CardHi), ColorSequenceKeypoint.new(1, musicPal.Card) })
	local seqHover = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(76, 50, 134)), ColorSequenceKeypoint.new(1, musicPal.CardHi) })
	local seqActive = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(102, 68, 182)), ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 30, 98)) })
	local function trackRowConn(c)
		if c then table.insert(rowConns, c) end
		return c
	end
	local function clearRowConns()
		for _, c in ipairs(rowConns) do pcall(function() c:Disconnect() end) end
		table.clear(rowConns)
	end
	local function rebuildRows(disp)
		clearRowConns()
		for _, ch in ipairs(listFrame:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		table.clear(trackBtns)
		if #disp == 0 then
			listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
			local emptyBase = "No songs yet. Tap + to add an ID."
			if filterText ~= "" then emptyBase = "No songs match your search." end
			local emptyTxt = trText(emptyBase)
			local eLbl = make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(8, 8),
				Size = UDim2.new(1, -16, 0, 44),
				Text = emptyTxt,
				TextColor3 = musicPal.Dim,
				TextSize = fsz(9),
				Font = Enum.Font.Gotham,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Center,
			}, listFrame)
			eLbl:SetAttribute("HanxBase", emptyBase)
			eLbl:SetAttribute("HanxShown", emptyTxt)
			return
		end
		for i, tr in ipairs(disp) do
			local refIdx = tr.Ref or i
			local grp = tostring(tr.Group or "DJ")
			local isCustom = tr.CustomIndex ~= nil
			local comp = layoutCompact == true
			local rightPad = isCustom and (comp and 42 or 30) or (comp and 8 or 8)
			local by = (i - 1) * (rowH + rowGap)
			local b = make("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = musicPal.Card,
				BackgroundTransparency = 0.45,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(12, by),
				Size = UDim2.new(1, 0, 0, rowH),
				Text = "",
			}, listFrame)
			corner(b, 11)
			local bGrad = luxFill(b, musicPal.CardHi, musicPal.Card, 120)
			local bStroke = stroke(b, musicPal.CardHi, 1, 0.45)
			local activeBar = make("Frame", {
				BackgroundColor3 = musicPal.Violet,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 0, 0.5, 0),
				Size = UDim2.fromOffset(3, rowH - 22),
				Visible = false,
			}, b)
			corner(activeBar, 99)
			local tilePx = comp and 42 or 30
			local tile = make("Frame", {
				BackgroundColor3 = musicPal.VioletDeep,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(comp and 12 or 10, math.floor((rowH - tilePx) / 2)),
				Size = UDim2.fromOffset(tilePx, tilePx),
			}, b)
			corner(tile, comp and 12 or 9)
			luxFill(tile, Color3.fromRGB(112, 78, 206), Color3.fromRGB(34, 19, 66), 130)
			stroke(tile, musicPal.Violet, 1, 0.55)
			addIcon(tile, "music", comp and 19 or 14, musicPal.Lilac, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			local tx = comp and 64 or 48
			local textW = -(tx + (comp and 108 or 96) + rightPad)
			local rowTitleY = comp and 10 or (math.floor(rowH / 2) - 14)
			local rowTitleH = comp and 20 or 16
			local rowSubY = comp and 34 or (math.floor(rowH / 2) + 2)
			local rowSubH = comp and 15 or 12
			local rowTitle = make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(tx, rowTitleY),
				Size = UDim2.new(1, textW, 0, rowTitleH),
				Text = tostring(tr.Name),
				TextColor3 = musicPal.Soft,
				TextSize = fsz(comp and 12.4 or 9.2),
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, b)
			local rowSub = make("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(tx, rowSubY),
				Size = UDim2.new(1, textW, 0, rowSubH),
				Text = grp,
				TextColor3 = musicPal.Dim,
				TextSize = fsz(comp and 9.8 or 7.4),
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, b)
			local eq = make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(rightPad + 20), 0.5, 0),
				Size = UDim2.fromOffset(comp and 24 or 16, comp and 20 or 14),
				Visible = false,
			}, b)
			local eqBars = {}
			for j = 1, 3 do
				eqBars[j] = make("Frame", {
					BackgroundColor3 = musicPal.Lilac,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new((j - 1) / 3, 0, 0.5, 0),
					Size = UDim2.fromOffset(comp and 4 or 3, 5),
				}, eq)
				corner(eqBars[j], 99)
			end
			local tag = make("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -(rightPad + (comp and 46 or 40)), 0.5, 0),
				Size = UDim2.fromOffset(comp and 60 or 50, comp and 14 or 12),
				Text = "",
				TextColor3 = musicPal.Lilac,
				TextSize = fsz(comp and 8.6 or 7),
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, b)
			local rowScale = make("UIScale", { Scale = 1 }, b)
			local row = {
				btn = b, grad = bGrad, strokeObj = bStroke, title = rowTitle, sub = rowSub,
				eq = eq, eqBars = eqBars, tag = tag, activeBar = activeBar, ref = refIdx,
				isActive = false, isCustom = isCustom, scale = rowScale,
			}
			trackBtns[i] = row
			b.Position = UDim2.fromOffset(22, by)
			b.BackgroundTransparency = 0.75
			rowScale.Scale = 0.96
			task.delay((i - 1) * 0.05, function()
				if b and b.Parent then
					tween(b, { Position = UDim2.fromOffset(0, by), BackgroundTransparency = comp and 0.45 or 0 }, 0.32, Enum.EasingStyle.Quint)
					tween(rowScale, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
				end
			end)
			trackRowConn(b.MouseButton1Click:Connect(function()
				invokeCallback("Misc / MusicTrack", refIdx)
				if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
			end))
			trackRowConn(b.MouseEnter:Connect(function()
				if not row.isActive then
					row.grad.Color = seqHover
					bStroke.Color = musicPal.Violet
					bStroke.Transparency = 0.25
				end
				tween(rowScale, { Scale = 1.015 }, 0.14)
			end))
			trackRowConn(b.MouseLeave:Connect(function()
				if not row.isActive then
					row.grad.Color = seqIdle
					bStroke.Color = musicPal.CardHi
					bStroke.Transparency = 0.45
				end
				tween(rowScale, { Scale = 1 }, 0.16)
			end))
			trackRowConn(b.MouseButton1Down:Connect(function() tween(rowScale, { Scale = 0.975 }, 0.06) end))
			trackRowConn(b.MouseButton1Up:Connect(function() tween(rowScale, { Scale = 1.01 }, 0.15) end))
			if isCustom then
				local del = make("TextButton", {
					AutoButtonColor = false,
					BackgroundTransparency = 1,
					Text = "",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, comp and -4 or -2, 0.5, 0),
					Size = UDim2.fromOffset(comp and 36 or 24, comp and 36 or 24),
				}, b)
				addIcon(del, "x", comp and 15 or 11, musicPal.Dim, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
				local cidx = tr.CustomIndex
				trackRowConn(del.MouseButton1Click:Connect(function()
					local nl = {}
					local src = FeatureState.MusicCustom or {}
					for j, t in ipairs(src) do
						if j ~= cidx then nl[#nl + 1] = { Name = t.Name, Id = t.Id } end
					end
					invokeCallback("Misc / MusicCustom", nl)
					if type(SharedEnv.HanxMusicRefresh) == "function" then pcall(SharedEnv.HanxMusicRefresh) end
				end))
			end
		end
		listFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(0, #disp) * (rowH + rowGap) + 8)
		if not layoutCompact then
			listFrame.CanvasPosition = Vector2.new(0, 0)
		end
	end

	-- ===== VOLUME + SEEK =====
	local volDragging = false
	local function volFromX(x)
		local a = safeClamp((x - volBar.AbsolutePosition.X) / math.max(1, volBar.AbsoluteSize.X), 0, 1)
		local v = math.floor(a * 100 + 0.5)
		volFill.Size = UDim2.new(v / 100, 0, 1, 0)
		volKnob.Position = UDim2.new(v / 100, 0, 0.5, 0)
		volVal.Text = tostring(v) .. "%"
		invokeCallback("Misc / MusicVolume", v)
	end
	trackConn(volBar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			volDragging = true
			tween(volKnobScale, { Scale = 1.5 }, 0.1, Enum.EasingStyle.Back)
			volFromX(inp.Position.X)
		end
	end))

	trackConn(searchBox.Focused:Connect(function()
		tween(searchStroke, { Transparency = 0.05, Color = musicPal.Violet }, 0.18)
	tween(searchWrap, { BackgroundTransparency = 0 }, 0.18)
	end))
	trackConn(searchBox.FocusLost:Connect(function()
		tween(searchStroke, { Transparency = 0.25, Color = musicPal.CardHi }, 0.22)
	tween(searchWrap, { BackgroundTransparency = 0.15 }, 0.22)
	end))
	trackConn(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local raw = safeToString(searchBox.Text, "")
		filterText = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
		searchClear.Visible = (raw ~= "")
		listPage = 1
		pcall(function() if type(SharedEnv.HanxMusicRefresh) == "function" then SharedEnv.HanxMusicRefresh() end end)
	end))
	trackConn(searchClear.MouseButton1Click:Connect(function()
		searchBox.Text = ""
	end))
	trackConn(prevPageBtn.MouseButton1Click:Connect(function()
		if listPage > 1 then
			listPage = listPage - 1
			pcall(function() if type(SharedEnv.HanxMusicRefresh) == "function" then SharedEnv.HanxMusicRefresh() end end)
		end
	end))
	trackConn(nextPageBtn.MouseButton1Click:Connect(function()
		local total = #hanxMusicList()
		local pageCount = math.max(1, math.ceil(total / math.max(1, pageSize)))
		if listPage < pageCount then
			listPage = listPage + 1
			pcall(function() if type(SharedEnv.HanxMusicRefresh) == "function" then SharedEnv.HanxMusicRefresh() end end)
		end
	end))

	local fallbackPos = 0
	local seekDragging = false
	local function fmtMusicTime(sec)
		sec = math.max(0, math.floor((tonumber(sec) or 0) + 0.5))
		return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
	end
	local function soundLen(snd)
		if not snd then return 0 end
		local len = 0
		pcall(function() len = tonumber(snd.Length) or 0 end)
		if len <= 0 then pcall(function() len = tonumber(snd.TimeLength) or 0 end) end
		return len or 0
	end
	local function drawWave(ratio, playing, phase, energy)
		ratio = safeClamp(tonumber(ratio) or 0, 0, 1)
		local n = #waveBars
		local e = safeClamp(tonumber(energy) or 0, 0, 1)
		for i = 1, n do
			local b = waveBars[i]
			local hh
			if playing then
				local wave = math.abs(math.sin(i * 0.62 + phase * 2.8)) * 0.55 + math.abs(math.sin(i * 1.31 - phase * 2.1 + 1.1)) * 0.45
				hh = 0.18 + (0.34 + 0.66 * math.max(e, 0.22)) * wave
			else
				hh = 0.10 + 0.08 * (0.5 + 0.5 * math.sin(i * 0.8))
			end
			local maxPx = (waveBoxMax and waveBoxMax >= 28) and 30 or 22
			local px = safeClamp(math.floor(hh * maxPx + 0.5), 2, maxPx)
			b.Size = UDim2.new(1 / n, -2.5, 0, px)
			if (i - 0.5) / n <= ratio then
				b.BackgroundColor3 = musicPal.Violet
				b.BackgroundTransparency = 0
			else
				b.BackgroundColor3 = musicPal.BarOff
				b.BackgroundTransparency = 0.3
			end
		end
		progressFill.Size = UDim2.new(ratio, 0, 1, 0)
		progressKnob.Position = UDim2.new(ratio, 0, 0.5, 0)
	end
	local function seekFromX(x)
		local snd = HanxMusic.Sound
		if not snd or not snd.Parent then return end
		local len = soundLen(snd)
		if len <= 0 then return end
		local a = safeClamp((x - seekHit.AbsolutePosition.X) / math.max(1, seekHit.AbsoluteSize.X), 0, 1)
		local target = a * len
		fallbackPos = target
		if HanxMusic.Paused == true then HanxMusic.PausedPos = target end
		pcall(function() snd.TimePosition = target end)
		curTimeLbl.Text = fmtMusicTime(target)
		durTimeLbl.Text = fmtMusicTime(len)
		drawWave(a, false, 0, 0)
	end
	trackConn(seekHit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			seekDragging = true
			tween(seekKnobScale, { Scale = 1.5 }, 0.1, Enum.EasingStyle.Back)
			seekFromX(inp.Position.X)
		end
	end))

	-- ===== LAYOUT RESPONSIVE =====
	local function layoutNow(cardW, D, topPad)
		topPad = topPad or 10
		local comp = layoutCompact == true
		if comp then
			local padX = 12
			local pillH = 22
			statusPill.Position = UDim2.fromOffset(padX, topPad)
			statusPill.Size = UDim2.fromOffset(112, pillH)
			statusDot.Position = UDim2.new(0, 10, 0.5, 0)
			statusDot.Size = UDim2.fromOffset(6, 6)
			statusLbl.Position = UDim2.fromOffset(21, 0)
			statusLbl.Size = UDim2.new(1, -25, 1, 0)
			statusLbl.TextSize = fsz(9.4)
			idBadge.Position = UDim2.new(1, -padX, 0, topPad)
			idBadge.Size = UDim2.fromOffset(82, pillH)
			local y = topPad + pillH + 4
			local artX = math.floor((cardW - D) / 2)
			artGlow.Position = UDim2.fromOffset(artX - 8, y - 8)
			artGlow.Size = UDim2.fromOffset(D + 16, D + 16)
			artSpin.Position = UDim2.fromOffset(artX, y)
			artSpin.Size = UDim2.fromOffset(D, D)
			y = y + D + 8
			titleBasePos = UDim2.new(0, padX, 0, y)
			titleLbl.Position = titleBasePos
			titleLbl.Size = UDim2.new(1, -padX * 2, 0, 22)
			titleLbl.TextSize = fsz(15)
			artistBasePos = UDim2.new(0, padX, 0, y + 22)
			artistLbl.Position = artistBasePos
			artistLbl.Size = UDim2.new(1, -padX * 2, 0, 13)
			artistLbl.TextSize = fsz(9.8)
			y = y + 22 + 13 + 5
			waveBoxMax = 24
			waveBox.Position = UDim2.fromOffset(16, y)
			waveBox.Size = UDim2.new(1, -32, 0, 24)
			y = y + 24 + 5
			seekHit.Position = UDim2.fromOffset(16, y)
			seekHit.Size = UDim2.new(1, -32, 0, 22)
			progressTrack.Size = UDim2.new(1, 0, 0, 5)
			progressKnob.Size = UDim2.fromOffset(15, 15)
			progressKnob.Visible = true
			y = y + 22 + 2
			curTimeLbl.Position = UDim2.fromOffset(16, y)
			curTimeLbl.Size = UDim2.fromOffset(72, 16)
			curTimeLbl.TextSize = fsz(10)
			durTimeLbl.Position = UDim2.new(1, -16, 0, y)
			durTimeLbl.Size = UDim2.fromOffset(72, 16)
			durTimeLbl.TextSize = fsz(10)
			y = y + 16 + 6
			local ctrlPlay, ctrlSide, ctrlGap = 52, 44, 70
			local cy = y + ctrlPlay / 2
			playGlow.Position = UDim2.new(0.5, 0, 0, cy)
			playGlow.Size = UDim2.fromOffset(ctrlPlay + 18, ctrlPlay + 18)
			loadingRing.Position = UDim2.new(0.5, 0, 0, cy)
			playBtn.Position = UDim2.new(0.5, 0, 0, cy)
			playBtn.Size = UDim2.fromOffset(ctrlPlay, ctrlPlay)
			prevBtn.Position = UDim2.new(0.5, -ctrlGap, 0, cy)
			prevBtn.Size = UDim2.fromOffset(ctrlSide, ctrlSide)
			nextBtn.Position = UDim2.new(0.5, ctrlGap, 0, cy)
			nextBtn.Size = UDim2.fromOffset(ctrlSide, ctrlSide)
			pcall(function() setIconGlyph(playIcon, "play", 22, musicPal.Deep) end)
			pcall(function() setIconGlyph(prevIcon, "skip-back", 17, musicPal.Lilac) end)
			pcall(function() setIconGlyph(nextIcon, "skip-forward", 17, musicPal.Lilac) end)
			y = cy + ctrlPlay / 2 + 8
			local volH = 24
			local vy = y + volH / 2
			volIcon.Position = UDim2.new(0, 16, 0, vy)
			volBar.Position = UDim2.new(0, 42, 0, vy)
			volBar.Size = UDim2.new(1, -102, 0, volH)
			volTrack.Size = UDim2.new(1, 0, 0, 6)
			volKnob.Size = UDim2.fromOffset(17, 17)
			volVal.Position = UDim2.new(1, -14, 0, vy)
			volVal.Size = UDim2.fromOffset(40, 18)
			volVal.TextSize = fsz(10)
			return vy + volH / 2 + 8
		end
		statusPill.Position = UDim2.fromOffset(12, topPad)
		statusPill.Size = UDim2.fromOffset(100, 18)
		statusDot.Position = UDim2.new(0, 9, 0.5, 0)
		statusDot.Size = UDim2.fromOffset(5, 5)
		statusLbl.Position = UDim2.fromOffset(18, 0)
		statusLbl.Size = UDim2.new(1, -22, 1, 0)
		statusLbl.TextSize = fsz(7.6)
		idBadge.Position = UDim2.new(1, -12, 0, topPad)
		idBadge.Size = UDim2.fromOffset(66, 18)
		local y = topPad + 22
		local artX = math.floor((cardW - D) / 2)
		artGlow.Position = UDim2.fromOffset(artX - 8, y - 8)
		artGlow.Size = UDim2.fromOffset(D + 16, D + 16)
		artSpin.Position = UDim2.fromOffset(artX, y)
		artSpin.Size = UDim2.fromOffset(D, D)
		y = y + D + 10
		titleBasePos = UDim2.new(0, 12, 0, y)
		titleLbl.Position = titleBasePos
		titleLbl.Size = UDim2.new(1, -24, 0, 20)
		titleLbl.TextSize = fsz(13.5)
		artistBasePos = UDim2.new(0, 12, 0, y + 20)
		artistLbl.Position = artistBasePos
		artistLbl.Size = UDim2.new(1, -24, 0, 12)
		artistLbl.TextSize = fsz(8.2)
		y = y + 20 + 12 + 8
		waveBoxMax = 24
		waveBox.Position = UDim2.fromOffset(16, y)
		waveBox.Size = UDim2.new(1, -32, 0, 24)
		y = y + 24 + 8
		seekHit.Position = UDim2.fromOffset(16, y)
		seekHit.Size = UDim2.new(1, -32, 0, 14)
		progressTrack.Size = UDim2.new(1, 0, 0, 3)
		progressKnob.Size = UDim2.fromOffset(11, 11)
		progressKnob.Visible = false
		y = y + 18
		curTimeLbl.Position = UDim2.fromOffset(16, y)
		curTimeLbl.Size = UDim2.fromOffset(64, 12)
		curTimeLbl.TextSize = fsz(8)
		durTimeLbl.Position = UDim2.new(1, -16, 0, y)
		durTimeLbl.Size = UDim2.fromOffset(64, 12)
		durTimeLbl.TextSize = fsz(8)
		y = y + 12 + 8
		local cy = y + 21
		playGlow.Position = UDim2.new(0.5, 0, 0, cy)
		playGlow.Size = UDim2.fromOffset(58, 58)
		loadingRing.Position = UDim2.new(0.5, 0, 0, cy)
		playBtn.Position = UDim2.new(0.5, 0, 0, cy)
		playBtn.Size = UDim2.fromOffset(42, 42)
		prevBtn.Position = UDim2.new(0.5, -58, 0, cy)
		prevBtn.Size = UDim2.fromOffset(32, 32)
		nextBtn.Position = UDim2.new(0.5, 58, 0, cy)
		nextBtn.Size = UDim2.fromOffset(32, 32)
		pcall(function() setIconGlyph(playIcon, "play", 18, musicPal.Deep) end)
		pcall(function() setIconGlyph(prevIcon, "skip-back", 13, musicPal.Lilac) end)
		pcall(function() setIconGlyph(nextIcon, "skip-forward", 13, musicPal.Lilac) end)
		y = y + 42 + 8
		local vy = y + 9
		volIcon.Position = UDim2.new(0, 16, 0, vy)
		volBar.Position = UDim2.new(0, 40, 0, vy)
		volBar.Size = UDim2.new(1, -96, 0, 18)
		volTrack.Size = UDim2.new(1, 0, 0, 5)
		volKnob.Size = UDim2.fromOffset(12, 12)
		volVal.Position = UDim2.new(1, -14, 0, vy)
		volVal.Size = UDim2.fromOffset(36, 16)
		volVal.TextSize = fsz(8.2)
		return vy + 9 + 10
	end

	local function layoutPlay(cardW, cardH)
		local comp = layoutCompact == true
		local listY = comp and 116 or 94
		listFrame.Position = UDim2.fromOffset(12, listY)
		listFrame.Size = UDim2.new(1, -24, 0, math.max(40, cardH - listY - 10))
		footer.Visible = false
		return 99
	end

	local lastFitW, lastFitH, lastFitCompact = -1, -1, nil
	local function fitMusicPanel()
		local sc = 1
		pcall(function() sc = (GUIRefs.UIScale and GUIRefs.UIScale.Scale) or 1 end)
		if not sc or sc <= 0 then sc = 1 end
		local w, h = 864, 356
		pcall(function()
			if host and host.AbsoluteSize then
				local sx = host.AbsoluteSize.X / sc
				local sy = host.AbsoluteSize.Y / sc
				if sx > 40 then w = math.floor(sx) end
				if sy > 40 then h = math.floor(sy) end
			end
		end)
		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		local wantCompact = (math.min(vp.X, vp.Y) <= 640) or w < 700 or h < 280
		if w == lastFitW and h == lastFitH and wantCompact == lastFitCompact then return end
		lastFitW, lastFitH, lastFitCompact, layoutCompact = w, h, wantCompact, wantCompact
		-- Halaman Music tidak ikut scroll. Hanya daftar lagu yang bisa di-scroll.
		pcall(function() app.ScrollingEnabled = false end)
		app.CanvasSize = UDim2.new(0, 0, 0, 0)
		app.CanvasPosition = Vector2.new(0, 0)
		local padOuter = 10
		local cardH = math.max(120, h - padOuter * 2)
		if wantCompact then
			rowH, rowGap = 58, 8
			plTitle.Position = UDim2.fromOffset(12, 10)
			plTitle.Size = UDim2.new(1, -118, 0, 18)
			plTitle.TextSize = fsz(14)
			plCount.Position = UDim2.new(1, -62, 0, 13)
			plCount.Size = UDim2.fromOffset(108, 13)
			plCount.TextSize = fsz(9)
			addToggle.Position = UDim2.new(1, -10, 0, 22)
			addToggle.Size = UDim2.fromOffset(38, 38)
			pcall(function() setIconGlyph(addToggleIcon, addOpen and "x" or "plus", 16, addOpen and musicPal.Gold or musicPal.Lilac) end)
			searchWrap.Position = UDim2.fromOffset(12, 44)
			searchWrap.Size = UDim2.new(1, -24, 0, 34)
			searchBox.Position = UDim2.new(0, 30, 0, 0)
			searchBox.Size = UDim2.new(1, -60, 1, 0)
			searchBox.TextSize = fsz(11.5)
			searchClear.Position = UDim2.new(1, -8, 0.5, 0)
			searchClear.Size = UDim2.fromOffset(30, 30)
			pcall(function() setIconGlyph(searchClearIcon, "x", 13, musicPal.Dim) end)
			for i, c in ipairs(musicChips) do
				c.chip.Position = UDim2.new((i - 1) / 3, i == 1 and 12 or (i == 2 and 4 or -4), 0, 82)
				c.chip.Size = UDim2.new(1 / 3, -8, 0, 28)
				c.lbl.Position = UDim2.new(0, 25, 0.5, 0)
				c.lbl.Size = UDim2.new(1, -29, 0, 15)
				c.lbl.TextSize = fsz(9)
			end
			addSheet.Size = UDim2.new(1, -16, 0, 60)
			idBox.Size = UDim2.new(0.55, -54, 0, 44)
			idBox.TextSize = fsz(12)
			nameBox.Size = UDim2.new(0.45, -54, 0, 44)
			nameBox.TextSize = fsz(12)
			addBtn.Size = UDim2.fromOffset(40, 44)
			addClose.Size = UDim2.fromOffset(40, 44)
		else
			rowH, rowGap = 44, 6
			plTitle.Position = UDim2.fromOffset(14, 10)
			plTitle.Size = UDim2.new(1, -110, 0, 15)
			plTitle.TextSize = fsz(11)
			plCount.Position = UDim2.new(1, -48, 0, 12)
			plCount.Size = UDim2.fromOffset(150, 12)
			plCount.TextSize = fsz(7.8)
			addToggle.Position = UDim2.new(1, -12, 0, 18)
			addToggle.Size = UDim2.fromOffset(26, 22)
			pcall(function() setIconGlyph(addToggleIcon, addOpen and "x" or "plus", 12, addOpen and musicPal.Gold or musicPal.Lilac) end)
			searchWrap.Position = UDim2.fromOffset(12, 32)
			searchWrap.Size = UDim2.new(1, -24, 0, 26)
			searchBox.Position = UDim2.new(0, 25, 0, 0)
			searchBox.Size = UDim2.new(1, -48, 1, 0)
			searchBox.TextSize = fsz(8.6)
			searchClear.Position = UDim2.new(1, -6, 0.5, 0)
			searchClear.Size = UDim2.fromOffset(18, 18)
			pcall(function() setIconGlyph(searchClearIcon, "x", 10, musicPal.Dim) end)
			for i, c in ipairs(musicChips) do
				c.chip.Position = UDim2.new((i - 1) / 3, i == 1 and 12 or (i == 2 and 4 or -4), 0, 64)
				c.chip.Size = UDim2.new(1 / 3, -8, 0, 24)
				c.lbl.Position = UDim2.new(0, 25, 0.5, 0)
				c.lbl.Size = UDim2.new(1, -29, 0, 12)
				c.lbl.TextSize = fsz(7.6)
			end
			addSheet.Size = UDim2.new(1, -16, 0, 46)
			idBox.Size = UDim2.new(0.55, -45, 0, 30)
			idBox.TextSize = fsz(8.4)
			nameBox.Size = UDim2.new(0.45, -45, 0, 30)
			nameBox.TextSize = fsz(8.4)
			addBtn.Size = UDim2.fromOffset(28, 30)
			addClose.Size = UDim2.fromOffset(28, 30)
		end
		local leftW = math.floor((w - padOuter * 3) * (wantCompact and 0.45 or 0.42))
		local rightW = math.max(160, w - padOuter * 3 - leftW)
		canvas.Size = UDim2.new(1, 0, 1, 0)
		bgCard.Size = UDim2.new(1, 0, 1, 0)
		nowCard.Position = UDim2.fromOffset(padOuter, padOuter)
		nowCard.Size = UDim2.new(0, leftW, 0, cardH)
		playCard.Position = UDim2.fromOffset(padOuter * 2 + leftW, padOuter)
		playCard.Size = UDim2.new(0, rightW, 0, cardH)
		local D = safeClamp(cardH - (wantCompact and 252 or 230), wantCompact and 60 or 70, wantCompact and 92 or 140)
		local bottom = layoutNow(leftW, D)
		local extra = math.floor((cardH - bottom) / 2)
		if extra > 0 then layoutNow(leftW, D, 10 + extra) end
		layoutPlay(rightW, cardH)
		trackSig = ""
		lastShownIdx = -1
		pcall(function() if type(SharedEnv.HanxMusicRefresh) == "function" then SharedEnv.HanxMusicRefresh() end end)
	end
	trackConn(app:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		pcall(fitMusicPanel)
	end))
	table.insert(PageSyncHooks, fitMusicPanel)

	-- ===== RENDER =====
	local musicRefresh
	musicRefresh = function()
		local list = hanxMusicList()
		local total = #list
		local idx = hanxMusicIndex()
		local tr = list[idx]
		local flt = {}
		local needle = filterText
		for i = 1, total do
			local t = list[i]
			if needle == "" or string.find(string.lower(tostring(t.Name or "")), needle, 1, true) or string.find(string.lower(tostring(t.Group or "")), needle, 1, true) then
				flt[#flt + 1] = { Name = t.Name, Group = t.Group, Id = t.Id, CustomIndex = t.CustomIndex, Ref = i }
			end
		end
		local ftotal = #flt
		local perPage = math.max(1, ftotal)
		local pageCount = 1
		listPage = 1
		local disp = {}
		for i = 1, ftotal do
			disp[#disp + 1] = flt[i]
		end
		local parts = { tostring(listPage), tostring(pageSize), tostring(rowH), tostring(ftotal), tostring(total), needle }
		for i, t in ipairs(disp) do
			parts[i + 6] = t.Id .. "|" .. tostring(t.Name) .. "|" .. tostring(t.Group)
		end
		local sig = table.concat(parts, ";")
		if sig ~= trackSig then
			trackSig = sig
			rebuildRows(disp)
		end

		titleLbl.Text = tr and tostring(tr.Name) or "Music"
		artistLbl.Text = string.upper(tostring(tr and tr.Group or "HANX MUSIC"))

		local snd = HanxMusic.Sound
		local on = FeatureState.MusicEnabled == true
		local haveSnd = snd ~= nil and snd.Parent ~= nil
		local sndPaused = haveSnd and (snd.IsPaused == true or snd.IsPlaying ~= true)
		local loading = on and haveSnd and snd.IsLoaded == false
		local paused = on and not loading and ((HanxMusic.Paused == true) or sndPaused)
		local playing = on and not loading and not paused

		local statusBase
		if loading then
			statusBase = "Loading..."
		elseif paused then
			statusBase = "Paused"
		elseif on then
			statusBase = "Now playing"
		else
			statusBase = "Off"
		end
		setMusicLabel(statusLbl, statusBase)
		if loading then
			statusLbl.TextColor3 = musicPal.Lilac
			statusDot.BackgroundColor3 = musicPal.Pink
		elseif playing then
			statusLbl.TextColor3 = musicPal.Lilac
			statusDot.BackgroundColor3 = musicPal.Violet
		elseif paused then
			statusLbl.TextColor3 = musicPal.Gold
			statusDot.BackgroundColor3 = musicPal.Gold
		else
			statusLbl.TextColor3 = musicPal.Dim
			statusDot.BackgroundColor3 = musicPal.Faint
		end
		statusDot.Visible = on

		setIconGlyph(playIcon, playing and "pause" or "play", 19, musicPal.Deep)
		loadingRing.Visible = loading == true

		local v = safeClamp(tonumber(FeatureState.MusicVolume) or 60, 0, 100)
		volFill.Size = UDim2.new(v / 100, 0, 1, 0)
		volKnob.Position = UDim2.new(v / 100, 0, 0.5, 0)
		volVal.Text = tostring(math.floor(v + 0.5)) .. "%"

		progressKnob.Visible = (on and not loading) == true
		if not on then
			curTimeLbl.Text = "0:00"
			durTimeLbl.Text = "--:--"
			progressFill.Size = UDim2.new(0, 0, 1, 0)
			progressKnob.Position = UDim2.new(0, 0, 0.5, 0)
		end

		local tagPlaying = trText("PLAYING")
		local tagPaused = trText("PAUSED")
		local tagLoading = trText("LOADING")
		local tagSelected = trText("SELECTED")
		for _, row in ipairs(trackBtns) do
			local cur = (row.ref == idx)
			if cur and not row.isActive and row.btn.Parent then
				row.scale.Scale = 0.97
				tween(row.scale, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
			end
			row.isActive = cur
			row.grad.Color = cur and seqActive or seqIdle
			row.strokeObj.Color = cur and musicPal.Violet or musicPal.CardHi
			row.strokeObj.Transparency = cur and 0.1 or 0.45
			row.title.TextColor3 = cur and musicPal.Text or musicPal.Soft
			row.sub.TextColor3 = cur and musicPal.Lilac or musicPal.Dim
			row.activeBar.Visible = cur
			row.eq.Visible = cur
			row.tag.Visible = cur
			if cur and on and loading then
				row.tag.Text = tagLoading
			elseif cur and playing then
				row.tag.Text = tagPlaying
			elseif cur and on then
				row.tag.Text = tagPaused
			elseif cur then
				row.tag.Text = tagSelected
			else
				row.tag.Text = ""
			end
			row.tag.TextColor3 = cur and (playing and musicPal.Lilac or musicPal.Gold) or musicPal.Violet
		end

		pageLbl.Text = tostring(listPage) .. " / " .. tostring(pageCount)
		local canPrev = listPage > 1
		local canNext = listPage < pageCount
		prevPageBtn.BackgroundTransparency = canPrev and 0.05 or 0.55
		prevPageStroke.Transparency = canPrev and 0.45 or 0.75
		setIconGlyph(prevPageIcon, "chevron-left", 11, canPrev and musicPal.Soft or musicPal.Faint)
		nextPageBtn.BackgroundTransparency = canNext and 0.05 or 0.55
		nextPageStroke.Transparency = canNext and 0.45 or 0.75
		setIconGlyph(nextPageIcon, "chevron-right", 11, canNext and musicPal.Soft or musicPal.Faint)

		local countBase
		if filterText ~= "" then
			countBase = string.format("%d / %d songs", ftotal, total)
		else
			countBase = string.format("%d songs", total)
		end
		setMusicLabel(plCount, countBase)

		pcall(function()
			local isID = GUIRefs.LangBtn and GUIRefs.LangBtn.Text == "ID"
			local ph = isID and "Cari lagu atau genre..." or "Search song or genre..."
			if searchBox.PlaceholderText ~= ph then searchBox.PlaceholderText = ph end
		end)

		loadingRing.Visible = loading == true
		for _, fn in ipairs(refreshers) do pcall(fn) end
	end
	SharedEnv.HanxMusicRefresh = musicRefresh
	table.insert(PageSyncHooks, musicRefresh)

	-- ===== DRAG VOLUME / SEEK =====
	local musicDragConn, musicEndConn
	musicDragConn = UserInputService.InputChanged:Connect(function(inp)
		if unloaded or not app or not app.Parent then
			pcall(function() musicDragConn:Disconnect() end)
			return
		end
		if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
			if volDragging then volFromX(inp.Position.X) end
			if seekDragging then seekFromX(inp.Position.X) end
		end
	end)
	trackConn(musicDragConn)
	musicEndConn = UserInputService.InputEnded:Connect(function(inp)
		if unloaded or not app or not app.Parent then
			pcall(function() musicEndConn:Disconnect() end)
			return
		end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			if volDragging then tween(volKnobScale, { Scale = 1 }, 0.18, Enum.EasingStyle.Back) end
			if seekDragging then tween(seekKnobScale, { Scale = 1 }, 0.18, Enum.EasingStyle.Back) end
			volDragging = false
			seekDragging = false
		end
	end)
	trackConn(musicEndConn)

	-- ===== ANIMASI (Heartbeat, ringan) =====
	local lastState = nil
	local lastTrackIdx = nil
	local waveAcc = 0
	local fitAcc = 0
	local healAcc = 0
	local animPhase = 0
	local coverSpin = 0
	local uiAcc = 0
	local lastLoading = false
	local musicHbConn
	musicHbConn = RunService.Heartbeat:Connect(function(dt)
		if unloaded or not app or not app.Parent then
			if musicHbConn then pcall(function() musicHbConn:Disconnect() end) end
			return
		end
		fitAcc = fitAcc + dt
		if fitAcc >= 0.4 then
			fitAcc = 0
			pcall(fitMusicPanel)
		end
		local snd = HanxMusic.Sound
		local haveSnd = snd ~= nil and snd.Parent ~= nil
		local on = FeatureState.MusicEnabled == true
		if on and not haveSnd and HanxMusic.Paused ~= true then
			healAcc = healAcc + dt
			if healAcc >= 1 then
				healAcc = 0
				pcall(function()
					local cb = Callbacks["Misc / Music"]
					if type(cb) == "function" then cb(true) end
				end)
			end
		end
		local state = "off"
		local playing = false
		local loading = false
		local energy = 0
		if on then
			local sndPaused = haveSnd and (snd.IsPaused == true or snd.IsPlaying ~= true)
			loading = haveSnd and snd.IsLoaded == false
			local paused = (not loading) and ((HanxMusic.Paused == true) or sndPaused)
			playing = haveSnd and (not paused) and (not loading)
			state = (paused or loading) and "pause" or "play"
			local idxNow = hanxMusicIndex()
			if lastTrackIdx ~= idxNow then
				lastTrackIdx = idxNow
				fallbackPos = 0
				coverSpin = 0
				animPhase = 0
				artSpin.Rotation = 0
				artScale.Scale = 0.82
				tween(artScale, { Scale = 1 }, 0.42, Enum.EasingStyle.Back)
				titleLbl.Position = titleBasePos + UDim2.fromOffset(8, 0)
				titleLbl.TextTransparency = 0.6
				tween(titleLbl, { Position = titleBasePos, TextTransparency = 0 }, 0.32)
				artistLbl.TextTransparency = 0.6
				tween(artistLbl, { TextTransparency = 0 }, 0.4)
				nowStroke.Transparency = 0.18
				tween(nowStroke, { Transparency = 0.62 }, 0.45)
				playScale.Scale = 0.86
				tween(playScale, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
				pcall(musicRefresh)
			end
			if playing then
				local loud = tonumber(snd.PlaybackLoudness) or 0
				energy = safeClamp(loud / 1000, 0, 1)
				animPhase = animPhase + dt
				coverSpin = (coverSpin + dt * (40 + 70 * energy)) % 360
			end
			waveAcc = waveAcc + dt
			if waveAcc >= 0.066 then
				waveAcc = 0
				local realPos = haveSnd and (tonumber(snd.TimePosition) or 0) or 0
				local len = haveSnd and soundLen(snd) or 0
				if playing then
					fallbackPos = fallbackPos + 0.066
					if len > 0 and fallbackPos > len then fallbackPos = 0 end
				elseif HanxMusic.Paused == true then
					fallbackPos = tonumber(HanxMusic.PausedPos) or 0
				end
				local pos = realPos > 0.05 and realPos or fallbackPos
				if pos > len and len > 0 then pos = len end
				local ratio = len > 0 and safeClamp(pos / len, 0, 1) or 0
				if not seekDragging then
					local tText = fmtMusicTime(pos)
					local dText = len > 0 and fmtMusicTime(len) or "--:--"
					if curTimeLbl.Text ~= tText then curTimeLbl.Text = tText end
					if durTimeLbl.Text ~= dText then durTimeLbl.Text = dText end
					drawWave(ratio, playing, animPhase, energy)
				end
			end
		end
		uiAcc = uiAcc + dt
		if uiAcc >= 0.04 then
			uiAcc = 0
			local t = os.clock()
			for _, a in ipairs(aurora) do
				local sp = a.sp
				local fr = a.frame
				fr.Position = UDim2.new(a.bx + math.sin(t * sp[1] + sp[3]) * a.ax, 0, a.by + math.cos(t * sp[2] + sp[4]) * a.ay, 0)
				fr.Rotation = (t * sp[5]) % 360
			end
			artSpin.Rotation = coverSpin
			if playing then
				local pulse = 0.5 + 0.5 * math.sin(t * 3.0)
				nowStroke.Transparency = 0.48 + 0.16 * pulse
				playGlow.BackgroundTransparency = 0.72 + 0.12 * pulse
				artGlow.BackgroundTransparency = 0.62 + 0.14 * pulse
				statusDot.BackgroundTransparency = 0.05 + 0.35 * (1 - pulse)
				bgGrad.Offset = Vector2.new(math.sin(t * 0.5) * 0.06, 0)
				loadingRing.Visible = false
			elseif loading then
				local lp = 0.5 + 0.5 * math.sin(t * 6.0)
				local ringPx = 48 + 4 * lp
				loadingRing.Visible = true
				loadingStroke.Transparency = 0.15 + 0.55 * lp
				loadingRing.Size = UDim2.fromOffset(ringPx, ringPx)
				playGlow.BackgroundTransparency = 0.68 + 0.12 * lp
				nowStroke.Transparency = 0.5
			else
				nowStroke.Transparency = 0.62
				playGlow.BackgroundTransparency = 0.86
				artGlow.BackgroundTransparency = 0.8
				statusDot.BackgroundTransparency = 0
				bgGrad.Offset = Vector2.new(0, 0)
				loadingRing.Visible = false
			end
			for i, row in ipairs(trackBtns) do
				if row.eq and row.eq.Visible then
					for j = 1, 3 do
						local bar = row.eqBars[j]
						local hh
						if playing then
							hh = 4 + 9 * math.abs(math.sin(t * (5.2 + j * 1.6) + j * 1.3 + i * 0.9))
						else
							hh = 4 + 1.6 * (0.5 + 0.5 * math.sin(t * 2.2 + j))
						end
						bar.Size = UDim2.fromOffset(3, math.floor(hh + 0.5))
					end
				end
			end
		end
		if state ~= lastState then
			lastState = state
			if state == "off" then
				fallbackPos = 0
				lastTrackIdx = nil
				curTimeLbl.Text = "0:00"
				durTimeLbl.Text = "--:--"
				progressFill.Size = UDim2.new(0, 0, 1, 0)
				progressKnob.Position = UDim2.new(0, 0, 0.5, 0)
				drawWave(0, false, 0, 0)
				coverSpin = 0
				artSpin.Rotation = 0
			else
				playScale.Scale = 0.9
				tween(playScale, { Scale = 1 }, 0.26, Enum.EasingStyle.Back)
			end
			pcall(musicRefresh)
		end
		if loading ~= lastLoading then
			lastLoading = loading
			loadingRing.Visible = loading
			if on then pcall(musicRefresh) end
		end
	end)
	trackConn(musicHbConn)

	fitMusicPanel()
	task.defer(function()
		pcall(fitMusicPanel)
		pcall(musicRefresh)
	end)
end

HanxTrendingMusic.BuildMusicPage = function()
	local layout = ActiveLayout
	local parent = (layout and layout.stage) or GUIRefs.LeftColumn
	HanxTrendingMusic.BuildHanxMusicPlayer(parent, 1)
end

-- ============================================================================
-- -- CONFIG (SAVE + MULTI LOAD + AUTO LOAD) --
-- ============================================================================
--=====CONFIG PRESETS & AUTO LOAD FREE======----
local function buildConfig()
	local cLeft = sectionCard(GUIRefs.LeftColumn, "CONFIG PRESETS (SAVE & MULTI LOAD)")

	local presetCard = make("Frame", {
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 254),
	}, cLeft)
	corner(presetCard, 16)
	stroke(presetCard, Theme.Stroke, 1, 0.5)
	pad(presetCard, 12, 12, 12, 12)

	-- garis aksen tipis di atas kartu
	local accentLine = make("Frame", {
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 0, 2),
	}, presetCard)
	corner(accentLine, 2)
	make("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.AccentDeep) }, accentLine)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.new(1, 0, 0, 14),
		Text = "CONFIG NAME",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.6),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	local slotInput = make("TextBox", {
		ClearTextOnFocus = false,
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.1,
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.new(1, 0, 0, 34),
		PlaceholderText = "default / survivor / killer...",
		PlaceholderColor3 = Theme.Muted,
		Text = FeatureState.ActiveSlotName or "default",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(slotInput, 999)
	stroke(slotInput, Theme.Stroke, 1, 0.4)
	pad(slotInput, 14, 14, 0, 0)

	local saveBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Accent,
		Position = UDim2.fromOffset(0, 66),
		Size = UDim2.new(0.5, -4, 0, 34),
		Text = "Save",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(saveBtn, 999)
	make("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.AccentDeep), Rotation = 90 }, saveBtn)

	local loadBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.1,
		Position = UDim2.new(0.5, 4, 0, 66),
		Size = UDim2.new(0.5, -4, 0, 34),
		Text = "Load",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(loadBtn, 999)
	stroke(loadBtn, Theme.Accent, 1, 0.45)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 104),
		Size = UDim2.new(1, 0, 0, 12),
		Text = "Saves all features, sliders, colors & modes",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.4),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 128),
		Size = UDim2.new(0.6, 0, 0, 14),
		Text = "SAVED SLOTS",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.6),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	local slotCountLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0.6, 0, 0, 128),
		Size = UDim2.new(0.4, 0, 0, 14),
		Text = "",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.4),
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, presetCard)

	local slotChipsRow = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 146),
		Size = UDim2.new(1, 0, 0, 30),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Stroke,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
	}, presetCard)
	listLayout(slotChipsRow, Enum.FillDirection.Horizontal, 6)

	-- status pill
	local statusPill = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(10, 12, 20),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 184),
		Size = UDim2.new(1, 0, 0, 24),
	}, presetCard)
	corner(statusPill, 999)
	local statusDot = make("Frame", {
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(6, 6),
	}, statusPill)
	corner(statusDot, 999)
	local cfgStatusLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -30, 1, 0),
		Text = "",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.8),
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, statusPill)

	local slotInfoLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 216),
		Size = UDim2.new(1, 0, 0, 14),
		Text = "",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.6),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, presetCard)

	local function setStatus(msg, ok)
		cfgStatusLbl.Text = safeToString(msg, "")
		local col = ok and Color3.fromRGB(126, 224, 156) or Color3.fromRGB(255, 120, 120)
		cfgStatusLbl.TextColor3 = col
		statusDot.BackgroundColor3 = col
		pcall(langApplyLabel, cfgStatusLbl)
	end

	local function refreshSlotInfo()
		local autoOn = FeatureState.AutoLoadEnabled == true
		slotInfoLbl.Text = "Active slot: " .. safeToString(FeatureState.ActiveSlotName, "default")
			.. " • Auto Load: " .. (autoOn and "ON" or "OFF")
		slotInfoLbl.TextColor3 = autoOn and Color3.fromRGB(126, 224, 156) or Theme.Muted
		pcall(langApplyLabel, slotInfoLbl)
	end

	local function rebuildSlotChips()
		for _, child in ipairs(slotChipsRow:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		local slots = ConfigManager.ListSlots()
		local savedCount = 0
		for _, slotName in ipairs(slots) do
			local hasData = (type(SharedEnv.HanxHubV4_ConfigSlots[slotName]) == "table")
			if hasData then savedCount += 1 end
			local isSelected = (slotName == FeatureState.ActiveSlotName)
			local chip = make("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = isSelected and Theme.Accent or (hasData and Theme.Section or Color3.fromRGB(18, 20, 30)),
				BackgroundTransparency = isSelected and 0 or 0.15,
				Size = UDim2.fromOffset(math.max(70, 14 + #slotName * 8), 28),
				Text = slotName,
				TextColor3 = (hasData or isSelected) and WHITE or Theme.Muted,
				TextSize = fsz(9.5),
				Font = Enum.Font.GothamBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, slotChipsRow)
			corner(chip, 999)
			stroke(chip, isSelected and Theme.Accent or Theme.Stroke, 1, isSelected and 0.1 or 0.5)

			trackConn(chip.MouseButton1Click:Connect(function()
				slotInput.Text = slotName
				local ok, msg = ConfigManager.LoadSlot(slotName)
				setStatus(msg, ok == true)
				if ok then
					rebuildSlotChips()
					refreshSlotInfo()
				end
			end))
		end
		slotCountLbl.Text = tostring(savedCount) .. " tersimpan"
		if savedCount == 0 then
			local emptyLbl = make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Text = "No saved slots yet. Tap Save first.",
				TextColor3 = Theme.Muted,
				TextSize = fsz(8.8),
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, slotChipsRow)
			emptyLbl.LayoutOrder = 100
		end
	end

	trackConn(saveBtn.MouseButton1Click:Connect(function()
		local ok, msg = ConfigManager.SaveSlot(slotInput.Text)
		setStatus(msg, ok == true)
		if ok then
			rebuildSlotChips()
			refreshSlotInfo()
		end
	end))

	trackConn(loadBtn.MouseButton1Click:Connect(function()
		local ok, msg = ConfigManager.LoadSlot(slotInput.Text)
		setStatus(msg, ok == true)
		if ok then
			rebuildSlotChips()
			refreshSlotInfo()
		end
	end))

	table.insert(PageSyncHooks, refreshSlotInfo)
	rebuildSlotChips()
	refreshSlotInfo()

	local cRight = sectionCard(GUIRefs.RightColumn, "AUTO LOAD & WINDOW")

	addFeatureRow(cRight, {
		Title = "Auto Load Config",
		Subtitle = "Load active slot on start",
		Icon = "zap",
		Key = "Config / AutoLoadToggle",
		Vip = false,
		SyncKey = "AutoLoadEnabled",
		GetState = function() return FeatureState.AutoLoadEnabled == true end,
	})

	addFeatureRow(cRight, {
		Title = "Reset Position",
		Subtitle = "Center GUI on screen",
		Icon = "rotate-ccw",
		Key = "Config / ResetPos",
		Vip = false,
	})

	addFeatureRow(cRight, {
		Title = "Copy User ID",
		Subtitle = "Copy UserId • FREE",
		Icon = "copy",
		Key = "Config / CopyUserId",
		Vip = false,
	})

	addModuleRow({ cLeft }, { cRight })
end

Callbacks["Config / AutoLoadToggle"] = function(v)
	local slotName = FeatureState.ActiveSlotName or FeatureState.AutoLoadSlotName or "default"
	if v == true and not SharedEnv.HanxHubV4_ConfigSlots[slotName] then
		ConfigManager.SaveSlot(slotName)
	end
	ConfigManager.SetAutoLoad(v == true, slotName)
end


-- ============================================================================
-- -- AUTO PARRY FREE -- cached ParryController + AnimationPlayed + Heartbeat scanner
-- ============================================================================
HanxAutoParry = (function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Stats = game:GetService("Stats")
	local LP = Players.LocalPlayer

	if SharedEnv.HanxAutoParry and type(SharedEnv.HanxAutoParry.Destroy) == "function" then
		pcall(SharedEnv.HanxAutoParry.Destroy)
	end

	local API = {
		FreeOn = false,
		VipOn = false,
		RingOn = true,
		Enabled = false,
		Alive = true,
	}
	local T = {
		free = { Range = 9, TimingMs = 0, Hitbox = false, RangeAuto = true, TimingAuto = true },
		vip  = { Range = 9, TimingMs = 0, Hitbox = false, PingExtraMs = 0, Mode = "Seimbang", RangeAuto = true, TimingAuto = true },
	}
	local conns = {}
	local function track(c) conns[#conns + 1] = c; return c end
	local DBG = { LastAnimId = "", LastAnimAt = 0, LastSuccessAt = 0, LastSuccessAnim = "", LastSuccessTp = -1, Attempts = 0, LastAttemptAt = 0, SeenAnims = {}, LastErr = "" }

	-- Nilai tuning. Semua BELUM dikalibrasi untuk build game mana pun.
	local TUNE = {
		LeadMs = 80,            -- jeda parry sampai di server sebelum pukulan; harus muat di parry window
		RttScale = 1.0,         -- porsi ping (round trip) yang dikompensasi
		ReachPad = 0.6,         -- stud tambahan di atas jangkauan hasil belajar
		MinAimDot = 0.0,        -- killer harus mengarah ke badan kita (1 = lurus)
		PointBlank = 4.0,       -- sedekat ini arah hadap diabaikan (stud)
		SwingSec = 0.15,        -- prediksi gerak killer selain delay sinyal
		MaxFireTp = 0.35,       -- lewat posisi anim ini parry dianggap telat
		AimDecideSec = 0.15,    -- killer harus sudah mengarah ke kita dalam jeda ini sejak anim mulai
		FakeConfirmSec = 0,     -- tunggu anim hidup selama ini sebelum parry (0 = agresif)
		RelockSec = 0.18,       -- jarak minimum antar parry
		LearnByPriority = false, -- true = semua anim prioritas Action dianggap serangan (boros dagger)
		MaxSamples = 9,
		StrictAttackIds = true, -- true = hanya ID serangan di ATTACK_IDS
		CarryGraceSec = 2.0,    -- tanpa parry selama ini setelah lepas dari gendongan
		CarryRadius = 3.0,      -- jarak datar (stud) yang dianggap digendong
		CarryLift = 1.0,        -- tinggi minimum di atas root killer (stud)
		PointBlankMinDot = -0.5, -- sedekat apa pun, killer yang membelakangi = fake
		AutoRangeSpeed = 16,    -- stud/detik untuk tambahan range dari ping
		AutoRangeMax = 5,       -- batas tambahan range dari ping (stud)
		JitterK = 1.5,          -- seberapa besar lonjakan ping ikut dikompensasi
		MaxPingComp = 0.6,      -- batas kompensasi (detik)
		MaxRangeBonus = 8,      -- batas tambahan range saat dikejar (stud)
	}
	-- [animId] = { tp = detik saat pukulan mendarat, reach = stud }. Kosong = belum diketahui.
	local HIT_DATA = {}
	local hitSamples = {}

	-- Aturan per tier; nilai yang tidak ditulis di sini diambil dari TUNE
	local function rules(t) return setmetatable(t, { __index = TUNE }) end
	local VIP_MODES = {
		Aman     = rules({ Learned = true, MinAimDot = 0.35, AimDecideSec = 0.10, PointBlank = 0,   MaxFireTp = 0.30 }),
		Seimbang = rules({ Learned = true, MinAimDot = 0.0,  AimDecideSec = 0.15, PointBlank = 4.0, MaxFireTp = 0.35 }),
		Agresif  = rules({ Learned = true, MinAimDot = -0.3, AimDecideSec = 0.20, PointBlank = 5.0, MaxFireTp = 0.50 }),
	}
	local VIP_MODE_ORDER = { "Aman", "Seimbang", "Agresif" }
	local LEARN_MIN_SAMPLES = 3

	local function activeTier()
		if API.VipOn and isVipUnlocked() then return "vip" end
		if API.FreeOn then return "free" end
		return nil
	end
	local function curCfg()
		local t = activeTier()
		return t and T[t] or nil
	end

	-- ID animasi serangan killer: daftar lengkap + deteksi anim baru otomatis
	local SKIP_IDS, SPECIAL_NAMES, LUNGE_IDS = {}, {}, {}
	for id in string.gmatch("86266790353635,84093948968516,102746205979822,99210996402874,121108316060822,109928123357793,110466971021611,110355011987939,135181748009911,77210283630654,108211560927158,104192089592095,109257644640676,98163597193511,111223305405046,75258958842388,93136435416899,92098503722633,117886494230451", "([^,]+)") do
		SKIP_IDS[id] = true
	end
	for id in string.gmatch("71008020992570,72742711718023,72908958549833,73923929500477,74968262036854,75857500533792,76385865186777,76503974441748,77081789642514,78432063483146,78935059863801,79935565590141,79965656177566,80411309607666,82666958311998,83873880822918,84525330720658,85030641905220,89185525343404,92125118598365,92362656727126,92554564590253,96839438835309,99472251587670,102055678391920,104689417033027,105374834496520,109402730355822,111920872708571,112166042383605,112633191985365,112840768179724,113255068724446,115244153053858,117042998468241,117207742458428,118907603246885,119752564209631,121216847022485,121571390309073,122812055447896,123047897844134,123812278891591,124706657239027,124735239320776,125224839697689,126081405469607,126497551689502,126527634689050,126626340093785,126751859125353,128241974219045,129784271201071,130012819736632,130585295123651,130593238885843,132817836308238,133002120549396,133881825716964,133963973694098,134838390519433,135002183282873,135403091566760,135727476735024,136365031119137,137504605181913,137688077908355,137795837089724,137846825408335,138045669415653,138720291317243,106871536134254,117187218825161,105221485497534,86868198964957,134758728973154,132636403911470,125350153877085,2874840706,110850539331763,72042024,139369275981139,113691709436161,129626174716003,75618342544502,93902163029544,79310600168078,104540716539347,101636125032002,125430111937587,81963230963908,84926129581106,83333467665074,127417297154354", "([^,]+)") do
		LUNGE_IDS[id] = true
	end
	SPECIAL_NAMES = {
		["101443662521580"] = true, -- Veil Spear Throw 1
		["127622545856523"] = true, -- Veil Spear Throw 2
		["76744850905644"] = true,  -- Myers Grab
		["71001061734896"] = true,  -- Take Out Spear
		["129669521834246"] = true, -- Put Away Spear
	}
	local DISCOVERED_ATTACK_IDS = {}
	-- Pool serangan per killer dari sawit_deobf_by_tian.lua; build game tidak diketahui
	local ATTACK_IDS = {}
	for id in string.gmatch(table.concat({
		"129626174716003,113691709436161", -- Slasher
		"125430111937587,101636125032002", -- Abys
		"117042998468241,133963973694098", -- Myers
		"84926129581106,81963230963908", -- Veil
		"93902163029544,75618342544502,104540716539347,79310600168078", -- Jeff
		"127417297154354,83333467665074", -- Butcher
		"105374834496520,111920872708571,106871536134254,138720291317243,115244153053858,130593238885843", -- Masked
		"135002183282873,121216847022485", -- Cure
		"113255068724446,74968262036854", -- Hidden
	}, ","), "%d+") do
		ATTACK_IDS[id] = true
	end
	-- ID skill (label dari referensi): tidak pernah diparry
	local SKILL_IDS = {
		["75613723058031"] = true,  -- Kentut
		["100014992013740"] = true, -- Slash (skill)
		["88848807662765"] = true,  -- Leap
		["98163597193511"] = true,  -- Mark
		["134450878841800"] = true, -- Rantai
	}
	local function IsAttackAnim(id)
		if id == nil or id == "" then return false end
		if SKIP_IDS[id] or SPECIAL_NAMES[id] or SKILL_IDS[id] then return false end
		if TUNE.StrictAttackIds then return ATTACK_IDS[id] == true end
		return ATTACK_IDS[id] == true or LUNGE_IDS[id] == true or DISCOVERED_ATTACK_IDS[id] == true
	end

	local function isKillerChar(plr, char)
		if not char or not char.Parent then return false end
		if LP and char == LP.Character then return false end
		if not (char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Head")) then return false end
		local roleP, roleC, teamName = "", "", ""
		pcall(function() if plr then roleP = string.lower(tostring(plr:GetAttribute("Role") or "")) end end)
		pcall(function() roleC = string.lower(tostring(char:GetAttribute("Role") or "")) end)
		if roleP == "killer" or roleC == "killer" then return true end
		if roleP == "survivor" or roleC == "survivor" or roleP == "spectator" or roleC == "spectator" then return false end
		pcall(function() if plr and plr.Team then teamName = string.lower(plr.Team.Name) end end)
		if teamName ~= "" then
			if string.find(teamName, "killer", 1, true) or string.find(teamName, "slasher", 1, true)
				or string.find(teamName, "hunter", 1, true) or string.find(teamName, "monster", 1, true) then
				return true
			end
			if string.find(teamName, "survivor", 1, true) or string.find(teamName, "lobby", 1, true) or string.find(teamName, "spectat", 1, true) then
				return false
			end
		end
		local kf = workspace:FindFirstChild("Killers")
		if kf and char:IsDescendantOf(kf) then return true end
		return false
	end

	-- ===== PARRY CLIENT RESOLVER =====
	local cachedParryControllers = {}
	local clientModule, origClientNew, hookTried = nil, nil, false
	local lastScan = 0

	local function ownedTool(tool)
		if typeof(tool) ~= "Instance" then return false end
		local char = LP.Character
		local bp = LP:FindFirstChildOfClass("Backpack")
		if char and tool:IsDescendantOf(char) then return true end
		if bp and tool:IsDescendantOf(bp) then return true end
		return false
	end

	local function isValidClient(c)
		if type(c) ~= "table" then return false end
		local ok, res = pcall(function()
			if type(c.Parry) ~= "function" then return false end
			local t = rawget(c, "tool")
			if t ~= nil and not ownedTool(t) then return false end
			local char = LP.Character
			local cc = rawget(c, "character")
			if char and cc ~= nil and cc ~= char and type(c._bindCharacter) ~= "function" then
				return false
			end
			return true
		end)
		return ok and res == true
	end

	local function hookClientModule()
		if hookTried then return end
		hookTried = true
		pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			local M = RS:FindFirstChild("Modules")
			local I = M and M:FindFirstChild("Items")
			local P = I and I:FindFirstChild("ParryingDagger")
			local PC = P and P:FindFirstChild("ParryClient")
			if not (PC and type(require) == "function") then return end
			local mod = require(PC)
			if type(mod) ~= "table" or type(mod.new) ~= "function" then return end
			local origNew = mod.new
			mod.new = function(...)
				local c = origNew(...)
				if type(c) == "table" then
					table.insert(cachedParryControllers, 1, c)
					while #cachedParryControllers > 6 do
						table.remove(cachedParryControllers)
					end
				end
				return c
			end
			clientModule, origClientNew = mod, origNew
		end)
	end

	local function pruneClients()
		local keep, seen = {}, {}
		for _, c in ipairs(cachedParryControllers) do
			if not seen[c] and isValidClient(c) then
				seen[c] = true
				keep[#keep + 1] = c
			end
		end
		cachedParryControllers = keep
	end

	-- [FIX LAG] Cek cepat apakah pemain sedang memegang tool apa pun.
	-- Tanpa tool, parry mustahil dilakukan dan scan getgc hanya membuang CPU.
	local function hasAnyOwnedToolNow()
		local function scan(container)
			if not container then return false end
			local kids = container:GetChildren()
			for i = 1, #kids do
				if kids[i]:IsA("Tool") then return true end
			end
			return false
		end
		local bp = LP:FindFirstChildOfClass("Backpack")
		if (LP.Character and LP.Character:FindFirstChild("Parrying Dagger"))
			or (bp and bp:FindFirstChild("Parrying Dagger")) then return true end
		return scan(LP.Character) or scan(bp)
	end

	local function refreshParryControllers(force)
		hookClientModule()
		pruneClients()
		if type(getgc) ~= "function" then return end
		-- [FIX LAG] getgc(true) memindai seluruh memori dan berat di HP kentang.
		-- Lewati kalau tidak ada tool; saat dagger masuk, refresh(force) tetap jalan.
		if not force and not hasAnyOwnedToolNow() then return end
		local now = os.clock()
		local interval = (#cachedParryControllers == 0) and 1.2 or (FeatureState.SlowMode and 20 or 10)
		if not force and (now - lastScan) < interval then return end
		lastScan = now

		local okGc, gc = pcall(getgc, true)
		if not okGc or type(gc) ~= "table" then return end
		local char = LP.Character
		local mine, others = {}, {}
		for i = 1, #gc do
			local obj = gc[i]
			if type(obj) == "table" then
				local sigA = rawget(obj, "cooldownToken") ~= nil and rawget(obj, "isParryOnCooldown") ~= nil
				local sigB = (rawget(obj, "parryEvent") ~= nil or rawget(obj, "daggerFolder") ~= nil)
					and rawget(obj, "tool") ~= nil
				if (sigA or sigB) and isValidClient(obj) then
					if char and rawget(obj, "character") == char then
						mine[#mine + 1] = obj
					else
						others[#others + 1] = obj
					end
				end
			end
		end

		local merged, seen = {}, {}
		local function add(c)
			if not seen[c] and #merged < 6 then
				seen[c] = true
				merged[#merged + 1] = c
			end
		end
		for _, c in ipairs(mine) do add(c) end
		for _, c in ipairs(cachedParryControllers) do add(c) end
		for _, c in ipairs(others) do add(c) end
		cachedParryControllers = merged
	end

	local function watchDaggerEvents()
		local function onAdded(child)
			if child.Name == "Parrying Dagger" then
				task.delay(0.25, function() pcall(refreshParryControllers, true) end)
			end
		end
		local bp = LP:FindFirstChildOfClass("Backpack")
		if bp then track(bp.ChildAdded:Connect(onAdded)) end
		if LP.Character then track(LP.Character.ChildAdded:Connect(onAdded)) end
	end
	watchDaggerEvents()
	track(LP.CharacterAdded:Connect(function(char)
		cachedParryControllers = {}
		track(char.ChildAdded:Connect(function(child)
			if child.Name == "Parrying Dagger" then
				task.delay(0.25, function() pcall(refreshParryControllers, true) end)
			end
		end))
		task.delay(1, function()
			watchDaggerEvents()
			pcall(refreshParryControllers, true)
		end)
	end))

	-- polling ringan + refresh saat respawn / dagger masuk
	task.spawn(function()
		while API.Alive do
			local on = (activeTier() ~= nil)
			API.Enabled = on
			if on then pcall(refreshParryControllers, false) end
			task.wait(0.5)
		end
	end)

	-- ===== PING COMPENSATION =====
	-- PURE: ping halus + jitter. Naik cepat, turun pelan.
	local function netUpdate(net, sample)
		local diff = sample - net.srtt
		local alpha = (diff > 0) and 0.7 or 0.15
		net.jitter = net.jitter * 0.8 + math.abs(diff) * 0.2
		net.srtt = net.srtt + diff * alpha
		return net
	end
	-- PURE: range ekstra = jarak yang ditutup killer selama delay sinyal
	local function rangeBonus(closingSpeed, compSec, maxBonus)
		return math.clamp(closingSpeed * compSec, 0, maxBonus)
	end

	-- PURE: tambahan range dari delay sinyal
	local function autoRange(compSec, speed, maxAdd)
		return math.clamp(compSec * speed, 0, maxAdd)
	end
	local function signalState(srtt, jitter)
		if srtt >= 0.2 or jitter >= 0.06 then return "BURUK" end
		if srtt >= 0.12 or jitter >= 0.02 then return "NAIK" end
		return "STABIL"
	end

	local net = { srtt = 0.05, jitter = 0 }
	local function readPing()
		local ms
		pcall(function() ms = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if not ms or ms <= 0 then
			pcall(function() ms = LP:GetNetworkPing() * 2000 end)
		end
		return (ms or 50) / 1000
	end
	task.spawn(function()
		while API.Alive do
			netUpdate(net, readPing())
			task.wait(0.2)
		end
	end)

	local function pingEff()
		local c = curCfg()
		local extra = c and ((c.PingExtraMs or 0) / 1000) or 0
		return math.min(net.srtt + net.jitter * TUNE.JitterK, TUNE.MaxPingComp) + extra
	end

	local KILLER_ASSUMED_SPEED = 26
	local MAX_PING_BONUS = 14
	local function pingBonus()
		return math.clamp(pingEff() * KILLER_ASSUMED_SPEED, 0, MAX_PING_BONUS)
	end
	local function effectiveRange()
		local c = curCfg()
		local base = c and c.Range or 5
		return base + pingBonus()
	end

	-- jarak 360 derajat: titik terdekat badan killer
	local BODY_PARTS = { "HumanoidRootPart", "Head", "UpperTorso", "Torso", "LowerTorso" }
	local function killerDistance(myRoot, killerChar)
		local best = math.huge
		for _, n in ipairs(BODY_PARTS) do
			local part = killerChar:FindFirstChild(n)
			if part and part:IsA("BasePart") then
				local d = (myRoot.Position - part.Position).Magnitude
				if d < best then best = d end
			end
		end
		return best
	end

	-- ===== HITBOX DETECT (VIP) =====
	local HITBOX_PAD = Vector3.new(2.2, 1.8, 2.2)
	local BODY_BOX_PARTS = {
		"HumanoidRootPart", "Head", "UpperTorso", "LowerTorso", "Torso",
		"LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand",
		"LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
		"Left Arm", "Right Arm", "Left Leg", "Right Leg",
	}
	local function getBodyBounds(char, root)
		local minX, minY, minZ = math.huge, math.huge, math.huge
		local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
		local found = false
		for _, n in ipairs(BODY_BOX_PARTS) do
			local part = char:FindFirstChild(n)
			if part and part:IsA("BasePart") then
				local cf, sz = part.CFrame, part.Size * 0.5
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local ex = math.abs(r.X) * sz.X + math.abs(u.X) * sz.Y + math.abs(l.X) * sz.Z
				local ey = math.abs(r.Y) * sz.X + math.abs(u.Y) * sz.Y + math.abs(l.Y) * sz.Z
				local ez = math.abs(r.Z) * sz.X + math.abs(u.Z) * sz.Y + math.abs(l.Z) * sz.Z
				local pos = cf.Position
				minX = math.min(minX, pos.X - ex); maxX = math.max(maxX, pos.X + ex)
				minY = math.min(minY, pos.Y - ey); maxY = math.max(maxY, pos.Y + ey)
				minZ = math.min(minZ, pos.Z - ez); maxZ = math.max(maxZ, pos.Z + ez)
				found = true
			end
		end
		if not found then
			local pos = root.Position
			minX, maxX = pos.X - 1.8, pos.X + 1.8
			minY, maxY = pos.Y - 3.0, pos.Y + 2.6
			minZ, maxZ = pos.Z - 1.8, pos.Z + 1.8
		end
		local px, py, pz = HITBOX_PAD.X * 0.5, HITBOX_PAD.Y * 0.5, HITBOX_PAD.Z * 0.5
		return Vector3.new(minX - px, minY - py, minZ - pz), Vector3.new(maxX + px, maxY + py, maxZ + pz)
	end

	local function sweptHitboxHit(myChar, myRoot, killerRoot, kVel)
		local bMin, bMax = getBodyBounds(myChar, myRoot)
		local horizon = math.clamp(pingEff() * 0.85 + 0.03, 0.03, 0.14)
		local posRaw = killerRoot.Position
		local posPred = posRaw + (kVel * horizon)
		local look = killerRoot.CFrame.LookVector
		local lookFlat = Vector3.new(look.X, 0, look.Z)
		if lookFlat.Magnitude > 0.05 then
			posPred = posPred + (lookFlat.Unit * math.clamp(kVel.Magnitude * 0.03, 0.15, 1.2))
		end
		local maxBoxDist = math.clamp(3.6 + pingEff() * 2.0, 3.6, 4.8)
		for si = 0, 8 do
			local pt = posRaw:Lerp(posPred, si / 8)
			local clamped = Vector3.new(
				math.clamp(pt.X, bMin.X, bMax.X),
				math.clamp(pt.Y, bMin.Y, bMax.Y),
				math.clamp(pt.Z, bMin.Z, bMax.Z)
			)
			if (pt - clamped).Magnitude <= maxBoxDist then return true end
		end
		return false
	end

	local function threatInRange(myRoot, killerRoot, killerChar)
		local d = killerDistance(myRoot, killerChar)
		local range = effectiveRange()
		if d <= range then return true end

		local okV, v = pcall(function() return killerRoot.AssemblyLinearVelocity end)
		if okV and v then
			local toMe = myRoot.Position - killerRoot.Position
			local flat = Vector3.new(toMe.X, 0, toMe.Z)
			if flat.Magnitude > 0.1 then
				local approach = Vector3.new(v.X, 0, v.Z):Dot(flat.Unit)
				if approach > 0 and (d - math.min(approach * 0.12, 4)) <= range then
					return true
				end
			end
		end

		local c = curCfg()
		if c and c.Hitbox then
			local rawDist = (killerRoot.Position - myRoot.Position).Magnitude
			local myChar = LP.Character
			if myChar and rawDist <= range + 3.5 then
				local okH, hit = pcall(sweptHitboxHit, myChar, myRoot, killerRoot, (okV and v) or Vector3.zero)
				if okH and hit then return true end
			end
		end
		return false
	end

	local lastParryAttempt = 0
	local lastTry = 0
	local busy = false

	local faceToken = 0
	local function faceKiller(myRoot, killerRoot)
		if not (myRoot and killerRoot and killerRoot.Parent) then return end
		local d = killerRoot.Position - myRoot.Position
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude > 0.05 then
			myRoot.CFrame = CFrame.lookAt(myRoot.Position, myRoot.Position + flat)
		end
	end
	local function holdFace(killerRoot)
		faceToken = faceToken + 1
		local mine = faceToken
		task.spawn(function()
			local t0 = os.clock()
			while faceToken == mine and API.Enabled and (os.clock() - t0) < math.max(0.22, pingEff() + 0.1) do
				local c = LP.Character
				faceKiller(c and c:FindFirstChild("HumanoidRootPart"), killerRoot)
				RunService.Heartbeat:Wait()
			end
		end)
	end

	-- return: sukses, diblokir (cooldown / resolving / CanUse=false)
	local function tryClientParry(ctrl, char)
		local blocked = false
		local ok, res = pcall(function()
			local cc = rawget(ctrl, "character")
			if cc ~= nil and cc ~= char and type(ctrl._bindCharacter) == "function" then
				pcall(ctrl._bindCharacter, ctrl, char)
			end
			if ctrl.isParryOnCooldown == true then blocked = true; DBG.LastErr = "cooldown"; return false end
			if ctrl.isParryResolving == true then blocked = true; DBG.LastErr = "resolving"; return false end
			if type(ctrl.CanUse) == "function" and ctrl:CanUse() == false then blocked = true; DBG.LastErr = "CanUse=false"; return false end
			return ctrl:Parry()
		end)
		if ok and res ~= false then return true, false end
		if not blocked then
			DBG.LastErr = (not ok) and ("err:" .. tostring(res)) or ("Parry->" .. tostring(res))
		end
		return false, blocked
	end

	-- Remote parry resmi game: Remotes.Items["Parrying Dagger"].parry
	local function fireParryRemote()
		local ok, fired = pcall(function()
			local rs = game:GetService("ReplicatedStorage")
			local remotes = rs:FindFirstChild("Remotes")
			local items = remotes and remotes:FindFirstChild("Items")
			if not items then return false end
			local dag = items:FindFirstChild("Parrying Dagger") or items:FindFirstChild("ParryingDagger")
			if not dag then
				for _, c in ipairs(items:GetChildren()) do
					local n = string.lower(c.Name)
					if string.find(n, "dagger", 1, true) or string.find(n, "parry", 1, true) then dag = c; break end
				end
			end
			if not dag then return false end
			local ev = dag:FindFirstChild("parry") or dag:FindFirstChild("Parry")
			if not ev then
				for _, c in ipairs(dag:GetChildren()) do
					if c:IsA("RemoteEvent") and string.lower(c.Name) == "parry" then ev = c; break end
				end
			end
			if not ev or not ev:IsA("RemoteEvent") then return false end
			ev:FireServer()
			return true
		end)
		return ok and fired == true
	end

	local function fallbackParry(char, dagger)
		local fired = false
		if typeof(dagger) == "Instance" and dagger:IsA("Tool") and dagger.Parent ~= char and char then
			pcall(function()
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum then hum:EquipTool(dagger) end
			end)
		end
		if fireParryRemote() then fired = true end
		if not fired then
		pcall(function()
			local pg = LP:FindFirstChildOfClass("PlayerGui")
			local mob = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor"))
			local ctl = mob and mob:FindFirstChild("Controls")
			local btn = ctl and (ctl:FindFirstChild("Gui-mob") or ctl:FindFirstChild("action"))
			if btn then
				if type(firesignal) == "function" then
					pcall(function() firesignal(btn.MouseButton1Down) end)
					task.defer(function() pcall(function() firesignal(btn.MouseButton1Up) end) end)
					fired = true
				elseif type(getconnections) == "function" then
					for _, ev in ipairs({ "MouseButton1Down", "MouseButton1Up" }) do
						local okC, cs = pcall(getconnections, btn[ev])
						if okC and type(cs) == "table" then
							for _, cn in ipairs(cs) do
								pcall(function() cn:Fire(); fired = true end)
							end
						end
					end
				end
			end
		end)
		end
		if not fired then
			pcall(function()
				if typeof(dagger) == "Instance" and dagger:IsA("Tool") then
					if dagger.Parent ~= char then dagger.Parent = char end
					dagger:Activate()
					fired = true
				end
			end)
		end
		return fired
	end

	local function findParryTool(char)
		local backpack = LP:FindFirstChildOfClass("Backpack")
		local named = (char and char:FindFirstChild("Parrying Dagger"))
			or (backpack and backpack:FindFirstChild("Parrying Dagger"))
		if named then return named end
		local KEY = { "parry", "dagger", "knife", "blade" }
		local function nameMatch(c)
			local n = string.lower(c.Name)
			for _, k in ipairs(KEY) do
				if string.find(n, k, 1, true) then return true end
			end
			return false
		end
		local bp = LP:FindFirstChildOfClass("Backpack")
		for _, cont in ipairs({ char, bp }) do
			if cont then
				for _, c in ipairs(cont:GetChildren()) do
					if c:IsA("Tool") and nameMatch(c) then return c end
				end
			end
		end
		-- alat apa pun yang sedang dipegang (biasanya dagger)
		if char then
			for _, c in ipairs(char:GetChildren()) do
				if c:IsA("Tool") then return c end
			end
		end
		-- satu-satunya tool di tas
		if bp then
			local only = nil
			for _, c in ipairs(bp:GetChildren()) do
				if c:IsA("Tool") then
					if only ~= nil then only = false; break end
					only = c
				end
			end
			if only then return only end
		end
		return nil
	end

	-- Nama atribut gendong BELUM diketahui; isi dari log "[Parry][attr]", mis. { "NamaAtribut" }
	local CARRY_ATTRIBUTES = {}
	local lastCarriedAt = -math.huge

	local function isCarried()
		local char = LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return false end
		for _, name in ipairs(CARRY_ATTRIBUTES) do
			local v = char:GetAttribute(name)
			if v == nil then v = LP:GetAttribute(name) end
			if v == true then return true end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and (hum.PlatformStand or hum.Sit) then return true end
		for _, plr in ipairs(Players:GetPlayers()) do
			local k = plr ~= LP and plr.Character
			if k and isKillerChar(plr, k) then
				if char:IsDescendantOf(k) then return true end
				local asm = root.AssemblyRootPart
				if asm and asm:IsDescendantOf(k) then return true end
				local kRoot = k:FindFirstChild("HumanoidRootPart")
				if kRoot then
					local d = root.Position - kRoot.Position
					if d.Y >= TUNE.CarryLift and Vector3.new(d.X, 0, d.Z).Magnitude <= TUNE.CarryRadius then
						return true
					end
				end
			end
		end
		return false
	end

	local function carryBlocked()
		local ok, carried = pcall(isCarried)
		if ok and carried then lastCarriedAt = os.clock() end
		return (os.clock() - lastCarriedAt) < TUNE.CarryGraceSec
	end
	-- pantau tiap frame supaya waktu lepas tercatat walau tidak ada serangan
	track(RunService.Heartbeat:Connect(function()
		if API.Enabled then carryBlocked() end
	end))


	local function ExecuteLegitParry(killerRoot)
		if carryBlocked() then DBG.LastErr = "digendong / baru lepas"; return false end
		if busy or not API.Enabled or not LP.Character then return false end
		local now = os.clock()
		if (now - lastTry) < 0.012 then return false end
		if (now - lastParryAttempt) < TUNE.RelockSec then return false end
		lastTry = now
		busy = true
		local didParry = false

		local okRun, runErr = pcall(function()
			local char = LP.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then DBG.LastErr = "darah 0"; return end
			local dagger = findParryTool(char)

			if dagger and dagger:IsA("Tool") and dagger.Parent ~= char then
				pcall(function() hum:EquipTool(dagger) end)
				RunService.Heartbeat:Wait()
				pruneClients()
			end
			if #cachedParryControllers == 0 then refreshParryControllers(true) end

			faceKiller(char:FindFirstChild("HumanoidRootPart"), killerRoot)

			local success, blocked = false, false
			local function tryAll()
				for _, ctrl in ipairs(cachedParryControllers) do
					local good, wait = tryClientParry(ctrl, char)
					blocked = blocked or wait
					if good then success = true; return end
				end
			end
			tryAll()
			if not success and not blocked and (os.clock() - lastScan) > 0.2 then
				refreshParryControllers(true)
				tryAll()
			end

			if not success and not blocked then
				DBG.LastErr = (DBG.LastErr or "?") .. " | fb"
				success = fallbackParry(char, dagger)
			end

			if success then
				didParry = true
				lastParryAttempt = os.clock()
				DBG.LastSuccessAt = lastParryAttempt
				holdFace(killerRoot)
			end
		end)
		if not okRun then DBG.LastErr = "exec: " .. tostring(runErr) end
		busy = false
		return didParry
	end

	-- ===== TRIGGER: tunggu momen pukulan (cek tiap frame) =====
	local pendingTracks = setmetatable({}, { __mode = "k" })
	local handledTracks = setmetatable({}, { __mode = "k" }) -- sudah diparry pada putaran anim ini
	local watchedChars = setmetatable({}, { __mode = "k" })

	local function readTrack(t)
		local ok, playing, tp, len = pcall(function()
			return t.IsPlaying == true, tonumber(t.TimePosition) or 0, tonumber(t.Length) or 0
		end)
		if not ok then return false, 0, 0 end
		return playing, tp, len
	end

	local function isSafeKillerAttack(track, char)
		local id, name, prio = "", "", nil
		pcall(function()
			id = string.match(tostring(track.Animation and track.Animation.AnimationId or ""), "%d+") or ""
			name = string.lower(tostring(track.Name or "") .. " " .. tostring(track.Animation and track.Animation.Name or ""))
			prio = track.Priority
		end)
		if id == "" or SKIP_IDS[id] or SPECIAL_NAMES[id] then return false, id end
		for _, bad in ipairs({ "idle", "walk", "run", "sprint", "strafe", "jump", "fall", "land", "swim", "climb", "sit", "crouch", "emote", "dance", "stun", "carry", "hook", "generator", "repair", "vault", "pallet", "spear", "throw" }) do
			if string.find(name, bad, 1, true) then return false, id end
		end
		for _, kw in ipairs({ "attack", "slash", "swing", "hit", "lunge", "strike", "stab", "cleave", "chop", "bite", "claw" }) do
			if string.find(name, kw, 1, true) then return true, id end
		end
		if TUNE.LearnByPriority and (prio == Enum.AnimationPriority.Action or prio == Enum.AnimationPriority.Action2
			or prio == Enum.AnimationPriority.Action3 or prio == Enum.AnimationPriority.Action4) then
			return true, id
		end
		return false, id
	end

	-- PURE: posisi anim (detik) saat parry harus dikirim
	local function computeFireTp(hitTp, rttSec, leadSec, speed)
		return math.max(0.02, hitTp - (rttSec + leadSec) * speed)
	end

	local function trackSpeed(t)
		local ok, sp = pcall(function() return t.Speed end)
		if ok and type(sp) == "number" and sp > 0.05 and sp < 10 then return sp end
		return 1
	end

	-- PURE: apakah serangan akan sampai ke badan kita
	local function attackReachesMe(gap, aimDot, closing, horizon, reach, tune)
		local predicted = gap - rangeBonus(closing, horizon, tune.MaxRangeBonus)
		if predicted > reach then return false end
		return (gap <= tune.PointBlank and aimDot >= tune.PointBlankMinDot) or aimDot >= tune.MinAimDot
	end

	-- jarak root killer ke bagian badan kita yang terdekat, plus arah hadapnya
	local function bodyThreat(myChar, myRoot, kRoot)
		local best, target = math.huge, myRoot.Position
		for _, name in ipairs(BODY_BOX_PARTS) do
			local part = myChar:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				local d = (part.Position - kRoot.Position).Magnitude
				if d < best then best, target = d, part.Position end
			end
		end
		if best == math.huge then best = (myRoot.Position - kRoot.Position).Magnitude end
		local to = target - kRoot.Position
		local look = kRoot.CFrame.LookVector
		local toFlat, lookFlat = Vector3.new(to.X, 0, to.Z), Vector3.new(look.X, 0, look.Z)
		local aimDot = 1
		if toFlat.Magnitude > 0.1 and lookFlat.Magnitude > 0.05 then
			aimDot = lookFlat.Unit:Dot(toFlat.Unit)
		end
		return best, aimDot, toFlat
	end

	-- anim yang sedang di-fade-out = serangan dibatalkan
	local function isCancelled(t)
		local ok, weight = pcall(function() return t.WeightTarget end)
		return ok and type(weight) == "number" and weight <= 0.01
	end

	local function median(list, key)
		local v = {}
		for i = 1, #list do v[i] = list[i][key] end
		table.sort(v)
		return v[math.floor((#v + 1) / 2)]
	end

	-- Darah berkurang: cari satu anim serangan yang sedang jalan di dekat kita
	local function learnFromHit()
		local myChar = LP.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myRoot then return end
		local found, count = nil, 0
		for char in pairs(watchedChars) do
			local hum = char.Parent and char:FindFirstChildOfClass("Humanoid")
			local anim = hum and hum:FindFirstChildOfClass("Animator")
			if anim then
				local dist = killerDistance(myRoot, char)
				if dist <= 20 then
					for _, t in ipairs(anim:GetPlayingAnimationTracks()) do
						local isPlay, tp = readTrack(t)
						local id = string.match(tostring(t.Animation and t.Animation.AnimationId or ""), "%d+") or ""
						if isPlay and tp > 0.02 and tp <= 2.5 and IsAttackAnim(id) then
							count = count + 1
							found = { id = id, tp = tp, reach = dist }
						end
					end
				end
			end
		end
		if count ~= 1 then
			return
		end
		local list = hitSamples[found.id] or {}
		hitSamples[found.id] = list
		list[#list + 1] = found
		if #list > TUNE.MaxSamples then table.remove(list, 1) end
		HIT_DATA[found.id] = { tp = median(list, "tp"), reach = median(list, "reach"), n = #list }
	end

	local healthConn = nil
	local function watchHealth(char)
		task.spawn(function()
			local hum = char:WaitForChild("Humanoid", 5)
			if not hum or not API.Alive or LP.Character ~= char then return end
			if healthConn then healthConn:Disconnect() end
			local last = hum.Health
			healthConn = track(hum.HealthChanged:Connect(function(h)
				local dropped = h < last
				last = h
				if dropped and API.Alive then pcall(learnFromHit) end
			end))
		end)
	end
	if LP.Character then watchHealth(LP.Character) end
	track(LP.CharacterAdded:Connect(watchHealth))

	local function monitorAttack(char, track)
		if not API.Enabled or not char or not char.Parent then return end
		if pendingTracks[track] or handledTracks[track] then return end
		if not curCfg() then return end
		local playing = select(1, readTrack(track))
		if not playing then return end
		pendingTracks[track] = true
		local startT = os.clock()
		local trackAnimId = string.match(tostring(track.Animation and track.Animation.AnimationId or ""), "%d+") or ""
		if trackAnimId ~= "" then
			DBG.LastAnimId = trackAnimId
			DBG.LastAnimAt = os.clock()
			DBG.SeenAnims[trackAnimId] = true
		end
		task.spawn(function()
			local lastPos, lastT, velEst = nil, 0, nil
			local aimedEarly = false
			local frameDt = 1 / 60
			while API.Alive and API.Enabled do
				local cfg = curCfg()
				if not cfg then break end
				local isPlay, tp, len = readTrack(track)
				if not isPlay then break end
				local rule = VIP_MODES[T.vip.Mode]
				local data = rule.Learned and HIT_DATA[trackAnimId] or nil
				if data and data.n and data.n < LEARN_MIN_SAMPLES then data = nil end
				local maxTp = data and math.max(1.25, data.tp + 0.1) or 1.25
				if (os.clock() - startT) > maxTp + 0.35 then break end
				if tp > maxTp or (len > 0.1 and tp >= len - 0.01) then break end
				local myChar = LP.Character
				local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
				local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
				if not (myChar and myHRP and myHum and myHum.Health > 0) then break end
				local kHRP = char:FindFirstChild("HumanoidRootPart")
				if not (kHRP and kHRP.Parent) then break end
				local now = os.clock()
				local pos = kHRP.Position
				if lastPos and now > lastT then
					local v = (pos - lastPos) / (now - lastT)
					velEst = velEst and (velEst * 0.35 + v * 0.65) or v
				else
					velEst = kHRP.AssemblyLinearVelocity
				end
				lastPos, lastT = pos, now

				-- diputuskan di awal ayunan: menoleh belakangan = fake hit
				if not aimedEarly then
					local startGap, startDot = bodyThreat(myChar, myHRP, kHRP)
					local early = (now - startT) <= rule.AimDecideSec + math.min(net.jitter, 0.1)
					if early and (startDot >= rule.MinAimDot or (startGap <= rule.PointBlank and startDot >= rule.PointBlankMinDot)) then
						aimedEarly = true
					elseif not early then
						handledTracks[track] = true -- dibuka lagi saat anim diputar ulang
						DBG.LastErr = "fake: tidak mengarah saat mulai"
						break
					end
				end

				local ping = pingEff()
				local speed = trackSpeed(track)
				local targetTp
				if data then
					targetTp = computeFireTp(data.tp, ping * rule.RttScale, rule.LeadMs / 1000, speed)
				else
					-- anim belum dipelajari: pakai slider Timing
					targetTp = math.max(0, (math.clamp(tonumber(cfg.TimingMs) or 0, 0, 400) / 1000) - (cfg.TimingAuto and ping or 0))
				end
				-- bulatkan ke frame terdekat
				if tp + frameDt * speed * 0.5 >= targetTp then
					local gap, aimDot, toFlat = bodyThreat(myChar, myHRP, kHRP)
					local closing = 0
					if toFlat.Magnitude > 0.1 and velEst then
						closing = (velEst - myHRP.AssemblyLinearVelocity):Dot(toFlat.Unit)
					end
					local pingAdd = cfg.RangeAuto and autoRange(ping, rule.AutoRangeSpeed, rule.AutoRangeMax) or 0
					local horizon, reach = ping + rule.SwingSec, cfg.Range + pingAdd
					local lastTp = rule.MaxFireTp
					if data then
						horizon = math.max(0, data.tp - tp) / speed + ping
						reach = math.max(cfg.Range, data.reach + rule.ReachPad) + pingAdd
						lastTp = data.tp + 0.1
					end
					DBG.RangeBonus = pingAdd + rangeBonus(closing, horizon, rule.MaxRangeBonus)
					local connects = aimedEarly and tp <= lastTp
						and (os.clock() - startT) >= rule.FakeConfirmSec
						and not isCancelled(track)
						and (attackReachesMe(gap, aimDot, closing, horizon, reach, rule)
							or (cfg.Hitbox and aimDot >= rule.MinAimDot and threatInRange(myHRP, kHRP, char)))
					if connects then
						DBG.Attempts = DBG.Attempts + 1
						DBG.LastAttemptAt = os.clock()
						if ExecuteLegitParry(kHRP) then
							handledTracks[track] = true
							DBG.LastSuccessAnim = trackAnimId
							DBG.LastSuccessTp = tp
							break
						end
					end
				end
				frameDt = RunService.Heartbeat:Wait()
			end
			pendingTracks[track] = nil
		end)
	end

	local hookedAnimators = setmetatable({}, { __mode = "k" })
	local function hookAnimator(anim, char)
		if not anim or hookedAnimators[anim] then return end
		hookedAnimators[anim] = true
		pcall(function()
			track(anim.AnimationPlayed:Connect(function(t)
				handledTracks[t] = nil
				if not API.Enabled then return end
				pcall(function()
					local id = string.match(tostring(t.Animation and t.Animation.AnimationId or ""), "%d+") or ""
					if id == "" then return end
					if TUNE.StrictAttackIds and not IsAttackAnim(id) then
						return
					end
					if not IsAttackAnim(id) then
						-- pelajari anim serangan killer baru
						local safe, sid = isSafeKillerAttack(t, char)
						if safe and sid ~= "" then DISCOVERED_ATTACK_IDS[sid] = true end
						if not IsAttackAnim(id) then return end
					end
					DBG.LastAnimId = id
					DBG.LastAnimAt = os.clock()
					DBG.SeenAnims[id] = true
					local myChar = LP.Character
					local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
					local kRoot = char:FindFirstChild("HumanoidRootPart")
					if myRoot and kRoot then
						monitorAttack(char, t)
					end
				end)
			end))
		end)
	end

	local function addKillerChar(char, plr)
		if not char or not char.Parent or watchedChars[char] then return end
		if not isKillerChar(plr, char) then return end
		watchedChars[char] = true
		task.spawn(function()
			local hum = char:WaitForChild("Humanoid", 5)
			if not hum then return end
			local anim = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
			if anim then hookAnimator(anim, char) end
		end)
	end

	local function CheckPlayerParry(plr)
		if plr == LP then return end
		local function bind(char) task.spawn(addKillerChar, char, plr) end
		if plr.Character then bind(plr.Character) end
		track(plr.CharacterAdded:Connect(bind))
	end
	for _, plr in ipairs(Players:GetPlayers()) do CheckPlayerParry(plr) end
	track(Players.PlayerAdded:Connect(CheckPlayerParry))

	-- pemindai ringan: kenali killer yang baru masuk / peran yang baru di-set,
	-- dan tangkap serangan yang sudah berjalan
	task.spawn(function()
		while API.Alive do
			if API.Enabled then
				pcall(function()
					local plrs = Players:GetPlayers()
					for i = 1, #plrs do
						local plr = plrs[i]
						if plr ~= LP and plr.Character then addKillerChar(plr.Character, plr) end
					end
					local kf = workspace:FindFirstChild("Killers")
					if kf then
						for _, d in ipairs(kf:GetChildren()) do
							if d:IsA("Model") then addKillerChar(d, nil) end
						end
					end
					local myChar = LP.Character
					local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
					if myRoot then
						for char in pairs(watchedChars) do
							if char.Parent then
								local kRoot = char:FindFirstChild("HumanoidRootPart")
								if kRoot then
									local hum = char:FindFirstChildOfClass("Humanoid")
									local anim = hum and hum:FindFirstChildOfClass("Animator")
									if anim then
										for _, t in ipairs(anim:GetPlayingAnimationTracks()) do
											local isPlay, tp = readTrack(t)
											if isPlay and tp < 0.3 then
												local id = string.match(tostring(t.Animation and t.Animation.AnimationId or ""), "%d+") or ""
												if IsAttackAnim(id) then
													DBG.LastAnimId = id
													DBG.LastAnimAt = os.clock()
													DBG.SeenAnims[id] = true
													monitorAttack(char, t)
												end
											end
										end
									end
								end
							end
						end
					end
				end)
			end
			task.wait(0.15)
		end
	end)

	-- pre-equip dagger selama Auto Parry ON supaya parry tidak telat karena equip
	task.spawn(function()
		while API.Alive do
			if API.Enabled then
				pcall(function()
					local char = LP.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if char and hum and hum.Health > 0 then
						local dagger = findParryTool(char)
						if dagger and dagger:IsA("Tool") and dagger.Parent ~= char then
							pcall(function() hum:EquipTool(dagger) end)
							if dagger.Parent ~= char then
								pcall(function() dagger.Parent = char end)
							end
						end
					end
				end)
			end
			task.wait(0.25)
		end
	end)

	-- ===== RING VISUAL: adornment tipis, tanpa Part, cukup ubah CFrame per frame =====
	local RING_NAME = "HanxAutoParryRing"
	local RING_Y = -2.55
	local RING_WIDTH = 0.12
	local ringFolder, ringBase, ringArc, ringArc2, ringGlow = nil, nil, nil, nil, nil
	local ringT = 0

	local function hideRing()
		if ringFolder then
			pcall(function() ringFolder:Destroy() end)
		end
		ringFolder, ringBase, ringArc, ringArc2, ringGlow = nil, nil, nil, nil, nil
	end

	local function newRing(name, color, transparency, angle)
		local ad = Instance.new("CylinderHandleAdornment")
		ad.Name = name
		ad.Adornee = workspace.Terrain
		ad.Color3 = color
		ad.Transparency = transparency
		ad.Angle = angle
		ad.Height = 0.04
		ad.ZIndex = 1
		ad.Parent = ringFolder
		return ad
	end

	local function buildRing()
		hideRing()
		ringFolder = Instance.new("Folder")
		ringFolder.Name = RING_NAME
		ringFolder.Parent = workspace.CurrentCamera
		ringBase = newRing("Base", Color3.fromRGB(150, 240, 255), 0.6, 360)
		ringArc = newRing("Arc", Color3.fromRGB(90, 240, 255), 0, 85)
		ringArc2 = newRing("Arc2", Color3.fromRGB(180, 130, 255), 0, 85)
		ringGlow = newRing("Glow", Color3.fromRGB(120, 180, 255), 0.82, 360)
	end

	local function setRing(ad, cf, radius, width)
		ad.Radius = radius
		ad.InnerRadius = math.max(0, radius - (width or RING_WIDTH))
		ad.CFrame = cf
	end

	local function updateRingVisual(dt)
		local tier = activeTier()
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (tier and API.Enabled and API.RingOn and hrp and hum and hum.Health > 0) then
			if ringFolder then hideRing() end
			return
		end
		if not (ringFolder and ringFolder.Parent) then buildRing() end
		local radius = math.clamp(T[tier].Range, 2, 34)
		local center = CFrame.new(hrp.Position + Vector3.new(0, RING_Y, 0))
		-- sumbu silinder adornment = Z, diputar supaya rebah di lantai
		local flat = CFrame.Angles(math.rad(90), 0, 0)
		setRing(ringBase, center * flat, radius)
		local vip = tier == "vip"
		ringArc.Visible, ringArc2.Visible, ringGlow.Visible = vip, vip, vip
		if vip then
			ringT = (ringT + dt) % (math.pi * 20)
			local spin = ringT * 1.6
			setRing(ringArc, center * CFrame.Angles(0, spin, 0) * flat, radius + 0.02, 0.22)
			setRing(ringArc2, center * CFrame.Angles(0, spin + math.pi, 0) * flat, radius + 0.02, 0.22)
			setRing(ringGlow, center * flat, radius - 0.15, 0.7)
			ringGlow.Transparency = 0.83 + 0.07 * math.sin(ringT * 2.4)
		end
	end

	track(RunService.RenderStepped:Connect(function(dt)
		if not API.Alive then return end
		local ok, err = pcall(updateRingVisual, dt or 0.016)
		if not ok then
			DBG.LastErr = "ring: " .. tostring(err)
			pcall(hideRing)
		end
	end))

	-- ===== API =====
	function API.Refresh()
		API.Enabled = (activeTier() ~= nil)
		if API.Enabled then task.spawn(function() pcall(refreshParryControllers, true) end) end
	end
	function API.SetFree(v)
		API.FreeOn = (v == true)
		API.Refresh()
	end
	function API.SetVip(v)
		if v == true and not isVipUnlocked() then
			API.VipOn = false
			API.Refresh()
			return
		end
		API.VipOn = (v == true)
		API.Refresh()
	end
	function API.SetFreeRange(v) T.free.Range = math.clamp(tonumber(v) or 9, 1, 30) end
	function API.SetFreeTiming(ms) T.free.TimingMs = math.clamp(tonumber(ms) or 150, 0, 400) end
	function API.SetRing(v) API.RingOn = (v == true) end
	function API.SetFreeRangeAuto(v) T.free.RangeAuto = (v == true) end
	function API.SetFreeTimingAuto(v) T.free.TimingAuto = (v == true) end
	function API.SetVipRangeAuto(v) T.vip.RangeAuto = (v == true) end
	function API.SetVipTimingAuto(v) T.vip.TimingAuto = (v == true) end
	function API.SetVipMode(m) if VIP_MODES[m] then T.vip.Mode = m end end
	function API.SetVipRange(v) T.vip.Range = math.clamp(tonumber(v) or 5, 1, 30) end
	function API.SetVipTiming(ms) T.vip.TimingMs = math.clamp(tonumber(ms) or 150, 0, 400) end
	function API.SetVipHitbox(v) T.vip.Hitbox = (v == true); T.free.Hitbox = T.vip.Hitbox end
	function API.SetVipPing(ms) T.vip.PingExtraMs = math.clamp(tonumber(ms) or 0, 0, 150) end
	function API.GetClientCount()
		return #cachedParryControllers
	end
	function API.GetTier()
		return activeTier()
	end
	function API.GetFreeConfig()
		return T.free.Range, T.free.TimingMs
	end
	function API.GetVipMode() return T.vip.Mode end
	function API.NextVipMode()
		local at = table.find(VIP_MODE_ORDER, T.vip.Mode) or 1
		T.vip.Mode = VIP_MODE_ORDER[at % #VIP_MODE_ORDER + 1]
		return T.vip.Mode
	end
	function API.GetVipConfig()
		return T.vip.Range, T.vip.TimingMs, T.vip.Hitbox, T.vip.PingExtraMs
	end
	function API.GetDebug()
		local pending = 0
		for _ in pairs(pendingTracks) do pending = pending + 1 end
		local watched = 0
		for ch in pairs(watchedChars) do
			if ch.Parent then watched = watched + 1 end
		end
		local daggerOn = false
		local char = LP.Character
		if char then
			local d = findParryTool(char)
			daggerOn = (d ~= nil and d.Parent == char)
		end
		local now = os.clock()
		return {
			enabled = API.Enabled,
			tier = activeTier(),
			pingMs = net.srtt * 1000,
			jitterMs = net.jitter * 1000,
			compMs = pingEff() * 1000,
			rangeBonus = DBG.RangeBonus or 0,
			signal = signalState(net.srtt, net.jitter),
			clients = #cachedParryControllers,
			watched = watched,
			pending = pending,
			dagger = daggerOn,
			lastAnim = DBG.LastAnimId,
			lastAnimAgo = (DBG.LastAnimAt > 0) and (now - DBG.LastAnimAt) or -1,
			lastSuccessAgo = (DBG.LastSuccessAt > 0) and (now - DBG.LastSuccessAt) or -1,
			lastSuccessAnim = DBG.LastSuccessAnim,
			lastSuccessTp = DBG.LastSuccessTp,
			attempts = DBG.Attempts,
			lastAttemptAgo = (DBG.LastAttemptAt > 0) and (now - DBG.LastAttemptAt) or -1,
			lastErr = DBG.LastErr,
			ctrlInfo = (function()
				local c = cachedParryControllers[1]
				if not c then return "none" end
				local parts = {}
				local function add(k, v) parts[#parts + 1] = k .. "=" .. tostring(v) end
				pcall(function() add("Parry", type(c.Parry)) end)
				pcall(function() add("CanUse", type(c.CanUse)) end)
				pcall(function() add("cd", c.isParryOnCooldown) end)
				pcall(function() add("res", c.isParryResolving) end)
				pcall(function() add("tool", rawget(c, "tool") ~= nil) end)
				pcall(function() add("char", rawget(c, "character") == LP.Character) end)
				pcall(function() add("pe", rawget(c, "parryEvent") and rawget(c, "parryEvent").Name or "nil") end)
				pcall(function() add("eq", tostring(LP:GetAttribute("EquippedItem"))) end)
				return table.concat(parts, " ")
			end)(),
			animIds = (function()
				local list = {}
				for id in pairs(DBG.SeenAnims) do if not string.find(id, "skip", 1, true) then list[#list + 1] = id end end
				table.sort(list)
				return table.concat(list, ", ")
			end)(),
		}
	end
	function API.Destroy()
		API.Alive = false
		API.Enabled = false
		pcall(hideRing)
		if clientModule and origClientNew then
			pcall(function() clientModule.new = origClientNew end)
		end
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	end

	SharedEnv.HanxAutoParry = API
	return API
end)()

-- ============================================================================
-- HANX NO FALL DAMAGE -- tahan health saat kena fall damage
-- ============================================================================
HanxNoFallDamage = (function()
	local API = { On = false, CharConn = nil, HumConns = {}, LastVelY = setmetatable({}, { __mode = "k" }) }

	local function clearHumConns()
		for i = 1, #API.HumConns do
			pcall(function() API.HumConns[i]:Disconnect() end)
		end
		table.clear(API.HumConns)
	end

	local function hookHumanoid(hum, char)
		if not hum or not char then return end
		local lastHealth = hum.Health

		table.insert(API.HumConns, hum.StateChanged:Connect(function(_, new)
			if not API.On then return end
			if new == Enum.HumanoidStateType.Landed then
				local preLandHealth = hum.Health
				task.defer(function()
					if not API.On or not hum or not hum.Parent then return end
					if hum.Health < preLandHealth then
						hum.Health = math.min(preLandHealth, hum.MaxHealth)
					end
				end)
			end
		end))

		table.insert(API.HumConns, hum.HealthChanged:Connect(function(newHealth)
			if not API.On then
				lastHealth = newHealth
				return
			end
			local dropped = lastHealth - newHealth
			local root = char:FindFirstChild("HumanoidRootPart")
			local velY = API.LastVelY[char]
			if root then
				local v = root.AssemblyLinearVelocity
				velY = v and v.Y or velY
			end
			local fellFast = velY and velY < -60
			if dropped > 0 and fellFast and hum:GetState() ~= Enum.HumanoidStateType.Dead then
				local keep = lastHealth
				task.defer(function()
					if not API.On or not hum or not hum.Parent then return end
					if hum.Health < keep then
						hum.Health = math.min(keep, hum.MaxHealth)
					end
				end)
			end
			lastHealth = newHealth
		end))
	end

	local function hookCharacter(char)
		if not char then return end
		clearHumConns()
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if hum then hookHumanoid(hum, char) end
		table.insert(API.HumConns, char.ChildAdded:Connect(function(child)
			if API.On and child:IsA("Humanoid") then hookHumanoid(child, char) end
		end))
		if root then
			table.insert(API.HumConns, RunService.Heartbeat:Connect(function()
				if not API.On or not char.Parent then return end
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if hrp then
					local v = hrp.AssemblyLinearVelocity
					API.LastVelY[char] = v and v.Y or 0
				end
			end))
		end
	end

	function API.Set(on)
		on = (on == true)
		if API.On == on then return end
		API.On = on
		if on then
			if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
			if not API.CharConn then
				API.CharConn = LocalPlayer.CharacterAdded:Connect(function(char)
					if API.On then hookCharacter(char) end
				end)
			end
		else
			clearHumConns()
			if API.CharConn then
				pcall(function() API.CharConn:Disconnect() end)
				API.CharConn = nil
			end
		end
	end

	SharedEnv.HanxNoFallDamage = API
	return API
end)()

-- ============================================================================
-- HANX FAKE PERKS -- logic sama dengan BolongHub: Perk Cooldown, Quick Recovery,
-- Perfect Landing, Adrenaline Rush (speed boost lewat attribute speedboost)
-- ============================================================================
HanxFakePerks = (function()
	local CollectionService = game:GetService("CollectionService")
	local API = {
		Enabled = false,
		Cooldown = 10,
		On = {},
		Buffs = {},
		Conns = {},
		LastEnd = 0,
		MinFallTime = 0.25,
		MinFallDrop = 3,
		VaultWindow = 1,
	}

	local function getUserGui()
		return LocalPlayer:FindFirstChild("PlayerGui")
	end

	local function isKiller()
		local team = ""
		pcall(function()
			team = LocalPlayer.Team and string.lower(tostring(LocalPlayer.Team.Name)) or ""
		end)
		if string.find(team, "killer", 1, true) then return true end
		local char = LocalPlayer.Character
		if char then
			local ok, k = pcall(function() return char:GetAttribute("IsKiller") end)
			if ok and k == true then return true end
		end
		return false
	end

	local function totalBuff()
		local total = 0
		local now = tick()
		for _, b in pairs(API.Buffs or {}) do
			if now < b.endTime then
				total = total + b.amt
			end
		end
		return total
	end

	local function applySpeed()
		if isKiller() then return end
		local char = LocalPlayer.Character
		local total = totalBuff()
		if char then
			pcall(function()
				char:SetAttribute("speedboost", total > 0 and 1 + total / 14 or 1)
			end)
		end
	end

	local function notifyBuff(name, amt, dur)
		pcall(function()
			local pg = getUserGui()
			if not pg then return end
			local gui = pg:FindFirstChild("HanxFakePerksToast")
			if not gui then
				gui = Instance.new("ScreenGui")
				gui.Name = "HanxFakePerksToast"
				gui.ResetOnSpawn = false
				gui.IgnoreGuiInset = true
				gui.Parent = pg
			end
			local old = gui:FindFirstChild("Toast")
			if old then old:Destroy() end
			local lbl = Instance.new("TextLabel")
			lbl.Name = "Toast"
			lbl.BackgroundColor3 = Color3.fromRGB(18, 18, 30)
			lbl.BackgroundTransparency = 0.12
			lbl.BorderSizePixel = 0
			lbl.Size = UDim2.fromOffset(330, 44)
			lbl.Position = UDim2.new(0.5, -165, 1, -150)
			lbl.Text = "[Fake Perks] " .. name .. " Aktif! +" .. math.floor(amt / 14 * 100) .. "% Speed (" .. dur .. "s)"
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 13
			lbl.TextWrapped = true
			lbl.Parent = gui
			task.delay(2.4, function()
				if lbl and lbl.Parent then lbl:Destroy() end
			end)
		end)
	end

	local function tryBuff(name, amt, dur)
		if isKiller() then return end
		if API.Buffs[name] then return end
		if tick() - API.LastEnd < (API.Cooldown or 10) and next(API.Buffs) == nil then return end
		API.Buffs[name] = { amt = amt, endTime = tick() + dur }
		if name == "PerfectLanding" then
			API.PLAnnounced = false
		end
		applySpeed()
		notifyBuff(name, amt, dur)
	end

	local function disconnect(name)
		local list = API.Conns[name]
		if list then
			for _, c in ipairs(list) do
				pcall(function() c:Disconnect() end)
			end
			API.Conns[name] = nil
		end
	end

	local function addConn(name, conn)
		if conn == nil then return end
		if not API.Conns[name] then API.Conns[name] = {} end
		table.insert(API.Conns[name], conn)
	end

	local function onCharacter(name, fn)
		addConn(name, LocalPlayer.CharacterAdded:Connect(fn))
		local cur = LocalPlayer.Character
		if cur then pcall(fn, cur) end
	end

	function API.MarkVault()
		API.VaultUntil = tick() + (API.VaultWindow or 1)
	end

	local function isDoingAction()
		local char = LocalPlayer.Character
		if not char then return false end
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and CollectionService:HasTag(root, "doing action") then
			return true
		end
		return false
	end

	function API.IsVaultNow()
		if (API.VaultUntil or 0) > tick() then return true end
		local char = LocalPlayer.Character
		if not char then return true end
		local checkInterrable = char:FindFirstChild("CheckInterrable")
		if checkInterrable and checkInterrable:GetAttribute("isVaulting") then return true end
		if isDoingAction() then return true end
		if char:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") then return true end
		return false
	end

	if not API.VaultHooked then
		API.VaultHooked = true
		pcall(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local window = remotes and remotes:FindFirstChild("Window")
			local vaultEvent = window and window:FindFirstChild("VaultEvent")
			if vaultEvent and vaultEvent.OnClientEvent then
				API.VaultConn = vaultEvent.OnClientEvent:Connect(function()
					API.VaultUntil = tick() + (API.VaultWindow or 1)
				end)
			end
		end)
	end

	function API.SetCooldown(v)
		API.Cooldown = math.clamp(tonumber(v) or 10, 0, 60)
	end

	function API.SetPerk(name, state)
		if not API.Enabled then state = false end
		API.On[name] = state and true or false
		if not state then
			disconnect(name)
			API.Buffs[name] = nil
			if name == "PerfectLanding" then
				API.PLAnnounced = false
			end
			applySpeed()
			return
		end
		if name == "QuickRecovery" then
			local function onEvent(_, sprintFlag)
				if not API.On.QuickRecovery then return end
				if sprintFlag ~= true then return end
				tryBuff("QuickRecovery", 5.6, 3)
			end
			pcall(function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local window = remotes and remotes:FindFirstChild("Window")
				local vaultBindable = window and window:FindFirstChild("Vaultbindable")
				if vaultBindable and vaultBindable:IsA("BindableEvent") then
					addConn(name, vaultBindable.Event:Connect(onEvent))
				end
			end)
		elseif name == "PerfectLanding" then
			onCharacter(name, function(ch)
				local hum = ch:FindFirstChildOfClass("Humanoid")
				if not hum then return end
				local root = ch:FindFirstChild("HumanoidRootPart")
				API.WasFalling = false
				API.FallStart = 0
				API.FallY = 0
				local landingStates = {
					[Enum.HumanoidStateType.Landed] = true,
					[Enum.HumanoidStateType.Running] = true,
				}
				local fallCancelStates = {
					[Enum.HumanoidStateType.Swimming] = true,
					[Enum.HumanoidStateType.Climbing] = true,
					[Enum.HumanoidStateType.Physics] = true,
					[Enum.HumanoidStateType.Seated] = true,
				}
				addConn(name, hum.StateChanged:Connect(function(_, new)
					if not API.On.PerfectLanding then return end
					if new == Enum.HumanoidStateType.Freefall then
						API.WasFalling = true
						API.FallStart = tick()
						API.FallY = root and root.Position.Y or 0
					elseif API.WasFalling and landingStates[new] then
						API.WasFalling = false
						if API.IsVaultNow() then return end
						if tick() - (API.FallStart or 0) < (API.MinFallTime or 0.25) then return end
						if root then
							local drop = (API.FallY or root.Position.Y) - root.Position.Y
							if drop < (API.MinFallDrop or 3) then return end
						end
						tryBuff("PerfectLanding", 5.6, 3)
					elseif API.WasFalling and fallCancelStates[new] then
						API.WasFalling = false
					end
				end))
			end)
		elseif name == "AdrenalineRush" then
			onCharacter(name, function(ch)
				local hum = ch:FindFirstChildOfClass("Humanoid")
				if not hum then return end
				local lastHealth = hum.Health
				addConn(name, hum.HealthChanged:Connect(function(newHP)
					if API.On.AdrenalineRush and newHP < lastHealth and newHP <= 50 and newHP > 0 then
						tryBuff("AdrenalineRush", 4, 5)
					end
					lastHealth = newHP
				end))
			end)
		end
	end

	function API.Set(on)
		on = (on == true)
		if API.Enabled == on then return end
		API.Enabled = on
		if not on then
			for name, active in pairs(API.On) do
				if active then pcall(API.SetPerk, name, false) end
			end
			API.On = {}
			for name in pairs(API.Conns) do disconnect(name) end
			API.Buffs = {}
			applySpeed()
		end
	end

	function API.ReArm()
		for name, active in pairs(API.On or {}) do
			if active then
				pcall(API.SetPerk, name, false)
				pcall(API.SetPerk, name, true)
			end
		end
	end

	if not API.LoopStarted then
		API.LoopStarted = true
		local acc = 0
		RunService.Heartbeat:Connect(function(dt)
			acc = acc + dt
			if acc < 0.1 then return end
			acc = 0
			if next(API.Buffs) == nil then return end
			local now = tick()
			local ended = false
			for k, b in pairs(API.Buffs) do
				if now >= b.endTime then
					API.Buffs[k] = nil
					ended = true
				end
			end
			if ended and next(API.Buffs) == nil then
				API.LastEnd = now
			end
			local pl = API.Buffs.PerfectLanding
			if pl and now < pl.endTime then
				local char = LocalPlayer.Character
				if char then
					pcall(function()
						if char:GetAttribute("MovementLocked") then
							char:SetAttribute("MovementLocked", false)
							if not API.PLAnnounced then
								API.PLAnnounced = true
							end
						end
					end)
				end
			end
			applySpeed()
		end)
	end

	SharedEnv.HanxFakePerks = API
	return API
end)()

-- ============================================================================
-- HANX KILLER TOOLS -- logic sama dengan BolongHub: Anti Blind, Anti Looping,
-- Aimlock M1 Killer, Aimlock M2 Skill Hidden, Killer Perks Info
-- ============================================================================
HanxKillerTools = (function()
	local CollectionService = game:GetService("CollectionService")
	local API = {}

	-- ===== ROLE HELPER =====
	local function roleOf(plr)
		if not plr then return "survivor" end
		local okT, teamName = pcall(function()
			return plr.Team and plr.Team.Name or ""
		end)
		if okT and type(teamName) == "string" and string.find(string.lower(teamName), "killer", 1, true) then
			return "killer"
		end
		local char = plr.Character
		if char then
			local okA, r = pcall(function() return char:GetAttribute("Role") end)
			if okA and type(r) == "string" and string.lower(r) == "killer" then return "killer" end
			local okB, k = pcall(function() return char:GetAttribute("IsKiller") end)
			if okB and k == true then return "killer" end
		end
		local okP, pk = pcall(function() return plr:GetAttribute("IsKiller") end)
		if okP and pk == true then return "killer" end
		local okR, pr = pcall(function() return plr:GetAttribute("Role") end)
		if okR and type(pr) == "string" and string.lower(pr) == "killer" then return "killer" end
		return "survivor"
	end
	local function localIsKiller()
		return roleOf(LocalPlayer) == "killer"
	end

	-- ===== 1. ANTI BLIND =====
	local antiBlind = { On = false, Hooked = false, RoleKiller = false, Conns = {}, Gen = 0, Tracked = setmetatable({}, { __mode = "k" }) }

	local function hideBlindGui(g)
		if not g or not g.Parent then return end
		if g.Name ~= "Blind" then return end
		antiBlind.Tracked[g] = true
		pcall(function()
			if g:IsA("ScreenGui") then
				if g.Enabled then g.Enabled = false end
			elseif g:IsA("GuiObject") then
				if g.Visible then g.Visible = false end
				if g.BackgroundTransparency ~= 1 then g.BackgroundTransparency = 1 end
			end
		end)
	end

	local function scanBlindGui(root)
		if not root then return end
		local ok, list = pcall(function() return root:GetDescendants() end)
		if not ok or type(list) ~= "table" then return end
		for i = 1, #list do hideBlindGui(list[i]) end
	end

	local function setupAntiBlindHook()
		if antiBlind.Hooked then return end
		pcall(function()
			assert(type(hookmetamethod) == "function", "hookmetamethod missing")
			assert(type(getnamecallmethod) == "function", "getnamecallmethod missing")
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local items = remotes and remotes:FindFirstChild("Items")
			local flashlight = items and items:FindFirstChild("Flashlight")
			local gotBlinded = flashlight and flashlight:FindFirstChild("GotBlinded")
			if not (gotBlinded and gotBlinded:IsA("RemoteEvent")) then return end
			local wrap = (type(newcclosure) == "function") and newcclosure or function(f) return f end
			local original
			original = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				if antiBlind.On and antiBlind.RoleKiller and rawequal(self, gotBlinded) and getnamecallmethod() == "FireServer" then
					local isOurs = false
					if type(checkcaller) == "function" then
						local okC, res = pcall(checkcaller)
						isOurs = okC and res == true
					end
					if not isOurs then return end
				end
				return original(self, ...)
			end))
			antiBlind.Hooked = true
		end)
	end

	function API.SetAntiBlind(on)
		on = (on == true)
		if antiBlind.On == on then
			if on then
				antiBlind.RoleKiller = localIsKiller()
				setupAntiBlindHook()
			end
			return
		end
		antiBlind.On = on
		if on then
			antiBlind.RoleKiller = localIsKiller()
			setupAntiBlindHook()
			scanBlindGui(PlayerGui)
			if #antiBlind.Conns == 0 then
				table.insert(antiBlind.Conns, PlayerGui.DescendantAdded:Connect(function(inst)
					if antiBlind.On then hideBlindGui(inst) end
				end))
			end
			antiBlind.Gen = antiBlind.Gen + 1
			local gen = antiBlind.Gen
			task.spawn(function()
				while antiBlind.On and antiBlind.Gen == gen and not unloaded do
				antiBlind.RoleKiller = localIsKiller()
					for inst in pairs(antiBlind.Tracked) do
						if inst.Parent then hideBlindGui(inst) else antiBlind.Tracked[inst] = nil end
					end
					task.wait(0.5)
				end
			end)
		else
			antiBlind.Gen = antiBlind.Gen + 1
			for _, c in ipairs(antiBlind.Conns) do pcall(function() c:Disconnect() end) end
			table.clear(antiBlind.Conns)
		end
	end

	-- ===== 2. ANTI LOOPING =====
	local loopWindows = { On = false, Inited = false, Cache = {}, Map = {}, Conns = {} }

	local function isWindowObject(obj)
		if not obj then return false end
		local name = obj.Name
		if name == "Window" or name == "VaultPoint" then return true end
		if type(name) == "string" and string.find(name, "Window", 1, true) then return true end
		return false
	end

	local function trackWindowObj(obj)
		if not obj or loopWindows.Map[obj] then return end
		local okType, isInst = pcall(function() return typeof(obj) == "Instance" end)
		if not okType or not isInst then return end
		if not isWindowObject(obj) then return end
		local okPart = pcall(function() return obj:IsA("BasePart") or obj:IsA("Model") end)
		if not okPart then return end
		loopWindows.Map[obj] = true
		loopWindows.Cache[#loopWindows.Cache + 1] = obj
	end

	local function loopWindowsScan(root)
		if not root then return end
		local stack = { root }
		local count = 0
		while #stack > 0 do
			local node = table.remove(stack)
			local ok, kids = pcall(function() return node:GetChildren() end)
			if ok and type(kids) == "table" then
				for i = 1, #kids do
					local child = kids[i]
					trackWindowObj(child)
					stack[#stack + 1] = child
				end
			end
			count = count + 1
			if count % 80 == 0 then task.wait() end
		end
	end

	local function ensureLoopTracking()
		if loopWindows.Inited then return end
		loopWindows.Inited = true
		table.insert(loopWindows.Conns, workspace.DescendantAdded:Connect(function(inst)
			if typeof(inst) ~= "Instance" then return end
			trackWindowObj(inst)
		end))
		table.insert(loopWindows.Conns, workspace.DescendantRemoving:Connect(function(inst)
			if loopWindows.Map[inst] then
				loopWindows.Map[inst] = nil
				for i = #loopWindows.Cache, 1, -1 do
					if loopWindows.Cache[i] == inst then table.remove(loopWindows.Cache, i) end
				end
			end
		end))
		table.insert(loopWindows.Conns, workspace.ChildAdded:Connect(function(child)
			if child and child.Name == "Map" then
				task.wait(2)
				loopWindowsScan(child)
				if loopWindows.On then API.ApplyAntiLoop() end
			end
		end))
	end

	local function collectWindows()
		local list, seen = {}, {}
		for i = 1, #loopWindows.Cache do
			local w = loopWindows.Cache[i]
			if w and w.Parent and not seen[w] then
				seen[w] = true
				list[#list + 1] = w
			end
		end
		pcall(function()
			for _, tagObj in ipairs(CollectionService:GetTagged("VaultPoint")) do
				if tagObj and tagObj.Parent and not seen[tagObj] then
					seen[tagObj] = true
					list[#list + 1] = tagObj
				end
			end
		end)
		return list
	end

	function API.ApplyAntiLoop()
		if not loopWindows.On then return end
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then return end
		local window = remotes:FindFirstChild("Window")
		if not window then return end
		local vaultEvent = window:FindFirstChild("VaultEvent")
		if not vaultEvent then return end
		task.spawn(function()
			task.wait(1)
			if not loopWindows.On then return end
			local list = collectWindows()
			for i = 1, #list do
				if not loopWindows.On then return end
				local w = list[i]
				task.spawn(function()
					pcall(function() vaultEvent:FireServer(w, true) end)
				end)
				task.wait(0.05)
			end
		end)
	end

	function API.DisableAntiLoop()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then return end
		local window = remotes:FindFirstChild("Window")
		if not window then return end
		local vaultCompleteEvent = window:FindFirstChild("VaultCompleteEvent")
		local vaultCompleteEventpart1 = window:FindFirstChild("VaultCompleteEventpart1")
		task.spawn(function()
			local list = collectWindows()
			for i = 1, #list do
				local w = list[i]
				task.spawn(function()
					pcall(function()
						if vaultCompleteEvent then vaultCompleteEvent:FireServer(w, false) end
						if vaultCompleteEventpart1 then vaultCompleteEventpart1:FireServer() end
					end)
				end)
				task.wait(0.05)
			end
		end)
	end

	function API.SetAntiLoop(on)
		on = (on == true)
		if loopWindows.On == on then
			if on then API.ApplyAntiLoop() end
			return
		end
		ensureLoopTracking()
		loopWindows.On = on
		if on then
			task.spawn(function()
				local map = workspace:FindFirstChild("Map") or workspace
				loopWindowsScan(map)
				if loopWindows.On then API.ApplyAntiLoop() end
			end)
		else
			API.DisableAntiLoop()
		end
	end

	-- ===== 3. AIMLOCK M2 SKILL HIDDEN =====
	local aimM2 = { On = false, Smooth = 0.35, Conn = nil, Heartbeat = nil, ActiveUntil = 0, HookTries = 0 }

	local function validSurvivorChar(char)
		if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		local ok1, knocked = pcall(function() return char:GetAttribute("Knocked") end)
		if ok1 and knocked then return false end
		local ok2, hooked = pcall(function() return char:GetAttribute("IsHooked") end)
		if ok2 and hooked then return false end
		local ok3, carried = pcall(function() return char:GetAttribute("IsCarried") end)
		if ok3 and carried then return false end
		return true
	end

	local function nearestSurvivorForM2()
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end
		local bestPart, bestDist = nil, math.huge
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character and validSurvivorChar(plr.Character) then
				if roleOf(plr) ~= "killer" then
					local part = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChild("Head")
					if part and part:IsA("BasePart") then
						local d = (hrp.Position - part.Position).Magnitude
						if d <= 50 and d < bestDist then
							bestDist = d
							bestPart = part
						end
					end
				end
			end
		end
		return bestPart
	end

	local function aimM2Loop()
		if not aimM2.On then return end
		if os.clock() > aimM2.ActiveUntil then return end
		if not localIsKiller() then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local part = nearestSurvivorForM2()
		if not part then return end
		local targetPos = part.Position
		local smooth = safeClamp(tonumber(aimM2.Smooth) or 0.35, 0.05, 0.5)
		pcall(function()
			cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, targetPos), smooth)
		end)
		pcall(function()
			local char = LocalPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				hrp.CFrame = CFrame.new(hrp.Position, Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z))
			end
		end)
	end

	local function onPrepareM2()
		if not aimM2.On then return end
		if not localIsKiller() then return end
		aimM2.ActiveUntil = os.clock() + 1.5
	end

	local function connectAimM2()
		if aimM2.Conn then return end
		pcall(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local killers = remotes and remotes:FindFirstChild("Killers")
			local hidden = killers and killers:FindFirstChild("Hidden")
			local prep = hidden and hidden:FindFirstChild("preparem2")
			if prep and prep:IsA("BindableEvent") then
				aimM2.Conn = prep.Event:Connect(onPrepareM2)
			elseif prep and prep:IsA("RemoteEvent") then
				aimM2.Conn = prep.OnClientEvent:Connect(onPrepareM2)
			end
		end)
	end

	function API.SetAimM2Smooth(v)
		aimM2.Smooth = safeClamp(tonumber(v) or 0.35, 0.05, 0.5)
	end

	function API.SetAimM2(on)
		on = (on == true)
		if aimM2.On == on then return end
		aimM2.On = on
		if on then
			aimM2.ActiveUntil = 0
			connectAimM2()
			task.spawn(function()
				local tries = 0
				while aimM2.On and not aimM2.Conn and tries < 20 do
					connectAimM2()
					if aimM2.Conn then break end
					tries = tries + 1
					task.wait(0.5)
				end
			end)
			if not aimM2.Heartbeat then
				aimM2.Heartbeat = RunService.Heartbeat:Connect(function()
					if aimM2.On then pcall(aimM2Loop) end
				end)
			end
		else
			if aimM2.Conn then
				pcall(function() aimM2.Conn:Disconnect() end)
				aimM2.Conn = nil
			end
			if aimM2.Heartbeat then
				pcall(function() aimM2.Heartbeat:Disconnect() end)
				aimM2.Heartbeat = nil
			end
			aimM2.ActiveUntil = 0
		end
	end

	-- ===== 4. AIMLOCK M1 KILLER (Aim Lock Legit) =====
	local aimM1 = {
		On = false, Distance = 120, Smooth = 0.25, Head = false, HoldMode = false, ZombieTarget = false,
		Conn = nil, Target = nil, LastDir = nil, Timer = 0, Holding = false,
		InputInited = false, InputConns = {}, ButtonsHooked = {},
		RoleKiller = false, RoleCheckT = 0,
	}

	-- Cache model zombie/SCP (sama seperti BolongHub)
	local zombieList, zombieMap = {}, {}
	local zombieInited = false
	local function isZombieName(name)
		if type(name) ~= "string" or name == "" then return false end
		local lower = string.lower(name)
		if string.find(lower, "zombie", 1, true) then return true end
		if lower == "scp" then return true end
		for i = 1, 9 do
			if lower == "scp" .. i or string.find(lower, "^scp%-" .. i) then return true end
		end
		return false
	end
	local function getModelRoot(model)
		if not model then return nil end
		local root = model.PrimaryPart
		if not root then
			local hrp = model:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then root = hrp end
		end
		if not root then
			local ok, kids = pcall(function() return model:GetChildren() end)
			if ok and type(kids) == "table" then
				for i = 1, #kids do
					if kids[i]:IsA("BasePart") then root = kids[i] break end
				end
			end
		end
		return root
	end
	local function isPlayerCharacter(model)
		if LocalPlayer.Character and model == LocalPlayer.Character then return true end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character and model == plr.Character then return true end
		end
		return false
	end
	local function ensureZombieCache()
		if zombieInited then return end
		zombieInited = true
		workspace.DescendantAdded:Connect(function(obj)
			if not aimM1.ZombieTarget then return end
			if zombieMap[obj] then return end
			local okM, isM = pcall(function() return obj:IsA("Model") end)
			if not okM or not isM then return end
			if isPlayerCharacter(obj) then return end
			if not isZombieName(obj.Name) then return end
			zombieMap[obj] = true
			zombieList[#zombieList + 1] = obj
		end)
		workspace.DescendantRemoving:Connect(function(obj)
			if not zombieMap[obj] then return end
			zombieMap[obj] = nil
			for i = #zombieList, 1, -1 do
				if zombieList[i] == obj then table.remove(zombieList, i) end
			end
		end)
		task.spawn(function()
			local stack = { workspace }
			local count = 0
			while #stack > 0 do
				local node = table.remove(stack)
				local ok, kids = pcall(function() return node:GetChildren() end)
				if ok and type(kids) == "table" then
					for i = 1, #kids do
						local child = kids[i]
						local okM, isM = pcall(function() return child:IsA("Model") end)
						if okM and isM and not zombieMap[child] and not isPlayerCharacter(child) and isZombieName(child.Name) then
							zombieMap[child] = true
							zombieList[#zombieList + 1] = child
						end
						stack[#stack + 1] = child
					end
				end
				count = count + 1
				if count % 80 == 0 then task.wait() end
			end
		end)
	end

	local function aimPartPos(char)
		if not char then return nil end
		if aimM1.Head then
			local head = char:FindFirstChild("Head")
			if head and head:IsA("BasePart") then return head.Position end
		end
		local upper = char:FindFirstChild("UpperTorso")
		if upper and upper:IsA("BasePart") then return upper.Position end
		local torso = char:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then return torso.Position end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp.Position + (aimM1.Head and Vector3.new(0, 2.5, 0) or Vector3.new(0, 1.2, 0))
		end
		return nil
	end

	local function aimTargetValid(plr, char, hum)
		if not char or not hum or hum.Health <= 0 then return false end
		if hum.Health < 50 then return false end
		local okH, hooked = pcall(function() return char:GetAttribute("IsHooked") end)
		if okH and hooked then return false end
		local okC, carried = pcall(function() return char:GetAttribute("IsCarried") end)
		if okC and carried then return false end
		if plr then
			local okPH, ph = pcall(function() return plr:GetAttribute("IsHooked") end)
			if okPH and ph then return false end
			local okPC, pc = pcall(function() return plr:GetAttribute("IsCarried") end)
			if okPC and pc then return false end
		end
		local okS, st = pcall(function() return hum:GetState() end)
		if okS and st == Enum.HumanoidStateType.PlatformStanding then return false end
		if okS and st == Enum.HumanoidStateType.Physics and hum.PlatformStand then return false end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp.Anchored then return false end
		return true
	end

	local aimPick = {
		Target = nil, LastDist = nil, Gui = nil, Panel = nil, Rows = nil,
		HeaderTitle = nil, Divider = nil, Info = nil, Minimized = false,
		Running = false, LastKey = nil, Pos = nil,
	}

	local function findAimTarget(currentTarget)
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end
		local pos = hrp.Position
		local margin = 0.1
		local best, bestDist = nil, aimM1.Distance
		if aimM1.ZombieTarget then
			ensureZombieCache()
			if currentTarget and typeof(currentTarget) == "Instance" and not currentTarget:IsA("Player") then
				local root = getModelRoot(currentTarget)
				if root and root:IsA("BasePart") and currentTarget.Parent then
					local d = (root.Position - pos).Magnitude
					if d <= aimM1.Distance then
						best = currentTarget
						bestDist = d - margin
					end
				end
			end
			for i = #zombieList, 1, -1 do
				local model = zombieList[i]
				if not model or not model.Parent then
					zombieMap[model] = nil
					table.remove(zombieList, i)
				else
					local root = getModelRoot(model)
					if root and root:IsA("BasePart") then
						local d = (root.Position - pos).Magnitude
						if d < bestDist then
							bestDist = d
							best = model
						end
					end
				end
			end
			return best
		end
		local maxDist = tonumber(aimM1.Distance) or 120
		local picked = aimPick.Target
		if picked then
			if typeof(picked) == "Instance" and picked:IsA("Player") and picked.Parent == Players and picked ~= LocalPlayer then
				local okC, ch = pcall(function() return picked.Character end)
				local hum = okC and ch and ch:FindFirstChildOfClass("Humanoid")
				if okC and ch and aimTargetValid(picked, ch, hum) and roleOf(picked) ~= "killer" then
					local p = aimPartPos(ch)
					if p then
						local d = (p - pos).Magnitude
						if d <= maxDist then
							aimPick.LastDist = d
							return picked
						end
					end
				end
				aimPick.LastDist = nil
				return nil
			end
			aimPick.Target = nil
			aimPick.LastDist = nil
		end
		local bestPlayer, bestD = nil, maxDist
		if currentTarget and typeof(currentTarget) == "Instance" and currentTarget:IsA("Player") and currentTarget.Parent == Players and currentTarget ~= LocalPlayer then
			local okC, ch = pcall(function() return currentTarget.Character end)
			local hum = okC and ch and ch:FindFirstChildOfClass("Humanoid")
			if okC and ch and aimTargetValid(currentTarget, ch, hum) and roleOf(currentTarget) ~= "killer" then
				local p = aimPartPos(ch)
				if p then
					local d = (p - pos).Magnitude
					if d <= maxDist then
						bestPlayer = currentTarget
						bestD = d - margin
					end
				end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr ~= currentTarget and plr:IsA("Player") then
				local okC, ch = pcall(function() return plr.Character end)
				if okC and ch then
					local hum = ch:FindFirstChildOfClass("Humanoid")
					if aimTargetValid(plr, ch, hum) and roleOf(plr) ~= "killer" then
						local p = aimPartPos(ch)
						if p then
							local d = (p - pos).Magnitude
							if d < bestD then
								bestD = d
								bestPlayer = plr
							end
						end
					end
				end
			end
		end
		aimPick.LastDist = bestPlayer and bestD or nil
		return bestPlayer
	end

	local function aimPickParent()
		local ok, h = pcall(function()
			if type(gethui) == "function" then return gethui() end
			return nil
		end)
		if ok and typeof(h) == "Instance" then return h end
		local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
		if ok2 and cg then
			local ok3 = pcall(function()
				local probe = Instance.new("Folder")
				probe.Parent = cg
				probe:Destroy()
			end)
			if ok3 then return cg end
		end
		return PlayerGui
	end

	local function aimPickCandidates()
		local list = {}
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local pos = hrp and hrp.Position
		if not pos then return list end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr:IsA("Player") then
				local okC, ch = pcall(function() return plr.Character end)
				if okC and ch then
					local hum = ch:FindFirstChildOfClass("Humanoid")
					if aimTargetValid(plr, ch, hum) and roleOf(plr) ~= "killer" then
						local p = aimPartPos(ch)
						if p then
							list[#list + 1] = { Player = plr, Dist = (p - pos).Magnitude }
						end
					end
				end
			end
		end
		table.sort(list, function(a, b) return a.Dist < b.Dist end)
		return list
	end

	local aimPickRender
	local function buildAimPickGui()
		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "HanxAimLockTarget"
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		screenGui.DisplayOrder = 47
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = aimPickParent()

		local panel = Instance.new("Frame")
		panel.Name = "Panel"
		panel.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
		panel.BackgroundTransparency = 0.06
		panel.BorderSizePixel = 0
		panel.Size = UDim2.fromOffset(215, 0)
		panel.AutomaticSize = Enum.AutomaticSize.Y
		panel.Position = aimPick.Pos or UDim2.new(1, -12, 0, 290)
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Active = true
		panel.Parent = screenGui

		local uiCorner = Instance.new("UICorner")
		uiCorner.CornerRadius = UDim.new(0, 8)
		uiCorner.Parent = panel
		local uiStroke = Instance.new("UIStroke")
		uiStroke.Color = Color3.fromRGB(60, 60, 75)
		uiStroke.Thickness = 1
		uiStroke.Parent = panel
		local uiPad = Instance.new("UIPadding")
		uiPad.PaddingLeft = UDim.new(0, 8)
		uiPad.PaddingRight = UDim.new(0, 8)
		uiPad.PaddingTop = UDim.new(0, 6)
		uiPad.PaddingBottom = UDim.new(0, 6)
		uiPad.Parent = panel
		local uiList = Instance.new("UIListLayout")
		uiList.Padding = UDim.new(0, 3)
		uiList.SortOrder = Enum.SortOrder.LayoutOrder
		uiList.Parent = panel

		local header = Instance.new("Frame")
		header.Name = "Header"
		header.LayoutOrder = 1
		header.BackgroundTransparency = 1
		header.BorderSizePixel = 0
		header.Size = UDim2.new(1, 0, 0, 22)
		header.Parent = panel

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.BorderSizePixel = 0
		title.Size = UDim2.new(1, -26, 0, 22)
		title.Text = "AIM TARGET"
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		title.TextSize = 11
		title.Font = Enum.Font.GothamBold
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.RichText = true
		title.Parent = header

		local minBtn = Instance.new("TextButton")
		minBtn.Name = "Minimize"
		minBtn.BackgroundTransparency = 1
		minBtn.BorderSizePixel = 0
		minBtn.Size = UDim2.new(0, 24, 0, 22)
		minBtn.Position = UDim2.new(1, -24, 0, 0)
		minBtn.Text = "-"
		minBtn.TextColor3 = Color3.fromRGB(180, 182, 190)
		minBtn.TextSize = 15
		minBtn.Font = Enum.Font.GothamBold
		minBtn.Parent = header

		local info = Instance.new("TextLabel")
		info.Name = "Info"
		info.LayoutOrder = 2
		info.BackgroundTransparency = 1
		info.BorderSizePixel = 0
		info.Size = UDim2.new(1, 0, 0, 14)
		info.Text = "Lock: -"
		info.TextColor3 = Color3.fromRGB(160, 162, 170)
		info.TextSize = 10
		info.Font = Enum.Font.Gotham
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.TextYAlignment = Enum.TextYAlignment.Center
		info.TextTruncate = Enum.TextTruncate.AtEnd
		info.Parent = panel

		local divider = Instance.new("Frame")
		divider.Name = "Divider"
		divider.LayoutOrder = 2.5
		divider.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		divider.BackgroundTransparency = 0.4
		divider.BorderSizePixel = 0
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.Parent = panel

		local rows = Instance.new("Frame")
		rows.Name = "Rows"
		rows.LayoutOrder = 3
		rows.BackgroundTransparency = 1
		rows.BorderSizePixel = 0
		rows.Size = UDim2.new(1, 0, 0, 0)
		rows.AutomaticSize = Enum.AutomaticSize.Y
		rows.Parent = panel
		local rowsList = Instance.new("UIListLayout")
		rowsList.Padding = UDim.new(0, 3)
		rowsList.SortOrder = Enum.SortOrder.LayoutOrder
		rowsList.Parent = rows

		aimPick.Gui = screenGui
		aimPick.Panel = panel
		aimPick.Rows = rows
		aimPick.HeaderTitle = title
		aimPick.Info = info
		aimPick.Divider = divider

		minBtn.MouseButton1Click:Connect(function()
			aimPick.Minimized = not aimPick.Minimized
			pcall(aimPickRender)
		end)

		local dragging, dragStart, panelStart = false, nil, nil
		header.Active = true
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				panelStart = panel.Position
			end
		end)
		header.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				panel.Position = UDim2.new(1, panelStart.X.Offset + delta.X, 0, panelStart.Y.Offset + delta.Y)
			end
		end)
		header.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				aimPick.Pos = panel.Position
			end
		end)
	end

	aimPickRender = function()
		if not aimPick.Gui or not aimPick.Gui.Parent then return end
		local list = aimPickCandidates()
		local maxDist = tonumber(aimM1.Distance) or 120
		local picked = aimPick.Target
		if picked and (typeof(picked) ~= "Instance" or not picked:IsA("Player") or picked.Parent ~= Players) then
			aimPick.Target = nil
			picked = nil
		end
		local keyParts = { tostring(picked and picked.Name or "AUTO"), tostring(aimPick.Minimized) }
		for i = 1, #list do
			keyParts[#keyParts + 1] = list[i].Player.Name .. (list[i].Dist <= maxDist and "1" or "0")
		end
		local key = table.concat(keyParts, ",")
		if aimPick.Rows and aimPick.LastKey ~= key then
			aimPick.LastKey = key
			for _, c in ipairs(aimPick.Rows:GetChildren()) do
				if c:IsA("GuiObject") then c:Destroy() end
			end
			aimPick.RowLabels = {}
			local order = 1
			local function addRow(color, onClick)
				local row = Instance.new("TextButton")
				row.BackgroundColor3 = Color3.fromRGB(24, 24, 33)
				row.BackgroundTransparency = 0.1
				row.BorderSizePixel = 0
				row.Size = UDim2.new(1, 0, 0, 30)
				row.LayoutOrder = order
				row.Text = ""
				row.AutoButtonColor = true
				row.Parent = aimPick.Rows
				order = order + 1
				local rc = Instance.new("UICorner")
				rc.CornerRadius = UDim.new(0, 6)
				rc.Parent = row
				local lbl = Instance.new("TextLabel")
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.new(1, -12, 1, 0)
				lbl.Position = UDim2.new(0, 8, 0, 0)
				lbl.Text = ""
				lbl.TextColor3 = color or Color3.fromRGB(220, 220, 230)
				lbl.TextSize = 11
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.TextYAlignment = Enum.TextYAlignment.Center
				lbl.TextTruncate = Enum.TextTruncate.AtEnd
				lbl.Parent = row
				row.MouseButton1Click:Connect(function()
					pcall(onClick)
					aimPick.LastKey = nil
					pcall(aimPickRender)
				end)
				return lbl
			end
			local autoColor = (picked == nil) and Color3.fromRGB(120, 230, 140) or Color3.fromRGB(200, 200, 210)
			local autoLbl = addRow(autoColor, function()
				aimPick.Target = nil
				aimM1.Target = nil
			end)
			autoLbl.Text = ((picked == nil) and "✓ " or "") .. "AUTO - Target Terdekat"
			aimPick.RowLabels.auto = autoLbl
			for i = 1, math.min(#list, 12) do
				local plr = list[i].Player
				local selected = picked == plr
				local col
				if selected then col = Color3.fromRGB(120, 230, 140)
				elseif list[i].Dist <= maxDist then col = Color3.fromRGB(215, 215, 225)
				else col = Color3.fromRGB(130, 130, 140) end
				local lbl = addRow(col, function()
					aimPick.Target = plr
					aimM1.Target = nil
				end)
				aimPick.RowLabels[plr] = lbl
			end
			if #list == 0 then
				local lbl = Instance.new("TextLabel")
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.new(1, 0, 0, 20)
				lbl.LayoutOrder = order
				lbl.Text = "No survivors."
				lbl.TextColor3 = Color3.fromRGB(160, 162, 170)
				lbl.TextSize = 11
				lbl.Font = Enum.Font.Gotham
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.Parent = aimPick.Rows
			end
		end
		local labels = aimPick.RowLabels or {}
		for i = 1, math.min(#list, 12) do
			local item = list[i]
			local lbl = labels[item.Player]
			if lbl then
				local inRange = item.Dist <= maxDist
				local selected = picked == item.Player
				lbl.Text = string.format("%s%s  •  %dm%s", selected and "✓ " or "", item.Player.Name, math.floor(item.Dist + 0.5), inRange and "" or " (jauh)")
			end
		end
		local lockText
		if aimM1.ZombieTarget then
			lockText = "Mode: Zombie/SCP"
		elseif picked then
			local dist = nil
			for i = 1, #list do
				if list[i].Player == picked then dist = list[i].Dist break end
			end
			if dist and dist <= maxDist then
				lockText = string.format("Lock: %s (%dm)", picked.Name, math.floor(dist + 0.5))
			else
				lockText = "Lock: " .. picked.Name .. " (jauh - tidak lock)"
			end
		else
			local near = list[1]
			if near and near.Dist <= maxDist then
				lockText = string.format("Lock: %s (%dm)", near.Player.Name, math.floor(near.Dist + 0.5))
			else
				lockText = "Lock: - (tidak ada target dalam jarak)"
			end
		end
		if aimPick.Info then aimPick.Info.Text = lockText end
		if aimPick.HeaderTitle then
			if picked then
				aimPick.HeaderTitle.Text = 'AIM TARGET <font color="rgb(255,80,80)">›</font> <font color="rgb(252,235,229)">' .. picked.Name .. '</font>'
			else
				aimPick.HeaderTitle.Text = "AIM TARGET"
			end
		end
		if aimPick.Rows then aimPick.Rows.Visible = not aimPick.Minimized end
		if aimPick.Divider then aimPick.Divider.Visible = not aimPick.Minimized end
		if aimPick.Info then aimPick.Info.Visible = not aimPick.Minimized end
	end

	local function startAimPick()
		if not (aimPick.Gui and aimPick.Gui.Parent) then
			pcall(buildAimPickGui)
		end
		if aimPick.Gui and aimPick.Gui.Parent then aimPick.Gui.Enabled = true end
		pcall(aimPickRender)
		if aimPick.Running then return end
		aimPick.Running = true
		task.spawn(function()
			while aimPick.Running and not unloaded do
				if aimM1.On then pcall(aimPickRender) end
				task.wait(0.4)
			end
			aimPick.Running = false
		end)
	end

	local function stopAimPick()
		aimPick.Running = false
		if aimPick.Gui then
			pcall(function() aimPick.Gui:Destroy() end)
			aimPick.Gui = nil
			aimPick.Panel = nil
			aimPick.Rows = nil
			aimPick.HeaderTitle = nil
			aimPick.Info = nil
			aimPick.Divider = nil
		end
	end

	local function startAimM1Loop()
		if aimM1.Conn then return end
		aimM1.Timer = 0
		aimM1.Target = nil
		aimM1.LastDir = nil
		aimM1.RoleKiller = localIsKiller()
		aimM1.RoleCheckT = os.clock()
		aimM1.Conn = RunService.RenderStepped:Connect(function(dt)
			if not aimM1.On then return end
			local now = os.clock()
			if now - aimM1.RoleCheckT >= 0.5 then
				aimM1.RoleCheckT = now
				aimM1.RoleKiller = localIsKiller()
			end
			local char = LocalPlayer.Character
			if not char then return end
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not hrp then return end
			if aimM1.HoldMode then
				local okA, aiming = pcall(function() return char:GetAttribute("Aiming") end)
				if not (aimM1.Holding or (okA and aiming == true)) then
					aimM1.Target = nil
					aimM1.LastDir = nil
					return
				end
			end
			if not aimM1.RoleKiller then return end
			aimM1.Timer = aimM1.Timer + (tonumber(dt) or 0.016)
			if aimM1.Timer >= 0.1 then
				aimM1.Timer = 0
				aimM1.Target = findAimTarget(aimM1.Target)
			end
			local target = aimM1.Target
			if not target then
				aimM1.LastDir = nil
				return
			end
			local targetPos
			if typeof(target) == "Instance" and not target:IsA("Player") then
				local root = getModelRoot(target)
				if not root or not root:IsA("BasePart") or not target.Parent then
					aimM1.Target = nil
					aimM1.LastDir = nil
					return
				end
				targetPos = root.Position
			else
				local tChar = target.Character
				if not tChar then
					aimM1.Target = nil
					aimM1.LastDir = nil
					return
				end
				local tHum = tChar:FindFirstChildOfClass("Humanoid")
				if not aimTargetValid(target, tChar, tHum) then
					aimM1.Target = nil
					aimM1.LastDir = nil
					return
				end
				targetPos = aimPartPos(tChar)
			end
			if not targetPos then
				aimM1.Target = nil
				aimM1.LastDir = nil
				return
			end
			local cam = workspace.CurrentCamera
			if not cam then return end
			local camCF = cam.CFrame
			local camPos = camCF.Position
			local look = camCF.LookVector
			local smooth = safeClamp(tonumber(aimM1.Smooth) or 0.25, 0.01, 0.5)
			local want = targetPos - camPos
			local camDist = want.Magnitude
			local targetDist = (targetPos - hrp.Position).Magnitude
			local dir
			if camDist >= 4 and targetDist >= 1.5 then
				dir = want.Unit
				aimM1.LastDir = dir
			elseif aimM1.LastDir then
				dir = aimM1.LastDir
			else
				dir = look
			end
			local newLook = look:Lerp(dir, smooth)
			if newLook.Magnitude < 0.001 then return end
			cam.CFrame = CFrame.new(camPos, camPos + newLook)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and not hum.AutoRotate then
				local lookVec = cam.CFrame.LookVector
				local pos6 = hrp.Position
				local flat = Vector3.new(lookVec.X, 0, lookVec.Z)
				if flat.Magnitude > 0.001 then
					local curYaw = math.atan2(hrp.CFrame.LookVector.X, hrp.CFrame.LookVector.Z)
					local wantYaw = math.atan2(flat.X, flat.Z)
					local diff = wantYaw - curYaw
					diff = (diff + math.pi) % (2 * math.pi) - math.pi
					local yaw = curYaw + diff * 0.15
					local farPos = pos6 + Vector3.new(math.sin(yaw), 0, math.cos(yaw)) * 900
					hrp.CFrame = CFrame.new(pos6, Vector3.new(farPos.X, pos6.Y, farPos.Z))
				end
			end
		end)
	end

	local function hookHoldButton(btn)
		if not btn or aimM1.ButtonsHooked[btn] then return end
		aimM1.ButtonsHooked[btn] = true
		pcall(function()
			btn.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
					aimM1.Holding = true
				end
			end)
			btn.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
					aimM1.Holding = false
				end
			end)
		end)
	end

	local function isAttackButton(btn)
		if not btn or not btn:IsA("GuiButton") then return false end
		if btn.Name ~= "attack" then return false end
		local ok, res = pcall(function()
			local mobNames = { ["Slasher-mob"] = true, ["Masked-mob"] = true, ["Hidden-mob"] = true, ["Killer-mob"] = true }
			local hasMob, hasControl = false, false
			local p = btn.Parent
			while p do
				if mobNames[p.Name] then hasMob = true end
				if p.Name == "Controls" or p.Name == "Control" then hasControl = true end
				p = p.Parent
			end
			return hasMob and hasControl
		end)
		return ok and res == true
	end

	local function hookHoldGui(root)
		if not root then return end
		pcall(function()
			if isAttackButton(root) then hookHoldButton(root) end
			local guiMob = root:FindFirstChild("Gui-mob", true)
			if guiMob and guiMob:IsA("ImageButton") then hookHoldButton(guiMob) end
			local ctrl = root:FindFirstChild("Control") or root:FindFirstChild("Controls")
			if ctrl then
				local stack = { ctrl }
				while #stack > 0 do
					local node = table.remove(stack)
					local ok, kids = pcall(function() return node:GetChildren() end)
					if ok and type(kids) == "table" then
						for i = 1, #kids do
							local c = kids[i]
							if isAttackButton(c) then hookHoldButton(c) end
							stack[#stack + 1] = c
						end
					end
				end
			end
		end)
	end

	local function ensureHoldInputs()
		if aimM1.InputInited then return end
		aimM1.InputInited = true
		table.insert(aimM1.InputConns, UserInputService.InputBegan:Connect(function(input)
			if not aimM1.On then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				if localIsKiller() then aimM1.Holding = true end
			elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonL2 then
				aimM1.Holding = true
			end
		end))
		table.insert(aimM1.InputConns, UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				aimM1.Holding = false
			elseif input.UserInputType == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonL2 then
				aimM1.Holding = false
			end
		end))
		table.insert(aimM1.InputConns, PlayerGui.DescendantAdded:Connect(function(inst)
			if aimM1.On and isAttackButton(inst) then hookHoldButton(inst) end
		end))
		task.spawn(function() hookHoldGui(PlayerGui) end)
	end

	function API.SetAimM1Distance(v)
		aimM1.Distance = safeClamp(tonumber(v) or 120, 20, 700)
	end
	function API.SetAimM1Smooth(v)
		aimM1.Smooth = safeClamp(tonumber(v) or 0.25, 0.01, 0.5)
	end
	function API.SetAimM1Head(v)
		aimM1.Head = (v == true)
	end
	function API.SetAimM1Hold(v)
		aimM1.HoldMode = (v == true)
		if not aimM1.HoldMode then aimM1.Holding = false end
	end
	function API.SetAimM1Zombie(v)
		aimM1.ZombieTarget = (v == true)
		if aimM1.ZombieTarget then ensureZombieCache() end
		aimM1.Target = nil
		aimM1.LastDir = nil
	end
	function API.SetAimM1(on)
		on = (on == true)
		if aimM1.On == on then
			if on then startAimM1Loop() end
			return
		end
		ensureHoldInputs()
		if aimM1.ZombieTarget then ensureZombieCache() end
		aimM1.On = on
		if on then
			aimM1.Target = nil
			aimM1.LastDir = nil
			aimM1.Holding = false
			startAimM1Loop()
			pcall(startAimPick)
		else
			if aimM1.Conn then
				pcall(function() aimM1.Conn:Disconnect() end)
				aimM1.Conn = nil
			end
			aimM1.Target = nil
			aimM1.LastDir = nil
			aimM1.Holding = false
			pcall(stopAimPick)
		end
	end

	-- ===== 5. KILLER PERKS INFO =====
	local kpi = {
		On = false, Running = false, Gui = nil, Panel = nil, Rows = nil, HeaderTitle = nil,
		PerkSet = {}, PerksReady = false, LastKey = nil, Pos = nil, Minimized = false,
	}
	local KPI_PERKS = {
		"Predator", "Eternal Torment", "Play With Your Food", "Terror Spread", "Sloppy Mess",
		"Resentment Clinger", "Echo Location", "Enhanced Senses", "Next in Line", "Corrupted Path",
		"Abyssal Covenant", "Shadow Trace", "Piercing Reverie", "Blood Between Worlds", "Echo Of The Void",
		"Excitement", "Brutal Strength", "Offscreen Scare", "Hard Swing", "Combo Streak", "Crackdown",
		"Sustenance", "Foundation Staff", "Desire For The Living", "Deep Wound", "All Seeing Eye",
		"Touch Of Death", "Murderous Acrobatics", "Eyes Of Hell", "Stage Fright", "Trade Off",
		"Containment", "King's Scourge",
	}

	local function normPerkName(name)
		if not name then return "" end
		local s = tostring(name):lower():gsub("[^%a%d]", "")
		s = s:gsub("excitment", "excitement")
		return s
	end

	local function ensureKpiPerks()
		if kpi.PerksReady then return end
		kpi.PerksReady = true
		local skip = { exposuretherapy = true }
		local function addPerk(name)
			if not name or name == "" then return end
			local key = normPerkName(name)
			if key == "" or skip[key] then return end
			kpi.PerkSet[key] = name
		end
		for _, n in ipairs(KPI_PERKS) do addPerk(n) end
		pcall(function()
			local roots = {
				ReplicatedStorage:FindFirstChild("Killers"),
				ReplicatedStorage:FindFirstChild("ShopKillers"),
				ReplicatedStorage:FindFirstChild("Perks"),
				ReplicatedStorage:FindFirstChild("KillerPerks"),
			}
			for _, root in ipairs(roots) do
				if root then
					for _, c in ipairs(root:GetChildren()) do
						if root.Name == "Perks" or root.Name == "KillerPerks" then
							addPerk(c.Name)
						else
							local perks = c:FindFirstChild("Perks")
							if perks then
								for _, p in ipairs(perks:GetChildren()) do addPerk(p.Name) end
							end
						end
					end
				end
			end
		end)
	end

	local function matchPerkKey(raw, out)
		if raw == "" then return end
		for k, v in pairs(kpi.PerkSet) do
			if raw == k or string.find(raw, k, 1, true) or string.find(k, raw, 1, true) then
				out[v] = true
				return
			end
		end
	end

	local function findKillerPlayer()
		for _, plr in ipairs(Players:GetPlayers()) do
			if roleOf(plr) == "killer" then return plr end
		end
		return nil
	end

	local function detectKillerPerks(killer)
		local out = {}
		local function addRaw(name)
			matchPerkKey(normPerkName(name), out)
		end
		pcall(function()
			for _, v in pairs(killer:GetAttributes()) do addRaw(tostring(v)) end
			for name in pairs(killer:GetAttributes()) do addRaw(name) end
		end)
		pcall(function()
			local eq = killer:FindFirstChild("EquippedPerks") or killer:FindFirstChild("Perks")
			if eq then
				for _, c in ipairs(eq:GetChildren()) do
					addRaw(c.Name)
					if c:IsA("ValueBase") and type(c.Value) == "string" then addRaw(c.Value) end
				end
			end
		end)
		local char = killer.Character
		if char then
			pcall(function()
				for _, v in pairs(char:GetAttributes()) do addRaw(tostring(v)) end
				for name in pairs(char:GetAttributes()) do addRaw(name) end
			end)
			pcall(function()
				for _, c in ipairs(char:GetChildren()) do addRaw(c.Name) end
			end)
		end
		return out
	end

	local function kpiGuiParent()
		local ok, h = pcall(function()
			if type(gethui) == "function" then return gethui() end
			return nil
		end)
		if ok and typeof(h) == "Instance" then return h end
		local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
		if ok2 and cg then
			local ok3 = pcall(function()
				local probe = Instance.new("Folder")
				probe.Parent = cg
				probe:Destroy()
			end)
			if ok3 then return cg end
		end
		return PlayerGui
	end

	local function buildKpiGui()
		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "HanxKillerPerksInfo"
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		screenGui.DisplayOrder = 48
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.Parent = kpiGuiParent()

		local panel = Instance.new("Frame")
		panel.Name = "Panel"
		panel.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
		panel.BackgroundTransparency = 0.06
		panel.BorderSizePixel = 0
		panel.Size = UDim2.fromOffset(220, 0)
		panel.AutomaticSize = Enum.AutomaticSize.Y
		panel.Position = kpi.Pos or UDim2.new(1, -12, 0, 12)
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Active = true
		panel.Parent = screenGui

		local uiCorner = Instance.new("UICorner")
		uiCorner.CornerRadius = UDim.new(0, 8)
		uiCorner.Parent = panel
		local uiStroke = Instance.new("UIStroke")
		uiStroke.Color = Color3.fromRGB(60, 60, 75)
		uiStroke.Thickness = 1
		uiStroke.Parent = panel
		local uiPad = Instance.new("UIPadding")
		uiPad.PaddingLeft = UDim.new(0, 8)
		uiPad.PaddingRight = UDim.new(0, 8)
		uiPad.PaddingTop = UDim.new(0, 6)
		uiPad.PaddingBottom = UDim.new(0, 6)
		uiPad.Parent = panel
		local uiList = Instance.new("UIListLayout")
		uiList.Padding = UDim.new(0, 3)
		uiList.SortOrder = Enum.SortOrder.LayoutOrder
		uiList.Parent = panel

		local header = Instance.new("Frame")
		header.Name = "Header"
		header.LayoutOrder = 1
		header.BackgroundTransparency = 1
		header.BorderSizePixel = 0
		header.Size = UDim2.new(1, 0, 0, 16)
		header.Parent = panel

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.BackgroundTransparency = 1
		title.BorderSizePixel = 0
		title.Size = UDim2.new(1, -20, 0, 16)
		title.Text = "KILLER"
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		title.TextSize = 11
		title.Font = Enum.Font.GothamBold
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextYAlignment = Enum.TextYAlignment.Center
		title.RichText = true
		title.Parent = header

		local minBtn = Instance.new("TextButton")
		minBtn.Name = "Minimize"
		minBtn.BackgroundTransparency = 1
		minBtn.BorderSizePixel = 0
		minBtn.Size = UDim2.new(0, 16, 0, 16)
		minBtn.Position = UDim2.new(1, -16, 0, 0)
		minBtn.Text = "-"
		minBtn.TextColor3 = Color3.fromRGB(160, 162, 170)
		minBtn.TextSize = 13
		minBtn.Font = Enum.Font.GothamBold
		minBtn.Parent = header

		local divider = Instance.new("Frame")
		divider.Name = "Divider"
		divider.LayoutOrder = 1.5
		divider.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		divider.BackgroundTransparency = 0.4
		divider.BorderSizePixel = 0
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.Parent = panel

		local rows = Instance.new("Frame")
		rows.Name = "Rows"
		rows.LayoutOrder = 3
		rows.BackgroundTransparency = 1
		rows.BorderSizePixel = 0
		rows.Size = UDim2.new(1, 0, 0, 0)
		rows.AutomaticSize = Enum.AutomaticSize.Y
		rows.Parent = panel
		local rowsList = Instance.new("UIListLayout")
		rowsList.Padding = UDim.new(0, 2)
		rowsList.SortOrder = Enum.SortOrder.LayoutOrder
		rowsList.Parent = rows

		kpi.Gui = screenGui
		kpi.Panel = panel
		kpi.Rows = rows
		kpi.HeaderTitle = title
		kpi.Divider = divider

		minBtn.MouseButton1Click:Connect(function()
			kpi.Minimized = not kpi.Minimized
			if kpi.Rows then kpi.Rows.Visible = not kpi.Minimized end
			if kpi.Divider then kpi.Divider.Visible = not kpi.Minimized end
		end)

		local dragging, dragStart, panelStart = false, nil, nil
		header.Active = true
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				panelStart = panel.Position
			end
		end)
		header.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				panel.Position = UDim2.new(1, panelStart.X.Offset + delta.X, 0, panelStart.Y.Offset + delta.Y)
			end
		end)
		header.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
				kpi.Pos = panel.Position
			end
		end)
	end

	local function kpiRender()
		if not kpi.Gui or not kpi.Gui.Parent then return end
		local killer = findKillerPlayer()
		local key, body
		if not killer then
			key = "none"
			body = '<font color="rgb(160,162,170)">Tidak ada Killer.</font>'
		else
			local found = detectKillerPerks(killer)
			local names = {}
			for name in pairs(found) do names[#names + 1] = name end
			table.sort(names)
			key = killer.Name .. "|" .. table.concat(names, ",") .. "#" .. tostring(killer.Character and killer.Character.Name or "")
			local lines = {}
			for _, name in ipairs(names) do
				lines[#lines + 1] = '<font color="rgb(200,200,210)">- ' .. name .. '</font>'
			end
			if #lines == 0 then
				body = '<font color="rgb(160,162,170)">Tidak ada perk terdeteksi.</font>'
			else
				body = table.concat(lines, "\n")
			end
		end
		if key == kpi.LastKey then return end
		kpi.LastKey = key
		if kpi.HeaderTitle then
			if killer then
				kpi.HeaderTitle.Text = 'KILLER <font color="rgb(255,80,80)">›</font> <font color="rgb(252,235,229)">' .. killer.Name .. '</font>'
			else
				kpi.HeaderTitle.Text = "KILLER"
			end
		end
		if kpi.Rows then
			kpi.Rows.Visible = not kpi.Minimized
			for _, c in ipairs(kpi.Rows:GetChildren()) do
				if c:IsA("TextLabel") then c:Destroy() end
			end
			local order = 1
			for line in string.gmatch(body, "[^\n]+") do
				local label = Instance.new("TextLabel")
				label.BackgroundTransparency = 1
				label.BorderSizePixel = 0
				label.AutomaticSize = Enum.AutomaticSize.XY
				label.LayoutOrder = order
				order = order + 1
				label.Text = line
				label.TextColor3 = Color3.fromRGB(200, 200, 210)
				label.TextSize = 12
				label.Font = Enum.Font.Gotham
				label.RichText = true
				label.TextXAlignment = Enum.TextXAlignment.Left
				label.Parent = kpi.Rows
			end
		end
	end

	function API.SetPerksInfo(on)
		on = (on == true)
		if kpi.On == on then return end
		kpi.On = on
		if on then
			ensureKpiPerks()
			if kpi.Gui and kpi.Gui.Parent then
				kpi.Gui.Enabled = true
			else
				buildKpiGui()
			end
			kpi.LastKey = nil
			pcall(kpiRender)
			if not kpi.Running then
				kpi.Running = true
				task.spawn(function()
					while kpi.Running and not unloaded do
						if kpi.On then
							pcall(ensureKpiPerks)
							pcall(kpiRender)
						end
						task.wait(2)
					end
				end)
			end
		else
			if kpi.Gui then
				pcall(function() kpi.Gui:Destroy() end)
				kpi.Gui = nil
				kpi.Panel = nil
				kpi.Rows = nil
				kpi.HeaderTitle = nil
				kpi.Divider = nil
			end
			kpi.Running = false
			kpi.LastKey = nil
		end
	end

	-- ===== 6. ANTI STUN (KILLER) =====
	-- Deteksi stun (animasi + atribut + remote Parry/Dagger/TOF/WallHit) lalu lepas
	-- kuncinya di sisi klien. Kecepatan tidak dinaikkan: kalau game mengunci ke 0,
	-- hanya dikembalikan ke kecepatan normal yang tercatat sebelum stun.
	-- Kecepatan saat lepas stun dikurangi sedikit dari normal (90%) supaya gerak
	-- tetap di bawah batas game dan tidak ditarik balik ke posisi awal.
	local RESTORE_WALK_MULT = 0.9
	-- Khusus Auto Parry (Dagger): lebih pelan lagi dari normal.
	local RESTORE_PARRY_MULT = 0.7
	local antiStun = {
		On = false, Gen = 0, Hooked = false,
		Conns = {}, Char = nil, LastHealth = nil, PrevWalk = nil, PrevJump = nil,
		WalkSamples = {}, LastStateAt = 0,
		Until = { Pallet = 0, Parry = 0, Tof = 0, Wall = 0 },
		Opt = { Pallet = true, Parry = true, Tof = true, Wall = true },
	}

	-- Hanya animasi stun yang jelas (jangan pakai kata umum seperti ragdoll/knockdown
	-- karena bisa ikut kena animasi angkat survivor / hancurkan pallet).
	local STUN_ANIM_PARTS = {
		{ "wallhit", "Wall" }, { "wipe", "Wall" }, { "machete", "Wall" },
		{ "parri", "Parry" },
		{ "stun", "Pallet" },
	}
	-- Atribut yang dipakai untuk MENDETEKSI stun.
	local STUN_ATTR_LIST = {
		{ "Stunned", "Pallet" }, { "IsStunned", "Pallet" }, { "Stun", "Pallet" },
		{ "StunActive", "Pallet" }, { "Parried", "Parry" }, { "IsParried", "Parry" },
	}
	-- Atribut yang dibersihkan saat stun benar-benar terdeteksi (untuk melepas kunci).
	-- MovementLocked / Immobile / Rooted / Frozen juga dipakai game untuk angkat survivor,
	-- jadi atribut ini TIDAK dipakai sebagai pemicu.
	local STUN_CLEAR_ATTRS = {
		"Stunned", "IsStunned", "Stun", "StunActive", "Parried", "IsParried",
		"MovementLocked", "HitStun", "Dizzy", "Frozen", "Rooted", "Immobile",
	}

	local function channelOn(ch)
		return ch ~= nil and antiStun.Opt[ch] == true
	end

	local function markStun(seconds, ch)
		if not antiStun.On or not channelOn(ch) then return end
		local d = tonumber(seconds) or 1.5
		local untilT = tick() + d
		if untilT > (antiStun.Until[ch] or 0) then antiStun.Until[ch] = untilT end
	end

	local function animChannel(n)
		if type(n) ~= "string" or n == "" then return nil end
		local s = string.lower(n)
		s = string.gsub(s, "%s+", "")
		for _, row in ipairs(STUN_ANIM_PARTS) do
			if string.find(s, row[1], 1, true) then return row[2] end
		end
		return nil
	end

	local function findStunTracks(hum)
		local out = {}
		if not hum then return out end
		local okA, anim = pcall(function() return hum:FindFirstChildOfClass("Animator") end)
		if not okA or not anim then return out end
		local okT, tracks = pcall(function() return anim:GetPlayingAnimationTracks() end)
		if not okT or type(tracks) ~= "table" then return out end
		for i = 1, #tracks do
			local t = tracks[i]
			local okI, playing = pcall(function() return t.IsPlaying end)
			if okI and playing then
				local nm = nil
				pcall(function() nm = t.Name end)
				local ch = animChannel(nm)
				if not ch then
					pcall(function()
						if t.Animation then nm = t.Animation.Name end
					end)
					ch = animChannel(nm)
				end
				if ch then out[#out + 1] = { track = t, ch = ch } end
			end
		end
		return out
	end

	local function attrStunned(inst)
		if not inst then return false end
		for _, row in ipairs(STUN_ATTR_LIST) do
			if channelOn(row[2]) then
				local ok, v = pcall(function() return inst:GetAttribute(row[1]) end)
				if ok and (v == true or (type(v) == "number" and v > 0)) then return true end
			end
		end
		return false
	end

	local function charStunned(char, hum)
		return attrStunned(char) or attrStunned(hum)
	end

	local function clearStunAttrs(char, hum)
		for _, inst in ipairs({ char, hum }) do
			if inst then
				for _, name in ipairs(STUN_CLEAR_ATTRS) do
					pcall(function()
						local v = inst:GetAttribute(name)
						if v == true then
							inst:SetAttribute(name, false)
						elseif type(v) == "number" and v > 0 then
							inst:SetAttribute(name, 0)
						end
					end)
				end
			end
		end
	end

	-- Jangan sentuh apa pun saat killer sedang angkat survivor / digendong / hooked / down.
	-- Kalau tidak, kamera angkat survivor bisa macet di tempat.
	local function killerBusy(char)
		for _, a in ipairs({ "IsCarried", "IsHooked", "Knocked", "Carrying", "IsCarrying", "IsGrabbing" }) do
			local ok, v = pcall(function() return char:GetAttribute(a) end)
			if ok and v == true then return true end
		end
		local okP, plrs = pcall(function() return game:GetService("Players") end)
		if okP and plrs then
			for _, plr in ipairs(plrs:GetPlayers()) do
				if plr ~= LocalPlayer then
					local c = plr.Character
					if c then
						local ok, v = pcall(function() return c:GetAttribute("IsCarried") end)
						if ok and v == true then return true end
					end
				end
			end
		end
		return false
	end

	local function stunActiveNow(nowT)
		for ch, untilT in pairs(antiStun.Until) do
			if channelOn(ch) and nowT < untilT then return true end
		end
		return false
	end

	local function stunWalkMult(nowT)
		local parryOn = (antiStun.Until.Parry or 0) > nowT
		local otherOn = ((antiStun.Until.Pallet or 0) > nowT)
			or ((antiStun.Until.Tof or 0) > nowT)
			or ((antiStun.Until.Wall or 0) > nowT)
		if parryOn and not otherOn then return RESTORE_PARRY_MULT end
		return RESTORE_WALK_MULT
	end

	local function restoreWalkSpeed(hum, nowT)
		if not antiStun.On or not hum or not hum.Parent then return end
		if killerBusy(antiStun.Char) then return end
		if hum.WalkSpeed > 0.05 then return end
		if not stunActiveNow(nowT) then return end
		local pw = tonumber(antiStun.PrevWalk)
		if pw and pw > 0.05 then
			pcall(function() hum.WalkSpeed = math.max(0.5, pw * stunWalkMult(nowT)) end)
		end
	end

	local function antiStunTick()
		local char = LocalPlayer.Character
		if not char or not char.Parent then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if antiStun.Char ~= char then
			antiStun.Char = char
			antiStun.LastHealth = hum.Health
		end
		-- darah turun saat kena hit = pemicu stun Twist of Fate (kalau opsinya aktif)
		if antiStun.LastHealth and hum.Health < antiStun.LastHealth - 0.5 then
			markStun(2.5, "Tof")
		end
		antiStun.LastHealth = hum.Health
		if killerBusy(char) then return end
		local now = tick()
		local tracks = findStunTracks(hum)
		local stunned = false
		local activeTracks = {}
		for i = 1, #tracks do
			local row = tracks[i]
			if channelOn(row.ch) then
				activeTracks[#activeTracks + 1] = row.track
				stunned = true
			end
		end
		if not stunned and charStunned(char, hum) then stunned = true end
		if not stunned then
			for ch, untilT in pairs(antiStun.Until) do
				if channelOn(ch) and now < untilT then stunned = true break end
			end
		end
		if not stunned then
			-- catat kecepatan normal sebelum stun (abaikan saat ada speedboost).
			-- Yang dipakai nilai TERENDAH dari 2,5 detik terakhir supaya boost sesaat
			-- (serangan / efek game) tidak ikut tersimpan dan killer tidak jadi lebih cepat.
			pcall(function()
				local ws = hum.WalkSpeed
				local sb = tonumber(char:GetAttribute("speedboost")) or tonumber(LocalPlayer:GetAttribute("speedboost")) or 1
				if ws > 0.05 and ws <= 100 and sb <= 1.05 then
					local list = antiStun.WalkSamples
					list[#list + 1] = { t = now, ws = ws }
					local minWs, keep = nil, {}
					for i = 1, #list do
						local s = list[i]
						if now - s.t <= 2.5 then
							keep[#keep + 1] = s
							if not minWs or s.ws < minWs then minWs = s.ws end
						end
					end
					antiStun.WalkSamples = keep
					if minWs then antiStun.PrevWalk = minWs end
				end
				if hum.UseJumpPower then
					local jp = hum.JumpPower
					if jp > 0.05 and jp <= 200 then
						antiStun.PrevJump = math.min(tonumber(antiStun.PrevJump) or jp, jp)
					end
				end
			end)
			return
		end
		-- 1. hapus status stun di karakter & humanoid (sisi klien)
		clearStunAttrs(char, hum)
		-- 2. hentikan animasi stun yang aktif
		for i = 1, #activeTracks do
			local t = activeTracks[i]
			pcall(function() t:Stop(0) end)
		end
		-- 3. kalau game mengunci kecepatan ke 0 saat stun, kembalikan ke kecepatan normal
		--    yang tercatat sebelum stun (bukan speed hack / tidak menambah kecepatan)
		pcall(function()
			restoreWalkSpeed(hum, now)
			if hum.UseJumpPower and hum.JumpPower <= 0.05 then
				local pj = tonumber(antiStun.PrevJump)
				if pj and pj > 0.05 then hum.JumpPower = pj end
			end
			if hum.PlatformStand then hum.PlatformStand = false end
		end)
		-- 4. kalau humanoid dilempar ke state terkunci (ragdoll / jatuh / platform), paksa bangun
		--    (dibatasi tiap 0,2 dtk supaya tidak memanggil ChangeState tiap frame)
		if now - (antiStun.LastStateAt or 0) >= 0.2 then
			pcall(function()
				local st = hum:GetState()
				if st == Enum.HumanoidStateType.PlatformStanding
					or st == Enum.HumanoidStateType.Physics
					or st == Enum.HumanoidStateType.FallingDown
					or st == Enum.HumanoidStateType.GettingUp
					or st == Enum.HumanoidStateType.Ragdoll then
					antiStun.LastStateAt = now
					hum:ChangeState(Enum.HumanoidStateType.Running)
				end
			end)
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		if root then
			pcall(function()
				if root.Anchored then root.Anchored = false end
			end)
		end
	end

	-- dengarkan remote pemicu stun: Pallet / Auto Parry (dagger) / Twist of Fate / Wall Hit
	local function setupAntiStunHooks()
		if antiStun.Hooked then return end
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then return end
		antiStun.Hooked = true
		-- Semua pilihan pakai cara yang sama seperti Pallet: durasi 2,5 dtk.
		local KEYWORDS = {
			{ "stun", "Pallet", 2.5 },
			{ "parry", "Parry", 2.5 }, { "parried", "Parry", 2.5 }, { "dagger", "Parry", 2.5 },
			{ "twist", "Tof", 2.5 }, { "tof", "Tof", 2.5 },
			{ "wallhit", "Wall", 2.5 }, { "wipe", "Wall", 2.5 }, { "machete", "Wall", 2.5 },
		}
		local function bindEvent(ev)
			if not ev:IsA("RemoteEvent") then return end
			if ev.Name == "Stunover" then
				table.insert(antiStun.Conns, ev.OnClientEvent:Connect(function()
					if antiStun.On then antiStun.Until.Pallet = 0 end
				end))
				return
			end
			if ev.Name == "AfterAttack" then
				table.insert(antiStun.Conns, ev.OnClientEvent:Connect(function(atkType)
					if not antiStun.On or not localIsKiller() then return end
					if type(atkType) ~= "string" then return end
					local s = string.lower(atkType)
					if string.find(s, "parri", 1, true) or string.find(s, "dagger", 1, true) then
						markStun(2.5, "Parry")
					elseif string.find(s, "wallhit", 1, true) or string.find(s, "wipe", 1, true) or string.find(s, "machete", 1, true) then
						markStun(2.5, "Wall")
					elseif string.find(s, "stun", 1, true) then
						markStun(2.5, "Pallet")
					end
				end))
				return
			end
			local names = {}
			local node = ev
			for _ = 1, 4 do
				if not node or node == remotes.Parent then break end
				names[#names + 1] = string.lower(node.Name)
				if node == remotes then break end
				node = node.Parent
			end
			local path = table.concat(names, "/")
			local secs, ch = nil, nil
			for _, kw in ipairs(KEYWORDS) do
				if string.find(path, kw[1], 1, true) then
					if not secs or kw[3] > secs then
						secs = kw[3]
						ch = kw[2]
					end
				end
			end
			if not secs or not ch then return end
			table.insert(antiStun.Conns, ev.OnClientEvent:Connect(function()
				if antiStun.On and localIsKiller() then markStun(secs, ch) end
			end))
		end
		for _, d in ipairs(remotes:GetDescendants()) do
			pcall(bindEvent, d)
		end
		table.insert(antiStun.Conns, remotes.DescendantAdded:Connect(function(d)
			if antiStun.On then pcall(bindEvent, d) end
		end))
	end

	local OPT_KEYS = { Pallet = true, Parry = true, Tof = true, Wall = true }

	function API.SetAntiStunOpt(key, on)
		if not OPT_KEYS[key] then return end
		antiStun.Opt[key] = (on == true)
		if not on then antiStun.Until[key] = 0 end
	end

	function API.SetAntiStun(on)
		on = (on == true)
		if antiStun.On == on then return end
		antiStun.On = on
		antiStun.Gen = antiStun.Gen + 1
		if on then
			for k in pairs(antiStun.Until) do antiStun.Until[k] = 0 end
			antiStun.Char = nil
			antiStun.LastHealth = nil
			antiStun.PrevWalk = nil
			antiStun.PrevJump = nil
			antiStun.WalkSamples = {}
			antiStun.LastStateAt = 0
			pcall(setupAntiStunHooks)
			local gen = antiStun.Gen
			task.spawn(function()
				local hb = game:GetService("RunService").Heartbeat
				while antiStun.On and antiStun.Gen == gen and not unloaded do
					pcall(setupAntiStunHooks)
					if localIsKiller() then
						pcall(antiStunTick)
					end
					hb:Wait()
				end
			end)
		else
			for _, c in ipairs(antiStun.Conns) do pcall(function() c:Disconnect() end) end
			table.clear(antiStun.Conns)
			antiStun.Hooked = false
			for k in pairs(antiStun.Until) do antiStun.Until[k] = 0 end
		end
	end

	-- ===== CLEANUP =====
	function API.Destroy()
		pcall(function() API.SetAntiBlind(false) end)
		pcall(function() API.SetAntiLoop(false) end)
		pcall(function() API.SetAntiStun(false) end)
		pcall(function() API.SetAimM1(false) end)
		pcall(function() API.SetAimM2(false) end)
		pcall(function() API.SetPerksInfo(false) end)
		for _, c in ipairs(loopWindows.Conns) do pcall(function() c:Disconnect() end) end
		table.clear(loopWindows.Conns)
		loopWindows.Inited = false
		for _, c in ipairs(aimM1.InputConns) do pcall(function() c:Disconnect() end) end
		table.clear(aimM1.InputConns)
		aimM1.InputInited = false
		kpi.Running = false
	end

	SharedEnv.HanxKillerTools = API
	table.insert(TOFCleanupHooks, function() pcall(API.Destroy) end)
	return API
end)()

Callbacks["Killer / AntiBlind"] = function(v)
	FeatureState.KillerAntiBlind = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiBlind(FeatureState.KillerAntiBlind) end
end
Callbacks["Killer / AntiLoop"] = function(v)
	FeatureState.KillerAntiLoop = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiLoop(FeatureState.KillerAntiLoop) end
end
Callbacks["Killer / AimM1Distance"] = function(v)
	FeatureState.KillerAimM1Distance = safeClamp(tonumber(v) or 120, 20, 700)
	if HanxKillerTools then HanxKillerTools.SetAimM1Distance(FeatureState.KillerAimM1Distance) end
end
Callbacks["Killer / AimM1Smooth"] = function(v)
	FeatureState.KillerAimM1Smooth = safeClamp(tonumber(v) or 0.25, 0.01, 0.5)
	if HanxKillerTools then HanxKillerTools.SetAimM1Smooth(FeatureState.KillerAimM1Smooth) end
end
Callbacks["Killer / AimM1Head"] = function(v)
	FeatureState.KillerAimM1Head = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAimM1Head(FeatureState.KillerAimM1Head) end
end
Callbacks["Killer / AimM1Hold"] = function(v)
	FeatureState.KillerAimM1Hold = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAimM1Hold(FeatureState.KillerAimM1Hold) end
end
Callbacks["Killer / AimM1Zombie"] = function(v)
	FeatureState.KillerAimM1Zombie = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAimM1Zombie(FeatureState.KillerAimM1Zombie) end
end
Callbacks["Killer / AimM1"] = function(v)
	FeatureState.KillerAimM1 = (v == true)
	if HanxKillerTools then
		HanxKillerTools.SetAimM1Distance(FeatureState.KillerAimM1Distance)
		HanxKillerTools.SetAimM1Smooth(FeatureState.KillerAimM1Smooth)
		HanxKillerTools.SetAimM1Head(FeatureState.KillerAimM1Head)
		HanxKillerTools.SetAimM1Hold(FeatureState.KillerAimM1Hold)
		HanxKillerTools.SetAimM1Zombie(FeatureState.KillerAimM1Zombie)
		HanxKillerTools.SetAimM1(FeatureState.KillerAimM1)
	end
end
Callbacks["Killer / AimM2Smooth"] = function(v)
	FeatureState.KillerAimM2Smooth = safeClamp(tonumber(v) or 0.35, 0.05, 0.5)
	if HanxKillerTools then HanxKillerTools.SetAimM2Smooth(FeatureState.KillerAimM2Smooth) end
end
Callbacks["Killer / AimM2"] = function(v)
	FeatureState.KillerAimM2 = (v == true)
	if HanxKillerTools then
		HanxKillerTools.SetAimM2Smooth(FeatureState.KillerAimM2Smooth)
		HanxKillerTools.SetAimM2(FeatureState.KillerAimM2)
	end
end
Callbacks["Killer / PerksInfo"] = function(v)
	FeatureState.KillerPerksInfo = (v == true)
	if HanxKillerTools then HanxKillerTools.SetPerksInfo(FeatureState.KillerPerksInfo) end
end
Callbacks["Killer / AntiStun"] = function(v)
	FeatureState.KillerAntiStun = (v == true)
	if HanxKillerTools then
		HanxKillerTools.SetAntiStunOpt("Pallet", FeatureState.KillerAntiStunPallet)
		HanxKillerTools.SetAntiStunOpt("Parry", FeatureState.KillerAntiStunParry)
		HanxKillerTools.SetAntiStunOpt("Tof", FeatureState.KillerAntiStunTof)
		HanxKillerTools.SetAntiStunOpt("Wall", FeatureState.KillerAntiStunWall)
		HanxKillerTools.SetAntiStun(FeatureState.KillerAntiStun)
	end
end
Callbacks["Killer / AntiStunPallet"] = function(v)
	FeatureState.KillerAntiStunPallet = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiStunOpt("Pallet", FeatureState.KillerAntiStunPallet) end
end
Callbacks["Killer / AntiStunParry"] = function(v)
	FeatureState.KillerAntiStunParry = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiStunOpt("Parry", FeatureState.KillerAntiStunParry) end
end
Callbacks["Killer / AntiStunTof"] = function(v)
	FeatureState.KillerAntiStunTof = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiStunOpt("Tof", FeatureState.KillerAntiStunTof) end
end
Callbacks["Killer / AntiStunWall"] = function(v)
	FeatureState.KillerAntiStunWall = (v == true)
	if HanxKillerTools then HanxKillerTools.SetAntiStunOpt("Wall", FeatureState.KillerAntiStunWall) end
end

-- ============================================================================
-- HANX AUTO RUN (PC ONLY) -- otomatis lari terus; di HP tidak aktif (lihat API.Set)
-- ============================================================================
HanxAutoRun = (function()
	local GuiService = game:GetService("GuiService")
	local UIS = game:GetService("UserInputService")
	local API = {
		PcOn = false,
		MobileOn = false,
		PcThread = nil,
		MobileThread = nil,
		RespawnConn = nil,
		LastSet = nil,
	}

	local VirtualInputManager = nil
	pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

	-- ===== PC: tahan LeftShift lewat input keyboard asli / sintetis =====
	-- [FIX MACET SAAT AUTO RUN DI-OFF] Dulu di sini ada firesignal(UserInputService.InputBegan/
	-- InputEnded, input palsu). Sinyal itu juga dipakai kontrol inti Roblox + game; menembak
	-- sinyal itu dengan input palsu (apalagi InputEnded tepat saat fitur dimatikan) bisa
	-- membuat kontrol game macet total sampai keluar aplikasi lalu join lagi.
	-- Sekarang hanya pakai keypress/keyrelease atau VirtualInputManager. Kalau dua-duanya
	-- tidak tersedia, jalur PC tidak melakukan apa-apa (lebih baik daripada macet).
	local function pressShift(down)
		if type(keypress) == "function" and type(keyrelease) == "function" then
			local ok1 = pcall(function()
				if down then keypress(0x10) else keyrelease(0x10) end
			end)
			if ok1 then return true end
		end
		if VirtualInputManager then
			local ok2 = pcall(function()
				VirtualInputManager:SendKeyEvent(down, Enum.KeyCode.LeftShift, false, game)
			end)
			if ok2 then return true end
		end
		return false
	end

	local function startPc()
		if API.PcThread then pcall(task.cancel, API.PcThread) end
		API.PcThread = task.spawn(function()
			while API.PcOn do
				pressShift(true)
				-- [FIX LAG] Tombol Shift cuma perlu ditahan sekali; tidak perlu dikirim
				-- 10x/detik (tiap kirim = firesignal ke semua handler InputBegan game).
				task.wait(1)
			end
			pressShift(false)
			API.PcThread = nil
		end)
	end

	local function stopPc()
		local wasOn = API.PcOn == true
		API.PcOn = false
		if API.PcThread then pcall(task.cancel, API.PcThread); API.PcThread = nil end
		if wasOn then pcall(pressShift, false) end
	end

	-- ===== Mobile: cari tombol sprint di layar, lalu tekan otomatis =====
	local function getMobileSprintButton()
		local pg = LocalPlayer:FindFirstChild("PlayerGui")
		if not pg then return nil end
		local mob = pg:FindFirstChild("Survivor-mob")
		if not mob then return nil end
		local controls = mob:FindFirstChild("Controls")
		if not controls then return nil end
		local sprint = controls:FindFirstChild("sprint")
		if not sprint then return nil end
		if sprint:IsA("GuiButton") then return sprint end
		local icon = sprint:FindFirstChild("icon")
		if icon and icon:IsA("GuiButton") then return icon end
		if icon and icon.Parent and icon.Parent:IsA("GuiButton") then return icon.Parent end
		if sprint.Parent and sprint.Parent:IsA("GuiButton") then return sprint.Parent end
		return sprint
	end

	-- [FIX FREEZE SAAT AUTO RUN DI-OFF] Dulu tombol sprint ditekan lewat
	-- firesignal(MouseButton1Click + MouseButton1Down + MouseButton1Up). Menembak sinyal
	-- tombol milik game seperti itu bisa membuat state kontrol/touch game kacau (karakter
	-- tidak bisa gerak / layar tidak merespons sampai keluar aplikasi lalu join lagi).
	-- Sekarang: kirim sentuhan sintetis asli (touch Begin lalu End) di posisi tombol,
	-- sama seperti jari menyentuh tombol. Kalau tidak tersedia, pakai API resmi
	-- btn:Activate(), dan firesignal hanya cadangan terakhir dengan SATU sinyal saja.
	local TouchId = 9900
	local pressMode = "vim" -- "vim" | "activate" | "signal"
	local sprintAttrKnown = false

	local function tapVim(btn)
		if not (VirtualInputManager and GuiService) then return false end
		local ok = pcall(function()
			local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
			local inset = GuiService:GetGuiInset()
			local x = pos.X + size.X / 2 + inset.X
			local y = pos.Y + size.Y / 2 + inset.Y
			TouchId += 1
			local id = TouchId
			VirtualInputManager:SendTouchEvent(id, Enum.UserInputState.Begin.Value, x, y)
			task.wait(0.05)
			VirtualInputManager:SendTouchEvent(id, Enum.UserInputState.End.Value, x, y)
		end)
		return ok == true
	end

	local function pressSprint()
		local btn = getMobileSprintButton()
		if not btn then return false end
		if pressMode == "vim" then
			if tapVim(btn) then return true end
			pressMode = "activate"
		end
		if pressMode == "activate" then
			local ok = pcall(function() btn:Activate() end)
			if ok then return true end
			pressMode = "signal"
		end
		-- Cadangan terakhir: satu sinyal klik saja (tanpa Down/Up yang bisa nyangkut).
		pcall(function()
			if type(firesignal) == "function" then
				firesignal(btn.MouseButton1Click)
			elseif type(getconnections) == "function" then
				local cs = getconnections(btn.MouseButton1Click)
				for _, c in ipairs(cs) do
					if c.Fire then pcall(c.Fire, c) end
				end
			end
		end)
		return true
	end

	local function isMoving()
		local char = LocalPlayer.Character
		if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.12 then return true end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local v = hrp.AssemblyLinearVelocity
			if Vector3.new(v.X, 0, v.Z).Magnitude > 1.5 then return true end
		end
		return false
	end

	local function isCrouching()
		local char = LocalPlayer.Character
		if not char then return false end
		return char:GetAttribute("Crouching") == true or char:GetAttribute("Crouchingserver") == true
	end

	local function isSprinting()
		local char = LocalPlayer.Character
		if not char then return false end
		return char:GetAttribute("Sprinting") == true or char:GetAttribute("IsRunning") == true
	end

	local startMobile
	local function stopMobile()
		-- [FIX FORCE CLOSE] Cukup matikan flag. Thread berhenti sendiri dengan aman
		-- dan melepas sprint sekali. task.cancel dihapus karena membatalkan thread
		-- saat sedang menekan tombol bisa membuat game error / sprint nyangkut.
		API.MobileOn = false
	end

	startMobile = function()
		if API.MobileThread then return end
		local threadRef
		threadRef = task.spawn(function()
			-- [FIX AUTO RUN TIDAK BERFUNGSI] Di game ini tombol sprint/auto run cukup
			-- di-tap 1x: game sendiri yang mengaktifkan lari otomatis. Dulu script
			-- mengecek atribut Sprinting lalu tap berulang tiap 0.12s; kalau atribut itu
			-- tidak berubah, tap jadi on/off terus dan auto run tidak pernah aktif.
			-- Sekarang: tap 1x saat fitur dinyalakan, tanpa tap berulang.
			if API.MobileOn then
				task.wait(0.25)
				local waited = 0
				while API.MobileOn and waited < 2 and not getMobileSprintButton() do
					task.wait(0.2)
					waited += 0.2
				end
				-- Kalau status sprint tidak terbaca berubah, coba metode tap berikutnya.
				-- Jumlah tap selalu ganjil, jadi kalau tombolnya toggle hasil akhirnya tetap ON.
				for _ = 1, 3 do
					if not API.MobileOn then break end
					if not getMobileSprintButton() then break end
					pcall(pressSprint)
					task.wait(0.2)
					if isSprinting() then sprintAttrKnown = true; break end
					if pressMode == "vim" then pressMode = "activate"
					elseif pressMode == "activate" then pressMode = "signal" end
				end
			end
			-- Tunggu sampai fitur dimatikan. Tidak ada tap ulang dan tidak ada kerja berat.
			while API.MobileOn do
				task.wait(0.25)
			end
			-- Fitur dimatikan: lepas auto run dengan 1x tap. Kalau status sprint tidak
			-- pernah terbaca, tetap tap 1x karena tombolnya toggle.
			task.wait(0.2)
			if isSprinting() or not sprintAttrKnown then
				pcall(pressSprint)
			end
			if API.MobileThread == threadRef then
				API.MobileThread = nil
				-- Kalau fitur sempat dinyalakan lagi saat thread sedang berhenti, mulai thread baru.
				if API.MobileOn then startMobile() end
			end
		end)
		API.MobileThread = threadRef
	end

	local function ensureRespawn()
		if not API.RespawnConn then
			API.RespawnConn = LocalPlayer.CharacterAdded:Connect(function()
				task.wait(1)
				if API.PcOn then startPc() end
				if API.MobileOn then startMobile() end
			end)
		end
	end

	function API.SetPC(v)
		ensureRespawn()
		v = (v == true)
		API.PcOn = v
		if v then startPc() else stopPc() end
	end

	function API.SetMobile(v)
		ensureRespawn()
		v = (v == true)
		API.MobileOn = v
		if v then startMobile() else stopMobile() end
	end

	function API.Set(v)
		v = (v == true)
		-- [PC ONLY] Auto Run sekarang khusus PC (menahan LeftShift). Di HP layar sentuh
		-- fitur ini TIDAK melakukan apa-apa: tidak ada tap tombol, tidak ada thread,
		-- tidak ada sinyal. Jadi tidak ada frame drop dan tidak ada kontrol yang macet
		-- saat toggle dinyalakan atau dimatikan di HP.
		if UIS.TouchEnabled == true then
			API.MobileOn = false
			return
		end
		-- [FIX MACET SAAT AUTO RUN DI-OFF] OnToggle dan Callbacks["Survivor / AutoRun"]
		-- sama-sama memanggil Set dengan nilai yang sama. Tanpa dedupe, start/stop
		-- bisa jalan dua kali berturut-turut. Sekarang panggilan kedua diabaikan.
		if API.LastSet == v then return end
		API.LastSet = v
		API.SetPC(v)
	end

	SharedEnv.HanxAutoRun = API
	return API
end)()

-- ============================================================================
-- HANX ANTI SLOW VAULT -- hapus tag SlowVault + paksa SurvivorVault fast tier
-- ============================================================================
HanxAntiSlowVault = (function()
	local API = { On = false, TagConn = nil, Mod = nil, OrigEval = nil }

	local function applyForceFast(on)
		pcall(function()
			if not API.Mod then
				local rs = game:GetService("ReplicatedStorage")
				local m = rs:FindFirstChild("Modules")
				m = m and m:FindFirstChild("Survivors")
				m = m and m:FindFirstChild("SurvivorVault")
				if not m then return end
				local ok, mod = pcall(require, m)
				if not ok or type(mod) ~= "table" then return end
				API.Mod = mod
				API.OrigEval = mod.evaluate
			end
			if on then
				API.Mod.evaluate = function() return true, "ready", 3 end
			else
				API.Mod.evaluate = API.OrigEval
			end
		end)
	end

	function API.Set(on)
		on = (on == true)
		if API.On == on then return end
		API.On = on
		local cs = game:GetService("CollectionService")
		if on then
			for _, v in ipairs(cs:GetTagged("SlowVault")) do
				pcall(function() cs:RemoveTag(v, "SlowVault") end)
			end
			if API.TagConn then pcall(function() API.TagConn:Disconnect() end) end
			API.TagConn = cs:GetInstanceAddedSignal("SlowVault"):Connect(function(inst)
				if API.On then pcall(function() cs:RemoveTag(inst, "SlowVault") end) end
			end)
		else
			if API.TagConn then pcall(function() API.TagConn:Disconnect() end); API.TagConn = nil end
		end
		applyForceFast(on)
	end

	SharedEnv.HanxAntiSlowVault = API
	return API
end)()

-- ============================================================================
-- HANX AUTO DODGE -- Crouch (animasi killer) + Spear (proyektil Veil)
-- ============================================================================
HanxAutoDodge = (function()
	if SharedEnv.HanxAutoDodge and type(SharedEnv.HanxAutoDodge.Destroy) == "function" then
		pcall(SharedEnv.HanxAutoDodge.Destroy)
	end

	local API = {}
	local alive = true
	local conns = {}
	local function track(c)
		if c then table.insert(conns, c) end
		return c
	end

	local CFG = {
		Crouch = false,
		Spear = false,
		CrouchRange = 40,
		CrouchHold = 1.2,
		SpearStep = 8,
		SpearHold = 1,
	}

	-- animasi serangan killer yang memicu crouch dodge
	local CROUCH_ANIM_ID = "100014992013740"

	local function remote(...)
		local node = ReplicatedStorage
		for _, name in ipairs({ ... }) do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	local function isKillerPlayer(plr)
		if not plr then return false end
		if plr.Team and plr.Team.Name == "Killer" then return true end
		local ok, role = pcall(function() return plr:GetAttribute("Role") end)
		return ok and role ~= nil and string.lower(tostring(role)) == "killer"
	end

	-- ===== AUTO DODGE CROUCH =====
	local crouchUntil = 0
	local crouchRunning = false

	local function pressCrouchBtn()
		pcall(function()
			local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local mob = pg and pg:FindFirstChild("Survivor-mob")
			local ctrl = mob and mob:FindFirstChild("Controls")
			local btn = ctrl and ctrl:FindFirstChild("crouch")
			if btn and typeof(firesignal) == "function" then
				firesignal(btn.MouseButton1Click)
			end
		end)
	end

	local function triggerCrouch()
		-- trigger beruntun cuma memperpanjang waktu crouch, bukan numpuk loop
		crouchUntil = math.max(crouchUntil, tick() + CFG.CrouchHold)
		if crouchRunning then return end
		crouchRunning = true
		task.spawn(function()
			local c = LocalPlayer.Character
			if not c then
				crouchRunning = false
				return
			end
			local hum = c:FindFirstChildOfClass("Humanoid")
			local changeAttr = remote("Remotes", "Mechanics", "ChangeAttribute")
			local run = remote("Remotes", "Chase", "Runevent")

			pcall(function() c:SetAttribute("Crouching", true) end)
			if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
			if run then pcall(function() run:FireServer(c, false) end) end
			if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
			pressCrouchBtn()

			while alive and tick() < crouchUntil and c.Parent do
				if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
				task.wait(0.1)
			end

			pcall(function() c:SetAttribute("Crouching", false) end)
			if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", false) end) end
			if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
			pressCrouchBtn()
			crouchRunning = false
		end)
	end

	local watchedChars = setmetatable({}, { __mode = "k" })
	local watchedAnimators = setmetatable({}, { __mode = "k" })

	local function attachAnimator(killerChar, animator)
		if not animator or watchedAnimators[animator] then return end
		watchedAnimators[animator] = true
		track(animator.AnimationPlayed:Connect(function(animTrack)
			if not alive or not CFG.Crouch then return end
			local animation = animTrack and animTrack.Animation
			local animId = animation and animation.AnimationId or ""
			if string.match(animId, "%d+") ~= CROUCH_ANIM_ID then return end

			local myChar = LocalPlayer.Character
			if not myChar then return end
			local state = myChar:GetAttribute("State")
			if myChar:GetAttribute("Knocked") == true
				or myChar:GetAttribute("IsHooked") == true
				or state == "Downed" or state == "Dead" then
				return
			end

			local myRoot = myChar:FindFirstChild("HumanoidRootPart")
			local kRoot = killerChar and killerChar:FindFirstChild("HumanoidRootPart")
			if myRoot and kRoot and (myRoot.Position - kRoot.Position).Magnitude <= CFG.CrouchRange then
				triggerCrouch()
			end
		end))
	end

	local function attachCharacter(killerChar)
		if not killerChar or watchedChars[killerChar] then return end
		watchedChars[killerChar] = true
		task.spawn(function()
			local humanoid = killerChar:FindFirstChildOfClass("Humanoid") or killerChar:WaitForChild("Humanoid", 5)
			if not humanoid then return end
			local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
			if animator then attachAnimator(killerChar, animator) end
			track(humanoid.ChildAdded:Connect(function(child)
				if child:IsA("Animator") then attachAnimator(killerChar, child) end
			end))
		end)
	end

	local function watchPlayer(player)
		if player == LocalPlayer then return end
		local function tryAttach()
			if isKillerPlayer(player) and player.Character then
				attachCharacter(player.Character)
			end
		end
		track(player.CharacterAdded:Connect(function()
			task.wait(0.2)
			tryAttach()
		end))
		track(player:GetPropertyChangedSignal("Team"):Connect(tryAttach))
		tryAttach()
	end

	for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
	track(Players.PlayerAdded:Connect(watchPlayer))

	-- ===== AUTO DODGE SPEAR =====
	local dodging = false

	track(workspace.ChildAdded:Connect(function(child)
		if not alive or not CFG.Spear or not child or child.Name ~= "Spearprojectile" then return end
		if not LocalPlayer.Team or isKillerPlayer(LocalPlayer) then return end

		task.spawn(function()
			if dodging then return end
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then return end

			task.wait(0.05)
			local mainPart = child:WaitForChild("Hitbox", 1) or child:WaitForChild("Spear1", 1)
				or child.PrimaryPart or child:FindFirstChildWhichIsA("BasePart")
			if not mainPart then return end

			task.wait()
			local originPos = mainPart.Position
			local spearDir = mainPart.CFrame.UpVector
			local toPlayer = root.Position - originPos
			if toPlayer.Magnitude < 0.1 then return end

			if spearDir:Dot(toPlayer.Unit) > 0.85 then
				dodging = true

				local side = spearDir:Cross(Vector3.yAxis)
				if side.Magnitude < 0.1 then side = root.CFrame.RightVector end
				side = side.Unit
				local sign = (toPlayer:Dot(side) >= 0) and 1 or -1
				local offset = side * (CFG.SpearStep * sign)

				root.CFrame = root.CFrame + offset
				task.wait(CFG.SpearHold)
				if root and root.Parent then root.CFrame = root.CFrame - offset end
				dodging = false
			end
		end)
	end))

	function API.SetCrouch(v) CFG.Crouch = (v == true) end
	function API.SetSpear(v) CFG.Spear = (v == true) end
	function API.SetCrouchRange(n) CFG.CrouchRange = math.clamp(tonumber(n) or 40, 5, 120) end
	function API.SetCrouchHold(n) CFG.CrouchHold = math.clamp(tonumber(n) or 1.2, 0.2, 4) end
	function API.SetSpearStep(n) CFG.SpearStep = math.clamp(tonumber(n) or 8, 3, 20) end
	function API.SetSpearHold(n) CFG.SpearHold = math.clamp(tonumber(n) or 1, 0.3, 3) end
	function API.GetConfig() return CFG end

	function API.Destroy()
		alive = false
		CFG.Crouch = false
		CFG.Spear = false
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		conns = {}
		if SharedEnv.HanxAutoDodge == API then SharedEnv.HanxAutoDodge = nil end
	end

	SharedEnv.HanxAutoDodge = API
	return API
end)()

-- ============================================================================
-- -- INVISIBLE GHOST (VIP) — sembunyi bawah tanah + ghost clone, tanpa floating GUI --
-- ============================================================================
HanxInvisible = (function()
	local genv = (typeof(getgenv) == "function" and getgenv()) or _G
	if genv.HanxInvisible and genv.HanxInvisible.Destroy then
		pcall(genv.HanxInvisible.Destroy)
	end
	local S = {
		Master = false,
		Active = false,
		Under = false,
		Busy = false,
		Depth = 2.4,
		StandH = 3,
		Ghost = true,
		Lock = false,
		CloneAlpha = 0.55,
		OutlineColor = Color3.fromRGB(130, 228, 255),
		FillColor = Color3.fromRGB(36, 160, 255),
		CloneSpeed = 1.1,
	}
	local API = {}
	genv.HanxInvisible = API
	SharedEnv.HanxInvisible = API

	local conns = {}
	local CAM_PRE, CAM_POST = "HanxInvPre", "HanxInvPost"
	local ANIMS = {
		R15 = { idle = "rbxassetid://507766388", walk = "rbxassetid://507777826" },
		R6 = { idle = "rbxassetid://180435571", walk = "rbxassetid://180426354" },
	}
	local cloneModel
	local realChar, saved
	local surfPos, surfYaw, surfY = Vector3.zero, 0, 0
	local noclipConn, frameConn
	local tracks, animName, animSpeed, controls
	local idleTime = 0
	local SINK_DEPTH = 2.4
	local ANIM_DELAY = 0.1
	local FLOW_ANIM = "rbxassetid://126526181422628"
	local CORE_PARTS = { HumanoidRootPart = true, Torso = true, UpperTorso = true, LowerTorso = true, Head = true }
	local animTrack, lockConn
	local savedHipHeight, savedMovement, lockedCFrame
	local bodyLocked, diveToken, baseSpeed = false, 0, 16
	local cloneOrig = setmetatable({}, { __mode = "k" })

	local function uiRefresh()
		if API.OnChange then pcall(API.OnChange, S.Master) end
	end

	local function fillExclusions(list)
		table.clear(list)
		if realChar then list[#list + 1] = realChar end
		if cloneModel then list[#list + 1] = cloneModel end
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Character then list[#list + 1] = pl.Character end
		end
		return list
	end

	local function groundAt(x, z, fromY, rp, ex)
		rp.FilterDescendantsInstances = fillExclusions(ex)
		for _ = 1, 5 do
			local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -16, 0), rp)
			if not hit then return nil end
			if hit.Instance.CanCollide and hit.Normal.Y > 0.3 then return hit.Position.Y end
			ex[#ex + 1] = hit.Instance
			rp.FilterDescendantsInstances = ex
		end
		return nil
	end

	local function wallFilter(pos, vel, rp, ex)
		local flat = Vector3.new(vel.X, 0, vel.Z)
		local mag = flat.Magnitude
		if mag < 0.05 then return vel end
		local reach = 1.6 + mag * 0.08
		local out = flat
		for _ = 1, 2 do
			local blocked = false
			local d = out.Magnitude > 0.05 and out.Unit or flat.Unit
			local sd = Vector3.new(-d.Z, 0, d.X)
			for _, h in ipairs({ -0.5, 1.5 }) do
				for _, o in ipairs({ 0, 0.9, -0.9 }) do
					local origin = pos + Vector3.new(0, h, 0) + sd * o
					local list = {}
					for _, obj in ipairs(fillExclusions(ex)) do list[#list + 1] = obj end
					rp.FilterDescendantsInstances = list
					local hit
					for _ = 1, 4 do
						hit = workspace:Raycast(origin, d * reach, rp)
						if hit and not hit.Instance.CanCollide then
							list[#list + 1] = hit.Instance
							rp.FilterDescendantsInstances = list
							hit = nil
						else
							break
						end
					end
					if hit and math.abs(hit.Normal.Y) < 0.7 then
						local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
						if n.Magnitude > 0.01 then
							n = n.Unit
							local into = out:Dot(n)
							if into < 0 then out = out - n * into end
							blocked = true
						end
					end
				end
			end
			if not blocked then break end
		end
		return Vector3.new(out.X, vel.Y, out.Z)
	end

	local function flatDir(v)
		local f = Vector3.new(v.X, 0, v.Z)
		if f.Magnitude > 0.001 then return f.Unit end
		return nil
	end

	local function moveDirection(humanoid)
		local md = humanoid and humanoid.MoveDirection
		if typeof(md) == "Vector3" then
			local flat = Vector3.new(md.X, 0, md.Z)
			if flat.Magnitude > 0.05 then return flat.Unit end
		end
		if not controls then
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local ms = scripts and scripts:FindFirstChild("PlayerModule")
			if ms then
				local ok, module = pcall(require, ms)
				if ok and type(module) == "table" and type(module.GetControls) == "function" then
					local ok2, c = pcall(module.GetControls, module)
					if ok2 then controls = c end
				end
			end
		end
		local cam = workspace.CurrentCamera
		local look = cam and flatDir(cam.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local right = cam and flatDir(cam.CFrame.RightVector) or Vector3.new(1, 0, 0)
		local raw
		if controls then pcall(function() raw = controls:GetMoveVector() end) end
		if typeof(raw) == "Vector3" and raw.Magnitude > 0.05 then
			local w = right * raw.X - look * raw.Z
			if w.Magnitude > 1 then w = w.Unit end
			return w
		end
		local m = Vector3.zero
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then m = m + look end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then m = m - look end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then m = m + right end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then m = m - right end
		if m.Magnitude > 1 then return m.Unit end
		return m
	end

	local function unbindCamera()
		pcall(function() RunService:UnbindFromRenderStep(CAM_PRE) end)
		pcall(function() RunService:UnbindFromRenderStep(CAM_POST) end)
	end

	local function lockCamera(clone)
		unbindCamera()
		local part = clone:FindFirstChild("Head") or clone:FindFirstChild("HumanoidRootPart")
		if not part then return end
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = part
		end
		local function keep()
			if not S.Under or not part.Parent then return end
			local c = workspace.CurrentCamera
			if c and c.CameraSubject ~= part then
				c.CameraType = Enum.CameraType.Custom
				c.CameraSubject = part
			end
		end
		RunService:BindToRenderStep(CAM_PRE, Enum.RenderPriority.Camera.Value - 1, keep)
		RunService:BindToRenderStep(CAM_POST, Enum.RenderPriority.Camera.Value + 50, keep)
	end

	local function restoreCamera(char)
		unbindCamera()
		local function apply()
			local cam = workspace.CurrentCamera
			if not cam then return end
			local c = (char and char.Parent) and char or LocalPlayer.Character
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraType = Enum.CameraType.Custom
				cam.CameraSubject = hum
			end
		end
		apply()
		task.defer(apply)
		task.delay(0.12, apply)
	end

	local function destroyModels()
		local c = cloneModel
		cloneModel = nil
		if c then pcall(function() c:Destroy() end) end
		for _, o in ipairs(workspace:GetChildren()) do
			if o:IsA("Model") and o.Name == LocalPlayer.Name .. "_InvClone" then
				pcall(function() o:Destroy() end)
			end
		end
	end

	local function copyModel(char, name)
		local prev = char.Archivable
		char.Archivable = true
		local m = char:Clone()
		char.Archivable = prev
		if not m then return nil end
		m.Name = name
		local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("SurfaceGui")
					or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("Highlight") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = (d == root)
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				if d ~= root then d.Massless = true end
				if d.Name == "HumanoidRootPart" then
					d.Transparency = 1
				end
			end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			hum.PlatformStand = true
		end
		m.Parent = workspace
		return m
	end

	local function loadAnims(model)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if not hum then return nil end
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		local ids = ANIMS[hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"]
		local t = {}
		for k, id in pairs(ids) do
			local a = Instance.new("Animation")
			a.AnimationId = id
			local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
			if ok and tr then
				tr.Looped = true
				tr.Priority = Enum.AnimationPriority.Action
				t[k] = tr
			end
		end
		return t
	end

	local function play(name, speed)
		if not tracks then return end
		if animName ~= name then
			for k, t in pairs(tracks) do
				if k ~= name and t.IsPlaying then pcall(function() t:Stop(0.18) end) end
			end
			if tracks[name] then pcall(function() tracks[name]:Play(0.18) end) end
			animName = name
			animSpeed = nil
		end
		if speed and tracks[name] and (animSpeed == nil or math.abs(animSpeed - speed) > 0.03) then
			animSpeed = speed
			pcall(function() tracks[name]:AdjustSpeed(speed) end)
		end
	end

	local function setNoclip(char, on)
		if noclipConn then pcall(function() noclipConn:Disconnect() end) noclipConn = nil end
		if on then
			noclipConn = RunService.Stepped:Connect(function()
				if not char or not char.Parent then return end
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
				end
			end)
		elseif char and char.Parent then
			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") and CORE_PARTS[p.Name] then p.CanCollide = true end
			end
		end
	end

	local function releaseBody()
		bodyLocked = false
		if frameConn then pcall(function() frameConn:Disconnect() end) frameConn = nil end
		if lockConn then pcall(function() lockConn:Disconnect() end) lockConn = nil end
		if animTrack then
			pcall(function() animTrack:Stop(0.15) animTrack:Destroy() end)
			animTrack = nil
		end
		if tracks then for _, t in pairs(tracks) do pcall(function() t:Stop(0) end) end end
		tracks, animName, animSpeed = nil, nil, nil
	end

	local function restoreBody(char, hum, hrp)
		if hrp and hrp.Parent then
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
		if hum and hum.Parent and savedMovement then
			hum.WalkSpeed = savedMovement.WalkSpeed
			hum.JumpPower = savedMovement.JumpPower
			hum.JumpHeight = savedMovement.JumpHeight
			hum.AutoRotate = savedMovement.AutoRotate
		end
		savedMovement = nil
		setNoclip(char, false)
		local base = lockedCFrame
		lockedCFrame = nil
		if hum and hum.Parent and savedHipHeight ~= nil then hum.HipHeight = savedHipHeight end
		savedHipHeight = nil
		if hrp and hrp.Parent then
			local origin = base or hrp.CFrame
			hrp.CFrame = origin * CFrame.new(0, SINK_DEPTH + 0.3, 0)
			local vel = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
		end
	end

	local function guardFall(char, cf)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 1.0 do
				RunService.Heartbeat:Wait()
				if not char.Parent or S.Under then return end
				local root = char:FindFirstChild("HumanoidRootPart")
				local hum = char:FindFirstChildOfClass("Humanoid")
				if not root then return end
				if root.Anchored then root.Anchored = false end
				if hum and hum.PlatformStand then hum.PlatformStand = false end
				if root.Position.Y < cf.Position.Y - 2.5 and root.AssemblyLinearVelocity.Y < -6 then
					root.CFrame = cf
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end)
	end

	-- Tampilan ghost: transparan biru + garis nyala, tanpa billboard/ikon melayang.
	local function styleClone()
		local m = cloneModel
		if not m or not m.Parent then return end
		local alpha = math.clamp(S.CloneAlpha, 0, 0.95)
		for _, d in ipairs(m:GetDescendants()) do
			local isPart = d:IsA("BasePart") and d.Name ~= "HumanoidRootPart"
			if isPart or d:IsA("Decal") or d:IsA("Texture") then
				if cloneOrig[d] == nil then cloneOrig[d] = d.Transparency end
				local o = cloneOrig[d]
				d.Transparency = S.Ghost and math.min(1, o + (1 - o) * alpha) or o
			end
		end
		local hl = m:FindFirstChild("HanxGhostAura")
		if S.Ghost then
			if not hl then
				hl = Instance.new("Highlight")
				hl.Name = "HanxGhostAura"
				hl.Adornee = m
				hl.Parent = m
			end
			hl.FillColor = S.FillColor
			hl.FillTransparency = math.clamp(0.5 + alpha * 0.3, 0.5, 0.9)
			hl.OutlineColor = S.OutlineColor
			hl.OutlineTransparency = 0.15
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		elseif hl then
			hl:Destroy()
		end
	end

	local dive, surface
	dive = function()
		if S.Under or S.Busy then return end
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return end
		S.Busy = true
		realChar = char
		local rpG = RaycastParams.new()
		rpG.FilterType = Enum.RaycastFilterType.Exclude
		rpG.IgnoreWater = true
		local rpW = RaycastParams.new()
		rpW.FilterType = Enum.RaycastFilterType.Exclude
		rpW.IgnoreWater = true
		local ex = {}
		local startCF = hrp.CFrame
		local look = startCF.LookVector
		surfYaw = math.atan2(-look.X, -look.Z)
		local g0 = groundAt(startCF.Position.X, startCF.Position.Z, startCF.Position.Y + 1, rpG, ex)
		S.StandH = g0 and math.clamp(startCF.Position.Y - g0, 2, 5) or 3
		surfY = startCF.Position.Y
		surfPos = Vector3.new(startCF.Position.X, surfY, startCF.Position.Z)
		cloneModel = copyModel(char, LocalPlayer.Name .. "_InvClone")
		if not cloneModel then
			S.Busy = false
			destroyModels()
			return
		end
		styleClone()
		local cr = cloneModel:FindFirstChild("HumanoidRootPart") or cloneModel.PrimaryPart
		if cr then cr.CFrame = CFrame.new(surfPos) * CFrame.Angles(0, surfYaw, 0) end
		tracks = loadAnims(cloneModel)
		play("idle", 1)
		S.Under = true
		lockCamera(cloneModel)
		diveToken = diveToken + 1
		local myToken = diveToken
		saved = { Tool = char:FindFirstChildOfClass("Tool") }
		savedHipHeight = hum.HipHeight
		savedMovement = {
			WalkSpeed = hum.WalkSpeed,
			JumpPower = hum.JumpPower,
			JumpHeight = hum.JumpHeight,
			AutoRotate = hum.AutoRotate,
		}
		baseSpeed = hum.WalkSpeed
		pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				local a = Instance.new("Animation")
				a.AnimationId = FLOW_ANIM
				animTrack = animator:LoadAnimation(a)
				animTrack.Priority = Enum.AnimationPriority.Action4
				animTrack.Looped = true
			end
		end)
		setNoclip(char, true)
		hum.HipHeight = savedHipHeight - SINK_DEPTH
		hrp.CFrame = hrp.CFrame * CFrame.new(0, -SINK_DEPTH, 0)
		do
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
		end
		local vel = Vector3.zero
		local yaw = surfYaw
		local scanAcc = 0
		local groundTargetY = nil
		local function lockCF()
			return CFrame.new(surfPos.X, surfPos.Y - SINK_DEPTH, surfPos.Z) * CFrame.Angles(0, yaw, 0)
		end
		task.spawn(function()
			task.wait(ANIM_DELAY)
			if not S.Under or myToken ~= diveToken or not char.Parent or not hrp.Parent then return end
			if animTrack then animTrack:Play(0.15) end
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
			hum.AutoRotate = false
			lockedCFrame = lockCF()
			hrp.CFrame = lockedCFrame
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			bodyLocked = true
			lockConn = RunService.Heartbeat:Connect(function()
				if not S.Under or not char.Parent then return end
				if hum.Parent then
					hum.WalkSpeed = 0
					hum.JumpPower = 0
					hum.JumpHeight = 0
					hum.AutoRotate = false
				end
				if hrp.Parent and lockedCFrame then
					hrp.Anchored = false
					hrp.CFrame = lockedCFrame
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end
			end)
		end)
		frameConn = RunService.RenderStepped:Connect(function(dt)
			if not S.Under or not char.Parent then return end
			local cr2 = cloneModel and cloneModel.Parent and (cloneModel:FindFirstChild("HumanoidRootPart") or cloneModel.PrimaryPart)
			if not cr2 then return end
			local md = S.Lock and Vector3.zero or moveDirection(hum)
			local speed = math.clamp(baseSpeed * S.CloneSpeed, 4, 90)
			local moving = md.Magnitude > 0.1
			local target = moving and (md * speed) or Vector3.zero
			vel = vel:Lerp(target, 1 - math.exp(-dt * 16))
			scanAcc = scanAcc + dt
			if scanAcc >= 0.05 then
				scanAcc = 0
				if vel.Magnitude > 0.05 then
					vel = wallFilter(Vector3.new(surfPos.X, surfY, surfPos.Z), vel, rpW, ex)
				end
				local gx, gz = surfPos.X + vel.X * 0.05, surfPos.Z + vel.Z * 0.05
				local g = (not S.Lock) and groundAt(gx, gz, surfY + 1, rpG, ex) or nil
				if moving and g then
					local f = md.Unit
					local gf = groundAt(gx + f.X * 1.5, gz + f.Z * 1.5, surfY + 1, rpG, ex)
					if gf and gf > g and gf - g <= 2.5 then g = gf end
				end
				if g then groundTargetY = g + S.StandH end
			end
			local nx, nz = surfPos.X + vel.X * dt, surfPos.Z + vel.Z * dt
			if groundTargetY and not S.Lock then
				local diff = groundTargetY - surfY
				local rate = diff > 0 and 18 or 40
				surfY = surfY + math.clamp(diff * (1 - math.exp(-dt * 24)), -rate * dt, rate * dt)
			end
			surfPos = Vector3.new(nx, surfY, nz)
			if moving then
				local wanted = math.atan2(-md.X, -md.Z)
				local delta = (wanted - yaw + math.pi) % (2 * math.pi) - math.pi
				yaw = yaw + delta * (1 - math.exp(-dt * 12))
			end
			cr2.CFrame = CFrame.new(surfPos) * CFrame.Angles(0, yaw, 0)
			local wantAnim = moving and "walk" or "idle"
			local wantSpeed = moving and math.clamp(speed / 16, 0.7, 2.4) or 1
			play(wantAnim, wantSpeed)
			if bodyLocked and hrp.Parent then
				lockedCFrame = lockCF()
				hrp.CFrame = lockedCFrame
			end
		end)
		S.Busy = false
		uiRefresh()
	end

	surface = function()
		if not S.Under then return end
		local char = realChar
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		S.Under = false
		S.Busy = true
		local sv = saved
		releaseBody()
		if char and char.Parent and hrp and hrp.Parent then
			restoreBody(char, hum, hrp)
			guardFall(char, hrp.CFrame)
			local tool = sv and sv.Tool
			if tool and tool.Parent == char and hum and hum.Parent then
				task.delay(0.12, function()
					if S.Under or not char.Parent or tool.Parent ~= char then return end
					pcall(function() hum:UnequipTools() end)
					task.wait(0.05)
					if not S.Under and char.Parent and hum.Parent then
						pcall(function() hum:EquipTool(tool) end)
					end
				end)
			end
		else
			lockedCFrame, savedMovement, savedHipHeight = nil, nil, nil
			setNoclip(nil, false)
		end
		S.Busy = false
		destroyModels()
		restoreCamera(char)
		saved = nil
		realChar = nil
		uiRefresh()
	end

	local floatLastKey, updateFloatVisual

	local function setMaster(on)
		on = (on == true) and isVipUnlocked()
		if S.Master == on then return end
		S.Master = on
		S.Active = false
		idleTime = 0
		if not on and S.Under then surface() end
		FeatureState.InvisVipEnable = on
		if type(refreshToggleVisuals) == "function" then pcall(refreshToggleVisuals) end
		floatLastKey = nil
		if updateFloatVisual then pcall(updateFloatVisual) end
		uiRefresh()
	end

	local function setActive(on)
		on = (on == true) and S.Master and isVipUnlocked()
		if S.Active == on then return end
		S.Active = on
		idleTime = 0
		if not on and S.Under then surface() end
		floatLastKey = nil
		if updateFloatVisual then pcall(updateFloatVisual) end
		uiRefresh()
	end

	-- ===== FLOATING BUTTON MODERN (tap ON/OFF, drag sentuh + mouse, snap kiri/kanan) =====
	local floatBtn, floatChip, floatStateLbl, floatDot, floatStroke, floatGrad, floatGlow
	local floatConns = {}
	local floatPos = nil
	local FLOAT_W, FLOAT_H = 114, 46

	local function viewportSize()
		local cam = workspace.CurrentCamera
		return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	end

	local function clampFloatXY(x, y)
		local vp = viewportSize()
		local w = (floatBtn and floatBtn.AbsoluteSize.X > 0) and floatBtn.AbsoluteSize.X or FLOAT_W
		local h = (floatBtn and floatBtn.AbsoluteSize.Y > 0) and floatBtn.AbsoluteSize.Y or FLOAT_H
		local mx, top, mb = 8, 52, 8
		local nx = math.clamp(x, mx, math.max(mx, vp.X - mx - w))
		local ny = math.clamp(y, top, math.max(top, vp.Y - mb - h))
		return nx, ny
	end

	updateFloatVisual = function()
		if not floatBtn or not floatBtn.Parent then return end
		local armed = (S.Master == true) and isVipUnlocked() and isTokenValid()
		local active = (S.Active == true) or (S.Under == true)
		local canShow = armed and (FeatureState.InvisFloat ~= false)
		local key = tostring(canShow) .. "|" .. tostring(active)
		if key == floatLastKey then return end
		floatLastKey = key
		floatBtn.Visible = canShow
		if not canShow then return end
		local vp = viewportSize()
		if not floatPos then
			local nx, ny = clampFloatXY(vp.X - 8 - FLOAT_W, math.floor(vp.Y * 0.62))
			floatPos = Vector2.new(nx, ny)
		end
		local px, py = clampFloatXY(floatPos.X, floatPos.Y)
		floatPos = Vector2.new(px, py)
		floatBtn.Position = UDim2.fromOffset(math.floor(px + 0.5), math.floor(py + 0.5))
		if active then
			floatStateLbl.Text = "ON"
			floatStateLbl.TextColor3 = Color3.fromRGB(120, 255, 205)
			floatDot.BackgroundColor3 = Color3.fromRGB(70, 255, 175)
			floatStroke.Color = Color3.fromRGB(70, 255, 185)
			floatStroke.Transparency = 0.12
			floatGlow.Color = Color3.fromRGB(40, 255, 180)
			floatGlow.Transparency = 0.7
			floatGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(13, 44, 44)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 28, 58)),
			})
			if floatChip then floatChip.BackgroundColor3 = Color3.fromRGB(22, 70, 66) end
		else
			floatStateLbl.Text = "OFF"
			floatStateLbl.TextColor3 = Color3.fromRGB(190, 186, 220)
			floatDot.BackgroundColor3 = Color3.fromRGB(110, 108, 140)
			floatStroke.Color = Color3.fromRGB(150, 140, 220)
			floatStroke.Transparency = 0.28
			floatGlow.Color = Color3.fromRGB(140, 120, 230)
			floatGlow.Transparency = 0.86
			floatGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 22, 46)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(17, 16, 34)),
			})
			if floatChip then floatChip.BackgroundColor3 = Color3.fromRGB(34, 30, 64) end
		end
	end

	local function buildFloat()
		local parentGui = GUIRefs and GUIRefs.ScreenGui
		if not parentGui then return end
		if floatBtn and floatBtn.Parent then return end

		floatBtn = Instance.new("TextButton")
		floatBtn.Name = "HanxInvisFloat"
		floatBtn.AutoButtonColor = false
		floatBtn.Text = ""
		floatBtn.AnchorPoint = Vector2.new(0, 0)
		floatBtn.Size = UDim2.fromOffset(FLOAT_W, FLOAT_H)
		floatBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		floatBtn.BorderSizePixel = 0
		floatBtn.Visible = false
		floatBtn.ZIndex = 72
		floatBtn.Parent = parentGui

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(1, 0)
		btnCorner.Parent = floatBtn

		floatGrad = Instance.new("UIGradient")
		floatGrad.Rotation = 18
		floatGrad.Color = ColorSequence.new(Color3.fromRGB(24, 22, 46))
		floatGrad.Parent = floatBtn

		floatStroke = Instance.new("UIStroke")
		floatStroke.Color = Color3.fromRGB(150, 140, 220)
		floatStroke.Thickness = 1.4
		floatStroke.Transparency = 0.25
		floatStroke.Parent = floatBtn

		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.BackgroundTransparency = 1
		glow.BorderSizePixel = 0
		glow.AnchorPoint = Vector2.new(0, 0)
		glow.Position = UDim2.fromOffset(-4, -4)
		glow.Size = UDim2.new(1, 8, 1, 8)
		glow.ZIndex = 71
		glow.Parent = floatBtn
		local glowCorner = Instance.new("UICorner")
		glowCorner.CornerRadius = UDim.new(1, 0)
		glowCorner.Parent = glow
		floatGlow = Instance.new("UIStroke")
		floatGlow.Color = Color3.fromRGB(140, 120, 230)
		floatGlow.Thickness = 2.5
		floatGlow.Transparency = 0.86
		floatGlow.Parent = glow

		local chip = Instance.new("Frame")
		chip.Name = "IconChip"
		chip.BackgroundColor3 = Color3.fromRGB(34, 30, 64)
		chip.BorderSizePixel = 0
		chip.Position = UDim2.fromOffset(6, 6)
		chip.Size = UDim2.fromOffset(34, 34)
		chip.ZIndex = 73
		chip.Parent = floatBtn
		local chipCorner = Instance.new("UICorner")
		chipCorner.CornerRadius = UDim.new(0, 12)
		chipCorner.Parent = chip
		local chipStroke = Instance.new("UIStroke")
		chipStroke.Color = Color3.fromRGB(140, 130, 210)
		chipStroke.Thickness = 1
		chipStroke.Transparency = 0.5
		chipStroke.Parent = chip
		floatChip = chip
		if type(addIcon) == "function" then
			local ic = addIcon(chip, "ghost", 19, Color3.fromRGB(240, 245, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			if ic then pcall(function() ic.ZIndex = 74 end) end
		end

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Name = "Title"
		titleLbl.BackgroundTransparency = 1
		titleLbl.Position = UDim2.fromOffset(46, 6)
		titleLbl.Size = UDim2.fromOffset(60, 12)
		titleLbl.Text = "INVIS"
		titleLbl.TextColor3 = Color3.fromRGB(214, 222, 244)
		titleLbl.TextSize = fsz(8.5)
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.ZIndex = 73
		titleLbl.Parent = floatBtn

		floatStateLbl = Instance.new("TextLabel")
		floatStateLbl.Name = "State"
		floatStateLbl.BackgroundTransparency = 1
		floatStateLbl.Position = UDim2.fromOffset(46, 19)
		floatStateLbl.Size = UDim2.fromOffset(60, 16)
		floatStateLbl.Text = "OFF"
		floatStateLbl.TextColor3 = Color3.fromRGB(190, 186, 220)
		floatStateLbl.TextSize = fsz(11)
		floatStateLbl.Font = Enum.Font.GothamBlack
		floatStateLbl.TextXAlignment = Enum.TextXAlignment.Left
		floatStateLbl.ZIndex = 73
		floatStateLbl.Parent = floatBtn

		floatDot = Instance.new("Frame")
		floatDot.Name = "Dot"
		floatDot.AnchorPoint = Vector2.new(1, 0)
		floatDot.Position = UDim2.new(1, -9, 0, 8)
		floatDot.Size = UDim2.fromOffset(8, 8)
		floatDot.BackgroundColor3 = Color3.fromRGB(110, 108, 140)
		floatDot.BorderSizePixel = 0
		floatDot.ZIndex = 74
		floatDot.Parent = floatBtn
		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(1, 0)
		dotCorner.Parent = floatDot

		local dragging, moved, startInput, startPos = false, false, Vector2.zero, Vector2.zero

		floatConns[#floatConns + 1] = floatBtn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				moved = false
				startInput = Vector2.new(input.Position.X, input.Position.Y)
				startPos = Vector2.new(floatBtn.Position.X.Offset, floatBtn.Position.Y.Offset)
			end
		end)

		floatConns[#floatConns + 1] = UserInputService.InputChanged:Connect(function(input)
			if not dragging then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local cur = Vector2.new(input.Position.X, input.Position.Y)
			local delta = cur - startInput
			if not moved and delta.Magnitude > 8 then moved = true end
			if moved then
				local nx, ny = clampFloatXY(startPos.X + delta.X, startPos.Y + delta.Y)
				floatPos = Vector2.new(nx, ny)
				floatBtn.Position = UDim2.fromOffset(math.floor(nx + 0.5), math.floor(ny + 0.5))
			end
		end)

		floatConns[#floatConns + 1] = UserInputService.InputEnded:Connect(function(input)
			if not dragging then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local wasMoved = moved
			dragging, moved = false, false
			if wasMoved then
				-- Snap ke kolom kiri/kanan terdekat (enak di HP).
				local vp = viewportSize()
				local w = (floatBtn.AbsoluteSize.X > 0) and floatBtn.AbsoluteSize.X or FLOAT_W
				local margin = 8
				local curX = floatBtn.Position.X.Offset
				local curY = floatBtn.Position.Y.Offset
				local tx = (curX + w * 0.5 < vp.X * 0.5) and margin or math.max(margin, vp.X - margin - w)
				local nx, ny = clampFloatXY(tx, curY)
				floatPos = Vector2.new(nx, ny)
				pcall(function()
					local tw = TweenService:Create(floatBtn, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Position = UDim2.fromOffset(math.floor(nx + 0.5), math.floor(ny + 0.5)),
					})
					tw:Play()
				end)
			else
				if S.Master and isVipUnlocked() then
					setActive(not S.Active)
				end
			end
		end)

		local cam = workspace.CurrentCamera
		if cam then
			floatConns[#floatConns + 1] = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if not floatBtn or not floatBtn.Parent then return end
				local vp = viewportSize()
				local base = floatPos or Vector2.new(vp.X - 8 - FLOAT_W, math.floor(vp.Y * 0.62))
				local nx, ny = clampFloatXY(base.X, base.Y)
				floatPos = Vector2.new(nx, ny)
				floatBtn.Position = UDim2.fromOffset(math.floor(nx + 0.5), math.floor(ny + 0.5))
				floatLastKey = nil
				updateFloatVisual()
			end)
		end
	end

	buildFloat()
	conns[#conns + 1] = RunService.Heartbeat:Connect(function()
		updateFloatVisual()
	end)

	conns[#conns + 1] = RunService.Heartbeat:Connect(function(dt)
		local c = LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if S.Under and (not h or h.Health <= 0 or not realChar or not realChar.Parent) then
			releaseBody()
			S.Under = false
			S.Busy = false
			lockedCFrame, savedMovement, savedHipHeight = nil, nil, nil
			setNoclip(nil, false)
			destroyModels()
			restoreCamera(LocalPlayer.Character)
			saved, realChar = nil, nil
			uiRefresh()
			return
		end
		if not S.Active or S.Under or S.Busy then idleTime = 0 return end
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if not h or not r or h.Health <= 0 then idleTime = 0 return end
		local airborne = h.FloorMaterial == Enum.Material.Air or h.Sit
		if not airborne then dive() end
	end)

	API.Destroy = function()
		S.Master = false
		API.OnChange = nil
		pcall(function() if S.Under then surface() end end)
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		table.clear(conns)
		for _, c in ipairs(floatConns) do pcall(function() c:Disconnect() end) end
		table.clear(floatConns)
		if floatBtn then pcall(function() floatBtn:Destroy() end) floatBtn = nil end
		unbindCamera()
		destroyModels()
		restoreCamera(LocalPlayer.Character)
		genv.HanxInvisible = nil
		if SharedEnv.HanxInvisible == API then SharedEnv.HanxInvisible = nil end
	end
	API.RefreshFloat = function()
		floatLastKey = nil
		pcall(updateFloatVisual)
	end
	API.Set = function(v) setMaster(v == true) end
	API.SetActive = function(v) setActive(v == true) end
	-- [SATU WARNA] Fill + outline diambil dari satu warna yang sama (outline lebih terang).
	API.SetColor = function(c)
		if typeof(c) == "Color3" then
			S.FillColor = c
			S.OutlineColor = Color3.new(
				math.clamp(c.R + (1 - c.R) * 0.45, 0, 1),
				math.clamp(c.G + (1 - c.G) * 0.45, 0, 1),
				math.clamp(c.B + (1 - c.B) * 0.45, 0, 1)
			)
			pcall(styleClone)
		end
	end
	API.SetFillColor = function(c)
		if typeof(c) == "Color3" then
			S.FillColor = c
			pcall(styleClone)
		end
	end
	API.SetOutlineColor = function(c)
		if typeof(c) == "Color3" then
			S.OutlineColor = c
			pcall(styleClone)
		end
	end
	API.SetGhost = function(v)
		S.Ghost = (v == true)
		pcall(styleClone)
	end
	API.SetAlpha = function(v)
		S.CloneAlpha = math.clamp(tonumber(v) or 0.55, 0, 0.95)
		pcall(styleClone)
	end
	API.SetSpeed = function(v)
		S.CloneSpeed = math.clamp(tonumber(v) or 1.1, 1.0, 2.0)
	end
	API.SetLock = function(v)
		S.Lock = (v == true)
	end
	API.State = S
	API.ApplyLook = function() pcall(styleClone) end
	genv.HanxInvisible = API
	return API
end)()

Callbacks["Survivor / InvisVip"] = function(v)
	FeatureState.InvisVipEnable = (v == true) and isVipUnlocked()
	if HanxInvisible then HanxInvisible.Set(FeatureState.InvisVipEnable == true) end
end
Callbacks["Survivor / InvisGhost"] = function(v)
	FeatureState.InvisGhost = (v == true)
	if HanxInvisible then HanxInvisible.SetGhost(FeatureState.InvisGhost) end
end
Callbacks["Survivor / InvisAlpha"] = function(v)
	FeatureState.InvisAlpha = safeClamp(math.floor((tonumber(v) or 55) + 0.5), 0, 90)
	if HanxInvisible then HanxInvisible.SetAlpha(FeatureState.InvisAlpha / 100) end
end
Callbacks["Survivor / InvisSpeed"] = function(v)
	FeatureState.InvisSpeed = safeClamp(math.floor((tonumber(v) or 110) + 0.5), 100, 200)
	if HanxInvisible then HanxInvisible.SetSpeed(FeatureState.InvisSpeed / 100) end
end
Callbacks["Survivor / InvisColor"] = function(c)
	if typeof(c) == "Color3" and HanxInvisible then
		if HanxInvisible.SetColor then HanxInvisible.SetColor(c) end
	end
end
Callbacks["Survivor / InvisLock"] = function(v)
	FeatureState.InvisLock = (v == true)
	if HanxInvisible then HanxInvisible.SetLock(FeatureState.InvisLock) end
end

table.insert(TOFDowngradeHooks, function()
	FeatureState.InvisVipEnable = false
	if HanxInvisible then pcall(HanxInvisible.Set, false) end
end)
table.insert(TOFCleanupHooks, function()
	pcall(function()
		if HanxInvisible then HanxInvisible.Destroy() end
	end)
end)

Callbacks["Survivor / InvisFloat"] = function(v)
	FeatureState.InvisFloat = (v == true)
	if HanxInvisible and HanxInvisible.RefreshFloat then HanxInvisible.RefreshFloat() end
end

-- Kartu Invisible Ghost (VIP) dipakai di kolom kiri dan kanan.
function HanxBuildInvisCard(parentCol)
	local sec = sectionCard(parentCol, "INVISIBLE GHOST (VIP)")
	addFeatureRow(sec, {
		Title = "Invisible Ghost (VIP)",
		Subtitle = "Hide underground + clean ghost clone • VIP",
		Icon = "ghost",
		Key = "Survivor / InvisVip",
		Vip = true,
		SyncKey = "InvisVipEnable",
		GetState = function() return isVipUnlocked() and FeatureState.InvisVipEnable == true end,
		OnToggle = function(v)
			if HanxInvisible then HanxInvisible.Set((v == true) and isVipUnlocked()) end
		end,
		Controls = {
			{
				Type = "toggle",
				Label = "Ghost Clone",
				Default = true,
				Key = "Survivor / InvisGhost",
				GetState = function() return FeatureState.InvisGhost ~= false end,
			},
			{
				Type = "slider",
				Label = "Ghost Transparency",
				Min = 0,
				Max = 90,
				Default = 55,
				Suffix = " %",
				Key = "Survivor / InvisAlpha",
				GetState = function() return FeatureState.InvisAlpha or 55 end,
			},
			{
				Type = "slider",
				Label = "Clone Speed",
				Min = 100,
				Max = 200,
				Default = 110,
				Suffix = " %",
				Key = "Survivor / InvisSpeed",
				GetState = function() return FeatureState.InvisSpeed or 110 end,
			},
			{
				Type = "toggle",
				Label = "Mode Lock (Diam)",
				Default = false,
				Key = "Survivor / InvisLock",
				GetState = function() return FeatureState.InvisLock == true end,
			},
			{
				Type = "toggle",
				Label = "Floating Button (HP)",
				Default = true,
				Key = "Survivor / InvisFloat",
				GetState = function() return FeatureState.InvisFloat ~= false end,
			},
			{
				Type = "color",
				Label = "Ghost Color",
				Default = Color3.fromRGB(36, 160, 255),
				Key = "Survivor / InvisColor",
				GetState = function()
					local st = HanxInvisible and HanxInvisible.State
					return (st and st.FillColor) or Color3.fromRGB(36, 160, 255)
				end,
			},
		},
	})
	return sec
end

-- ============================================================================
-- -- SURVIVOR (TWIST OF FATE — FREE FOV-BOUND AIM & VIP 360° OMNI-AIM) --
-- ============================================================================

local function buildSurvivor()
	local LP = LocalPlayer
	local ReplicatedStorageRef = ReplicatedStorage
	local ProximityPromptService = game:GetService("ProximityPromptService")
	local rawSpawn = task.spawn

	-- MOONWALK (Hanx) - di tab Survivor
	local moveSec = sectionCard(GUIRefs.LeftColumn, "MOVEMENT")
	addFeatureRow(moveSec, {
		Title = "Moonwalk V2",
		Subtitle = "Moonwalk glitch V2 + floating button • FREE",
		Icon = "fast-forward",
		Key = "Survivor / MoonwalkV2",
		Vip = false,
		SyncKey = "MoonwalkV2",
		GetState = function() return (HanxMoonwalk and HanxMoonwalk.V2 and HanxMoonwalk.V2.On == true) end,
		OnToggle = function(v)
			if HanxMoonwalk then HanxMoonwalk.SetV2(v == true) end
		end,
		Controls = {
			{ Type = "toggle", Label = "Show Floating Button V2", Key = "Survivor / MW2_Float", Default = false,
			  GetState = function() return (HanxMoonwalk and HanxMoonwalk.V2 and HanxMoonwalk.V2.Float ~= nil) end },
		},
	})
	addFeatureRow(moveSec, {
		Title = "Moonwalk V1",
		Subtitle = "Classic moonwalk (B key) • FREE",
		Icon = "rotate-ccw",
		Key = "Survivor / MoonwalkV1",
		Vip = false,
		SyncKey = "MoonwalkV1",
		GetState = function() return (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.On == true) end,
		OnToggle = function(v)
			if HanxMoonwalk then HanxMoonwalk.SetV1(v == true) end
		end,
		Controls = {
			{ Type = "toggle", Label = "Show Floating Button V1", Key = "Survivor / MW1_Float", Default = false,
			  GetState = function() return (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Float ~= nil) end },
			{ Type = "slider", Label = "V1 Spam Speed", Key = "Survivor / MW1_Spam", Min = 1, Max = 50, Default = 35, Suffix = "",
			  GetState = function() return (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Spam) or 35 end },
			{ Type = "slider", Label = "V1 Intensity", Key = "Survivor / MW1_Intensity", Min = 1, Max = 60, Default = 30, Suffix = "",
			  GetState = function() return (HanxMoonwalk and HanxMoonwalk.V1 and HanxMoonwalk.V1.Intensity) or 30 end },
		},
	})

	Callbacks = Callbacks or {}
	Callbacks["Survivor / MoonwalkV2"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV2(v == true) end
	end
	Callbacks["Survivor / MW2_Float"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV2Float(v == true) end
	end
	Callbacks["Survivor / MoonwalkV1"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV1(v == true) end
	end
	Callbacks["Survivor / MW1_Float"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV1Float(v == true) end
	end
	Callbacks["Survivor / MW1_Spam"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV1Spam(v) end
	end
	Callbacks["Survivor / MW1_Intensity"] = function(v)
		if HanxMoonwalk then HanxMoonwalk.SetV1Intensity(v) end
	end

	Callbacks["Survivor / AutoParryFreeRing"] = function(v)
		FeatureState.AutoParryFreeRing = (v == true)
		if HanxAutoParry then HanxAutoParry.SetRing(FeatureState.AutoParryFreeRing) end
	end
	Callbacks["Survivor / AutoParryFreeRange"] = function(v)
		FeatureState.AutoParryFreeRange = safeClamp(tonumber(v) or 9, 1, 30)
		if HanxAutoParry then HanxAutoParry.SetFreeRange(FeatureState.AutoParryFreeRange) end
	end
	Callbacks["Survivor / AutoParryFreeRangeAuto"] = function(v)
		FeatureState.AutoParryFreeRangeAuto = (v == true)
		if HanxAutoParry then HanxAutoParry.SetFreeRangeAuto(FeatureState.AutoParryFreeRangeAuto) end
	end
	Callbacks["Survivor / AutoParryFreeTiming"] = function(v)
		FeatureState.AutoParryFreeTiming = safeClamp(tonumber(v) or 0, 0, 400)
		if HanxAutoParry then HanxAutoParry.SetFreeTiming(FeatureState.AutoParryFreeTiming) end
	end
	Callbacks["Survivor / AutoParryFreeTimingAuto"] = function(v)
		FeatureState.AutoParryFreeTimingAuto = (v == true)
		if HanxAutoParry then HanxAutoParry.SetFreeTimingAuto(FeatureState.AutoParryFreeTimingAuto) end
	end
	Callbacks["Survivor / AutoParryFree"] = function(v)
		FeatureState.AutoParryFreeEnable = (v == true)
		if HanxAutoParry then HanxAutoParry.SetFree(FeatureState.AutoParryFreeEnable) end
	end
	Callbacks["Survivor / AutoParryVip"] = function(v)
		FeatureState.AutoParryVipEnable = (v == true)
		if HanxAutoParry then HanxAutoParry.SetVip(FeatureState.AutoParryVipEnable) end
	end
	Callbacks["Survivor / AutoParryVipRange"] = function(v)
		FeatureState.AutoParryVipRange = safeClamp(tonumber(v) or 9, 1, 30)
		if HanxAutoParry then HanxAutoParry.SetVipRange(FeatureState.AutoParryVipRange) end
	end
	Callbacks["Survivor / AutoParryVipRangeAuto"] = function(v)
		FeatureState.AutoParryVipRangeAuto = (v == true)
		if HanxAutoParry then HanxAutoParry.SetVipRangeAuto(FeatureState.AutoParryVipRangeAuto) end
	end
	Callbacks["Survivor / AutoParryVipTiming"] = function(v)
		FeatureState.AutoParryVipTiming = safeClamp(tonumber(v) or 0, 0, 400)
		if HanxAutoParry then HanxAutoParry.SetVipTiming(FeatureState.AutoParryVipTiming) end
	end
	Callbacks["Survivor / AutoParryVipTimingAuto"] = function(v)
		FeatureState.AutoParryVipTimingAuto = (v == true)
		if HanxAutoParry then HanxAutoParry.SetVipTimingAuto(FeatureState.AutoParryVipTimingAuto) end
	end
	Callbacks["Survivor / AutoParryVipHitbox"] = function(v)
		FeatureState.AutoParryVipHitbox = (v == true)
		if HanxAutoParry then HanxAutoParry.SetVipHitbox(FeatureState.AutoParryVipHitbox) end
	end
	Callbacks["Survivor / AutoParryVipMode"] = function(v)
		FeatureState.AutoParryVipMode = tostring(v or "Seimbang")
		if HanxAutoParry then HanxAutoParry.SetVipMode(FeatureState.AutoParryVipMode) end
	end
	Callbacks["Survivor / AutoRun"] = function(v)
		FeatureState.AutoRun = (v == true)
		if HanxAutoRun then HanxAutoRun.Set(FeatureState.AutoRun) end
	end
	Callbacks["Survivor / AutoDodgeCrouch"] = function(v)
		FeatureState.AutoDodgeCrouch = (v == true)
		if HanxAutoDodge then HanxAutoDodge.SetCrouch(FeatureState.AutoDodgeCrouch) end
	end
	Callbacks["Survivor / AutoDodgeSpear"] = function(v)
		FeatureState.AutoDodgeSpear = (v == true)
		if HanxAutoDodge then HanxAutoDodge.SetSpear(FeatureState.AutoDodgeSpear) end
	end
	Callbacks["Survivor / AutoDodgeCrouchRange"] = function(v)
		FeatureState.AutoDodgeCrouchRange = safeClamp(tonumber(v) or 40, 5, 120)
		if HanxAutoDodge then HanxAutoDodge.SetCrouchRange(FeatureState.AutoDodgeCrouchRange) end
	end
	Callbacks["Survivor / AutoDodgeCrouchHold"] = function(v)
		FeatureState.AutoDodgeCrouchHold = safeClamp(tonumber(v) or 1.2, 0.2, 4)
		if HanxAutoDodge then HanxAutoDodge.SetCrouchHold(FeatureState.AutoDodgeCrouchHold) end
	end
	Callbacks["Survivor / AutoDodgeSpearStep"] = function(v)
		FeatureState.AutoDodgeSpearStep = safeClamp(tonumber(v) or 8, 3, 20)
		if HanxAutoDodge then HanxAutoDodge.SetSpearStep(FeatureState.AutoDodgeSpearStep) end
	end
	Callbacks["Survivor / AutoDodgeSpearHold"] = function(v)
		FeatureState.AutoDodgeSpearHold = safeClamp(tonumber(v) or 1, 0.3, 3)
		if HanxAutoDodge then HanxAutoDodge.SetSpearHold(FeatureState.AutoDodgeSpearHold) end
	end
	Callbacks["Survivor / AntiSlowVault"] = function(v)
		FeatureState.AntiSlowVault = (v == true)
		if HanxAntiSlowVault then HanxAntiSlowVault.Set(FeatureState.AntiSlowVault) end
	end
	Callbacks["Survivor / NoFallDamage"] = function(v)
		FeatureState.NoFallDamage = (v == true)
		if HanxNoFallDamage then HanxNoFallDamage.Set(FeatureState.NoFallDamage) end
	end
	local function fpSyncPerks()
		if not HanxFakePerks then return end
		if FeatureState.FakePerksEnable then HanxFakePerks.Set(true) end
		HanxFakePerks.SetPerk("QuickRecovery", FeatureState.FakePerkQuickRecovery == true)
		HanxFakePerks.SetPerk("PerfectLanding", FeatureState.FakePerkPerfectLanding == true)
		HanxFakePerks.SetPerk("AdrenalineRush", FeatureState.FakePerkAdrenalineRush == true)
		if not FeatureState.FakePerksEnable then HanxFakePerks.Set(false) end
	end
	local function fpSubToggle(field, perk, v)
		FeatureState[field] = isOn(v)
		if FeatureState[field] then
			FeatureState.FakePerksEnable = true
			if HanxFakePerks then HanxFakePerks.Set(true) end
		end
		if HanxFakePerks then HanxFakePerks.SetPerk(perk, FeatureState[field]) end
	end
	Callbacks["Survivor / FakePerks"] = function(v)
		FeatureState.FakePerksEnable = isOn(v)
		if not FeatureState.FakePerksEnable then
			FeatureState.FakePerkQuickRecovery = false
			FeatureState.FakePerkPerfectLanding = false
			FeatureState.FakePerkAdrenalineRush = false
		end
		fpSyncPerks()
	end
	Callbacks["Survivor / FP_Cooldown"] = function(v)
		FeatureState.FakePerkCooldown = safeClamp(tonumber(v) or 10, 0, 60)
		if HanxFakePerks then HanxFakePerks.SetCooldown(FeatureState.FakePerkCooldown) end
	end
	Callbacks["Survivor / FP_QuickRecovery"] = function(v)
		fpSubToggle("FakePerkQuickRecovery", "QuickRecovery", v)
	end
	Callbacks["Survivor / FP_PerfectLanding"] = function(v)
		fpSubToggle("FakePerkPerfectLanding", "PerfectLanding", v)
	end
	Callbacks["Survivor / FP_AdrenalineRush"] = function(v)
		fpSubToggle("FakePerkAdrenalineRush", "AdrenalineRush", v)
	end

	-- [HANX PATCH] status debug: baca getgenv().HanxHubV4_TofStatus kapan saja
	SharedEnv.HanxHubV4_TofStatus = SharedEnv.HanxHubV4_TofStatus or {}
	local tofStatus = SharedEnv.HanxHubV4_TofStatus
	local function setTofStatus(k, v)
		tofStatus[k] = v
	end

	-- [HANX PATCH] pencari nama toleran (beda huruf besar/kecil, beda versi modul)
	local function fuzzyChild(parent, wanted, recursive)
		if not parent then return nil end
		local direct = safeFind(parent, wanted, recursive)
		if direct then return direct end
		local lw = string.lower(safeToString(wanted, ""))
		local ok, kids = pcall(function() return parent:GetChildren() end)
		if ok then
			for _, c in ipairs(kids) do
				local n = string.lower(safeToString(c.Name, ""))
				if n == lw or string.find(n, lw, 1, true) then return c end
			end
		end
		if recursive then
			local okD, descs = pcall(function() return parent:GetDescendants() end)
			if okD then
				for _, d in ipairs(descs) do
					local n = string.lower(safeToString(d.Name, ""))
					if string.find(n, lw, 1, true) then return d end
				end
			end
		end
		return nil
	end

	local function findTofFolder()
		local mods = safeFind(ReplicatedStorageRef, "Modules", false) or fuzzyChild(ReplicatedStorageRef, "modules", false)
		local items = mods and (safeFind(mods, "Items", false) or fuzzyChild(mods, "items", false))
		if not items then return nil end
		return safeFind(items, "TwistOfFate", false)
			or safeFind(items, "Twistoffate", false)
			or fuzzyChild(items, "twist", false)
			or fuzzyChild(items, "fate", false)
	end

	local function findTofModuleScript(keyword)
		local tof = findTofFolder()
		local found = tof and fuzzyChild(tof, keyword, true)
		if found and found:IsA("ModuleScript") then return found end
		local ok, descs = pcall(function() return ReplicatedStorageRef:GetDescendants() end)
		if not ok then return nil end
		local lk = string.lower(safeToString(keyword, ""))
		for _, d in ipairs(descs) do
			if d:IsA("ModuleScript") then
				local n = string.lower(safeToString(d.Name, ""))
				if string.find(n, lk, 1, true) then
					local fn = string.lower(safeToString(d:GetFullName(), ""))
					if string.find(fn, "twist", 1, true) or string.find(fn, "fate", 1, true) then
						return d
					end
				end
			end
		end
		return nil
	end

	-- [HANX PATCH] daftar RemoteEvent TOF yang arahnya boleh diubah (nama apa pun)
	local tofRemoteSet = setmetatable({}, { __mode = "k" })
	local function refreshTofRemoteSet()
		local remotes = safeFind(ReplicatedStorageRef, "Remotes", false) or fuzzyChild(ReplicatedStorageRef, "remotes", false)
		if not remotes then return end
		local roots = {}
		local items = safeFind(remotes, "Items", false) or fuzzyChild(remotes, "items", false)
		if items then table.insert(roots, items) end
		local tof = findTofFolder()
		if tof then table.insert(roots, tof) end
		local function consider(inst)
			if not inst or not inst:IsA("RemoteEvent") then return end
			local n = string.lower(safeToString(inst.Name, ""))
			local fn = string.lower(safeToString(inst:GetFullName(), ""))
			if string.find(n, "twist", 1, true) or string.find(n, "fate", 1, true)
				or string.find(n, "emperor", 1, true) or string.find(n, "cast", 1, true)
				or string.find(fn, "twist", 1, true) or string.find(fn, "fate", 1, true) then
				tofRemoteSet[inst] = true
			end
		end
		local count = 0
		for _, root in ipairs(roots) do
			local ok, descs = pcall(function() return root:GetDescendants() end)
			if ok then
				for _, d in ipairs(descs) do
					if count < 400 then consider(d); count += 1 end
				end
			end
		end
		setTofStatus("remoteCount", count)
	end

	local function isTofRemote(inst)
		if tofRemoteSet[inst] then return true end
		local n = string.lower(safeToString(inst.Name, ""))
		if string.find(n, "twist", 1, true) or string.find(n, "fate", 1, true)
			or string.find(n, "emperor", 1, true) or string.find(n, "castray", 1, true) then
			tofRemoteSet[inst] = true
			return true
		end
		return false
	end

	local function isOn(v)
		return v == true
	end

	-- Paksa semua toggle default OFF saat awal (SEKALI SAJA, jangan reset tiap ganti tab)
	if not SharedEnv.HanxHubV4_SurvivorDefaultsSet then
		SharedEnv.HanxHubV4_SurvivorDefaultsSet = true
		FeatureState.TofFreeEnable = false
		FeatureState.TofFreeZigZag = false
		FeatureState.TofFreeShowCircle = false
		FeatureState.TofFreeShowLaser = false

		FeatureState.TofVipEnable = false
		FeatureState.TofVipCamLock = false
		FeatureState.TofVipIgnoreFov = false
		FeatureState.TofVipZigZag = false
		FeatureState.TofVipLaser = false
		FeatureState.TofVipLaserOnlyAim = false
		FeatureState.TofVipTargetBox = false
		FeatureState.TofVipHitText = false

	end

	local lastReloadAt = 0
	local lastShotAt = 0 -- [VIP FIX] waktu tembakan terakhir; remote reload hanya dikirim sesudah menembak

	-- [ANTI SELF-HIT] Selama tembakan, badan sendiri dibuat "tembus" untuk raycast/query (CanQuery=false sebentar),
	-- lalu dikembalikan otomatis. Mencegah peluru membentur badan sendiri saat membidik ke belakang.
	-- [DIMATIKAN] dua trik anti self-hit di bawah belum terbukti dan kemungkinan memperparah (peluru memantul / origin ditolak).
	-- Ubah ke true hanya untuk eksperimen.
	local ANTI_SELF_EXPERIMENT = false
	

	-- Debug log tembakan: jalankan `getgenv().HANX_TOF_DEBUG = true` sebelum menembak, lihat console (F9) / kirim hasilnya.
	local function dbgFmt(v, d)
		local t = typeof(v)
		if t == "Vector3" then
			return string.format("V3(%.2f,%.2f,%.2f |%.2f|)", v.X, v.Y, v.Z, v.Magnitude)
		elseif t == "CFrame" then
			local p, l = v.Position, v.LookVector
			return string.format("CF(pos %.1f,%.1f,%.1f look %.2f,%.2f,%.2f)", p.X, p.Y, p.Z, l.X, l.Y, l.Z)
		elseif t == "Instance" then
			return "Inst(" .. v:GetFullName() .. ")"
		elseif t == "table" then
			if (d or 0) > 1 then return "{...}" end
			local out = {}
			for k, x in pairs(v) do out[#out + 1] = tostring(k) .. "=" .. dbgFmt(x, (d or 0) + 1) end
			return "{" .. table.concat(out, ", ") .. "}"
		end
		return tostring(v)
	end

	local selfQueryOff = {}
	local selfQueryUntil = 0
	local selfQueryWatching = false
	local function clearSelfQuery(duration)
		if not ANTI_SELF_EXPERIMENT then return end
		local ch = LP.Character
		if not ch then return end
		selfQueryUntil = math.max(selfQueryUntil, os.clock() + (duration or 0.45))
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") and d.CanQuery and not selfQueryOff[d] then
				selfQueryOff[d] = true
				pcall(function() d.CanQuery = false end)
			end
		end
		if selfQueryWatching then return end
		selfQueryWatching = true
		task.spawn(function()
			while os.clock() < selfQueryUntil and not unloaded do task.wait(0.05) end
			for part in pairs(selfQueryOff) do
				pcall(function() if part and part.Parent then part.CanQuery = true end end)
				selfQueryOff[part] = nil
			end
			selfQueryWatching = false
		end)
	end

	-- Jika garis tembak dari moncong melewati badan sendiri, geser titik asal ke luar badan.
	-- [HANX PATCH] SELALU AKTIF. Ini yang mencegah peluru kena diri sendiri saat nembak
	-- ke samping/belakang: titik lahir peluru digeser sampai lewat seluruh bagian badan.
	SharedEnv.HanxHubV4_SelfClear = function(origin, dir, targetPos)
		local ch = LP.Character
		if not ch or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return origin end
		if dir.Magnitude < 0.01 then return origin end
		local d = dir.Unit
		local shift = 0
		local function testPart(p)
			if not (p and p:IsA("BasePart")) then return end
			local r = (p.Size.Magnitude * 0.5) + 0.45
			local t = (p.Position - origin):Dot(d)
			if t > -1 then
				local closest = origin + d * math.max(t, 0)
				if (p.Position - closest).Magnitude <= r then
					shift = math.max(shift, t + r + 0.8)
				end
			end
		end
		for _, p in ipairs(ch:GetChildren()) do
			testPart(p)
			-- [HANX FIX] senjata juga dicek: peluru tidak boleh lahir di dalam gun sendiri
			if p:IsA("Tool") then
				for _, dsc in ipairs(p:GetDescendants()) do testPart(dsc) end
			end
		end
		if shift <= 0 then return origin end
		-- [HANX FIX] Jangan pernah geser titik asal sampai LEWAT target. Dulu di jarak
		-- dekat titik asal pindah ke belakang killer, jadi arah tembak berbalik.
		local cap = 7
		if typeof(targetPos) == "Vector3" then
			cap = math.min(cap, math.max(0, (targetPos - origin).Magnitude - 2))
		end
		return origin + d * math.min(shift, cap)
	end
	local hitCache = setmetatable({}, { __mode = "k" })
	local zzSign = 1
	local zzAt = 0

	local function isFreeActive()
		return (not unloaded) and isTokenValid() and isOn(FeatureState.TofFreeEnable)
	end

	local function isVipActive()
		return (not unloaded) and isTokenValid() and isOn(FeatureState.TofVipEnable) and isVipUnlocked()
	end

	local function getVipRange()
		return safeClamp(tonumber(FeatureState.TofVipRange) or 450, 50, 2000)
	end

	local function getVipFov()
		return safeClamp(tonumber(FeatureState.TofVipFov) or 180, 15, 180)
	end

	local function getFreeFov()
		return safeClamp(tonumber(FeatureState.TofFreeFov) or 90, 15, 180)
	end

	local function getLaserMaxLen()
		return safeClamp(tonumber(FeatureState.TofVipLaserLen) or 550, 50, 1200)
	end

	local function getLaserThick()
		return safeClamp((tonumber(FeatureState.TofVipLaserThick) or 16) / 100, 0.05, 0.6)
	end

	local function getTOFTool(ch)
		if ch and ch.Parent then
			local direct = ch:FindFirstChild("Twist of Fate", true)
			if direct then return direct end
			for _, d in ipairs(ch:GetChildren()) do
				if d:IsA("Tool") then
					local n = string.lower(safeToString(d.Name, ""))
					if string.find(n, "twist", 1, true) or string.find(n, "fate", 1, true) or string.find(n, "emperor", 1, true) then
						return d
					end
				end
			end
		end
		local bp = LP and LP:FindFirstChildOfClass("Backpack")
		if bp then
			for _, d in ipairs(bp:GetChildren()) do
				if d:IsA("Tool") then
					local n = string.lower(safeToString(d.Name, ""))
					if string.find(n, "twist", 1, true) or string.find(n, "fate", 1, true) or string.find(n, "emperor", 1, true) then
						return d
					end
				end
			end
		end
		return nil
	end

	local function hasTOFEquippedOrOwned(ch)
		if ch and ch.Parent then
			if ch:FindFirstChild("Twist of Fate", true) then return true end
			for _, d in ipairs(ch:GetChildren()) do
				if d:IsA("Tool") then
					local n = string.lower(safeToString(d.Name, ""))
					if string.find(n, "twist", 1, true) or string.find(n, "fate", 1, true) or string.find(n, "emperor", 1, true) then
						return true
					end
				end
			end
		end
		local eq = string.lower(safeToString(LP:GetAttribute("EquippedItem"), ""))
		if string.find(eq, "twist", 1, true) or string.find(eq, "fate", 1, true) then
			return true
		end
		return false
	end

	local function getTOFGunPart(ch)
		local tool = ch and getTOFTool(ch)
		if not tool then return nil end
		local rightArm = tool:FindFirstChild("Right Arm", true)
		if rightArm then
			for _, name in ipairs({ "gun", "EmperorGun" }) do
				local gun = rightArm:FindFirstChild(name)
				if gun then
					if gun:IsA("BasePart") then return gun end
					local part = gun:FindFirstChildWhichIsA("BasePart", true)
					if part then return part end
				end
			end
		end
		if tool:IsA("BasePart") then return tool end
		return tool:FindFirstChildWhichIsA("BasePart", true)
	end

	-- Muzzle origin sama persis engine Twist of Fate (hindari self-hit)
	local function getOriginPos(ch)
		if ch and ch.Parent then
			local hrp = ch:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				-- dari TwistoffateEffects: HRP * (0.7, 1.373, -2.5)
				return (hrp.CFrame * CFrame.new(0.7, 1.373, -2.5)).Position
			end
			local gunPart = getTOFGunPart(ch)
			if gunPart and gunPart.Parent then return gunPart.Position end
			local head = ch:FindFirstChild("Head")
			if head and head:IsA("BasePart") then return head.Position end
		end
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or nil
	end

	local killerFolderCache = nil
	local function killerFolder()
		if killerFolderCache and killerFolderCache.Parent then return killerFolderCache end
		killerFolderCache = nil
		for _, n in ipairs({ "Killers", "Killer", "Monsters", "Monster", "Enemies", "Enemy", "Zombies", "Bots" }) do
			local f = workspace:FindFirstChild(n)
			if f then
				killerFolderCache = f
				break
			end
		end
		return killerFolderCache
	end

	-- [HANX PATCH] VIP: HANYA model killer. Survivor / pemain biasa tidak boleh dikunci.
	local function isKillerModel(p, char)
		if not char or not char.Parent then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then return false end

		local function txt(v) return string.lower(safeToString(v, "")) end
		local function hasWord(t, w) return string.find(t, w, 1, true) ~= nil end
		local function isKillerText(t)
			return hasWord(t, "killer") or hasWord(t, "monster") or hasWord(t, "enemy") or hasWord(t, "zombie")
		end
		local function isSurvivorText(t)
			return hasWord(t, "survivor") or hasWord(t, "innocent") or hasWord(t, "civilian") or hasWord(t, "human")
		end

		-- 0. Penanda survivor yang jelas: langsung tolak
		local marks = { "Role", "role", "TeamRole", "Type", "Kind", "kind" }
		for _, k in ipairs(marks) do
			local v = char:GetAttribute(k)
			if type(v) == "string" and isSurvivorText(txt(v)) then return false end
		end
		if p then
			for _, k in ipairs(marks) do
				local v = p:GetAttribute(k)
				if type(v) == "string" and isSurvivorText(txt(v)) then return false end
			end
			if p.Team and isSurvivorText(txt(p.Team.Name)) then return false end
		end

		-- 1. Script / penanda di dalam model killer
		for _, n in ipairs({ "Lookscriptkiller", "KillerScript", "Killerscript", "KillerAI" }) do
			if char:FindFirstChild(n, true) then return true end
		end

		-- 2. Tag Roblox (CollectionService)
		local okT, tags = pcall(function()
			return game:GetService("CollectionService"):GetTags(char)
		end)
		if okT and type(tags) == "table" then
			for _, t in ipairs(tags) do
				if isKillerText(txt(t)) then return true end
			end
		end

		-- 3. Atribut di model
		for _, k in ipairs({ "Role", "role", "TeamRole", "IsKiller", "Killer", "IsMonster", "Monster", "Type", "Kind" }) do
			local v = char:GetAttribute(k)
			if type(v) == "string" then
				if isKillerText(txt(v)) then return true end
			elseif typeof(v) == "boolean" and v == true then
				return true
			end
		end

		-- 4. Atribut pemain + team
		if p then
			for _, k in ipairs({ "Role", "role", "TeamRole", "IsKiller", "Killer", "IsMonster" }) do
				local v = p:GetAttribute(k)
				if type(v) == "string" then
					if isKillerText(txt(v)) then return true end
				elseif typeof(v) == "boolean" and v == true then
					return true
				end
			end
			if p.Team and isKillerText(txt(p.Team.Name)) then return true end
			if type(isKillerPlayer) == "function" then
				local ok, res = pcall(isKillerPlayer, p)
				if ok and res == true then return true end
			end
		end

		-- 5. Folder killer di workspace
		local kf = killerFolder()
		if kf and char:IsDescendantOf(kf) then return true end

		-- 6. Nama keyword: HANYA model bot, bukan karakter pemain
		if not p then
			local n = txt(char.Name)
			for _, kw in ipairs({ "killer", "zombie", "slasher", "stalker", "hunter", "monster", "abysswalker", "masked" }) do
				if hasWord(n, kw) then return true end
			end
		end
		return false
	end

	local function getKillerAnchor(kc)
		if not kc or not kc.Parent then return nil, nil end
		local hrp = kc:FindFirstChild("HumanoidRootPart")
		local torso = kc:FindFirstChild("UpperTorso") or kc:FindFirstChild("Torso")
		local head = kc:FindFirstChild("Head")
		local base = (torso and torso:IsA("BasePart") and torso)
			or (hrp and hrp:IsA("BasePart") and hrp)
			or (head and head:IsA("BasePart") and head)
			or kc:FindFirstChildWhichIsA("BasePart", true)
		if not (base and base:IsA("BasePart")) then return nil, nil end

		local center = base.Position
		if hrp and hrp:IsA("BasePart") then
			center = hrp.Position + Vector3.new(0, 0.25, 0)
		elseif head and head:IsA("BasePart") then
			center = head.Position - Vector3.new(0, 0.4, 0)
		end
		return base, center
	end

	-- Radius lingkaran FOV di layar (piksel). Dipakai untuk MENGGAMBAR dan untuk MENGUNCI,
	-- supaya killer yang terlihat di dalam lingkaran pasti ikut terkunci.
	SharedEnv.HanxHubV4_FovRadius = function(cam, fovDeg)
		if not cam then return 0 end
		local halfFov = math.rad(safeClamp(fovDeg * 0.5, 1, 85))
		local halfV = math.rad(safeClamp(cam.FieldOfView * 0.5, 5, 60))
		local r = (cam.ViewportSize.Y * 0.5) * math.tan(halfFov) / math.tan(halfV)
		local cap = math.max(16, math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.48)
		return safeClamp(r, 12, cap)
	end

	-- [HANX FIX] Cek FOV pakai lingkaran layar, bukan sudut kerucut kamera.
	-- Dulu killer di sisi kiri/kanan lingkaran terlihat di dalam tapi tidak terkunci.
	local function isPosInFov(pos, fovDeg)
		local cam = workspace.CurrentCamera
		if not cam or typeof(pos) ~= "Vector3" then return false end
		local sp, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen or sp.Z <= 0 then return false end
		local r = SharedEnv.HanxHubV4_FovRadius(cam, fovDeg)
		if r <= 0 then return false end
		local d = (Vector2.new(sp.X, sp.Y) - cam.ViewportSize * 0.5).Magnitude
		return d <= r
	end

	-- FREE: wajib ada di dalam FOV kamera (kalau killer tidak ada di FOV, return nil agar nembak arah kamera biasa)
	-- VIP: bebas hadap ke arah mana aja (360° omni) dalam Max Lock Range
	-- Cache target singkat agar saat pitch kamera ekstrem / 1 frame miss scan, VIP tetap lock
	local lastKillCache = { char = nil, part = nil, pos = nil, at = 0 }
	-- [HANX PATCH] target lengket: sekali kena, tetap target yang itu supaya tembakan berikutnya tidak pindah orang
	local vipStickyTarget, freeStickyTarget = nil, nil

	local function considerKiller(char, originPos, maxDist, isOmni, ignoreFov, fovDeg, best)
		if not char or not char.Parent then return best end
		local part, pos = getKillerAnchor(char)
		if not (part and typeof(pos) == "Vector3") then return best end
		local dist = typeof(originPos) == "Vector3" and (pos - originPos).Magnitude or 0
		if dist > maxDist then return best end
		local allowed = false
		if isOmni then
			allowed = ignoreFov or isPosInFov(pos, fovDeg)
		else
			allowed = isPosInFov(pos, fovDeg)
		end
		if allowed and dist < best.dist then
			best.dist = dist
			best.char = char
			best.part = part
			best.pos = pos
		end
		return best
	end

	local function stickyAnchor(char, needFov, fovDeg, originPos)
		if not (char and char.Parent) then return nil, nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return nil, nil end
		if not isKillerModel(Players:GetPlayerFromCharacter(char), char) then return nil, nil end
		local part, pos = getKillerAnchor(char)
		if not (part and typeof(pos) == "Vector3") then return nil, nil end
		if needFov and not isPosInFov(pos, fovDeg) then return nil, nil end
		if typeof(originPos) == "Vector3" and (pos - originPos).Magnitude > 2000 then return nil, nil end
		return part, pos
	end

	local function findTargetKiller(originPos, isOmni, maxDist, fovDeg, ignoreFov)
		local best = { char = nil, part = nil, pos = nil, dist = math.huge }

		-- [HANX PATCH] cache 0.1s: tembakan beruntun tidak perlu scan ulang map (lebih responsif)
		if lastKillCache.char and lastKillCache.char.Parent and (os.clock() - lastKillCache.at) < 0.10 then
			local part, pos = getKillerAnchor(lastKillCache.char)
			if part and typeof(pos) == "Vector3" then
				local dist = typeof(originPos) == "Vector3" and (pos - originPos).Magnitude or 0
				local okFov = isOmni and (ignoreFov or isPosInFov(pos, fovDeg)) or (not isOmni and isPosInFov(pos, fovDeg))
				if dist <= maxDist and okFov then
					return lastKillCache.char, part, pos, dist
				end
			end
		end

		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				if isKillerModel(p, p.Character) then
					best = considerKiller(p.Character, originPos, maxDist, isOmni, ignoreFov, fovDeg, best)
				end
			end
		end

		-- Scan model non-player (bot killer) di Map/Workspace
		if best.char == nil then
			local root = workspace:FindFirstChild("Map") or workspace
			local okD, descs = pcall(function() return root:GetDescendants() end)
			if okD and type(descs) == "table" then
				local limit = math.min(#descs, 2200)
				for i = 1, limit do
					local inst = descs[i]
					if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then
						if not Players:GetPlayerFromCharacter(inst) and isKillerModel(nil, inst) then
							best = considerKiller(inst, originPos, maxDist, isOmni, ignoreFov, fovDeg, best)
						end
					end
				end
			end
		end

		if best.char and typeof(best.pos) == "Vector3" then
			lastKillCache.char = best.char
			lastKillCache.part = best.part
			lastKillCache.pos = best.pos
			lastKillCache.at = os.clock()
			return best.char, best.part, best.pos, best.dist
		end

		-- Fallback cache 0.85s (fix pitch atas/bawah: scan 1 frame gagal tidak bikin aimDirection balik ke kamera)
		if isOmni and ignoreFov and lastKillCache.char and lastKillCache.char.Parent and (os.clock() - lastKillCache.at) < 0.85 then
			local part, pos = getKillerAnchor(lastKillCache.char)
			if part and typeof(pos) == "Vector3" then
				local dist = typeof(originPos) == "Vector3" and (pos - originPos).Magnitude or 0
				if dist <= maxDist then
					return lastKillCache.char, part, pos, dist
				end
			end
		end

		return nil, nil, nil, math.huge
	end

	local function showHitTag(kc, hitPos)
		if not (isVipActive() and isOn(FeatureState.TofVipHitText)) or not kc or not kc.Parent then return end
		pcall(function()
			local adornee = kc:FindFirstChild("Head") or kc:FindFirstChild("HumanoidRootPart") or kc:FindFirstChildWhichIsA("BasePart", true)
			if not adornee then return end

			local entry = hitCache[kc]
			if not entry or not entry.gui or not entry.gui.Parent then
				local bb = Instance.new("BillboardGui")
				bb.Name = "HanxHub_TofHitTag"
				bb.Size = UDim2.fromOffset(110, 32)
				bb.StudsOffset = Vector3.new(0, 3.2, 0)
				bb.AlwaysOnTop = true
				bb.MaxDistance = safeClamp(getVipRange() + 80, 150, 1200)
				bb.Adornee = adornee

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamBlack
				lbl.Text = "HIT!"
				lbl.TextScaled = true
				lbl.TextColor3 = Color3.fromRGB(224, 130, 255)
				lbl.TextStrokeTransparency = 0.15
				lbl.TextStrokeColor3 = Color3.fromRGB(20, 8, 35)
				lbl.Parent = bb

				local parent = GUIParent or LP:FindFirstChildOfClass("PlayerGui") or CoreGui
				if not parent then bb:Destroy(); return end
				local okParent = pcall(function() bb.Parent = parent end)
				if not okParent then
					local fb = LP:FindFirstChildOfClass("PlayerGui")
					if not (fb and pcall(function() bb.Parent = fb end)) then bb:Destroy(); return end
				end
				entry = { gui = bb, label = lbl, seq = 0 }
				hitCache[kc] = entry
			end

			entry.seq += 1
			local seq = entry.seq
			entry.gui.Adornee = adornee

			local distTxt = ""
			local myRoot = LP.Character and (LP.Character:FindFirstChild("HumanoidRootPart") or LP.Character:FindFirstChild("Head"))
			if typeof(hitPos) == "Vector3" and myRoot and myRoot:IsA("BasePart") then
				distTxt = string.format(" [%dm]", math.floor((hitPos - myRoot.Position).Magnitude))
			end

			entry.label.Text = "HIT!" .. distTxt
			entry.label.TextTransparency = 0
			entry.label.TextStrokeTransparency = 0.15
			entry.gui.StudsOffset = Vector3.new(0, 3.2, 0)

			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.7 do
					if unloaded or not isTokenValid() or entry.seq ~= seq or not entry.gui or not entry.gui.Parent then return end
					local a = safeClamp((os.clock() - t0) / 0.7, 0, 1)
					entry.gui.StudsOffset = Vector3.new(0, 3.2 + a * 1.3, 0)
					entry.label.TextTransparency = a * 0.85
					entry.label.TextStrokeTransparency = 0.15 + a * 0.7
					task.wait(0.03)
				end
				if entry.seq == seq and entry.gui and entry.gui.Parent then
					entry.label.TextTransparency = 1
					entry.label.TextStrokeTransparency = 1
				end
			end)
		end)
	end

	local function clearHitTags()
		for k, v in pairs(hitCache) do
			if v and v.gui then pcall(function() v.gui:Destroy() end) end
			hitCache[k] = nil
		end
	end

	-- Target Box ESP (VIP)
	local boxGui, boxFrame, boxCorners
	local function ensureBoxGui()
		if boxGui and boxGui.Parent then return true end
		local parent = GUIParent or LP:FindFirstChildOfClass("PlayerGui") or CoreGui
		if not parent then return false end

		local sg = Instance.new("ScreenGui")
		sg.Name = "HanxHub_TofTargetBox"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 21
		sg.Enabled = false

		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Parent = sg

		local boxStroke = Instance.new("UIStroke")
		boxStroke.Color = Color3.fromRGB(168, 72, 255)
		boxStroke.Thickness = 1.6
		boxStroke.Transparency = 0.2
		boxStroke.Parent = frame

		local function mk(name)
			local f = Instance.new("Frame")
			f.Name = name
			f.BackgroundColor3 = WHITE
			f.BorderSizePixel = 0
			f.Parent = sg
			return f
		end

		boxCorners = {
			TLH = mk("TLH"), TLV = mk("TLV"),
			TRH = mk("TRH"), TRV = mk("TRV"),
			BLH = mk("BLH"), BLV = mk("BLV"),
			BRH = mk("BRH"), BRV = mk("BRV"),
		}

		local ok = pcall(function() sg.Parent = parent end)
		if not ok then return false end
		boxGui, boxFrame = sg, frame
		return true
	end

	local function hideBoxGui()
		if boxGui then pcall(function() boxGui.Enabled = false end) end
	end

	local function renderTargetBox(kc)
		if not (isVipActive() and isOn(FeatureState.TofVipTargetBox)) or not kc or not kc.Parent then
			hideBoxGui()
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then hideBoxGui(); return end

		local cf, size
		pcall(function() cf, size = kc:GetBoundingBox() end)
		if not cf or not size then
			local hrp = kc:FindFirstChild("HumanoidRootPart") or kc:FindFirstChild("Head")
			if not (hrp and hrp:IsA("BasePart")) then hideBoxGui(); return end
			cf = hrp.CFrame
			size = Vector3.new(4, 5.5, 2.5)
		end

		local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
		local minX, minY = math.huge, math.huge
		local maxX, maxY = -math.huge, -math.huge
		local anyVis = false

		for _, sx in ipairs({ -hx, hx }) do
			for _, sy in ipairs({ -hy, hy }) do
				for _, sz in ipairs({ -hz, hz }) do
					local sp, vis = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(sx, sy, sz)))
					if sp.Z > 0.1 then
						if vis then anyVis = true end
						minX = math.min(minX, sp.X)
						minY = math.min(minY, sp.Y)
						maxX = math.max(maxX, sp.X)
						maxY = math.max(maxY, sp.Y)
					end
				end
			end
		end

		if not anyVis or maxX <= minX or maxY <= minY or not ensureBoxGui() then
			hideBoxGui()
			return
		end

		local vp = cam.ViewportSize
		minX = safeClamp(minX, 2, math.max(3, vp.X - 2))
		minY = safeClamp(minY, 2, math.max(3, vp.Y - 2))
		maxX = safeClamp(maxX, 2, math.max(3, vp.X - 2))
		maxY = safeClamp(maxY, 2, math.max(3, vp.Y - 2))

		local w = safeClamp(maxX - minX, 14, math.max(14, vp.X * 0.85))
		local h = safeClamp(maxY - minY, 18, math.max(18, vp.Y * 0.92))
		local arm = safeClamp(math.min(w, h) * 0.24, 8, 22)
		local t = 2

		boxGui.Enabled = true
		boxFrame.Position = UDim2.fromOffset(minX, minY)
		boxFrame.Size = UDim2.fromOffset(w, h)

		boxCorners.TLH.Position = UDim2.fromOffset(minX, minY); boxCorners.TLH.Size = UDim2.fromOffset(arm, t)
		boxCorners.TLV.Position = UDim2.fromOffset(minX, minY); boxCorners.TLV.Size = UDim2.fromOffset(t, arm)
		boxCorners.TRH.Position = UDim2.fromOffset(maxX - arm, minY); boxCorners.TRH.Size = UDim2.fromOffset(arm, t)
		boxCorners.TRV.Position = UDim2.fromOffset(maxX - t, minY); boxCorners.TRV.Size = UDim2.fromOffset(t, arm)
		boxCorners.BLH.Position = UDim2.fromOffset(minX, maxY - t); boxCorners.BLH.Size = UDim2.fromOffset(arm, t)
		boxCorners.BLV.Position = UDim2.fromOffset(minX, maxY - arm); boxCorners.BLV.Size = UDim2.fromOffset(t, arm)
		boxCorners.BRH.Position = UDim2.fromOffset(maxX - arm, maxY - t); boxCorners.BRH.Size = UDim2.fromOffset(arm, t)
		boxCorners.BRV.Position = UDim2.fromOffset(maxX - t, maxY - arm); boxCorners.BRV.Size = UDim2.fromOffset(t, arm)
	end

	-- FOV Circle (FREE)
	local fovGui, fovCircle
	local function ensureFovGui()
		if fovGui and fovGui.Parent then return true end
		local parent = GUIParent or LP:FindFirstChildOfClass("PlayerGui") or CoreGui
		if not parent then return false end

		local sg = Instance.new("ScreenGui")
		sg.Name = "HanxHub_FreeFovCircle"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 20
		sg.Enabled = false

		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Parent = sg

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f

		local s = Instance.new("UIStroke")
		s.Color = WHITE
		s.Thickness = 1.5
		s.Transparency = 0.2
		s.Parent = f

		local ok = pcall(function() sg.Parent = parent end)
		if not ok then return false end
		fovGui, fovCircle = sg, f
		return true
	end

	local function hideFovGui()
		if fovGui then pcall(function() fovGui.Enabled = false end) end
	end

	local function renderFreeFov()
		if not (isFreeActive() and not isVipActive() and isOn(FeatureState.TofFreeShowCircle)) then
			hideFovGui()
			return
		end
		local cam = workspace.CurrentCamera
		if not cam or not ensureFovGui() then return end

		local r = SharedEnv.HanxHubV4_FovRadius(cam, getFreeFov())
		local cap = math.max(16, math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.48)
		local diam = safeClamp(r * 2, 24, cap * 2)

		fovGui.Enabled = true
		fovCircle.Size = UDim2.fromOffset(diam, diam)
	end

	-- Laser Beam (1 laser tunggal dikelola aman tanpa spam)
	local laserPart
	local function hideLaser()
		if laserPart and laserPart.Parent then
			pcall(function() laserPart.Transparency = 1 end)
		end
	end

	local function renderLaser(fromPos, toPos, thick, maxLen)
		if typeof(fromPos) ~= "Vector3" or typeof(toPos) ~= "Vector3" then
			hideLaser()
			return
		end
		if not (laserPart and laserPart.Parent) then
			local p = Instance.new("Part")
			p.Name = "HanxHub_TofLaser"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(168, 72, 255)
			p.Transparency = 1
			p.Parent = workspace
			laserPart = p
		end

		local delta = toPos - fromPos
		local dist = delta.Magnitude
		if dist < 0.5 then hideLaser(); return end
		local safeMax = math.max(10, tonumber(maxLen) or 550)
		if dist > safeMax then
			toPos = fromPos + (delta.Unit * safeMax)
			dist = safeMax
		end
		local safeThick = safeClamp(tonumber(thick) or 0.16, 0.05, 0.65)

		pcall(function()
			laserPart.Size = Vector3.new(safeThick, safeThick, dist)
			laserPart.CFrame = CFrame.new((fromPos + toPos) * 0.5, toPos)
			laserPart.Transparency = 0.15
		end)
	end


	-- ====== Tracker kecepatan killer: disampling TIAP FRAME (bukan cuma saat menembak) ======
	local velHist = setmetatable({}, { __mode = "k" })
	local freeSmoothOffset = Vector3.zero
	local vipSmoothPos = nil
	local HIST_WINDOW = 0.30
	
	local function trackKillerSample(kc, now)
		local hrp = kc and (kc:FindFirstChild("HumanoidRootPart") or kc:FindFirstChild("Torso"))
		if not (hrp and hrp:IsA("BasePart")) then return end
		local list = velHist[kc]
		if not list then
			list = {}
			velHist[kc] = list
		end
		local last = list[#list]
		if last and (now - last.t) < 0.004 then return end
		if last and (hrp.Position - last.p).Magnitude > 60 then
			for i = #list, 1, -1 do list[i] = nil end -- teleport/respawn: reset riwayat
		end
		list[#list + 1] = { t = now, p = hrp.Position }
		while #list > 0 and (now - list[1].t) > HIST_WINDOW do
			table.remove(list, 1)
		end
	end
	
	local function getSmoothedVel(kc)
		local list = velHist[kc]
		if not list or #list < 2 then return Vector3.zero end
		local now = os.clock()
		if now - list[#list].t > 0.25 then return Vector3.zero end -- data basi
		local sumW, sum = 0, Vector3.zero
		for i = 2, #list do
			local a, b = list[i - 1], list[i]
			local dt = b.t - a.t
			if dt > 0.002 then
				local v = (b.p - a.p) / dt
				if v.Magnitude < 150 then
					local w = math.exp((b.t - now) / 0.12)
					sum = sum + v * w
					sumW = sumW + w
				end
			end
		end
		if sumW <= 0 then return Vector3.zero end
		local v = sum / sumW
		return Vector3.new(v.X, v.Y * 0.35, v.Z) -- loncat/jatuh tidak ikut diprediksi penuh
	end

	-- [VIP FIX] Kecepatan reaktif (jendela ~0.10 detik) untuk killer yang zigzag / berhenti / banting arah mendadak.
	local function getReactiveVel(kc)
		local list = velHist[kc]
		if not list or #list < 2 then return Vector3.zero end
		local now = os.clock()
		local last = list[#list]
		if now - last.t > 0.25 then return Vector3.zero end
		local first = list[1]
		for i = #list, 1, -1 do
			if last.t - list[i].t >= 0.10 then first = list[i]; break end
		end
		local dt = last.t - first.t
		if dt < 0.03 then return Vector3.zero end
		local v = (last.p - first.p) / dt
		if v.Magnitude > 150 then return Vector3.zero end
		return Vector3.new(v.X, v.Y * 0.35, v.Z)
	end

	local lastTrackSample = 0
	trackConn(RunService.Heartbeat:Connect(function()
		if unloaded then return end
		if not (isVipActive() or isFreeActive()) then return end
		local now = os.clock()
		if (now - lastTrackSample) < (FeatureState.SlowMode and 0.09 or 0.03) then return end
		lastTrackSample = now
		for _, p in ipairs(Players:GetPlayers()) do
			local pc = p ~= LP and p.Character
			if pc and isKillerModel(p, pc) then
				trackKillerSample(pc, now)
			end
		end
	end))
	
	-- ====== Pengaturan prediksi ======
	local function getBulletSpeed()
		return safeClamp(tonumber(FeatureState.TofVipBulletSpeed) or 800, 200, 3000)
	end
	
	local pingCache, pingAt = 0, 0
	local function getLatency()
		local now = os.clock()
		if now - pingAt > 0.5 then
			pingAt = now
			local ms = 0
			pcall(function()
				ms = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			pingCache = math.clamp((tonumber(ms) or 0) / 1000, 0, 0.6)
		end
		local comp = safeClamp(tonumber(FeatureState.TofVipPingComp) or 60, 0, 200) / 100
		return pingCache * comp
	end
	
	-- Titik temu peluru (kecepatan tetap) dengan target bergerak lurus; waktu terbang dihitung ulang tiap iterasi
	local function predictPoint(origin, anchorPos, vel, leadScale)
		local speed = getBulletSpeed()
		local latency = getLatency()
		local t = latency + (anchorPos - origin).Magnitude / speed
		local pos = anchorPos
		for _ = 1, 4 do
			pos = anchorPos + vel * (t * leadScale)
			t = latency + (pos - origin).Magnitude / speed
		end
		local offset = pos - anchorPos
		-- [HANX PATCH] ANTI MISS: batasi lead maksimal 18 stud supaya tidak menembak ke depan target
		local maxLead = math.min(18, math.max(4, (anchorPos - origin).Magnitude * 0.3))
		if offset.Magnitude > maxLead then
			pos = anchorPos + offset.Unit * maxLead
		end
		return pos
	end

	-- [HANX FIX] ANTI MISS SAAT JALAN: moncong peluru ikut bergerak bersama pemain.
	-- Server memakai posisi moncong saat paket sampai (terlambat sebesar ping),
	-- jadi titik asal digeser searah gerak pemain selama ping itu.
	SharedEnv.HanxHubV4_MoveComp = function(origin, ch)
		if typeof(origin) ~= "Vector3" then return origin end
		local c = ch or LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if not (hrp and hrp:IsA("BasePart")) then return origin end
		local v = hrp.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude < 1 then return origin end
		local lat = math.min(getLatency(), 0.25)
		if lat <= 0 then return origin end
		return origin + flat * lat
	end
	
	-- FREE: hanya menarget killer yang berada di dalam Aim FOV kamera (presisi prediksi sama dengan VIP)
	local function computeFreeAim(ch)
		local origin = getOriginPos(ch)
		if typeof(origin) ~= "Vector3" then return nil, nil, nil, origin end
		origin = SharedEnv.HanxHubV4_MoveComp(origin, ch)
	
		local kc, anchorPos, dist = nil, nil, nil
		local sp, spos = stickyAnchor(freeStickyTarget, true, getFreeFov(), origin)
		if sp and spos then
			kc, anchorPos = freeStickyTarget, spos
		end
		if not kc then
			local fkc, _, fpos, fdist = findTargetKiller(origin, false, 400, getFreeFov(), false)
			kc, anchorPos, dist = fkc, fpos, fdist
		end
		if kc and typeof(anchorPos) == "Vector3" and not dist then
			dist = (anchorPos - origin).Magnitude
		end
		if not kc or typeof(anchorPos) ~= "Vector3" then
			freeSmoothOffset = freeSmoothOffset:Lerp(Vector3.zero, 0.3)
			freeStickyTarget = nil
			return nil, nil, nil, origin
		end
		freeStickyTarget = kc
	
		local vel = getSmoothedVel(kc)
		-- [HANX FIX] ANTI ZIGZAG selalu aktif (tidak perlu toggle): killer yang banting
		-- arah / berhenti mendadak langsung pakai kecepatan reaktif 0.10 detik.
		local leadF = 1
		local fast = getReactiveVel(kc)
		if fast.Magnitude < 1.5 then
			vel = fast
		elseif vel.Magnitude > 1.5 and vel.Unit:Dot(fast.Unit) < 0.5 then
			vel = fast
			leadF = 0.6
		end
		if isOn(FeatureState.TofFreeZigZag) then leadF = leadF * 0.85 end
		-- [HANX] Sama seperti VIP: jarak dekat bidik langsung, tanpa lead.
		local aimPos
		if dist and dist < 35 then
			aimPos = anchorPos
		else
			aimPos = predictPoint(origin, anchorPos, vel, leadF)
		end
	
		if false then -- [FREE FIX] offset zigzag lama dimatikan (penyebab miss)
			local now = os.clock()
			if now - zzAt >= 0.14 then
				zzAt = now
				zzSign = -zzSign
			end
			local side = Vector3.new(-vel.Unit.Z, 0, vel.Unit.X)
			aimPos = aimPos + side * (safeClamp(dist * 0.012, 0.15, 1.4) * zzSign)
		end
	
		aimPos = Vector3.new(aimPos.X, safeClamp(aimPos.Y, anchorPos.Y - 0.6, anchorPos.Y + 1.0), aimPos.Z)
		freeSmoothOffset = (aimPos - anchorPos) -- [FREE FIX] tanpa smoothing, bidikan tidak tertinggal
		aimPos = anchorPos + freeSmoothOffset
	
		local dir = aimPos - origin
		if dir.Magnitude < 0.05 then
			dir = anchorPos - origin
		end
		if dir.Magnitude < 0.05 then return nil, nil, nil, origin end
		return dir.Unit, aimPos, kc, origin
	end
	
	-- [HANX PATCH] ANTI SELF-HIT: geser titik mulai tembak keluar dari badan sendiri,
	-- ke sisi yang menghadap killer. Peluru tidak boleh kena diri sendiri.
	local function selfClearShot(origin, dir, targetPos)
		local ch = LP.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (hrp and hrp:IsA("BasePart")) then return origin end
		if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return origin end
		if typeof(targetPos) ~= "Vector3" then return origin end
		local d = dir.Unit
		local bodyR = 2.2
		local t = (hrp.Position - origin):Dot(d)
		local closest = origin + d * math.max(t, 0)
		if (closest - hrp.Position).Magnitude > bodyR then return origin end
		-- mulai dari depan badan, di garis yang sama menuju killer
		local ahead = hrp.Position + d * (bodyR + 1.6)
		if (targetPos - ahead).Magnitude < 1.2 then return origin end
		-- jangan geser lebih jauh dari 60% jarak ke target (cegah arah berbalik)
		if (ahead - origin).Magnitude > (targetPos - origin).Magnitude * 0.6 then return origin end
		return ahead
	end

	-- VIP: 360° omni (atas/bawah/belakang), prediksi intercept + anti peluru mental ke diri sendiri
	local function computeVipAim(ch)
		local origin = getOriginPos(ch)
		if typeof(origin) ~= "Vector3" then return nil, nil, nil, origin end

		-- Naikkan titik asal sedikit agar ray tidak nembus torso sendiri saat pitch ekstrem
		origin = origin + Vector3.new(0, 0.35, 0)
		origin = SharedEnv.HanxHubV4_MoveComp(origin, ch)

		local ignoreFov = true -- VIP selalu 360°
		local kc, anchorPos, dist = nil, nil, nil
		-- target lengket dulu: killer yang sedang di-hit tetap jadi target
		local sp, spos = stickyAnchor(vipStickyTarget, false, 0, origin)
		if sp and spos then
			kc, anchorPos = vipStickyTarget, spos
		end
		if not kc then
			local vkc, _, vpos, vdist = findTargetKiller(origin, true, getVipRange(), getVipFov(), ignoreFov)
			kc, anchorPos, dist = vkc, vpos, vdist
		end
		if kc and typeof(anchorPos) == "Vector3" and not dist then
			dist = (anchorPos - origin).Magnitude
		end
		-- [HANX PATCH] ANTI MISS (VIP): kalau killer ada di luar Max Lock Range,
		-- tetap dikunci. Arah tembakan tidak pernah jatuh ke arah kamera selama killer ada.
		if not kc then
			kc, _, anchorPos, dist = findTargetKiller(origin, true, 1e6, 180, true)
		end
		if not kc or typeof(anchorPos) ~= "Vector3" then
			vipSmoothPos = nil
			vipStickyTarget = nil
			setTofStatus("target", "-")
			return nil, nil, nil, origin
		end

		vipStickyTarget = kc
		setTofStatus("target", safeToString(kc.Name, "?"))
		local vel = getSmoothedVel(kc)
		local leadScale = safeClamp((tonumber(FeatureState.TofVipLeadScale) or 100) / 100, 0.3, 3.0)

		-- [HANX FIX] ANTI ZIGZAG selalu aktif: killer yang banting arah / berhenti
		-- mendadak langsung pakai kecepatan reaktif (jendela 0.10 s), bukan rata-rata lama.
		local fast = getReactiveVel(kc)
		if fast.Magnitude < 1.5 then
			vel = fast
		elseif vel.Magnitude > 1.5 and vel.Unit:Dot(fast.Unit) < 0.5 then
			vel = fast
			leadScale = leadScale * 0.6
		end
		if isOn(FeatureState.TofVipZigZag) then leadScale = leadScale * 0.85 end

		-- [HANX] Jarak dekat: bidik langsung ke target. Lead bikin peluru lewat di jarak dekat.
		local lockedPos
		if dist and dist < 35 then
			lockedPos = anchorPos
		else
			lockedPos = predictPoint(origin, anchorPos, vel, leadScale)
		end

		-- Bidik pusat tubuh (bukan pure head-only), biarkan Y mengikuti target + lead (boleh beda jauh saat target loncat)
		lockedPos = Vector3.new(
			lockedPos.X,
			safeClamp(lockedPos.Y, anchorPos.Y - 1.2, anchorPos.Y + 2.2),
			lockedPos.Z
		)

		-- [HANX PATCH] ANTI MISS JARAK JAUH: peluru game jatuh karena gravitasi.
		-- Bidik sedikit di atas target sesuai waktu terbang peluru.
		local dropPct = safeClamp(tonumber(FeatureState.TofVipDropComp) or 100, 0, 200) / 100
		if dropPct > 0 then
			local travel = math.max(0, (lockedPos - origin).Magnitude / getBulletSpeed())
			lockedPos = lockedPos + Vector3.new(0, 0.5 * 196.2 * travel * travel * dropPct, 0)
		end

		vipSmoothPos = lockedPos

		local dir = vipSmoothPos - origin
		if dir.Magnitude < 0.05 then
			dir = anchorPos - origin
		end
		if dir.Magnitude < 0.05 then return nil, nil, nil, origin end

		-- Anti-jam: pastikan arah tidak mengarah ke HRP sendiri
		local ch2 = ch or LP.Character
		local hrp = ch2 and ch2:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local unit = dir.Unit
			local toSelf = (hrp.Position - origin)
			local along = toSelf:Dot(unit)
			if along > 0 and along < 3.5 and (origin + unit * along - hrp.Position).Magnitude < 2.6 then
				-- [HANX FIX] dorongan dibatasi supaya tidak melewati killer di jarak dekat
				local cap = math.max(0, (vipSmoothPos - origin).Magnitude - 2)
				local push = math.min(along + 2.8, cap)
				if push > 0 then
					origin = origin + unit * push
					dir = vipSmoothPos - origin
					if dir.Magnitude < 0.05 then dir = anchorPos - origin end
				end
			end
		end

		-- [HANX PATCH] anti self-hit: garis tembak tidak boleh lewat badan sendiri
		local shotOrigin = selfClearShot(origin, dir.Unit, vipSmoothPos)
		if shotOrigin ~= origin then
			local nd = vipSmoothPos - shotOrigin
			if nd.Magnitude > 0.05 then
				origin = shotOrigin
				dir = nd
			end
		end

		if dir.Magnitude < 0.05 then return nil, nil, nil, origin end
		return dir.Unit, vipSmoothPos, kc, origin
	end

	-- ===== VIP: INSTANT CHARGE (skip hold 3 detik) + ANTI COOLDOWN JAM =====
	-- [HANX PATCH] cari modul tuning dengan nama toleran, simpan & pulihkan SEMUA field
	local tuningHooked = false
	local function applyTuningBypass(tuning)
		if type(tuning) ~= "table" or type(tuning.STEPS) ~= "table" then return false end
		if not SharedEnv.HanxHubV4_TofStepsBackup then
			local bak = {}
			for i, step in ipairs(tuning.STEPS) do
				bak[i] = {
					at = step.at, casual = step.casual, ranked = step.ranked,
					jam = step.jam, empty = step.empty,
				}
			end
			SharedEnv.HanxHubV4_TofStepsBackup = bak
			SharedEnv.HanxHubV4_TofJamLockBackup = tuning.JAM_LOCK
			SharedEnv.HanxHubV4_TofStepsCount = #tuning.STEPS
		end
		local bak = SharedEnv.HanxHubV4_TofStepsBackup
		local want = false -- [HANX PATCH] skip charge dimatikan: penyebab tembakan ditolak server
		if want then
			for i, step in ipairs(tuning.STEPS) do
				local at = (i == 1) and 0.02 or ((i == 2) and 0.04 or math.min(0.06 + (i - 3) * 0.01, 0.12))
				step.at = at
				step.casual = at
				if step.ranked ~= nil then step.ranked = at end
				step.jam = 0 -- [HANX PATCH] jam dimatikan, empty dibiarkan asli
			end
			if tuning.JAM_LOCK ~= nil then tuning.JAM_LOCK = 0 end
		elseif bak then
			for i, step in ipairs(tuning.STEPS) do
				if bak[i] then
					step.at = bak[i].at
					step.casual = bak[i].casual
					step.ranked = bak[i].ranked
					step.jam = bak[i].jam
					step.empty = bak[i].empty
				end
			end
			if SharedEnv.HanxHubV4_TofJamLockBackup ~= nil then
				tuning.JAM_LOCK = SharedEnv.HanxHubV4_TofJamLockBackup
			end
		end
		return true
	end

	local function installVipChargeBypass()
		pcall(function()
			local tuningMod = findTofModuleScript("tuning")
			if not tuningMod then return end
			local ok, tuning = pcall(require, tuningMod)
			if not ok or not applyTuningBypass(tuning) then return end
			tuningHooked = true
			setTofStatus("tuning", tuningMod:GetFullName())
			Callbacks["TOF / VipAntiJam_Tuning"] = function() pcall(applyTuningBypass, tuning) end
		end)
	end

	-- Hook TwistoffateEffects.aimDirection (sumber arah bidik utama Twist of Fate)
	local tofEffects, origAimDir
	local installingHook = false
	local lastVipTarget, lastVipAimPos = nil, nil

	local function restoreAimDir()
		if tofEffects and origAimDir then
			pcall(function() tofEffects.aimDirection = origAimDir end)
		end
	end

	local function installTofHook()
		if origAimDir or installingHook then return end
		installingHook = true
		task.spawn(function()
			pcall(installVipChargeBypass)
			pcall(function()
				-- [HANX PATCH] nama modul beda versi / beda huruf tetap ketemu
				local fxMod
				for _ = 1, 20 do
					fxMod = findTofModuleScript("effect")
					if fxMod then break end
					task.wait(0.5)
				end
				if not fxMod then
					setTofStatus("aimHook", "module not found")
					return
				end

				local e = require(fxMod)
				local oldFn = e.aimDirection
				if type(oldFn) ~= "function" then return end

				-- Hook effects.own juga: visual bullet + self raycast harus ikut arah VIP
				if type(e.own) == "function" and not e.__hanxOwnHooked then
					local oldOwn = e.own
					e.own = function(character, gun, dir)
						if isVipActive() then
							local d, aimPos, kc, origin = computeVipAim(character or LP.Character)
							if d and typeof(d) == "Vector3" then
								dir = d.Unit
								-- muzzle aman: dorong keluar badan sepanjang arah tembak
								if typeof(origin) == "Vector3" then
									origin = origin + dir * 0.9
								end
							end
						end
						return oldOwn(character, gun, dir)
					end
					e.__hanxOwnHooked = true
				end

				e.aimDirection = function(character, camCF)
					if unloaded or not isTokenValid() then
						return oldFn(character, camCF)
					end

					if isVipActive() then
						local dir, aimPos, kc = computeVipAim(character or LP.Character)
						-- Fallback: pakai last lock kalau scan gagal 1 frame (sering saat pitch atas/bawah ekstrem)
						if (not dir or not kc) and lastVipTarget and lastVipTarget.Parent and lastVipAimPos
							and (os.clock() - (tofStatus.aimAt or 0)) < 0.15 then
							local origin = getOriginPos(character or LP.Character) or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position)
							if typeof(origin) == "Vector3" and typeof(lastVipAimPos) == "Vector3" then
								local d = lastVipAimPos - origin
								if d.Magnitude > 0.05 then
									dir, aimPos, kc = d.Unit, lastVipAimPos, lastVipTarget
								end
							end
						end
						if dir and typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
							lastVipTarget, lastVipAimPos = kc, aimPos
							tofStatus.aimAt = os.clock()
							clearSelfQuery(0.55)
							if kc then showHitTag(kc, aimPos) end
							return dir.Unit
						end
					elseif isFreeActive() then
						-- FREE: hanya dalam FOV kamera
						local dir, _, kc = computeFreeAim(character or LP.Character)
						if kc then clearSelfQuery(0.45) end
						if dir and kc and typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
							return dir.Unit
						end
					end

					return oldFn(character, camCF)
				end

				tofEffects, origAimDir = e, oldFn
				setTofStatus("aimHook", "hooked: " .. safeToString(fxMod:GetFullName(), "?"))
			end)
			installingHook = false
		end)
	end



	-- Force Fire remote: arah = VIP lock, step = 3 (full charge, tanpa hold 3 detik)
	local fireWrapped = false
	local function wrapTofFireRemote()
		if fireWrapped then return end
		pcall(function()
			local remotes = ReplicatedStorageRef:WaitForChild("Remotes", 8)
			local items = remotes and remotes:WaitForChild("Items", 8)
			local tof = items and items:FindFirstChild("Twist of Fate")
			local fireEv = tof and tof:FindFirstChild("Fire")
			if not fireEv or not fireEv:IsA("RemoteEvent") then return end
			if fireEv.__hanxWrapped then fireWrapped = true return end

			local oldFire = fireEv.FireServer
			fireEv.FireServer = function(self, gun, dir, step, ...)
				if isVipActive() then
					local d, aimPos, kc, origin = computeVipAim(LP.Character)
					if d and typeof(d) == "Vector3" and d.Magnitude > 0.01 then
						dir = d.Unit
					elseif lastVipTarget and lastVipAimPos and typeof(lastVipAimPos) == "Vector3" then
						local origin2 = getOriginPos(LP.Character)
						if typeof(origin2) == "Vector3" then
							local dd = lastVipAimPos - origin2
							if dd.Magnitude > 0.05 then dir = dd.Unit end
						end
					end
					-- [HANX PATCH] Anti jam TIDAK menyentuh step/charge lagi.
					-- Memaksa step pernah membuat server menolak tembakan dan terlihat seperti meleset.
					lastShotAt = os.clock()
					setTofStatus("shots", (tonumber(tofStatus.shots) or 0) + 1)
				end
				return oldFire(self, gun, dir, step, ...)
			end
			fireEv.__hanxWrapped = true
			fireWrapped = true
		end)
	end

	-- Hook RemoteEvent tembakan VIP agar arah peluru juga diarahkan 360° ke killer
	local lastTofRefresh = 0
	trackConn(RunService.Heartbeat:Connect(function()
		if unloaded then return end
		if os.clock() - lastTofRefresh > 45 then
			lastTofRefresh = os.clock()
			pcall(refreshTofRemoteSet)
			if isVipActive() then
				if not origAimDir then pcall(installTofHook) end
				pcall(installVipChargeBypass)
			end
		end
	end))

	local remoteHooked = false
	local function installVipRemoteHook()
		if remoteHooked or SharedEnv.HanxHubV4_TofVipRemoteHook then
			remoteHooked = true
			return
		end
		if type(getnamecallmethod) ~= "function" then return end
		if type(hookmetamethod) ~= "function" and type(getrawmetatable) ~= "function" then return end

		local busy = false
		local callOld
		-- [FIX LAG BESAR] Hook __namecall dipasang HANYA saat TOF VIP aktif, lalu dilepas lagi.
		-- Sebelumnya hook ini menempel di semua namecall game (ribuan/detik) walau fitur mati.
		local hookActive = false
		local hookRemovalFailed = false
		local origNamecall, namecallViaHookMethod, namecallMt = nil, false, nil

		-- [ARCEUS FIX] badan hook dipakai untuk dua jalur pemasangan di bawah.
		local function ncHook(self, ...)
				-- Jalur cepat: saat hook tidak aktif / VIP mati, langsung teruskan tanpa pcall.
				if not hookActive or busy or unloaded or not isVipActive() then
					return callOld(self, getnamecallmethod(), ...)
				end
				local mOk, method = pcall(getnamecallmethod) -- [FIX] ditangkap paling awal
				if not isTokenValid() then
					return callOld(self, method, ...)
				end

				if mOk and (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" and self:IsA("RemoteEvent") then
					local rn = string.lower(safeToString(self.Name, ""))
					local fn = string.lower(safeToString(self:GetFullName(), ""))
					-- [VIP FIX] remote reload jangan pernah ikut diubah arahnya
					if string.find(rn, "reload", 1, true) or string.find(fn, "reload", 1, true) then
						return callOld(self, method, ...)
					end
					if isTofRemote(self)
						or string.find(rn, "twistoffate", 1, true)
						or string.find(rn, "castray", 1, true)
						or string.find(rn, "emperorgun", 1, true)
						or string.find(fn, "twist of fate", 1, true) then

						local aimOk, dir, aimPos, kc, aimOrigin = pcall(computeVipAim, LP.Character)
						if not aimOk then dir, aimPos, kc = nil, nil, nil end
						if dir and typeof(aimPos) == "Vector3" then
							busy = true
							local args = table.pack(...) -- [FIX] aman untuk argumen nil
							local origArgs = table.pack(...)
							local safeOrigin, shotDir = aimOrigin, dir.Unit
							pcall(function()
								safeOrigin = SharedEnv.HanxHubV4_SelfClear(aimOrigin, dir.Unit, aimPos)
								if safeOrigin ~= aimOrigin then
									local d2 = aimPos - safeOrigin
									-- arah hanya diganti kalau masih menuju target (tidak berbalik)
									if d2.Magnitude > 0.5 and d2.Unit:Dot(dir.Unit) > 0.3 then shotDir = d2.Unit end
								end
							end)
							clearSelfQuery(0.45)
							-- [VIP FIX] dibungkus pcall: error di sini dulu membuat busy=true selamanya (hook macet) / tembakan gagal terkirim
							pcall(function()
							for i = 1, args.n do
								local val = args[i]
								if typeof(val) == "Vector3" then
									-- [FIX] klasifikasi per nilai, bukan per urutan argumen:
									-- vektor ~unit = arah tembak, vektor jauh dari muzzle = titik target, sisanya (posisi asal) dibiarkan
									local vm = val.Magnitude
									if vm >= 0.85 and vm <= 1.15 then
										args[i] = shotDir
									elseif vm > 0.01 and typeof(aimOrigin) == "Vector3" and (val - aimOrigin).Magnitude <= 8 and safeOrigin ~= aimOrigin then
										args[i] = safeOrigin -- titik asal tembakan digeser keluar dari badan sendiri
									elseif vm > 0.01 and typeof(aimOrigin) == "Vector3" and (val - aimOrigin).Magnitude > 4 then -- [VIP FIX] sebelumnya 15: target jarak dekat tidak ikut diganti
										args[i] = aimPos
									end
								elseif typeof(val) == "CFrame" then
									local cp = ((val.Position - aimOrigin).Magnitude <= 6) and safeOrigin or val.Position
									args[i] = CFrame.lookAt(cp, cp + shotDir) -- [FIX] posisi asli dipertahankan, hanya arah yang diubah
								elseif type(val) == "table" then
									if typeof(val.dir) == "Vector3" then val.dir = shotDir end
									if typeof(val.direction) == "Vector3" then val.direction = shotDir end
									if typeof(val.origin) == "Vector3" then val.origin = safeOrigin end
									if typeof(val.targetPos) == "Vector3" then val.targetPos = aimPos end
									if typeof(val.position) == "Vector3" then val.position = aimPos end
									if kc and kc.Parent then
										if val.target then val.target = kc end
										if val.character then val.character = kc end
										if val.enemy then val.enemy = kc end
									end
								end
							end
							end)
							if SharedEnv and SharedEnv.HANX_TOF_DEBUG then
								pcall(function()
									print("[HANX TOF] remote:", self:GetFullName())
									print("[HANX TOF] muzzle:", dbgFmt(aimOrigin), "aimPos:", dbgFmt(aimPos), "dir:", dbgFmt(dir))
									for i = 1, args.n do
										print(string.format("[HANX TOF]  arg%d: %s  ->  %s", i, dbgFmt(origArgs[i]), dbgFmt(args[i])))
									end
								end)
							end
							lastShotAt = os.clock()
							-- [HANX FIX] tembakan berikutnya scan ulang target dari posisi terbaru,
							-- jangan pakai cache lama (penyebab tembakan kedua meleset).
							lastKillCache.at = 0
							setTofStatus("shots", (tonumber(tofStatus.shots) or 0) + 1)
							busy = false
							local rets = table.pack(pcall(callOld, self, method, table.unpack(args, 1, args.n)))
							-- reload & HIT tag dijalankan SETELAH tembakan terkirim, bukan sebelumnya
							task.delay(0.06, function()
								pcall(showHitTag, kc, aimPos)
							end)
							if not rets[1] then error(rets[2], 0) end
							return table.unpack(rets, 2, rets.n)
						end
					end
				end

				return callOld(self, method, ...)
		end

		local function markHooked()
			remoteHooked = true
			SharedEnv.HanxHubV4_TofVipRemoteHook = true
		end

		local ok = pcall(function()
			local setNcm = (type(setnamecallmethod) == "function") and setnamecallmethod or nil
			local function makeCallOld(fn)
				return function(self, method, ...)
					if method and setNcm then pcall(setNcm, method) end
					return fn(self, ...)
				end
			end

			-- Jalur utama: hookmetamethod (aman di Arceus / Delta). Metatable mentah +
			-- setreadonly sering memicu error "attempt to index nil" di layer protect mobile.
			if type(hookmetamethod) == "function" then
				local fnOld = hookmetamethod(game, "__namecall", ncHook)
				if type(fnOld) == "function" then
					callOld = makeCallOld(fnOld)
					origNamecall, namecallViaHookMethod = fnOld, true
					hookActive = true
					markHooked()
					return
				end
			end

			if type(getrawmetatable) ~= "function" then return end
			local mt = getrawmetatable(game)
			if not mt or type(mt.__namecall) ~= "function" then return end
			origNamecall, namecallViaHookMethod, namecallMt = mt.__namecall, false, mt
			callOld = makeCallOld(origNamecall)
			if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
			pcall(function() mt.__namecall = ncHook end)
			if type(setreadonly) == "function" then pcall(setreadonly, mt, true) end
			hookActive = true
			markHooked()
		end)

		if not ok then busy = false; hookActive = false end
	end

	-- [FIX LAG BESAR] Lepas hook __namecall saat TOF VIP dimatikan supaya game kembali normal.
	local function uninstallVipRemoteHook()
		if not remoteHooked or hookRemovalFailed then return end
		hookActive = false
		busy = false
		local restored = false
		if origNamecall then
			if namecallViaHookMethod and type(hookmetamethod) == "function" then
				restored = pcall(function() hookmetamethod(game, "__namecall", origNamecall) end)
			end
			if not restored and namecallMt then
				local okR = pcall(function()
					if type(setreadonly) == "function" then pcall(setreadonly, namecallMt, false) end
					namecallMt.__namecall = origNamecall
					if type(setreadonly) == "function" then pcall(setreadonly, namecallMt, true) end
				end)
				if okR and namecallMt.__namecall == origNamecall then restored = true end
			end
		end
		if restored then
			remoteHooked = false
			SharedEnv.HanxHubV4_TofVipRemoteHook = nil
			callOld = nil
		else
			-- Executor menolak melepas hook: jangan coba lagi tiap tick, biarkan jalur cepat yang murah.
			hookRemovalFailed = true
		end
	end

	local function cleanupVisuals()
		hideLaser()
		hideBoxGui()
		hideFovGui()
		clearHitTags()
		restoreAimDir()
	end

	local function destroyVisuals()
		cleanupVisuals()
		if laserPart then pcall(function() laserPart:Destroy() end); laserPart = nil end
		if boxGui then pcall(function() boxGui:Destroy() end); boxGui = nil end
		if fovGui then pcall(function() fovGui:Destroy() end); fovGui = nil end
	end

	-- Dipasang setelah GUI tampil supaya execute di HP tidak terasa lama.
	task.spawn(function()
		task.wait(1.5)
		if unloaded then return end
		pcall(installTofHook)
		-- [FIX LAG BESAR] installVipRemoteHook tidak dipanggil di sini; dipasang saat TOF VIP dinyalakan.
		pcall(wrapTofFireRemote)
		pcall(installVipChargeBypass)
		pcall(refreshTofRemoteSet)
	end)

	local tofVisAt = 0
	local tofVisHidden = false
	trackConn(RunService.RenderStepped:Connect(function()
		if unloaded or not isTokenValid() then return end
		-- [FIX LAG2] Gambar kotak target/laser TOF cukup 30 fps (20 fps saat SlowMode).
		-- Arah bidikan tetap dihitung ulang saat menembak lewat hook remote.
		local nowTof = os.clock()
		if (nowTof - tofVisAt) < (FeatureState.SlowMode and 0.08 or 0.033) then return end
		tofVisAt = nowTof

		local vipOn = isVipActive()
		local freeOn = isFreeActive()

		-- [FIX LAG BESAR] Hook remote VIP dipasang saat TOF VIP nyala, dilepas saat mati.
		if vipOn then
			if not remoteHooked then pcall(installVipRemoteHook) end
		elseif remoteHooked then
			pcall(uninstallVipRemoteHook)
		end

		if not vipOn and not freeOn then
			if not tofVisHidden then
				tofVisHidden = true
				hideLaser()
				hideBoxGui()
				hideFovGui()
			end
			return
		end
		tofVisHidden = false

		local ch = LP.Character
		if not ch or not ch.Parent then
			hideLaser()
			hideBoxGui()
			hideFovGui()
			return
		end

		local cam = workspace.CurrentCamera
		local hasTof = hasTOFEquippedOrOwned(ch)

		if vipOn then
			hideFovGui()

			local dir, aimPos, kc, origin = computeVipAim(ch)
			if dir and typeof(origin) == "Vector3" then
				-- [HANX PATCH] CAMERA LOCK OPSIONAL (default OFF, halus, hanya sekitar tembakan).
				if isOn(FeatureState.TofVipCamLock) and cam and typeof(aimPos) == "Vector3"
					and (os.clock() - lastShotAt) < 0.6 then
					pcall(function()
						local cp = cam.CFrame.Position
						local toAim = aimPos - cp
						if toAim.Magnitude > 0.1 then
							cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cp, cp + toAim.Unit), 0.3)
						end
					end)
				end
				renderTargetBox(kc)
				local aiming = false
				pcall(function()
					aiming = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
						or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
						or UserInputService:IsKeyDown(Enum.KeyCode.F)
				end)
				local wantLaser = hasTof
					and isOn(FeatureState.TofVipLaser)
					and ((not isOn(FeatureState.TofVipLaserOnlyAim)) or aiming)
				if wantLaser then
					renderLaser(origin, aimPos or (origin + dir * getLaserMaxLen()), getLaserThick(), getLaserMaxLen())
				else
					hideLaser()
				end
			else
				hideBoxGui()
				hideLaser()
			end
			return
		end

		-- Mode FREE: arah hadap killer di dalam FOV + laser jika diaktifkan
		hideBoxGui()
		renderFreeFov()

		if not hasTof or not isOn(FeatureState.TofFreeShowLaser) then
			hideLaser()
			return
		end

		local origin = getOriginPos(ch)
		local dir, aimPos = computeFreeAim(ch)
		if typeof(origin) == "Vector3" and dir then
			renderLaser(origin, aimPos or (origin + dir * 400), 0.16, 400)
		elseif typeof(origin) == "Vector3" and cam then
			renderLaser(origin, origin + cam.CFrame.LookVector * 250, 0.14, 250)
		else
			hideLaser()
		end
	end))

	table.insert(TOFDowngradeHooks, function()
		FeatureState.TofVipEnable = false
		hideBoxGui()
		hideLaser()
	end)

	table.insert(TOFCleanupHooks, function()
		FeatureState.TofFreeEnable = false
		FeatureState.TofVipEnable = false
		destroyVisuals()
	end)

	-- Callbacks TOF
	Callbacks["TOF / FreeEnable"] = function(v)
		FeatureState.TofFreeEnable = isOn(v)
		if isOn(v) then
			installTofHook()
			pcall(wrapTofFireRemote)
			pcall(installVipChargeBypass)
		end
		if not isFreeActive() and not isVipActive() then cleanupVisuals() end
	end
	Callbacks["TOF / FreeFOV"] = function(v)
		FeatureState.TofFreeFov = safeClamp(tonumber(v) or 90, 15, 180)
	end
	Callbacks["TOF / FreeZigZag"] = function(v)
		FeatureState.TofFreeZigZag = isOn(v)
	end
	Callbacks["TOF / FreeShowCircle"] = function(v)
		FeatureState.TofFreeShowCircle = isOn(v)
	end
	Callbacks["TOF / FreeShowLaser"] = function(v)
		FeatureState.TofFreeShowLaser = isOn(v)
	end

	Callbacks["TOF / VipEnable"] = function(v)
		if not isVipUnlocked() then
			FeatureState.TofVipEnable = false
			return
		end
		FeatureState.TofVipEnable = isOn(v)
		if isOn(v) then
			installTofHook()
			installVipRemoteHook()
			pcall(wrapTofFireRemote)
			pcall(installVipChargeBypass)
		else
			hideBoxGui()
			hideLaser()
		end
	end
	Callbacks["TOF / VipCamLock"] = function(v)
		FeatureState.TofVipCamLock = isOn(v)
	end
	Callbacks["TOF / VipRange"] = function(v)
		FeatureState.TofVipRange = safeClamp(tonumber(v) or 450, 50, 2000)
	end
	Callbacks["TOF / VipFov"] = function(v)
		FeatureState.TofVipFov = safeClamp(tonumber(v) or 180, 15, 180)
	end
	Callbacks["TOF / VipIgnoreFov"] = function(v)
		FeatureState.TofVipIgnoreFov = isOn(v)
	end
	Callbacks["TOF / VipLeadScale"] = function(v)
		FeatureState.TofVipLeadScale = safeClamp(tonumber(v) or 100, 30, 300)
	end
	Callbacks["TOF / VipLineSmooth"] = function(v)
		FeatureState.TofVipLineSmooth = safeClamp(tonumber(v) or 70, 0, 100)
	end
	Callbacks["TOF / VipZigZag"] = function(v)
		FeatureState.TofVipZigZag = isOn(v)
	end
	Callbacks["TOF / VipShowLaser"] = function(v)
		FeatureState.TofVipLaser = isOn(v)
	end
	Callbacks["TOF / VipLaserOnlyAim"] = function(v)
		FeatureState.TofVipLaserOnlyAim = isOn(v)
	end
	Callbacks["TOF / VipLaserLen"] = function(v)
		FeatureState.TofVipLaserLen = safeClamp(tonumber(v) or 550, 50, 1200)
	end
	Callbacks["TOF / VipLaserThick"] = function(v)
		FeatureState.TofVipLaserThick = safeClamp(tonumber(v) or 16, 5, 60)
	end
	Callbacks["TOF / VipTargetBox"] = function(v)
		FeatureState.TofVipTargetBox = isOn(v)
	end
	Callbacks["TOF / VipBulletSpeed"] = function(v)
		FeatureState.TofVipBulletSpeed = safeClamp(tonumber(v) or 800, 200, 3000)
	end
	Callbacks["TOF / VipDropComp"] = function(v)
		FeatureState.TofVipDropComp = safeClamp(tonumber(v) or 100, 0, 200)
	end
	Callbacks["TOF / VipPingComp"] = function(v)
		FeatureState.TofVipPingComp = safeClamp(tonumber(v) or 60, 0, 200)
	end
	Callbacks["TOF / VipHitText"] = function(v)
		FeatureState.TofVipHitText = isOn(v)
	end


	-- UI Cards (semua default OFF, kolom kiri = FREE, kolom kanan = VIP)
	local apVipSec = sectionCard(GUIRefs.RightColumn, "AUTO PARRY (VIP)")
	addFeatureRow(apVipSec, {
		Title = "Auto Parry (VIP)",
		Subtitle = "Learned timing • hitbox detect • VIP only",
		Icon = "shield",
		Key = "Survivor / AutoParryVip",
		Vip = true,
		SyncKey = "AutoParryVipEnable",
		GetState = function() return isVipUnlocked() and FeatureState.AutoParryVipEnable == true end,
		OnToggle = function(v)
			FeatureState.AutoParryVipEnable = (v == true)
			if HanxAutoParry then HanxAutoParry.SetVip(FeatureState.AutoParryVipEnable) end
		end,
		Controls = {
			{ Type = "slider", Label = "Parry Range", Min = 1, Max = 30, Default = 9, Suffix = " studs",
			  Key = "Survivor / AutoParryVipRange", GetState = function() return FeatureState.AutoParryVipRange or 9 end },
			{ Type = "toggle", Label = "Auto Range (Ping)", Default = true, Key = "Survivor / AutoParryVipRangeAuto",
			  GetState = function() return FeatureState.AutoParryVipRangeAuto ~= false end },
			{ Type = "slider", Label = "Parry Timing", Min = 0, Max = 400, Default = 0, Suffix = " ms",
			  Key = "Survivor / AutoParryVipTiming", GetState = function() return FeatureState.AutoParryVipTiming or 0 end },
			{ Type = "toggle", Label = "Auto Timing (Ping)", Default = true, Key = "Survivor / AutoParryVipTimingAuto",
			  GetState = function() return FeatureState.AutoParryVipTimingAuto ~= false end },
			{ Type = "toggle", Label = "Hitbox Detect", Default = false, Key = "Survivor / AutoParryVipHitbox",
			  GetState = function() return FeatureState.AutoParryVipHitbox == true end },
			{ Type = "choice", Label = "Mode", Default = "Seimbang", Key = "Survivor / AutoParryVipMode",
			  Options = {
				{ Label = "Safe", Value = "Aman" },
				{ Label = "Balanced", Value = "Seimbang" },
				{ Label = "Aggressive", Value = "Agresif" },
			  },
			  GetState = function() return FeatureState.AutoParryVipMode or "Seimbang" end },
		},
	})

	local apFreeSec = sectionCard(GUIRefs.LeftColumn, "AUTO PARRY (FREE)")
	addFeatureRow(apFreeSec, {
		Title = "Auto Parry (Free)",
		Subtitle = "Auto parry when killer attacks • animation scanner",
		Icon = "shield",
		Key = "Survivor / AutoParryFree",
		Vip = false,
		SyncKey = "AutoParryFreeEnable",
		GetState = function() return FeatureState.AutoParryFreeEnable == true end,
		OnToggle = function(v)
			FeatureState.AutoParryFreeEnable = (v == true)
			if HanxAutoParry then HanxAutoParry.SetFree(FeatureState.AutoParryFreeEnable) end
		end,
		Controls = {
			{ Type = "toggle", Label = "Ring Visual", Default = true, Key = "Survivor / AutoParryFreeRing",
			  GetState = function() return FeatureState.AutoParryFreeRing ~= false end },
			{ Type = "slider", Label = "Parry Range", Min = 1, Max = 30, Default = 9, Suffix = " studs",
			  Key = "Survivor / AutoParryFreeRange", GetState = function() return FeatureState.AutoParryFreeRange or 9 end },
			{ Type = "toggle", Label = "Auto Range (Ping)", Default = true, Key = "Survivor / AutoParryFreeRangeAuto",
			  GetState = function() return FeatureState.AutoParryFreeRangeAuto ~= false end },
			{ Type = "slider", Label = "Parry Timing", Min = 0, Max = 400, Default = 0, Suffix = " ms",
			  Key = "Survivor / AutoParryFreeTiming", GetState = function() return FeatureState.AutoParryFreeTiming or 0 end },
			{ Type = "toggle", Label = "Auto Timing (Ping)", Default = true, Key = "Survivor / AutoParryFreeTimingAuto",
			  GetState = function() return FeatureState.AutoParryFreeTimingAuto ~= false end },
		},
	})

	local freeSec = sectionCard(GUIRefs.LeftColumn, "TWIST OF FATE (FREE)")
	addFeatureRow(freeSec, {
		Title = "TOF FOV Aim",
		Subtitle = "Target killer in FOV • FREE",
		Icon = "crosshair",
		Key = "TOF / FreeEnable",
		Vip = false,
		SyncKey = "TofFreeEnable",
		GetState = function() return isOn(FeatureState.TofFreeEnable) end,
		Controls = {
			{
				Type = "slider",
				Label = "Aim FOV",
				Min = 15,
				Max = 180,
				Default = FeatureState.TofFreeFov or 90,
				Suffix = "°",
				Key = "TOF / FreeFOV",
				GetState = function() return FeatureState.TofFreeFov end,
			},
			{
				Type = "toggle",
				Label = "Zig-Zag Dodge",
				Default = false,
				Key = "TOF / FreeZigZag",
				GetState = function() return isOn(FeatureState.TofFreeZigZag) end,
			},
			{
				Type = "toggle",
				Label = "Show FOV Circle",
				Default = false,
				Key = "TOF / FreeShowCircle",
				GetState = function() return isOn(FeatureState.TofFreeShowCircle) end,
			},
			{
				Type = "toggle",
				Label = "Show Aim Laser",
				Default = false,
				Key = "TOF / FreeShowLaser",
				GetState = function() return isOn(FeatureState.TofFreeShowLaser) end,
			},
		},
	})

	addFeatureRow(moveSec, {
		Title = "Auto Run (PC Only)",
		Subtitle = "PC only: hold LeftShift. Not for mobile — do not turn on on phone. • FREE",
		Icon = "footprints",
		Key = "Survivor / AutoRun",
		Vip = false,
		SyncKey = "AutoRun",
		GetState = function() return FeatureState.AutoRun == true end,
		OnToggle = function(v)
			FeatureState.AutoRun = (v == true)
			if HanxAutoRun then HanxAutoRun.Set(FeatureState.AutoRun) end
		end,
	})

	local autoDodgeCrouchSec = sectionCard(GUIRefs.LeftColumn, "AUTO DODGE CROUCH")
	addFeatureRow(autoDodgeCrouchSec, {
		Title = "Auto Dodge Crouch",
		Subtitle = "Auto crouch when killer plays attack animation • FREE",
		Icon = "shield",
		Key = "Survivor / AutoDodgeCrouch",
		Vip = false,
		SyncKey = "AutoDodgeCrouch",
		GetState = function() return FeatureState.AutoDodgeCrouch == true end,
		OnToggle = function(v)
			FeatureState.AutoDodgeCrouch = (v == true)
			if HanxAutoDodge then HanxAutoDodge.SetCrouch(FeatureState.AutoDodgeCrouch) end
		end,
		Controls = {
			{ Type = "slider", Label = "Crouch Range", Min = 5, Max = 120, Default = 40, Suffix = " studs", Key = "Survivor / AutoDodgeCrouchRange", GetState = function() return FeatureState.AutoDodgeCrouchRange or 40 end },
			{ Type = "slider", Label = "Crouch Hold", Min = 0.2, Max = 4, Decimals = 1, Default = 1.2, Suffix = " s", Key = "Survivor / AutoDodgeCrouchHold", GetState = function() return FeatureState.AutoDodgeCrouchHold or 1.2 end },
		},
	})

	local autoDodgeSpearSec = sectionCard(GUIRefs.LeftColumn, "AUTO DODGE SPEAR")
	addFeatureRow(autoDodgeSpearSec, {
		Title = "Auto Dodge Spear",
		Subtitle = "Auto side step when Veil spear aims at you • FREE",
		Icon = "zap",
		Key = "Survivor / AutoDodgeSpear",
		Vip = false,
		SyncKey = "AutoDodgeSpear",
		GetState = function() return FeatureState.AutoDodgeSpear == true end,
		OnToggle = function(v)
			FeatureState.AutoDodgeSpear = (v == true)
			if HanxAutoDodge then HanxAutoDodge.SetSpear(FeatureState.AutoDodgeSpear) end
		end,
		Controls = {
			{ Type = "slider", Label = "Spear Step", Min = 3, Max = 20, Default = 8, Suffix = " studs", Key = "Survivor / AutoDodgeSpearStep", GetState = function() return FeatureState.AutoDodgeSpearStep or 8 end },
			{ Type = "slider", Label = "Spear Hold", Min = 0.3, Max = 3, Decimals = 1, Default = 1, Suffix = " s", Key = "Survivor / AutoDodgeSpearHold", GetState = function() return FeatureState.AutoDodgeSpearHold or 1 end },
		},
	})

	local antiSlowSec = sectionCard(GUIRefs.LeftColumn, "ANTI SLOW VAULT")
	addFeatureRow(antiSlowSec, {
		Title = "Anti Slow Vault",
		Subtitle = "Remove slow vault effect, vault is always fast • FREE",
		Icon = "wind",
		Key = "Survivor / AntiSlowVault",
		Vip = false,
		SyncKey = "AntiSlowVault",
		GetState = function() return FeatureState.AntiSlowVault == true end,
		OnToggle = function(v)
			FeatureState.AntiSlowVault = (v == true)
			if HanxAntiSlowVault then HanxAntiSlowVault.Set(FeatureState.AntiSlowVault) end
		end,
	})

	local noFallSec = sectionCard(GUIRefs.LeftColumn, "NO FALL DAMAGE")
	addFeatureRow(noFallSec, {
		Title = "No Fall Damage",
		Subtitle = "Block fall damage (health stays full) • FREE",
		Icon = "shield",
		Key = "Survivor / NoFallDamage",
		Vip = false,
		SyncKey = "NoFallDamage",
		GetState = function() return FeatureState.NoFallDamage == true end,
		OnToggle = function(v)
			FeatureState.NoFallDamage = (v == true)
			if HanxNoFallDamage then HanxNoFallDamage.Set(FeatureState.NoFallDamage) end
		end,
	})

	local fakePerkSec = sectionCard(GUIRefs.LeftColumn, "FAKE PERKS")
	addFeatureRow(fakePerkSec, {
		Title = "Fake Perks",
		Subtitle = "Simulate perk effects (cooldown + speed buff) • FREE",
		Icon = "zap",
		Key = "Survivor / FakePerks",
		Vip = false,
		SyncKey = "FakePerksEnable",
		GetState = function() return FeatureState.FakePerksEnable == true end,
		OnToggle = function(v)
			FeatureState.FakePerksEnable = (v == true)
			if not FeatureState.FakePerksEnable then
				FeatureState.FakePerkQuickRecovery = false
				FeatureState.FakePerkPerfectLanding = false
				FeatureState.FakePerkAdrenalineRush = false
			end
			if HanxFakePerks then
				if FeatureState.FakePerksEnable then
					HanxFakePerks.Set(true)
					HanxFakePerks.SetPerk("QuickRecovery", FeatureState.FakePerkQuickRecovery == true)
					HanxFakePerks.SetPerk("PerfectLanding", FeatureState.FakePerkPerfectLanding == true)
					HanxFakePerks.SetPerk("AdrenalineRush", FeatureState.FakePerkAdrenalineRush == true)
				else
					HanxFakePerks.Set(false)
				end
			end
		end,
		Controls = {
			{ Type = "slider", Label = "Perk Cooldown", Min = 0, Max = 60, Default = 10, Suffix = " s", Key = "Survivor / FP_Cooldown", GetState = function() return FeatureState.FakePerkCooldown or 10 end },
			{ Type = "toggle", Label = "Quick Recovery", Default = false, Key = "Survivor / FP_QuickRecovery", GetState = function() return FeatureState.FakePerkQuickRecovery == true end },
			{ Type = "toggle", Label = "Perfect Landing", Default = false, Key = "Survivor / FP_PerfectLanding", GetState = function() return FeatureState.FakePerkPerfectLanding == true end },
			{ Type = "toggle", Label = "Adrenaline Rush", Default = false, Key = "Survivor / FP_AdrenalineRush", GetState = function() return FeatureState.FakePerkAdrenalineRush == true end },
		},
	})

	local vaultSec = sectionCard(GUIRefs.LeftColumn, "FAST VAULT")
	addFeatureRow(vaultSec, {
		Title = "Fast Vault",
		Subtitle = "Fast • Always • Unlimited",
		Icon = "zap",
		Key = "Survivor / VaultFast",
		Vip = false,
		SyncKey = "VaultEnabled",
		GetState = function() return FeatureState.VaultEnabled == true end,
		Controls = {
			{
				Type = "toggle",
				Label = "Mode Fast (No Anim)",
				Default = true,
				Key = "Survivor / VaultModeFast",
				GetState = function() return (FeatureState.VaultMode or "Fast") == "Fast" end,
			},
			{
				Type = "toggle",
				Label = "Mode Always Vault",
				Default = false,
				Key = "Survivor / VaultModeAlways",
				GetState = function() return FeatureState.VaultMode == "Always" end,
			},
			{
				Type = "toggle",
				Label = "Unlimited Vault",
				Default = false,
				Key = "Survivor / VaultUnlimited",
				GetState = function() return FeatureState.VaultUnlimited == true end,
			},
		},
	})

	local genFreeSec = sectionCard(GUIRefs.LeftColumn, "SKILL CHECK GENERATOR")
	addFeatureRow(genFreeSec, {
		Title = "Auto SkillCheck Generator",
		Subtitle = "Normal • Perfect • Instant • FREE",
		Icon = "wrench",
		Key = "Survivor / GenSkill",
		Vip = false,
		SyncKey = "GenSkill",
		GetState = function() return FeatureState.GenSkill == true end,
		Controls = {
			{
				Type = "toggle",
				Label = "Mode Normal",
				Default = true,
				Key = "Survivor / GenNormal",
				GetState = function() return (FeatureState.GenSkillMode or "Normal") == "Normal" end,
			},
			{
				Type = "toggle",
				Label = "Mode Perfect",
				Default = false,
				Key = "Survivor / GenPerfect",
				GetState = function() return FeatureState.GenSkillMode == "Perfect" end,
			},
			{
				Type = "toggle",
				Label = "Mode Instant",
				Default = false,
				Key = "Survivor / GenInstant",
				GetState = function() return FeatureState.GenSkillMode == "Instant" end,
			},
			{
				Type = "slider",
				Label = "Check Speed",
				Min = 1,
				Max = 3,
				Default = 1,
				Suffix = "x",
				Key = "Survivor / GenSkillSpeed",
				GetState = function() return FeatureState.GenSkillSpeed or 1 end,
			},
			{
				Type = "choice",
				Label = "Suara Skillcheck",
				Default = "DBD",
				Key = "Survivor / GenSoundMode",
				Options = {
					{ Label = "Normal", Value = "Normal" },
					{ Label = "DBD", Value = "DBD" },
				},
				GetState = function() return FeatureState.GenSoundMode == "Normal" and "Normal" or "DBD" end,
			},
		},
	})

	local palletSec = sectionCard(GUIRefs.LeftColumn, "AUTO PALLET")
	addFeatureRow(palletSec, {
		Title = "Auto Pallet",
		Subtitle = "Drop instantly when killer enters pallet area • FREE",
		Icon = "shield",
		Key = "Survivor / AutoPallet",
		Vip = false,
		SyncKey = "AutoPallet",
		GetState = function() return FeatureState.AutoPallet == true end,
		Controls = {
			{
				Type = "slider",
				Label = "Killer Distance",
				Min = 5,
				Max = 60,
				Default = 9,
				Suffix = " studs",
				Key = "Survivor / AutoPalletDistance",
				GetState = function() return FeatureState.AutoPalletDistance or 9 end,
			},
		},
	})

	local trapSec = sectionCard(GUIRefs.RightColumn, "SKILL CHECK TRAPS")
	addFeatureRow(trapSec, {
		Title = "Auto Skill Check Trap",
		Subtitle = "Auto escape bear trap skillchecks • FREE",
		Icon = "wrench",
		Key = "Survivor / TrapSkill",
		Vip = false,
		SyncKey = "TrapSkill",
		GetState = function() return FeatureState.TrapSkill == true end,
		Controls = {
			{
				Type = "toggle",
				Label = "Mode Legit",
				Default = true,
				Key = "Survivor / TrapLegit",
				GetState = function() return (FeatureState.TrapSkillMode or "Legit") == "Legit" end,
			},
			{
				Type = "toggle",
				Label = "Mode Instant",
				Default = false,
				Key = "Survivor / TrapInstant",
				GetState = function() return FeatureState.TrapSkillMode == "Instant" end,
			},
		},
	})

	local vipSec = sectionCard(GUIRefs.RightColumn, "TWIST OF FATE (VIP)")
	addFeatureRow(vipSec, {
		Title = "TOF VIP Omni-Aim",
		Subtitle = "Omni 360° + killer precision",
		Icon = "target",
		Key = "TOF / VipEnable",
		Vip = true,
		SyncKey = "TofVipEnable",
		GetState = function() return isOn(FeatureState.TofVipEnable) and isVipUnlocked() end,
		Controls = {
			{
				Type = "toggle",
				Label = "Camera Lock (Optional)",
				Default = false,
				Key = "TOF / VipCamLock",
				GetState = function() return isOn(FeatureState.TofVipCamLock) end,
			},
			{
				Type = "slider",
				Label = "Max Lock Range",
				Min = 50,
				Max = 2000,
				Default = FeatureState.TofVipRange or 450,
				Suffix = "m",
				Key = "TOF / VipRange",
				GetState = function() return FeatureState.TofVipRange end,
			},
			{
				Type = "slider",
				Label = "Aim FOV",
				Min = 15,
				Max = 180,
				Default = FeatureState.TofVipFov or 180,
				Suffix = "°",
				Key = "TOF / VipFov",
				GetState = function() return FeatureState.TofVipFov end,
			},
			{
				Type = "toggle",
				Label = "Ignore FOV (360° Omni)",
				Default = false,
				Key = "TOF / VipIgnoreFov",
				GetState = function() return isOn(FeatureState.TofVipIgnoreFov) end,
			},
			{
				Type = "slider",
				Label = "Lead Scale",
				Min = 30,
				Max = 300,
				Default = FeatureState.TofVipLeadScale or 100,
				Suffix = "%",
				Key = "TOF / VipLeadScale",
				GetState = function() return FeatureState.TofVipLeadScale end,
			},
			{
				Type = "slider",
				Label = "Line Smooth",
				Min = 0,
				Max = 100,
				Default = FeatureState.TofVipLineSmooth or 70,
				Suffix = "%",
				Key = "TOF / VipLineSmooth",
				GetState = function() return FeatureState.TofVipLineSmooth end,
			},
			{
				Type = "slider",
				Label = "Bullet Speed",
				Min = 200,
				Max = 3000,
				Default = FeatureState.TofVipBulletSpeed or 800,
				Suffix = "",
				Key = "TOF / VipBulletSpeed",
				GetState = function() return FeatureState.TofVipBulletSpeed end,
			},
			{
				Type = "slider",
				Label = "Ping Comp",
				Min = 0,
				Max = 200,
				Default = FeatureState.TofVipPingComp or 60,
				Suffix = "%",
				Key = "TOF / VipPingComp",
				GetState = function() return FeatureState.TofVipPingComp end,
			},
			{
				Type = "toggle",
				Label = "Zig-Zag Dodge",
				Default = false,
				Key = "TOF / VipZigZag",
				GetState = function() return isOn(FeatureState.TofVipZigZag) end,
			},
			{
				Type = "toggle",
				Label = "Show Aim Laser",
				Default = false,
				Key = "TOF / VipShowLaser",
				GetState = function() return isOn(FeatureState.TofVipLaser) end,
			},
			{
				Type = "toggle",
				Label = "Laser Only When Aim",
				Default = false,
				Key = "TOF / VipLaserOnlyAim",
				GetState = function() return isOn(FeatureState.TofVipLaserOnlyAim) end,
			},
			{
				Type = "slider",
				Label = "Laser Length",
				Min = 50,
				Max = 1200,
				Default = FeatureState.TofVipLaserLen or 550,
				Suffix = "m",
				Key = "TOF / VipLaserLen",
				GetState = function() return FeatureState.TofVipLaserLen end,
			},
			{
				Type = "slider",
				Label = "Laser Thickness",
				Min = 5,
				Max = 60,
				Default = FeatureState.TofVipLaserThick or 16,
				Suffix = "",
				Key = "TOF / VipLaserThick",
				GetState = function() return FeatureState.TofVipLaserThick end,
			},
			{
				Type = "toggle",
				Label = "Target Box ESP",
				Default = false,
				Key = "TOF / VipTargetBox",
				GetState = function() return isOn(FeatureState.TofVipTargetBox) end,
			},
			{
				Type = "toggle",
				Label = "HIT! Floating Tag",
				Default = false,
				Key = "TOF / VipHitText",
				GetState = function() return isOn(FeatureState.TofVipHitText) end,
			},
		},
	})


	local invisSecR = HanxBuildInvisCard(GUIRefs.RightColumn)

	-- Baris berpasangan: FREE kiri, VIP kanan. Fitur tanpa pasangan ditaruh di baris terakhir.
	addModuleRow({ apFreeSec }, { apVipSec })
	addModuleRow({ freeSec }, { vipSec })
	addModuleRow({ autoDodgeCrouchSec }, { autoDodgeSpearSec })
	addModuleRow({ antiSlowSec }, { vaultSec })
	addModuleRow({}, { invisSecR }) -- Invis hanya di kolom kanan, di atas FAKE PERKS
	addModuleRow({ noFallSec }, { fakePerkSec })
	addModuleRow({ genFreeSec }, { palletSec })
	addModuleRow({}, { trapSec })
	addModuleRow({ moveSec }, {})
end

-- Navigasi + UI floating + event runtime dibungkus fungsi sendiri agar local register
-- tidak menumpuk di main chunk (Delta membatasi 200 local register).
;(function()
-- ============================================================================
-- -- NAVIGASI HALAMAN --
-- ============================================================================
GUIRefs.Pages = {
	{ Name = "Home",     Subtitle = "Script information, links & redeem key",        Icon = "home",     Color = Color3.fromRGB(150, 142, 190), Build = buildHome },
	{ Name = "Survivor", Subtitle = "Twist of Fate • Skill Check", Icon = "shield",   Color = Color3.fromRGB(116, 152, 178), Build = buildSurvivor },
	{ Name = "Visuals",  Subtitle = "Player, killer & object ESP",                   Icon = "eye",      Color = Color3.fromRGB(104, 144, 172), Build = buildVisuals },
	{ Name = "Killer",   Subtitle = "Combat & killer tracking tools",                Icon = "flame",    Color = Color3.fromRGB(168, 128, 132), Build = buildKiller },
	{ Name = "Misc",     Subtitle = "Server settings, FPS booster & anti AFK",        Icon = "layers",   Color = Color3.fromRGB(160, 148, 122), Build = buildMisc },
	{ Name = "Music",    Subtitle = "Asset ID music player & playlist", Icon = "music", Color = Color3.fromRGB(186, 156, 130), Build = HanxTrendingMusic.BuildMusicPage },
	{ Name = "Config",   Subtitle = "Save presets, multi load & auto load",          Icon = "settings", Color = Color3.fromRGB(118, 160, 142), Build = buildConfig },
}

local NAV_TEXT = Color3.fromRGB(234, 236, 242)

GUIRefs.navButtons = {}
GUIRefs.activePageName = nil

local function playPageTransition(layout)
	if not layout then return end
	local targets = {}
	for _, t in ipairs({ layout.scroll, layout.stage, layout.leftScroll, layout.rightScroll, layout.left, layout.right }) do
		if t and t.Parent then table.insert(targets, t) end
	end
	for _, t in ipairs(targets) do
		local basePos = t.Position
		t.Position = basePos + UDim2.fromOffset(16, 0)
		tween(t, { Position = basePos }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end
	local oldVeil = GUIRefs.Columns:FindFirstChild("HanxPageFade")
	if oldVeil then pcall(function() oldVeil:Destroy() end) end
	local veil = make("Frame", {
		Name = "HanxPageFade",
		BackgroundColor3 = Color3.fromRGB(10, 7, 22),
		BackgroundTransparency = 0.62,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		ZIndex = 40,
	}, GUIRefs.Columns)
	corner(veil, 16)
	tween(veil, { BackgroundTransparency = 1 }, 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.34, function()
		if veil and veil.Parent then pcall(function() veil:Destroy() end) end
	end)
end

local function selectPage(page)
	if not page or GUIRefs.activePageName == page.Name then return end
	GUIRefs.activePageName = page.Name
	GUIRefs.PageTitle.Text = page.Name
	GUIRefs.PageSubTitle.Text = page.Subtitle
	GUIRefs.pageColor = page.Color or Color3.fromRGB(234, 236, 242)
	clearColumns()
	local layout = setupPageLayout(page.Name)
	local ok, err = pcall(page.Build)
	if not ok then
		warn("Page build failed [" .. safeToString(page.Name, "?") .. "]:", safeToString(err, "unknown"))
	end
	finishPageLayout()
	for _, fn in ipairs(PageSyncHooks) do
		pcall(fn)
	end
	tickVipState()
	pcall(playPageTransition, layout)

	for name, entry in pairs(GUIRefs.navButtons) do
		local selected = (name == page.Name)
		tween(entry.button, {
			BackgroundColor3 = WHITE,
			BackgroundTransparency = selected and 0.85 or 1,
		}, 0.2)
		entry.stroke.Color = WHITE
		entry.stroke.Transparency = selected and 0.75 or 0.92
		entry.label.TextColor3 = selected and WHITE or NAV_TEXT
		setIconGlyph(entry.icon, entry.iconName, 15, selected and WHITE or NAV_TEXT)
	end
	GUIRefs.PageSubTitle.TextColor3 = NAV_TEXT
end
GUIRefs.SelectPage = selectPage

local navGap = 10
local navRowHeight = UDim2.new(1, 0, 1 / #GUIRefs.Pages, -((#GUIRefs.Pages - 1) * navGap + navGap) / #GUIRefs.Pages)

-- Dibuat dalam fungsi terpisah supaya local register main chunk tidak bocor lewat loop UI.
local function buildNavButton(page, idx, rowHeight)
	local navBtn = make("TextButton", {
		Name = "Nav_" .. page.Name,
		LayoutOrder = idx,
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = rowHeight,
		Text = "",
	}, GUIRefs.NavScroll)
	corner(navBtn, 12)
	local nStroke = stroke(navBtn, WHITE, 1.15, 0.92)
	local navScale = make("UIScale", { Scale = 1 }, navBtn)

	local icon = addIcon(navBtn, page.Icon, 15, NAV_TEXT, UDim2.new(0, 12, 0.5, 0), Vector2.new(0, 0.5))
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Text = page.Name,
		TextColor3 = NAV_TEXT,
		TextSize = fsz(11.5),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, navBtn)

	GUIRefs.navButtons[page.Name] = {
		button = navBtn,
		stroke = nStroke,
		icon = icon,
		iconName = page.Icon,
		label = label,
		color = NAV_TEXT,
	}

	trackConn(navBtn.MouseEnter:Connect(function()
		if GUIRefs.activePageName ~= page.Name then
			tween(navBtn, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.94 }, 0.16)
		end
	end))
	trackConn(navBtn.MouseLeave:Connect(function()
		if GUIRefs.activePageName ~= page.Name then
			tween(navBtn, { BackgroundColor3 = WHITE, BackgroundTransparency = 1 }, 0.2)
		end
		pcall(function() tween(navScale, { Scale = 1 }, 0.16) end)
	end))
	trackConn(navBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(navScale, { Scale = 0.96 }, 0.06) end)
		end
	end))
	trackConn(navBtn.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() tween(navScale, { Scale = 1 }, 0.16) end)
		end
	end))
	trackConn(navBtn.MouseButton1Click:Connect(function()
		if GUIRefs.playNavClick then GUIRefs.playNavClick() end
		selectPage(page)
	end))
end

for idx, page in ipairs(GUIRefs.Pages) do
	buildNavButton(page, idx, navRowHeight)
end

local function applySearchFilter(rawQuery)
	local q = string.lower(string.match(safeToString(rawQuery, ""), "^%s*(.-)%s*$") or "")
	local firstMatchPage = nil

	for _, page in ipairs(GUIRefs.Pages) do
		local entry = GUIRefs.navButtons[page.Name]
		if entry then
			local match = (q == "") or string.find(string.lower(page.Name), q, 1, true) ~= nil
			entry.button.Visible = match
			if match and not firstMatchPage then
				firstMatchPage = page
			end
		end
	end

	if q ~= "" and firstMatchPage and GUIRefs.activePageName ~= firstMatchPage.Name then
		selectPage(firstMatchPage)
	elseif q == "" and not GUIRefs.activePageName then
		selectPage(GUIRefs.Pages[1])
	end

	local layout = ActiveLayout
	for _, sec in ipairs(GUIRefs.Columns:GetDescendants()) do
		if sec:IsA("Frame") and string.sub(sec.Name, 1, 8) == "Section_" then
			local anyItemVisible = false
			for _, child in ipairs(sec:GetChildren()) do
				if child:IsA("GuiObject") and child.LayoutOrder > 0 then
					local lbl = child:FindFirstChildWhichIsA("TextLabel", true)
					local itemMatch = (q == "")
						or (lbl and string.find(string.lower(safeToString(lbl.Text, "")), q, 1, true) ~= nil)
						or string.find(string.lower(safeToString(sec.Name, "")), q, 1, true) ~= nil
					child.Visible = itemMatch == true
					if child.Visible then anyItemVisible = true end
				end
			end
			sec.Visible = (q == "") or anyItemVisible
		end
	end
	-- Sembunyikan slot baris yang kedua selnya tidak punya section cocok, supaya tidak ada ruang kosong.
	if layout and layout.mode == "grid" then
		local function cellState(cell)
			local hasSec = false
			local anyVisible = false
			for _, ch in ipairs(cell:GetChildren()) do
				if ch:IsA("Frame") and string.sub(ch.Name, 1, 8) == "Section_" then
					hasSec = true
					if ch.Visible then anyVisible = true end
				end
			end
			return hasSec, anyVisible
		end
		for _, pair in ipairs(layout.pairs) do
			local hl, al = cellState(pair.leftCell)
			local hr, ar = cellState(pair.rightCell)
			pair.leftSlot.Visible = (not hl) or al
			pair.rightSlot.Visible = (not hr) or ar
		end
		scheduleSyncLayout(layout)
	elseif layout and layout.mode == "single" and layout.scroll then
		for _, slot in ipairs(layout.scroll:GetChildren()) do
			if slot:IsA("Frame") and string.sub(slot.Name, 1, 5) == "MRow_" then
				local hasSec = false
				local anyVisible = false
				for _, d in ipairs(slot:GetDescendants()) do
					if d:IsA("Frame") and string.sub(d.Name, 1, 8) == "Section_" then
						hasSec = true
						if d.Visible then anyVisible = true end
					end
				end
				slot.Visible = (not hasSec) or anyVisible
			end
		end
	end
end

trackConn(GUIRefs.SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
	applySearchFilter(GUIRefs.SearchInput.Text)
end))

-- ============================================================================
-- -- FLOATING ICON DRAGGABLE + DRAG WINDOW + MINIMIZE / EXPAND / CLOSE --
-- ============================================================================
GUIRefs.FloatButton = make("TextButton", {
	Name = "HanxHubV4_FloatingIcon",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.fromOffset(18, 86),
	Size = UDim2.fromOffset(118, 48),
	BackgroundColor3 = Theme.Sidebar,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
	Text = "",
	Visible = false,
	ZIndex = 60,
}, GUIRefs.ScreenGui)
corner(GUIRefs.FloatButton, 14)
GUIRefs.floatStroke = stroke(GUIRefs.FloatButton, Theme.Stroke, 1.2, 0.25)
attachStaticRoundedBg(GUIRefs.FloatButton, 0.52, 14)

-- Kiri: logo bulat. Ini area KETUK (buka GUI).
local floatLogoCard = make("Frame", {
	Name = "FloatLogoCard",
	BackgroundColor3 = Color3.fromRGB(15, 14, 28),
	BackgroundTransparency = 0.02,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.fromOffset(36, 36),
	ZIndex = 61,
}, GUIRefs.FloatButton)
corner(floatLogoCard, 11)
stroke(floatLogoCard, Theme.Stroke, 1, 0.45)

GUIRefs.floatLogo = make("ImageLabel", {
	Name = "FloatLogo",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -6, 1, -6),
	BackgroundTransparency = 1,
	Image = HANX_ASSETS.minisize_logo_id,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 62,
}, floatLogoCard)
corner(GUIRefs.floatLogo, 8)

-- Tengah: nama + petunjuk ketuk.
local floatTitle = make("TextLabel", {
	Name = "FloatTitle",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(48, 9),
	Size = UDim2.fromOffset(46, 14),
	Text = "HANX HUB",
	TextColor3 = WHITE,
	TextSize = fsz(9.5),
	Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 62,
}, GUIRefs.FloatButton)

local floatHint = make("TextLabel", {
	Name = "FloatHint",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(48, 24),
	Size = UDim2.fromOffset(46, 12),
	Text = "Tap to open",
	TextColor3 = Theme.Muted,
	TextSize = fsz(7.4),
	Font = Enum.Font.GothamSemibold,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 62,
}, GUIRefs.FloatButton)

-- Kanan: gagang geser (titik-titik). Ini area GESER.
local floatGrip = make("Frame", {
	Name = "FloatGrip",
	BackgroundColor3 = Color3.fromRGB(36, 34, 62),
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Position = UDim2.new(1, -22, 0, 5),
	Size = UDim2.fromOffset(17, 38),
	ZIndex = 61,
}, GUIRefs.FloatButton)
corner(floatGrip, 8)
stroke(floatGrip, Theme.Stroke, 1, 0.5)

for col = 0, 1 do
	for row = 0, 2 do
		local dot = make("Frame", {
			Name = "GripDot",
			BackgroundColor3 = Color3.fromRGB(196, 192, 226),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (col == 0) and -3 or 3, 0.5, (row - 1) * 6),
			Size = UDim2.fromOffset(3, 3),
			ZIndex = 63,
		}, floatGrip)
		corner(dot, 99)
	end
end

GUIRefs.isExpanded = false
GUIRefs.savedPreExpandSize = GUIRefs.Root.Size
GUIRefs.savedPreExpandPos = GUIRefs.Root.Position

local function setMainVisible(visible)
	if unloaded then return end
	if visible then
		lockRootInsideScreen()
		GUIRefs.Root.Visible = true
		GUIRefs.FloatButton.Visible = false
	else
		GUIRefs.Root.Visible = false
		GUIRefs.FloatButton.Visible = true
		lockFloatInsideScreen()
		-- Minimize GUI tidak menghentikan musik. Musik tetap jalan.
	end
end

-- Saat tombol "+" (perbesar) dipakai, ukuran teks ikut membesar.
GUIRefs.expandFontFactor = 1
local function applyFontScaleTo(inst, factor)
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		if not inst:GetAttribute("HanxBaseTextSize") then
			inst:SetAttribute("HanxBaseTextSize", inst.TextSize)
		end
		local base = tonumber(inst:GetAttribute("HanxBaseTextSize")) or inst.TextSize
		local newSize = math.max(1, math.floor(base * factor + 0.5))
		if inst.TextSize ~= newSize then inst.TextSize = newSize end
	elseif inst:IsA("UITextSizeConstraint") then
		if not inst:GetAttribute("HanxBaseMax") then
			inst:SetAttribute("HanxBaseMax", inst.MaxTextSize)
		end
		local base = tonumber(inst:GetAttribute("HanxBaseMax")) or inst.MaxTextSize
		local newMax = math.max(1, math.floor(base * factor + 0.5))
		if inst.MaxTextSize ~= newMax then inst.MaxTextSize = newMax end
	end
end
local function applyExpandedFontScale(factor)
	GUIRefs.expandFontFactor = factor or 1
	if not GUIRefs.Root then return end
	for _, d in ipairs(GUIRefs.Root:GetDescendants()) do
		pcall(applyFontScaleTo, d, GUIRefs.expandFontFactor)
	end
end
if GUIRefs.Root then
	GUIRefs.Root.DescendantAdded:Connect(function(d)
		local f = GUIRefs.expandFontFactor or 1
		if f > 1 then
			task.defer(function()
				if d and d.Parent then pcall(applyFontScaleTo, d, GUIRefs.expandFontFactor or 1) end
			end)
		end
	end)
end

local function toggleExpand()
	if not GUIRefs.Root or not GUIRefs.Root.Parent then return end
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local sc = math.max(GUIRefs.UIScale.Scale or 1, 0.05)

	if not GUIRefs.isExpanded then
		GUIRefs.savedPreExpandSize = GUIRefs.Root.Size
		GUIRefs.savedPreExpandPos = GUIRefs.Root.Position
		GUIRefs.isExpanded = true

		local baseW = math.max(tonumber(GUIRefs.savedPreExpandSize.X.Offset) or GUIRefs.baseWidth, 1)
		local targetW = math.floor(((vp.X - GUIRefs.screenMargin * 2) / sc))
		local targetH = math.floor(((vp.Y - GUIRefs.screenMargin * 2) / sc))
		GUIRefs.Root.Size = UDim2.fromOffset(math.max(420, targetW), math.max(300, targetH))
		GUIRefs.Root.Position = UDim2.fromScale(0.5, 0.5)
		-- Teks ikut membesar sebanding pelebaran panel (dibatasi supaya tetap enak dibaca).
		local fontFactor = safeClamp((tonumber(GUIRefs.Root.Size.X.Offset) or targetW) / baseW, 1.05, 1.35)
		applyExpandedFontScale(fontFactor)
		lockRootInsideScreen()
	else
		GUIRefs.isExpanded = false
		GUIRefs.Root.Size = GUIRefs.savedPreExpandSize
		GUIRefs.Root.Position = GUIRefs.savedPreExpandPos
		applyExpandedFontScale(1)
		lockRootInsideScreen()
	end
end

trackConn(GUIRefs.ExpandBtn.MouseButton1Click:Connect(function()
	toggleExpand()
end))

trackConn(GUIRefs.Minimize.MouseButton1Click:Connect(function()
	setMainVisible(false)
end))

-- Buka / tutup GUI + Free Cursor pakai tombol Shift Kanan (satu tombol).
trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or unloaded then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMainVisible(not (GUIRefs.Root.Visible == true))
		local cb = Callbacks["Misc / CamDBDFreeCursor"]
		if type(cb) == "function" then cb(not (FeatureState.CamDBDFreeCursor == true)) else FeatureState.CamDBDFreeCursor = not (FeatureState.CamDBDFreeCursor == true) end
		pcall(refreshToggleVisuals)
	end
end))

GUIRefs.floatDragging = false
GUIRefs.floatDragStartInput = Vector2.zero
GUIRefs.floatDragStartPos = Vector2.zero
GUIRefs.floatMoved = false

trackConn(GUIRefs.FloatButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		GUIRefs.floatDragging = true
		GUIRefs.floatMoved = false
		GUIRefs.floatDragStartInput = Vector2.new(input.Position.X, input.Position.Y)
		GUIRefs.floatDragStartPos = Vector2.new(GUIRefs.FloatButton.Position.X.Offset, GUIRefs.FloatButton.Position.Y.Offset)
		tween(GUIRefs.FloatButton, { BackgroundColor3 = Theme.Hover }, 0.12)
		tween(GUIRefs.floatStroke, { Color = Color3.fromRGB(150, 140, 220), Transparency = 0.05 }, 0.12)
	end
end))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if not GUIRefs.floatDragging or not GUIRefs.FloatButton.Visible then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = Vector2.new(input.Position.X, input.Position.Y) - GUIRefs.floatDragStartInput
		if delta.Magnitude > 5 then
			GUIRefs.floatMoved = true
		end
		GUIRefs.FloatButton.Position = UDim2.fromOffset(
			math.floor(GUIRefs.floatDragStartPos.X + delta.X + 0.5),
			math.floor(GUIRefs.floatDragStartPos.Y + delta.Y + 0.5)
		)
		lockFloatInsideScreen()
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if GUIRefs.floatDragging then
			GUIRefs.floatDragging = false
			lockFloatInsideScreen()
			tween(GUIRefs.FloatButton, { BackgroundColor3 = Theme.Sidebar }, 0.16)
			tween(GUIRefs.floatStroke, { Color = Theme.Stroke, Transparency = 0.25 }, 0.16)
			if not GUIRefs.floatMoved then
				setMainVisible(true)
			end
		end
	end
end))

GUIRefs.winDragging = false
GUIRefs.winDragStartInput = Vector2.zero
GUIRefs.winDragStartOffset = Vector2.zero

local function beginWinDrag(input)
	if GUIRefs.isExpanded or not GUIRefs.Root.Visible then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		GUIRefs.winDragging = true
		GUIRefs.winDragStartInput = Vector2.new(input.Position.X, input.Position.Y)
		GUIRefs.winDragStartOffset = Vector2.new(GUIRefs.Root.Position.X.Offset, GUIRefs.Root.Position.Y.Offset)
	end
end

trackConn(GUIRefs.DragHeaderStrip.InputBegan:Connect(beginWinDrag))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if not GUIRefs.winDragging or GUIRefs.isExpanded or not GUIRefs.Root.Visible then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local sc = math.max(GUIRefs.UIScale.Scale or 1, 0.05)
		local delta = (Vector2.new(input.Position.X, input.Position.Y) - GUIRefs.winDragStartInput) / sc
		GUIRefs.Root.Position = UDim2.new(
			0.5, math.floor(GUIRefs.winDragStartOffset.X + delta.X + 0.5),
			0.5, math.floor(GUIRefs.winDragStartOffset.Y + delta.Y + 0.5)
		)
		lockRootInsideScreen()
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if GUIRefs.winDragging then
			GUIRefs.winDragging = false
			lockRootInsideScreen()
		end
	end
end))

-- ============================================================================
-- -- KONFIRMASI CLOSE --
-- ============================================================================
GUIRefs.ConfirmBackdrop = make("Frame", {
	Name = "CloseConfirmBackdrop",
	Size = UDim2.fromScale(1, 1),
	Position = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(4, 2, 10),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
}, GUIRefs.Root)
corner(GUIRefs.ConfirmBackdrop, GUIRefs.panelRadius)

GUIRefs.ConfirmBox = make("Frame", {
	Name = "CloseConfirmBox",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(310, 148),
	BackgroundColor3 = Theme.Sidebar,
	BackgroundTransparency = 0.14,
	BorderSizePixel = 0,
	ZIndex = 41,
}, GUIRefs.ConfirmBackdrop)
corner(GUIRefs.ConfirmBox, 18)
stroke(GUIRefs.ConfirmBox, WHITE, 1.25, 0.25)
attachStaticRoundedBg(GUIRefs.ConfirmBox, 0.58, 18)

addIcon(GUIRefs.ConfirmBox, "alert-triangle", 18, WHITE, UDim2.fromOffset(16, 16))

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(42, 14),
	Size = UDim2.new(1, -56, 0, 22),
	Text = "Close HANX HUB?",
	TextColor3 = WHITE,
	TextSize = fsz(13.5),
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 42,
}, GUIRefs.ConfirmBox)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(16, 42),
	Size = UDim2.new(1, -32, 0, 38),
	Text = "All active features and GUI will be unloaded.",
	TextColor3 = Theme.Muted,
	TextSize = fsz(10.5),
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	ZIndex = 42,
}, GUIRefs.ConfirmBox)

GUIRefs.YesCloseBtn = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Accent,
	Position = UDim2.fromOffset(16, 94),
	Size = UDim2.new(0.5, -22, 0, 34),
	Text = "Yes, Close",
	TextColor3 = WHITE,
	TextSize = fsz(11),
	Font = Enum.Font.GothamBold,
	ZIndex = 42,
}, GUIRefs.ConfirmBox)
corner(GUIRefs.YesCloseBtn, 10)
stroke(GUIRefs.YesCloseBtn, WHITE, 1, 0.3)

GUIRefs.NoKeepBtn = make("TextButton", {
	AutoButtonColor = false,
	BackgroundColor3 = Theme.Control,
	Position = UDim2.new(0.5, 6, 0, 94),
	Size = UDim2.new(0.5, -22, 0, 34),
	Text = "No, Keep",
	TextColor3 = WHITE,
	TextSize = fsz(11),
	Font = Enum.Font.GothamBold,
	ZIndex = 42,
}, GUIRefs.ConfirmBox)
corner(GUIRefs.NoKeepBtn, 10)
stroke(GUIRefs.NoKeepBtn, Theme.Stroke, 1, 0.35)

trackConn(GUIRefs.Close.MouseButton1Click:Connect(function()
	if unloaded then return end
	GUIRefs.ConfirmBackdrop.Visible = true
end))

trackConn(GUIRefs.NoKeepBtn.MouseButton1Click:Connect(function()
	GUIRefs.ConfirmBackdrop.Visible = false
end))

trackConn(GUIRefs.YesCloseBtn.MouseButton1Click:Connect(function()
	if unloaded then return end
	unloaded = true
	pcall(function()
		if SharedEnv.HanxGenSkillStop then SharedEnv.HanxGenSkillStop() end
			if SharedEnv.HanxAutoPalletStop then SharedEnv.HanxAutoPalletStop() end
		if SharedEnv.HanxTrap and SharedEnv.HanxTrap.Stop then SharedEnv.HanxTrap.Stop() end
	end)
	GUIRefs.winDragging = false
	GUIRefs.floatDragging = false
	GUIRefs.ConfirmBackdrop.Visible = false
	clearAllEsp()
	if TrackerBillboard then pcall(function() TrackerBillboard:Destroy() end) end
	for _, fn in ipairs(TOFCleanupHooks) do pcall(fn) end
	for _, conn in ipairs(_VisualConnections) do pcall(function() conn:Disconnect() end) end
	table.clear(_VisualConnections)
	clearPlayerESP()
	clearGeneratorESP()
	clearAllBearTrapESP()
	for obj in pairs(HanxFullVisuals.ESPObjects) do removeESP(obj) end
	for model in pairs(HanxFullVisuals.WindowObjects) do removeWindowESP(model) end
	for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
	table.clear(Connections)
	if GUIRefs.ScreenGui then pcall(function() GUIRefs.ScreenGui:Destroy() end) end
end))

-- Ikon diunduh setelah GUI tampil, jadi layar tidak menunggu unduhan.
task.spawn(function()
	-- Pastikan GUI tetap tampil walau ada bagian inisialisasi yang error.
	-- GUI dibuka lewat alur loading di bawah, splash ditutup di sana.
	task.wait(3) -- beri napas dulu: game selesai load sebelum unduh ikon
	loadLucideLibrary()
	refreshAllIcons()
end)

-- ============================================================================
-- -- INISIALISASI & LOOP REALTIME --
-- ============================================================================
lockRootInsideScreen()
lockFloatInsideScreen()
selectPage(GUIRefs.Pages[1])
-- GUI hub tetap tersembunyi selama loading screen jalan, lalu splash fade out dan GUI muncul.
if GUIRefs.ScreenGui then GUIRefs.ScreenGui.Enabled = false end
task.spawn(function()
	task.wait(2.0)
	if unloaded then
		if HanxSplashCloseApi then pcall(HanxSplashCloseApi) end
		return
	end
	if GUIRefs.ScreenGui then GUIRefs.ScreenGui.Enabled = true end
	if HanxSplashCloseApi then pcall(HanxSplashCloseApi) end
end)

local autoLoadSlot
GUIRefs.autoLoadOn, autoLoadSlot = ConfigManager.ReadAutoLoadState()
if GUIRefs.autoLoadOn then
	-- Ditunda 2 detik supaya semua fitur tersimpan tidak dinyalakan bersamaan dengan load game.
	task.delay(2, function()
		if unloaded then return end
		local ok, msg = ConfigManager.LoadSlot(autoLoadSlot)
		if ok then
			State.StatusMsg = safeToString(msg, State.StatusMsg)
			task.defer(function()
				local t = SharedEnv.HanxLangTranslate
				if t and GUIRefs and GUIRefs.StatusToastLabel then
					pcall(function() GUIRefs.StatusToastLabel.Text = t(State.StatusMsg) end)
				end
			end)
		end
	end)
end

-- Auto Play: musik otomatis nyala saat hub dibuka (kalau toggle Auto Play aktif).
task.delay(2.5, function()
	if unloaded then return end
	if FeatureState.MusicAutoPlay == true and not FeatureState.MusicEnabled then
		invokeCallback("Misc / Music", true)
	end
end)

task.spawn(function()
	task.wait(2) -- GUI tampil dulu, baru cek VIP ke server
	if unloaded then return end
	runAutoActivate()
end)
tickVipState()

-- ===== [WELCOME TOAST] Notifikasi modern saat hub dibuka (tidak menutup layar) =====
local function showWelcomeToast(isVip)
	if unloaded then return end
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local host = GUIParent or pg
	for _, c in ipairs({ host, pg }) do
		local old = c:FindFirstChild("HanxWelcomeToast")
		if old then pcall(function() old:Destroy() end) end
	end

	local TweenService = game:GetService("TweenService")
	local cam = workspace.CurrentCamera
	local vps = cam and cam.ViewportSize or Vector2.new(360, 640)
	local toastW = math.clamp(math.floor(vps.X * 0.92), 270, 380)
	local toastH = 66

	local accent1 = isVip and Color3.fromRGB(95, 240, 190) or Color3.fromRGB(255, 195, 95)
	local accent2 = isVip and Color3.fromRGB(95, 165, 255) or Color3.fromRGB(255, 135, 95)

	local sg = Instance.new("ScreenGui")
	sg.Name = "HanxWelcomeToast"
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 9999
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = host

	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(toastW, toastH)
	holder.Position = UDim2.new(0.5, 0, 0, -toastH - 14)
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = sg

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(16, 19, 29)
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.ClipsDescendants = true
	card.Parent = holder
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 18); cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Color = accent1
	cs.Thickness = 1.4
	cs.Transparency = 0.2
	cs.Parent = card
	local csg = Instance.new("UIGradient")
	csg.Rotation = 25
	csg.Color = ColorSequence.new(accent1, accent2)
	csg.Parent = cs

	local glow = Instance.new("Frame")
	glow.Size = UDim2.new(0, 5, 1, -22)
	glow.Position = UDim2.new(0, 10, 0, 11)
	glow.BorderSizePixel = 0
	glow.BackgroundColor3 = accent1
	glow.Parent = card
	local gr = Instance.new("UICorner"); gr.CornerRadius = UDim.new(1, 0); gr.Parent = glow
	local gg2 = Instance.new("UIGradient")
	gg2.Rotation = 90
	gg2.Color = ColorSequence.new(accent1, accent2)
	gg2.Parent = glow

	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(42, 42)
	badge.Position = UDim2.new(0, 26, 0.5, -21)
	badge.BackgroundColor3 = Color3.fromRGB(24, 28, 44)
	badge.BorderSizePixel = 0
	badge.Parent = card
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 13); bc.Parent = badge
	local bgd = Instance.new("UIGradient")
	bgd.Rotation = 45
	bgd.Color = isVip and ColorSequence.new(Color3.fromRGB(28, 62, 62), Color3.fromRGB(36, 46, 86))
		or ColorSequence.new(Color3.fromRGB(64, 48, 30), Color3.fromRGB(70, 36, 34))
	bgd.Parent = badge
	local bs = Instance.new("UIStroke")
	bs.Color = accent1
	bs.Thickness = 1
	bs.Transparency = 0.55
	bs.Parent = badge

	local badgeTxt = Instance.new("ImageLabel")
	badgeTxt.Size = UDim2.fromScale(1, 1)
	badgeTxt.BackgroundTransparency = 1
	badgeTxt.Image = HANX_ASSETS.logo_id
	badgeTxt.ImageColor3 = Color3.fromRGB(255, 255, 255)
	badgeTxt.ScaleType = Enum.ScaleType.Fit
	badgeTxt.Parent = badge
	local bpad2 = Instance.new("UIPadding")
	bpad2.PaddingTop = UDim.new(0, 7); bpad2.PaddingBottom = UDim.new(0, 7)
	bpad2.PaddingLeft = UDim.new(0, 7); bpad2.PaddingRight = UDim.new(0, 7)
	bpad2.Parent = badge

	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(78, 11)
	title.Size = UDim2.new(1, -170, 0, 22)
	title.BackgroundTransparency = 1
	title.Text = isVip and "Welcome back, VIP!" or "Get VIP Access"
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 15
	title.TextColor3 = Color3.fromRGB(244, 248, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = card

	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.fromOffset(78, 35)
	sub.Size = UDim2.new(1, -170, 0, 20)
	sub.BackgroundTransparency = 1
	sub.Text = isVip
		and ("Hi " .. LocalPlayer.DisplayName .. " • all VIP features are active")
		or "Key not active yet • get it on the official site"
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 11
	sub.TextColor3 = Color3.fromRGB(155, 168, 195)
	sub.TextWrapped = true
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Parent = card

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(78, 34)
	btn.Position = UDim2.new(1, -92, 0.5, -17)
	btn.BackgroundColor3 = accent1
	btn.BorderSizePixel = 0
	btn.Text = isVip and "OK" or "Copy Link"
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = isVip and Color3.fromRGB(8, 24, 20) or Color3.fromRGB(30, 18, 6)
	btn.Parent = card
	local btnc = Instance.new("UICorner"); btnc.CornerRadius = UDim.new(1, 0); btnc.Parent = btn

	local dismissed = false
	local shimmer = Instance.new("Frame")
	shimmer.Size = UDim2.new(0, 64, 0, 2)
	shimmer.Position = UDim2.new(0, -80, 0, 0)
	shimmer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	shimmer.BackgroundTransparency = 0.35
	shimmer.BorderSizePixel = 0
	shimmer.Parent = card
	task.spawn(function()
		while not dismissed and card and card.Parent do
			shimmer.Position = UDim2.new(0, -80, 0, 0)
			local tw = TweenService:Create(shimmer, TweenInfo.new(1.2, Enum.EasingStyle.Linear), { Position = UDim2.new(1, 20, 0, 0) })
			tw:Play()
			tw.Completed:Wait()
			task.wait(0.45)
		end
	end)

	local function dismiss()
		if dismissed then return end
		dismissed = true
		pcall(function()
			TweenService:Create(holder, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0.5, 0, 0, -toastH - 18),
			}):Play()
		end)
		task.delay(0.3, function()
			if sg and sg.Parent then pcall(function() sg:Destroy() end) end
		end)
	end

	btn.MouseButton1Click:Connect(function()
		if not isVip then
			pcall(function()
				if setclipboard then setclipboard(HANX_ENDPOINTS.website) end
			end)
			btn.Text = "Copied"
			task.delay(1.2, dismiss)
		else
			dismiss()
		end
	end)

	-- Animasi masuk real-time: slide + fade dengan easing lembut, teks menyusul.
	card.BackgroundTransparency = 1
	cs.Transparency = 1
	title.TextTransparency = 1
	sub.TextTransparency = 1
	badgeTxt.ImageTransparency = 1
	btn.TextTransparency = 1
	glow.BackgroundTransparency = 1
	badge.BackgroundTransparency = 1
	holder.Position = UDim2.new(0.5, 0, 0, -toastH - 10)
	pcall(function()
		TweenService:Create(holder, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, 14),
		}):Play()
		TweenService:Create(card, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.04 }):Play()
		TweenService:Create(cs, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.2 }):Play()
		TweenService:Create(glow, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
		TweenService:Create(badge, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
	end)
	task.delay(0.06, function()
		if dismissed then return end
		pcall(function()
			TweenService:Create(badgeTxt, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 }):Play()
		end)
	end)
	task.delay(0.1, function()
		if dismissed then return end
		pcall(function()
			TweenService:Create(title, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end)
	end)
	task.delay(0.16, function()
		if dismissed then return end
		pcall(function()
			TweenService:Create(sub, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end)
	end)
	task.delay(0.22, function()
		if dismissed then return end
		pcall(function()
			TweenService:Create(btn, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end)
	end)
	-- Denyut halus pada garis tepi dan garis aksen.
	task.spawn(function()
		while not dismissed and card and card.Parent do
			pcall(function()
				TweenService:Create(cs, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Transparency = 0.5 }):Play()
				TweenService:Create(glow, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0.3 }):Play()
			end)
			task.wait(1.2)
			if dismissed then break end
			pcall(function()
				TweenService:Create(cs, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Transparency = 0.2 }):Play()
				TweenService:Create(glow, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 0 }):Play()
			end)
			task.wait(1.2)
		end
	end)
	task.delay(isVip and 6 or 9, dismiss)
end

-- Tunggu loading screen selesai + cek VIP (auto-activate), lalu tampilkan notifikasi.
task.delay(2.6, function()
	if unloaded then return end
	if State.IsVip == true then
		showWelcomeToast(true)
	else
		task.delay(2.0, function()
			if unloaded then return end
			showWelcomeToast(State.IsVip == true)
		end)
	end
end)

GUIRefs.lastStatsUpdate = 0
GUIRefs.frameCount = 0
GUIRefs.fpsAccumulator = 0
GUIRefs.currentFps = 60

trackConn(RunService.RenderStepped:Connect(function(dt)
	if unloaded or not isTokenValid() then return end
	GUIRefs.frameCount += 1
	GUIRefs.fpsAccumulator += dt
	if GUIRefs.fpsAccumulator >= 0.5 then
		GUIRefs.currentFps = math.clamp(math.floor((GUIRefs.frameCount / GUIRefs.fpsAccumulator) + 0.5), 1, 999)
		GUIRefs.frameCount = 0
		GUIRefs.fpsAccumulator = 0
		-- [SLOW MODE OTOMATIS] HP berat / script terobfuscate (LuaProtect, dll):
		-- FPS di bawah 30 -> semua loop scan diperlambat supaya FPS naik lagi ke 30+.
		if GUIRefs.currentFps > 0 and GUIRefs.currentFps < 30 then
			FeatureState.SlowMode = true
		elseif GUIRefs.currentFps >= 36 then
			FeatureState.SlowMode = false
		end
	end

	local now = os.clock()
	local uiVisible = (GUIRefs.ScreenGui == nil or GUIRefs.ScreenGui.Enabled)
	-- Efek dekoratif hanya jalan saat panel terlihat dan dibatasi 30 fps (hemat saat fitur banyak nyala).
	if uiVisible and (now - (GUIRefs.lastDecorUpdate or 0)) >= 0.033 then
		GUIRefs.lastDecorUpdate = now
		if GUIRefs.ProfileGlowGrads then
			local hue = 0.72 + (0.03 * math.sin(now * 0.7))
			local ringCol = Color3.fromHSV(hue % 1, 0.3, 0.86)
			if GUIRefs.ProfileStroke then GUIRefs.ProfileStroke.Color = ringCol end
			if GUIRefs.ProfileGlowUpdate then GUIRefs.ProfileGlowUpdate(now, ringCol) end
		end
		local shine = math.sin(now * 1.9) * 0.55
		if GUIRefs.TitleGradient then GUIRefs.TitleGradient.Offset = Vector2.new(shine, 0) end
		if GUIRefs.HeroTitleGradient then GUIRefs.HeroTitleGradient.Offset = Vector2.new(shine, 0) end
	end
	if now - GUIRefs.lastStatsUpdate >= (FeatureState.SlowMode and 1.3 or 0.45) then
		GUIRefs.lastStatsUpdate = now
		GUIRefs.FpsLabel.Text = "FPS: " .. tostring(GUIRefs.currentFps)

		local pingMs = 0
		pcall(function()
			local statsNet = Stats and Stats.Network
			local serverItem = statsNet and statsNet.ServerStatsItem
			local netItem = serverItem and serverItem["Data Ping"]
			if netItem and type(netItem.GetValue) == "function" then
				local rawPing = netItem:GetValue()
				local roundedPing = math.floor(rawPing + 0.5)
				pingMs = math.max(0, roundedPing)
			end
		end)
		local pingText = tostring(pingMs)
		GUIRefs.PingLabel.Text = "PING: " .. pingText .. "ms"

		local lastHiddenVipTick = GUIRefs.lastHiddenVipTick or 0
		local vipTickDue = (now - lastHiddenVipTick) >= 2
		if uiVisible or vipTickDue then
			GUIRefs.lastHiddenVipTick = now
			tickVipState()
		end
	end
end))
end)()

;(function()
	-- garland lampu natal di atas panel. visual doang.
	local root = GUIRefs and GUIRefs.Root
	if not root then return end
	local layer = make("Frame", {
		Name = "XmasLayer",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = false,
		ClipsDescendants = true,
		ZIndex = 50,
	}, root)
	local bulbColors = { Color3.fromRGB(205, 55, 65), Color3.fromRGB(55, 165, 95), Color3.fromRGB(240, 190, 80) }
	for i = 1, 14 do
		local bulb = make("Frame", {
			Name = "Bulb",
			BackgroundColor3 = bulbColors[((i - 1) % #bulbColors) + 1],
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(7, 7),
			Position = UDim2.new(i / 15, -3, 0, 3),
			Active = false,
			ZIndex = 51,
		}, layer)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, bulb)
	end
end)()

;(function()
	-- salju kecil rapi jatuh dari titik yang dipencet. satu Heartbeat, tanpa Tween, tanpa instance baru tiap tap.
	local screen = GUIRefs and GUIRefs.ScreenGui
	local panel = GUIRefs and GUIRefs.Root
	if not screen or not panel then return end
	local UIS = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")

	local layer = make("Frame", {
		Name = "PressSnowLayer",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = false,
		ZIndex = 200,
	}, screen)

	local POOL_SIZE = 30
	local PER_TAP = 4
	local pool = {}
	for i = 1, POOL_SIZE do
		local f = make("Frame", {
			Name = "Flake",
			BackgroundColor3 = Color3.fromRGB(245, 250, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(4, 4),
			Visible = false,
			Active = false,
			ZIndex = 200,
		}, layer)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		pool[i] = f
	end
	local nextIdx = 1
	local live = {}
	local clock = 0
	local stepConn = nil
	local step

	local function insidePanel(x, y)
		if not panel.Parent or not panel.Visible or not screen.Enabled then return false end
		local p, s = panel.AbsolutePosition, panel.AbsoluteSize
		return x >= p.X and x <= p.X + s.X and y >= p.Y and y <= p.Y + s.Y
	end

	local function burstAt(x, y)
		local ox, oy = layer.AbsolutePosition.X, layer.AbsolutePosition.Y
		local bx, by = x - ox, y - oy
		for i = 1, PER_TAP do
			local f = pool[nextIdx]
			nextIdx = nextIdx % POOL_SIZE + 1
			local size = (i % 2 == 0) and 4 or 5
			local spread = (i - 1) * (math.pi * 2 / PER_TAP)
			live[f] = {
				bx = bx + math.cos(spread) * 10 - size / 2,
				by = by + math.sin(spread) * 6 - size / 2,
				drift = math.cos(spread) * 4,
				fall = 38 + i * 3,
				sway = i * 1.3,
				t = 0,
				dur = 0.6,
			}
			f.Size = UDim2.fromOffset(size, size)
			f.BackgroundTransparency = 0.1
			f.Visible = true
		end
		-- heartbeat hanya hidup selama ada partikel, jadi idle tidak makan frame
		if not stepConn then stepConn = RunService.Heartbeat:Connect(step) end
	end

	step = function(dt)
		if next(live) == nil then
			if stepConn then stepConn:Disconnect(); stepConn = nil end
			return
		end
		clock += dt
		for f, p in pairs(live) do
			p.t += dt
			local k = p.t / p.dur
			if k >= 1 then
				f.Visible = false
				live[f] = nil
			else
				local wobble = math.sin(clock * 4 + p.sway) * 2
				f.Position = UDim2.fromOffset(p.bx + p.drift * k + wobble, p.by + p.fall * p.t)
				f.BackgroundTransparency = 0.1 + 0.9 * (k * k)
			end
		end
	end

	UIS.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
		local pos = input.Position
		if not insidePanel(pos.X, pos.Y) then return end
		pcall(burstAt, pos.X, pos.Y)
	end)

	-- bunyi klik hanya untuk tab sidebar. pool suara supaya spam klik tetap kedengeran.
	local SOUND_POOL = 6
	local clicks = {}
	for i = 1, SOUND_POOL do
		local s = Instance.new("Sound")
		s.Name = "HanxNavClick"
		s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		s.Volume = 1
		s.Parent = screen
		clicks[i] = s
	end
	local clickIdx = 1
	GUIRefs.playNavClick = function()
		pcall(function()
			local s = clicks[clickIdx]
			clickIdx = clickIdx % SOUND_POOL + 1
			s:Play()
		end)
	end
end)()

;(function()
	-- salju turun pelan di panel + garland berkedip + pohon emoji nempel di luar panel. visual doang.
	local root = GUIRefs and GUIRefs.Root
	local screen = GUIRefs and GUIRefs.ScreenGui
	if not root or not screen then return end
	local TweenService = game:GetService("TweenService")
	local RunService = game:GetService("RunService")

	local snowLayer = make("Frame", {
		Name = "AmbientSnow",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = false,
		ClipsDescendants = true,
		ZIndex = 48,
	}, root)
	local flakes = {}
	for i = 1, 16 do
		local size = math.random(2, 5)
		local f = make("Frame", {
			Name = "Flake",
			BackgroundColor3 = Color3.fromRGB(245, 250, 255),
			BackgroundTransparency = 0.25 + math.random() * 0.35,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(size, size),
			Active = false,
			ZIndex = 48,
		}, snowLayer)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		flakes[i] = {
			f = f,
			x = math.random(),
			y = math.random(),
			speed = 0.03 + math.random() * 0.04,
			sway = math.random() * 6.28,
			amp = 0.008 + math.random() * 0.012,
		}
	end

	local close = GUIRefs.Close
	if not close then return end
	root.ClipsDescendants = false
	local anc = close.Parent
	while anc and anc ~= screen do
		if anc:IsA("GuiObject") then anc.ClipsDescendants = false end
		anc = anc.Parent
	end
	local tree = make("TextLabel", {
		Name = "XmasTreeOuter",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -2),
		Size = UDim2.fromOffset(36, 36),
		Text = "🎄",
		TextSize = 30,
		Font = Enum.Font.Gotham,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Active = false,
		ZIndex = 60,
	}, close)
	pcall(function()
		TweenService:Create(tree, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			Rotation = 6,
		}):Play()
	end)

	task.spawn(function()
		local last = os.clock()
		while root.Parent do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			if root.Visible then
				for _, fl in ipairs(flakes) do
					fl.y = fl.y + fl.speed * dt
					if fl.y > 1 then
						fl.y = -0.02
						fl.x = math.random()
					end
					fl.f.Position = UDim2.new(fl.x + math.sin(now * 0.8 + fl.sway) * fl.amp, 0, fl.y, 0)
				end
				local garland = root:FindFirstChild("XmasLayer")
				if garland then
					for i, bulb in ipairs(garland:GetChildren()) do
						bulb.BackgroundTransparency = 0.1 + 0.5 * (0.5 + 0.5 * math.sin(now * 2.5 + i * 0.9))
					end
				end
			end
			task.wait(1 / 15)
		end
		if tree.Parent then pcall(function() tree:Destroy() end) end
	end)
end)()
