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

local function purgeOldGui()
	local targets = { PlayerGui, CoreGui }
	if GUIParent and not table.find(targets, GUIParent) then
		table.insert(targets, GUIParent)
	end
	for _, container in ipairs(targets) do
		pcall(function()
			for _, obj in ipairs(container:GetChildren()) do
				if obj.Name == "HANX_HUB_V4_MAIN"
					or obj.Name == "HANX_HUB_GUI"
					or obj.Name == "HanxRedeemToast"
					or obj.Name == "HanxHubV4_TOFSilentFOV"
					or obj.Name == "HanxHubV4_TOFTargetOverlay"
					or obj.Name == "HanxHub_FreeFovCircle"
					or obj.Name == "HanxHub_TofTargetBox"
					or obj.Name == "HanxHub_TofHitTag" then
					pcall(function() obj:Destroy() end)
				end
			end
		end)
	end
end
purgeOldGui()

-- [SPLASH] Notifikasi loading modern (bukan layar penuh), hilang sendiri saat menu siap.
local HanxSplashGui
pcall(function()
	if not GUIParent then return end
	local sg = Instance.new("ScreenGui")
	sg.Name = "HanxHubSplash"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 999
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 22)
	card.Size = UDim2.fromOffset(300, 62)
	card.BackgroundColor3 = Color3.fromRGB(11, 7, 22)
	card.BackgroundTransparency = 0.08
	card.BorderSizePixel = 0
	card.Parent = sg
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 16); cc.Parent = card
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(112, 102, 176); st.Thickness = 1; st.Transparency = 0.55; st.Parent = card
	local bar = Instance.new("Frame")
	bar.Name = "Accent"
	bar.Position = UDim2.new(0, 14, 0, 14)
	bar.Size = UDim2.fromOffset(4, 34)
	bar.BackgroundColor3 = Color3.fromRGB(132, 120, 196)
	bar.BorderSizePixel = 0
	bar.Parent = card
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = bar
	local grad = Instance.new("UIGradient"); grad.Rotation = 90; grad.Color = ColorSequence.new(Color3.fromRGB(150, 138, 206), Color3.fromRGB(196, 178, 132)); grad.Parent = bar
	local lb = Instance.new("TextLabel")
	lb.Position = UDim2.new(0, 30, 0, 11)
	lb.Size = UDim2.new(1, -44, 0, 20)
	lb.BackgroundTransparency = 1
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 15
	lb.TextXAlignment = Enum.TextXAlignment.Left
	lb.TextColor3 = Color3.fromRGB(245, 240, 255)
	lb.Text = "HANX HUB"
	lb.Parent = card
	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.new(0, 30, 0, 31)
	sub.Size = UDim2.new(1, -44, 0, 16)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 12
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(168, 152, 208)
	sub.Text = "Loading..."
	sub.Parent = card
	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 30, 1, -8)
	track.Size = UDim2.new(1, -44, 0, 2)
	track.BackgroundColor3 = Color3.fromRGB(40, 28, 70)
	track.BorderSizePixel = 0
	track.Parent = card
	local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(132, 120, 186)
	fill.BorderSizePixel = 0
	fill.Parent = track
	local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill
	local fg = Instance.new("UIGradient"); fg.Color = ColorSequence.new(Color3.fromRGB(132, 120, 196), Color3.fromRGB(196, 178, 132)); fg.Parent = fill
	sg.Parent = GUIParent
	HanxSplashGui = sg
	task.spawn(function()
		local dots = 0
		while sg.Parent do
			dots = (dots % 3) + 1
			sub.Text = "Loading" .. string.rep(".", dots)
			TweenService:Create(fill, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
			task.wait(1.2)
			if not sg.Parent then break end
			fill.Size = UDim2.fromScale(0, 1)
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
	AntiAFK            = false,
	BoostFPS           = false,
	PingBooster        = false,
	Fullbright         = false,
	CamDBD             = false,
	CamDBDSide         = 1,
	CamDBDSideOffset   = 2.6,
	CamDBDHeight       = 1.2,
	CamDBDZoom         = 9,
	CamDBDFov          = 75,
	CamDBDLean         = 0.35,
	CamDBDDelay        = 20,
	CamDBDFreeCursor   = false,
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
	GenSkillMode       = "Legit",
	GenSkillSpeed      = 1,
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
	AutoParryFreeEnable = false,
	AutoParryFreeRange  = 5,
	AutoParryFreeTiming = 150,
	AutoParryVipEnable  = false,
	AutoParryVipRange   = 5,
	AutoParryVipTiming  = 150,
	AutoParryVipHitbox  = false,
	AutoParryVipPing    = 0,
	AutoParryV2FreeEnable  = false,
	AutoParryV2FreeRange   = 8,
	AutoParryV2FreeDelay   = 0,
	AutoParryV2FreeRing    = true,
	AutoParryV2FreePing    = true,
	AutoParryV2FreeDagger  = true,
	AutoParryV2FreeBehind  = true,
	AutoParryV2FreeLine    = false,
	AutoParryV2FreeSensor  = false,
	AutoParryV2FreeTraceLen = 50,
	AutoParryV2VipEnable    = false,
	AutoParryV2VipRange     = 6,
	AutoParryV2VipDelay     = 0,
	AutoParryV2VipRing      = true,
	AutoParryV2VipPing      = true,
	AutoParryV2VipLine      = false,
	AutoParryV2VipSensor    = false,
	AutoParryV2VipTraceLen  = 50,
	NoFallDamage            = false,
	AntiSlowVault           = false,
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
	["mouse-pointer"] = "➤",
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
			SkipLoading = FeatureState.SkipLoading == true,
			TrapSkill = FeatureState.TrapSkill == true,
			TrapSkillMode = (FeatureState.TrapSkillMode == "Instant") and "Instant" or "Legit",
			GenSkill = FeatureState.GenSkill == true,
			GenSkillMode = (FeatureState.GenSkillMode == "Instant") and "Instant" or "Legit",
			GenSkillSpeed = safeClamp(math.floor((tonumber(FeatureState.GenSkillSpeed) or 1) + 0.5), 1, 3),
			AutoPallet = FeatureState.AutoPallet == true,
			AutoPalletDistance = safeClamp(tonumber(FeatureState.AutoPalletDistance) or 9, 5, 60),
			AutoParryFreeEnable = FeatureState.AutoParryFreeEnable == true,
			AutoParryFreeRange = safeClamp(tonumber(FeatureState.AutoParryFreeRange) or 5, 1, 15),
			AutoParryFreeTiming = safeClamp(tonumber(FeatureState.AutoParryFreeTiming) or 150, 0, 400),
			AutoParryVipEnable = FeatureState.AutoParryVipEnable == true,
			AutoParryVipRange = safeClamp(tonumber(FeatureState.AutoParryVipRange) or 5, 1, 30),
			AutoParryVipTiming = safeClamp(tonumber(FeatureState.AutoParryVipTiming) or 150, 0, 400),
			AutoParryVipHitbox = FeatureState.AutoParryVipHitbox == true,
			AutoParryVipPing = safeClamp(tonumber(FeatureState.AutoParryVipPing) or 0, 0, 150),
			AutoParryV2FreeEnable = FeatureState.AutoParryV2FreeEnable == true,
			AutoParryV2FreeRange = safeClamp(tonumber(FeatureState.AutoParryV2FreeRange) or 8, 4, 30),
			AutoParryV2FreeDelay = safeClamp(tonumber(FeatureState.AutoParryV2FreeDelay) or 0, 0, 350),
			AutoParryV2FreeRing = FeatureState.AutoParryV2FreeRing ~= false,
			AutoParryV2FreePing = FeatureState.AutoParryV2FreePing ~= false,
			AutoParryV2FreeDagger = FeatureState.AutoParryV2FreeDagger ~= false,
			AutoParryV2FreeBehind = FeatureState.AutoParryV2FreeBehind ~= false,
			AutoParryV2FreeLine = FeatureState.AutoParryV2FreeLine == true,
			AutoParryV2FreeSensor = FeatureState.AutoParryV2FreeSensor == true,
			AutoParryV2FreeTraceLen = safeClamp(tonumber(FeatureState.AutoParryV2FreeTraceLen) or 50, 10, 100),
			NoFallDamage = FeatureState.NoFallDamage == true,
			AntiSlowVault = FeatureState.AntiSlowVault == true,
			AutoRun = FeatureState.AutoRun == true,
			AutoDodgeCrouch = FeatureState.AutoDodgeCrouch == true,
			AutoDodgeSpear = FeatureState.AutoDodgeSpear == true,
			AutoDodgeCrouchRange = safeClamp(tonumber(FeatureState.AutoDodgeCrouchRange) or 40, 5, 120),
			AutoDodgeCrouchHold = safeClamp(tonumber(FeatureState.AutoDodgeCrouchHold) or 1.2, 0.2, 4),
			AutoDodgeSpearStep = safeClamp(tonumber(FeatureState.AutoDodgeSpearStep) or 8, 3, 20),
			AutoDodgeSpearHold = safeClamp(tonumber(FeatureState.AutoDodgeSpearHold) or 1, 0.3, 3),
			AutoParryV2VipEnable = FeatureState.AutoParryV2VipEnable == true,
			AutoParryV2VipRange = safeClamp(tonumber(FeatureState.AutoParryV2VipRange) or 6, 4, 12),
			AutoParryV2VipDelay = safeClamp(tonumber(FeatureState.AutoParryV2VipDelay) or 0, -200, 350),
			AutoParryV2VipRing = FeatureState.AutoParryV2VipRing ~= false,
			AutoParryV2VipPing = FeatureState.AutoParryV2VipPing ~= false,
			AutoParryV2VipLine = FeatureState.AutoParryV2VipLine == true,
			AutoParryV2VipSensor = FeatureState.AutoParryV2VipSensor == true,
			AutoParryV2VipTraceLen = safeClamp(tonumber(FeatureState.AutoParryV2VipTraceLen) or 50, 10, 100),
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
		if FeatureState.CamDBDV2 then FeatureState.CamDBD = false end
		FeatureState.SkipLoading = (data.SkipLoading == true)
		FeatureState.TrapSkill = (data.TrapSkill == true)
		FeatureState.TrapSkillMode = (data.TrapSkillMode == "Instant") and "Instant" or "Legit"
		-- mode lama (Normal/Perfect) otomatis jadi Legit; engine sekarang TianHub: Legit | Instant
		FeatureState.GenSkillMode = (string.upper(tostring(data.GenSkillMode or "Legit")) == "INSTANT") and "Instant" or "Legit"
		FeatureState.GenSkill = (data.GenSkill == true)
		FeatureState.GenSkillSpeed = safeClamp(math.floor((tonumber(data.GenSkillSpeed) or 1) + 0.5), 1, 3)
		FeatureState.AutoPallet = (data.AutoPallet == true)
		FeatureState.AutoPalletDistance = safeClamp(tonumber(data.AutoPalletDistance) or 9, 5, 60)
		FeatureState.AutoParryFreeEnable = (data.AutoParryFreeEnable == true)
		FeatureState.AutoParryFreeRange = safeClamp(tonumber(data.AutoParryFreeRange) or 5, 1, 15)
		FeatureState.AutoParryFreeTiming = safeClamp(tonumber(data.AutoParryFreeTiming) or 150, 0, 400)
		FeatureState.AutoParryVipEnable = vip and (data.AutoParryVipEnable == true) or false
		FeatureState.AutoParryVipRange = safeClamp(tonumber(data.AutoParryVipRange) or 5, 1, 30)
		FeatureState.AutoParryVipTiming = safeClamp(tonumber(data.AutoParryVipTiming) or 150, 0, 400)
		FeatureState.AutoParryVipHitbox = (data.AutoParryVipHitbox == true)
		FeatureState.AutoParryVipPing = safeClamp(tonumber(data.AutoParryVipPing) or 0, 0, 150)
		FeatureState.AutoParryV2FreeEnable = (data.AutoParryV2FreeEnable == true)
		FeatureState.AutoParryV2FreeRange = safeClamp(tonumber(data.AutoParryV2FreeRange) or 8, 4, 30)
		FeatureState.AutoParryV2FreeDelay = safeClamp(tonumber(data.AutoParryV2FreeDelay) or 0, 0, 350)
		FeatureState.AutoParryV2FreeRing = (data.AutoParryV2FreeRing ~= false)
		FeatureState.AutoParryV2FreePing = (data.AutoParryV2FreePing ~= false)
		FeatureState.AutoParryV2FreeDagger = (data.AutoParryV2FreeDagger ~= false)
		FeatureState.AutoParryV2FreeBehind = (data.AutoParryV2FreeBehind ~= false)
		FeatureState.AutoParryV2FreeLine = (data.AutoParryV2FreeLine == true)
		FeatureState.AutoParryV2FreeSensor = (data.AutoParryV2FreeSensor == true)
		FeatureState.AutoParryV2FreeTraceLen = safeClamp(tonumber(data.AutoParryV2FreeTraceLen) or 50, 10, 100)
		FeatureState.AutoParryV2VipEnable = vip and (data.AutoParryV2VipEnable == true) or false
		FeatureState.AutoParryV2VipRange = safeClamp(tonumber(data.AutoParryV2VipRange) or 6, 4, 12)
		FeatureState.AutoParryV2VipDelay = safeClamp(tonumber(data.AutoParryV2VipDelay) or 0, -200, 350)
		FeatureState.AutoParryV2VipRing = (data.AutoParryV2VipRing ~= false)
		FeatureState.AutoParryV2VipPing = (data.AutoParryV2VipPing ~= false)
		FeatureState.AutoParryV2VipLine = (data.AutoParryV2VipLine == true)
		FeatureState.AutoParryV2VipSensor = (data.AutoParryV2VipSensor == true)
		FeatureState.AutoParryV2VipTraceLen = safeClamp(tonumber(data.AutoParryV2VipTraceLen) or 50, 10, 100)
		FeatureState.NoFallDamage = (data.NoFallDamage == true)
		FeatureState.AntiSlowVault = (data.AntiSlowVault == true)
		FeatureState.AutoRun = (data.AutoRun == true) or (data.AutoRunPC == true) or (data.AutoRunMobile == true)
		FeatureState.AutoDodgeCrouch = (data.AutoDodgeCrouch == true)
		FeatureState.AutoDodgeSpear = (data.AutoDodgeSpear == true)
		FeatureState.AutoDodgeCrouchRange = safeClamp(tonumber(data.AutoDodgeCrouchRange) or 40, 5, 120)
		FeatureState.AutoDodgeCrouchHold = safeClamp(tonumber(data.AutoDodgeCrouchHold) or 1.2, 0.2, 4)
		FeatureState.AutoDodgeSpearStep = safeClamp(tonumber(data.AutoDodgeSpearStep) or 8, 3, 20)
		FeatureState.AutoDodgeSpearHold = safeClamp(tonumber(data.AutoDodgeSpearHold) or 1, 0.3, 3)

		invokeCallback("Visuals / ESP", FeatureState.PlayerESP)
		invokeCallback("Visuals / KillerOutline", FeatureState.KillerOutline)
		invokeCallback("Killer / Tracker", FeatureState.Tracker)
		invokeCallback("Misc / AntiAFK", FeatureState.AntiAFK)
		invokeCallback("Misc / BoostFPS", FeatureState.BoostFPS)
		invokeCallback("Misc / PingBooster", FeatureState.PingBooster)
		invokeCallback("Misc / Fullbright", FeatureState.Fullbright)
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
		invokeCallback("Misc / SkipLoading", FeatureState.SkipLoading)
		if FeatureState.GenSkillMode == "Instant" then
			invokeCallback("Survivor / GenInstant", true)
		else
			invokeCallback("Survivor / GenLegit", true)
		end
		invokeCallback("Survivor / GenSkillSpeed", FeatureState.GenSkillSpeed)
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
		invokeCallback("Survivor / AutoParryFreeRange", FeatureState.AutoParryFreeRange)
		invokeCallback("Survivor / AutoParryFreeTiming", FeatureState.AutoParryFreeTiming)
		invokeCallback("Survivor / AutoParryVipRange", FeatureState.AutoParryVipRange)
		invokeCallback("Survivor / AutoParryVipTiming", FeatureState.AutoParryVipTiming)
		invokeCallback("Survivor / AutoParryVipHitbox", FeatureState.AutoParryVipHitbox)
		invokeCallback("Survivor / AutoParryVipPing", FeatureState.AutoParryVipPing)
		invokeCallback("Survivor / AutoParryVip", vip and FeatureState.AutoParryVipEnable == true)
		invokeCallback("Survivor / AutoParryFree", FeatureState.AutoParryFreeEnable == true)
		invokeCallback("Survivor / AutoParryV2FreeRange", safeClamp(tonumber(FeatureState.AutoParryV2FreeRange) or 8, 4, 30))
		invokeCallback("Survivor / AutoParryV2FreeDelay", FeatureState.AutoParryV2FreeDelay)
		invokeCallback("Survivor / AutoParryV2FreeRing", FeatureState.AutoParryV2FreeRing ~= false)
		invokeCallback("Survivor / AutoParryV2FreePing", FeatureState.AutoParryV2FreePing ~= false)
		invokeCallback("Survivor / AutoParryV2FreeDagger", FeatureState.AutoParryV2FreeDagger ~= false)
		invokeCallback("Survivor / AutoParryV2FreeBehind", FeatureState.AutoParryV2FreeBehind ~= false)
		invokeCallback("Survivor / AutoParryV2FreeLine", FeatureState.AutoParryV2FreeLine == true)
		invokeCallback("Survivor / AutoParryV2FreeSensor", FeatureState.AutoParryV2FreeSensor == true)
		invokeCallback("Survivor / AutoParryV2FreeTraceLen", FeatureState.AutoParryV2FreeTraceLen)
		invokeCallback("Survivor / AutoParryV2VipRange", safeClamp(tonumber(FeatureState.AutoParryV2VipRange) or 6, 4, 12))
		invokeCallback("Survivor / AutoParryV2VipDelay", FeatureState.AutoParryV2VipDelay)
		invokeCallback("Survivor / AutoParryV2VipRing", FeatureState.AutoParryV2VipRing ~= false)
		invokeCallback("Survivor / AutoParryV2VipPing", FeatureState.AutoParryV2VipPing ~= false)
		invokeCallback("Survivor / AutoParryV2VipLine", FeatureState.AutoParryV2VipLine == true)
		invokeCallback("Survivor / AutoParryV2VipSensor", FeatureState.AutoParryV2VipSensor == true)
		invokeCallback("Survivor / AutoParryV2VipTraceLen", FeatureState.AutoParryV2VipTraceLen)
		invokeCallback("Survivor / AutoParryV2Vip", vip and FeatureState.AutoParryV2VipEnable == true)
		invokeCallback("Survivor / NoFallDamage", FeatureState.NoFallDamage == true)
		invokeCallback("Survivor / AntiSlowVault", FeatureState.AntiSlowVault == true)
		invokeCallback("Survivor / AutoRun", FeatureState.AutoRun == true)
		invokeCallback("Survivor / AutoDodgeCrouchRange", FeatureState.AutoDodgeCrouchRange)
		invokeCallback("Survivor / AutoDodgeCrouchHold", FeatureState.AutoDodgeCrouchHold)
		invokeCallback("Survivor / AutoDodgeSpearStep", FeatureState.AutoDodgeSpearStep)
		invokeCallback("Survivor / AutoDodgeSpearHold", FeatureState.AutoDodgeSpearHold)
		invokeCallback("Survivor / AutoDodgeCrouch", FeatureState.AutoDodgeCrouch == true)
		invokeCallback("Survivor / AutoDodgeSpear", FeatureState.AutoDodgeSpear == true)
		invokeCallback("Survivor / AutoParryV2Free", FeatureState.AutoParryV2FreeEnable == true)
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
		
		-- Terapkan setting halaman Visuals (toggle + slider + warna).
		local viz = (type(data.Visuals) == "table") and data.Visuals or nil
		if viz then
			local function toCol(v)
				if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then
					return Color3.new(safeClamp(tonumber(v[1]), 0, 1), safeClamp(tonumber(v[2]), 0, 1), safeClamp(tonumber(v[3]), 0, 1))
				end
				return nil
			end
			invokeCallback("Visuals / PlayerMaxDist", safeClamp(tonumber(viz.PlayerMaxDist) or 500, 50, 1000))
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
			invokeCallback("Visuals / GeneratorESP", viz.GeneratorEsp == true)
			invokeCallback("Visuals / PalletESP", viz.Pallet == true)
			invokeCallback("Visuals / VaultESP", viz.Vault == true)
			invokeCallback("Visuals / SCPESP", viz.SCP == true)
			invokeCallback("Visuals / BearTrapESP", viz.BearTrap == true)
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
	["Player, killer & object ESP"] = "ESP player, killer & objek",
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
	["Anti kick idle • FREE"] = "Anti idle • FREE",
	["Skip camera animation when joining map • VIP"] = "Lewati animasi kamera waktu masuk map • VIP",
	["Copy UserId • FREE"] = "Salin UserId • FREE",
	["Cincin ganda • anti fake • anti miss"] = "Ring ganda • anti fake • anti miss",
	["Save Config"] = "Simpan Config", ["Load Config"] = "Muat Config",
	["Reset Position"] = "Reset Posisi", ["Copy Link"] = "Salin Link", ["Copy User ID"] = "Salin User ID",
	["Redeem VIP Key"] = "Redeem Key VIP", ["Close HANX HUB?"] = "Tutup HANX HUB?",
	["All active features and GUI will be unloaded."] = "Semua fitur aktif & GUI akan ditutup.",
	["No, Keep"] = "Tidak, Tetap", ["Yes, Close"] = "Ya, Tutup",
	["Search features..."] = "Cari fitur...", ["Center GUI on screen"] = "Center GUI on screen",
	["Status & Hooks"] = "Status & Hook", ["Anti AFK"] = "Anti AFK", 
	["Extreme graphics low, FPS up • FREE"] = "Grafis turun ekstrem, FPS naik • FREE",
	["Stabilize ping, less lag spike • FREE"] = "Stabilkan ping, kurangi spike • FREE",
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
	["Auto aim spear throw • only inside FOV circle • anti zigzag"] = "Auto aim spear throw • only inside FOV circle • anti zigzag",
	["Floating target lock • long range any direction • anti zigzag"] = "Floating target lock • long range any direction • anti zigzag",
	["Terkunci"] = "Terkunci", ["Mode: terdekat"] = "Mode: terdekat", ["Mode: otomatis"] = "Mode: otomatis",
	["Belum ada survivor"] = "Belum ada survivor", ["Lepas Kunci"] = "Lepas Kunci",
	["SURVIVOR DI SERVER"] = "SURVIVOR DI SERVER", ["Daftar target gagal dimuat"] = "Daftar target gagal dimuat",
	["Drop"] = "Drop", ["Target Marker"] = "Penanda Target", ["Target Line"] = "Garis Target",
	["Target Box"] = "Kotak Target", ["Zigzag Brutal"] = "Zigzag Brutal", ["FOV Circle"] = "Lingkaran FOV",
	["SHORTCUTS"] = "PINTASAN", ["PREMIUM SUITE"] = "PREMIUM SUITE",
	["Auto Parry (Free)"] = "Auto Parry (Gratis)", ["Auto Parry (VIP)"] = "Auto Parry (VIP)",
	["Auto parry when killer attacks • animation scanner"] = "Auto parry when killer attacks • animation scanner",
	["Longer range • hitbox detect • extra ping offset"] = "Range lebih jauh • deteksi hitbox • offset ping",
	["Parry Range"] = "Jarak Parry", ["Parry Timing"] = "Waktu Parry", ["Hitbox Detect"] = "Deteksi Hitbox",
	["Extra Ping Offset"] = "Offset Ping Tambahan",
	["Auto Parry (Free)"] = "Auto Parry (Gratis)",
	["Show Indicator"] = "Tampilkan Indikator", ["Auto Face"] = "Auto Hadap",
	["Only When Attacking"] = "Hanya Saat Menyerang", ["Range"] = "Distance",
	["Survivor Tracker"] = "Pelacak Survivor",
	["Full: prediction • range • speed • aim height"] = "Full: prediksi • jarak • kecepatan • tinggi bidik",
	["Prediction"] = "Prediksi", ["Pred Multiplier"] = "Pengali Prediksi", ["Speed"] = "Kecepatan",
	["Aim Height Offset"] = "Offset Tinggi Bidik",
	["Deteksi maximal + pulse glow + ring jarak + smooth face"] = "Deteksi maksimal + pulse glow + ring jarak + hadap halus",
	["Show Range Ring"] = "Tampilkan Ring Jarak", ["Face Smooth"] = "Halus Hadap",
	["Pulse Speed"] = "Kecepatan Pulse", ["Fullbright"] = "Terang Penuh",
	["Free Cursor"] = "Kursor Bebas", ["Camera DBD"] = "Kamera DBD",
	["Camera DBD V2"] = "Kamera DBD V2",
	["Auto Dodge Crouch"] = "Auto Dodge Crouch", ["Auto Dodge Spear"] = "Auto Dodge Spear",
	["Auto crouch when killer plays attack animation • FREE"] = "Auto crouch when killer plays attack animation • FREE",
	["Auto side step when Veil spear aims at you • FREE"] = "Auto side step when Veil spear aims at you • FREE",
	["Crouch Range"] = "Jarak Crouch", ["Crouch Hold"] = "Tahan Crouch",
	["Spear Step"] = "Geser Tombak", ["Spear Hold"] = "Tahan Geser",
	["Config Name"] = "Nama Slot Config",
	["Saved Slots (tap one to Load):"] = "Multi Load Slot (ketuk untuk muat):",
	["Active slot: "] = "Slot aktif: ", ["Load active slot on start"] = "Slot auto load",
	["Moonwalk glitch V2 + floating button • FREE"] = "Moonwalk glitch V2 + tombol melayang • FREE",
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
	["Anti Miss Dagger"] = "Anti Miss Dagger",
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
	["Auto aim spear throw • only inside FOV circle • anti zigzag"] = "Lempar tombak auto aim • hanya dalam lingkaran FOV • anti zigzag",
	["Track survivors on the map"] = "Lacak survivor di map", ["Aim to Head"] = "Aim ke Kepala",
	["Floating target lock • long range any direction • anti zigzag"] = "Lock target melayang • jarak jauh bebas arah • anti zigzag",
	["CLICK"] = "KLIK",
	["Remove textures, leaves & colors • objects stay • FREE"] = "Hapus tekstur, daun & warna • objek tetap • FREE",
	["Full bright, no fog & shadows • FREE"] = "Terang penuh, tanpa kabut & bayangan • FREE",
	["Free mouse cursor • Right Shift key • FREE"] = "Kursor mouse bebas • tombol Right Shift • FREE",
	["Distance"] = "Jarak", ["Right Side"] = "Sisi Kanan",
	["Free 360° camera • dist, height, pitch, FOV • FREE"] = "Kamera bebas 360° • jarak, tinggi, pitch, FOV • FREE",
	["Skip Animation"] = "Skip Animasi", ["Skip camera animation when joining map • VIP"] = "Lewati animasi kamera saat masuk map • VIP",
	["Config Name"] = "Nama Config", ["Type a name, then Save or Load it."] = "Tulis nama, lalu Simpan atau Muat.",
	["Saves all features, sliders, colors & modes"] = "Menyimpan semua fitur, slider, warna & mode",
	["Saved Slots (tap one to Load):"] = "Slot Tersimpan (ketuk untuk Muat):",
	["No saved slots yet. Tap Save Config first."] = "Belum ada slot. Tekan Simpan Config dulu.",
	["Load active slot on start"] = "Muat slot aktif saat script mulai",
	["Classic moonwalk (B key) • FREE"] = "Moonwalk klasik (tombol B) • FREE",
	["Target killer in FOV • FREE"] = "Target killer di FOV • FREE",
	["Auto parry when killer attacks • animation scanner"] = "Parry otomatis saat killer menyerang • scanner animasi",
	["PC: hold Shift • Mobile: auto sprint button • FREE"] = "PC: tahan Shift • HP: tombol sprint otomatis • FREE",
	["Auto crouch when killer plays attack animation • FREE"] = "Crouch otomatis saat killer pakai animasi serangan • FREE",
	["Auto side step when Veil spear aims at you • FREE"] = "Geser samping otomatis saat tombak Veil mengarah ke kamu • FREE",
	["Block fall damage (health stays full) • FREE"] = "Tahan damage jatuh (health tidak berkurang) • FREE",
	["Longer range • hitbox detect • extra ping offset"] = "Range lebih jauh • deteksi hitbox • offset ping",
	["Strict anti fake hit • close range • no miss dagger"] = "Anti fake hit ketat • jarak dekat • no miss dagger",
	["Server settings, FPS booster & anti AFK"] = "Setting server, FPS booster & anti AFK",
	["SKILL CHECK TRAPS"] = "SKILL CHECK TRAPS", ["Auto Skill Check Trap"] = "Auto Skill Check Trap",
	["SKILL CHECK GENERATOR"] = "SKILL CHECK GENERATOR", ["Auto SkillCheck Generator"] = "Auto SkillCheck Generator",
	["Legit • Instant (TianHub Premium) • FREE"] = "Legit • Instant (TianHub Premium) • FREE",
	["Mode Legit"] = "Mode Legit", ["Check Speed"] = "Kecepatan Check",
	["AUTO PALLET"] = "AUTO PALLET", ["Auto Pallet"] = "Auto Pallet", ["Killer Distance"] = "Jarak Killer",
	["Drop instan saat killer masuk area pallet • TianHub • FREE"] = "Drop instan saat killer masuk area pallet • TianHub • FREE",
	["Auto escape bear trap skillchecks • FREE"] = "Otomatis lewati skillcheck bear trap • FREE",
	["Low HP Priority"] = "Prioritas HP Rendah", ["DBD style shoulder camera • FREE"] = "Kamera bahu ala DBD • FREE",
	["Side"] = "Samping", ["Height"] = "Tinggi", ["Lean"] = "Miring", ["Camera Delay"] = "Delay Kamera",
	["Move Smooth"] = "Halus Jalan", ["Look Smooth"] = "Halus Lihat", ["Sensitivity"] = "Sensitivitas",
	["Min Pitch"] = "Pitch Bawah", ["Max Pitch"] = "Pitch Atas",
	["Max graphics, textures & shadows • VIP"] = "Grafis, tekstur & bayangan maksimal • VIP",
	["Remove slow vault effect, vault is always fast • FREE"] = "Hapus efek vault lambat, vault selalu cepat • FREE",
	["Omni 360° + killer precision"] = "Omni 360° + presisi killer",
	["Camera Lock (Optional)"] = "Kamera Lock (Opsional)",
	["HD Mode"] = "Mode HD", ["Auto Load Config"] = "Auto Load Config",
	["Aim FOV"] = "FOV Bidik", ["Zig-Zag Dodge"] = "Hindar Zig-Zag", ["Auto Run"] = "Lari Otomatis",
	["Anti Slow Vault"] = "Anti Vault Lambat", ["No Fall Damage"] = "Tanpa Damage Jatuh",
	["Attack-only + anti fake hit + anti miss + Killer FOV"] = "Hanya saat serang + anti fake hit + anti miss + FOV Killer",
	["Parry Delay"] = "Delay Parry", ["Range Circle"] = "Lingkaran Jarak", ["Behind Survivor"] = "Di Belakang Survivor",
	["Killer FOV Trace Line"] = "Garis Trace FOV Killer", ["Killer Threat Scope"] = "Lingkup Ancaman Killer",
	["Trace Length"] = "Panjang Trace", ["Fast Vault"] = "Vault Cepat",
	["Fast • Always • Unlimited"] = "Cepat • Selalu • Tanpa Batas",
	["Mode Always Vault"] = "Mode Selalu Vault", ["Unlimited Vault"] = "Vault Tanpa Batas",
	["Mode Legit"] = "Mode Legit", ["Mode Instant"] = "Mode Instan",
	["ESP Generator"] = "ESP Generator", ["ESP Pallet"] = "ESP Pallet", ["ESP Vault"] = "ESP Vault",
	["ESP SCP"] = "ESP SCP", ["ESP Bear Trap"] = "ESP Bear Trap",
	["FPS Booster"] = "FPS Booster", ["Ping Booster"] = "Ping Booster", ["Moonwalk V1"] = "Moonwalk V1",
	["Moonwalk V2"] = "Moonwalk V2", ["TOF FOV Aim"] = "TOF FOV Aim", ["Twist of Fate • Skill Check"] = "Twist of Fate • Skill Check",
	["Auto Parry V2 (Free)"] = "Auto Parry V2 (Gratis)", ["Auto Parry V2 (VIP)"] = "Auto Parry V2 (VIP)",
	["TOF VIP Omni-Aim"] = "TOF VIP Omni-Aim", ["Auto Dagger"] = "Auto Dagger",
	["Silent Aim Butcher (VIP)"] = "Silent Aim Butcher (VIP)", ["Silent Veil (VIP)"] = "Silent Veil (VIP)",
	["SILENT VEIL"] = "SILENT VEIL", ["REDEEM KEY"] = "REDEEM KEY", ["VIP"] = "VIP",
	["HIT!"] = "HIT!", ["FOV"] = "FOV", ["HANX HUB"] = "HANX HUB",
	["Tap to open"] = "Ketuk untuk buka",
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

listLayout(GUIRefs.Columns, Enum.FillDirection.Horizontal, 14)

local function nextOrder(parent)
	if not parent then return 0 end
	local n = (tonumber(parent:GetAttribute("HanxOrder")) or 0) + 1
	parent:SetAttribute("HanxOrder", n)
	return n
end

local function createColumn(parent, order)
	local column = make("ScrollingFrame", {
		Name = "Column" .. tostring(order),
		LayoutOrder = order,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.new(0.5, -7, 1, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Stroke,
	}, parent)
	pad(column, 2, 2, 2, 8)
	listLayout(column, Enum.FillDirection.Vertical, 12)
	return column
end

GUIRefs.LeftColumn = createColumn(GUIRefs.Columns, 1)
GUIRefs.RightColumn = createColumn(GUIRefs.Columns, 2)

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

	local enabled = false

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
	listLayout(card, Enum.FillDirection.Vertical, 0)

	local topRow = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 62),
		LayoutOrder = 1,
	}, card)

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
	local powerStroke = stroke(powerBtn, Theme.Stroke, 1, 0.4)
	local powerGlow = stroke(powerBtn, Theme.Accent, 2, 1)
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
end


local function clearColumns()
	table.clear(DynamicVipHooks)
	table.clear(PageSyncHooks)
	lastVipHookState = nil
	for _, child in ipairs(GUIRefs.LeftColumn:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	for _, child in ipairs(GUIRefs.RightColumn:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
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

local function fpsDrain()
	local i = 1
	local processed = 0
	while fpsOn and i <= #fpsQueue do
		fpsClean(fpsQueue[i])
		fpsEffectClean(fpsQueue[i])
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
	local ok, list = pcall(function() return root:GetDescendants() end)
	if not ok or type(list) ~= "table" then return end
	for i = 1, #list do
		fpsQueue[#fpsQueue + 1] = list[i]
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
local function fpsEffectClean(inst)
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
			if #fpsQueue > 0 then fpsDrain() end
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

-- ===== PING BOOSTER (FREE): kurangi spike & naik-turun ping =====
local pingBoosterOn = false
local pingBoosterTask = nil
local pingSavedRadius = nil
local pingSavedPause = nil
local pingSavedFpsCap = nil

Callbacks["Misc / PingBooster"] = function(v)
	FeatureState.PingBooster = (v == true)
	if FeatureState.PingBooster then
		pingBoosterOn = true
		-- Radius streaming dikecilkan supaya game tidak mengunduh map terlalu banyak sekaligus.
		pcall(function()
			if workspace.StreamingEnabled then
				if pingSavedRadius == nil then
					local ok, cur = pcall(function() return workspace.StreamingTargetRadius end)
					if ok and type(cur) == "number" then pingSavedRadius = cur end
				end
				workspace.StreamingTargetRadius = 192
			end
		end)
		-- GC dikurangi frekuensinya supaya tidak ada jeda mendadak.
		pcall(function()
			local prev = collectgarbage("setpause", 400)
			if type(prev) == "number" then pingSavedPause = prev end
		end)
		-- Batasi FPS ke 60 supaya HP tidak panas dan ping lebih rata.
		pcall(function()
			if type(setfpscap) == "function" then
				if pingSavedFpsCap == nil and type(getfpscap) == "function" then
					local ok, cur = pcall(getfpscap)
					if ok and type(cur) == "number" then pingSavedFpsCap = cur end
				end
				setfpscap(60)
			end
		end)
		if pingBoosterTask == nil then
			pingBoosterTask = task.spawn(function()
				while pingBoosterOn and not unloaded do
					pcall(function()
						if workspace.StreamingEnabled and workspace.StreamingTargetRadius > 192 then
							workspace.StreamingTargetRadius = 192
						end
					end)
					pcall(function() collectgarbage("setpause", 400) end)
					task.wait(2)
				end
				pingBoosterTask = nil
			end)
		end
	else
		pingBoosterOn = false
		pcall(function()
			if pingSavedRadius ~= nil and workspace.StreamingEnabled then
				workspace.StreamingTargetRadius = pingSavedRadius
			end
		end)
		pingSavedRadius = nil
		pcall(function() collectgarbage("setpause", pingSavedPause or 200) end)
		pingSavedPause = nil
		pcall(function()
			if pingSavedFpsCap ~= nil and type(setfpscap) == "function" then
				setfpscap(pingSavedFpsCap)
			end
		end)
		pingSavedFpsCap = nil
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

Callbacks["Misc / Fullbright"] = function(v)
	FeatureState.Fullbright = (v == true)
	if FeatureState.Fullbright then
		fullbrightOn = true
		fullbrightApply()
		local lighting = game:GetService("Lighting")
		if lighting then
			table.insert(fullbrightConns, lighting.DescendantAdded:Connect(function(child)
				if not fullbrightOn then return end
				local cn = child.ClassName
				if cn == "Atmosphere" or cn == "Clouds" or cn == "Sky" or cn == "BloomEffect"
					or cn == "BlurEffect" or cn == "DepthOfFieldEffect" or cn == "SunRaysEffect"
					or cn == "ColorCorrectionEffect" then
					fullbrightHide(child)
				end
			end))
		end
	else
		fullbrightOff()
	end
end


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
Callbacks["Misc / CamDBDFreeCursor"] = function(v)
	FeatureState.CamDBDFreeCursor = (v == true)
	pcall(function()
		if FeatureState.CamDBDFreeCursor then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		else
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
		camDBDRestore()
	else
		camDBDCapture()
	end
end
trackConn(RunService.RenderStepped:Connect(function(dt)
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
		LP.CameraMinZoomDistance = z
		LP.CameraMaxZoomDistance = z
		-- Ikuti FOV kamera player asli dengan sedikit jeda (smooth) supaya tidak kaget.
		local playerFov = cam.FieldOfView
		if not camDBDState.smoothFov then camDBDState.smoothFov = playerFov end
		local delayMul = safeClamp(tonumber(FeatureState.CamDBDDelay) or 20, 5, 60) / 10
		local alpha = math.clamp((dt or 0.016) * delayMul, 0, 1)
		camDBDState.smoothFov = camDBDState.smoothFov + (playerFov - camDBDState.smoothFov) * alpha
		cam.FieldOfView = safeClamp(camDBDState.smoothFov, 30, 120)
		local baseCF = cam.CFrame
		local lookVector = baseCF.LookVector
		local yaw = math.atan2(lookVector.X, lookVector.Z)
		if camDBDState.lastYaw then
			local delta = yaw - camDBDState.lastYaw
			if delta > math.pi then delta -= 2 * math.pi end
			if delta < -math.pi then delta += 2 * math.pi end
			camDBDState.lean = camDBDState.lean * 0.85 + delta * 6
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
		local smoothAlpha = 1 - math.exp(-(dt or 0.016) * (delayVal / 4))
		camDBDState.smoothPos = camDBDState.smoothPos:Lerp(targetPos, smoothAlpha)
		-- Arah/geser kamera pakai arah asli game apa adanya (normal, tidak ditahan/di-center-kan).
		local finalCF = CFrame.new(camDBDState.smoothPos) * (baseCF - baseCF.Position) * CFrame.Angles(0, 0, leanRoll)
		cam.CFrame = finalCF
	end)
end))

table.insert(TOFCleanupHooks, function()
	FeatureState.CamDBDFreeCursor = false
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end)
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

local function skipCameraStep()
	if unloaded or not FeatureState.SkipLoading then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
	if not hum then
		skipSpawnedAt = nil
		return
	end
	local now = os.clock()
	if not skipSpawnedAt then skipSpawnedAt = now end
	-- 8 detik pertama setelah karakter muncul, kamera dipegang penuh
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

task.spawn(function()
	while not unloaded do
		task.wait(0.6)
		if FeatureState.SkipLoading and isVipUnlocked() then
			pcall(function()
				local pg = LP:FindFirstChildOfClass("PlayerGui")
				if not pg then return end
				-- 1. sembunyikan layar loading / intro / cinematic yang menutup game
				local charNow = LP.Character
				local humNow = charNow and charNow:FindFirstChildOfClass("Humanoid")
				local introTime = (humNow == nil)
				for _, g in ipairs(pg:GetChildren()) do
					if g:IsA("ScreenGui") then
						local n = string.lower(tostring(g.Name))
						local looksIntro = string.find(n, "load", 1, true) or string.find(n, "intro", 1, true)
							or string.find(n, "cinematic", 1, true) or string.find(n, "transition", 1, true)
							or string.find(n, "cutscene", 1, true) or string.find(n, "story", 1, true)
							or string.find(n, "location", 1, true) or string.find(n, "splash", 1, true)
							or string.find(n, "title", 1, true) or string.find(n, "mapname", 1, true)
							or string.find(n, "camera", 1, true) or string.find(n, "map", 1, true)
							or string.find(n, "info", 1, true) or string.find(n, "tip", 1, true)
							or string.find(n, "hint", 1, true) or string.find(n, "announce", 1, true)
							or string.find(n, "notif", 1, true)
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
				-- karakter sudah muncul: HUD yang tadi disembunyikan karena intro dikembalikan
				if not introTime then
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
				if introTime then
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
				local cam = workspace.CurrentCamera
				local char = LP.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if cam and hum then
					pcall(function()
						if cam.CameraSubject ~= hum then cam.CameraSubject = hum end
						if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
					end)
				end
				-- 2. tekan tombol skip / lewati / continue di mana saja
				-- 3. tekan tombol Ready / Start / Play, TAPI hanya di dalam GUI lobby / intermission
				for _, d in ipairs(pg:GetDescendants()) do
					if d:IsA("TextButton") and d.Visible then
						local t = string.lower(tostring(d.Name) .. " " .. tostring(d.Text or ""))
						local isSkip = string.find(t, "skip", 1, true) or string.find(t, "lewati", 1, true)
							or string.find(t, "continue", 1, true)
						local isReady = false
						if not isSkip and (string.find(t, "ready", 1, true) or string.find(t, "start", 1, true)
							or string.find(t, "play", 1, true)) then
							local par = d.Parent
							for _ = 1, 4 do
								if not par or par == pg then break end
								local pn = string.lower(tostring(par.Name))
								if string.find(pn, "lobby", 1, true) or string.find(pn, "intermission", 1, true)
									or string.find(pn, "waiting", 1, true) or string.find(pn, "ready", 1, true)
									or string.find(pn, "vote", 1, true) then
									isReady = true
									break
								end
								par = par.Parent
							end
						end
						if isSkip or isReady then
							local lastAt = skipBtnAt[d] or 0
							if (os.clock() - lastAt) > 1.5 then
								skipBtnAt[d] = os.clock()
								pcall(function()
									local conns = getconnections(d.MouseButton1Click)
									for _, c in ipairs(conns) do pcall(function() c:Fire() end) end
								end)
							end
						end
					end
				end
			end)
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
    AUTO SKILL CHECK GENERATOR (engine TianHub Premium) + GANTI SUARA SKILLCHECK DBD
    Logic Auto Skill Check TIDAK diubah. Modul suara cuma:
      - membiarkan bunyi skillcheck saat muncul sebagai bunyi asli,
      - me-stop + mute bunyi great asli (pas tap kena),
      - memutar suara DBD (rbxassetid://131858408278304) pas tap kena.
    Blok suara berdiri sendiri (do ... end), tidak memakai variabel logic Auto Skill Check.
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
        if not soundOn then return end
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
        if not soundOn then return end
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
    if type(hookmetamethod) == "function" and type(newcclosure) == "function" then
        pcall(function()
            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local method = getnamecallmethod()
                if not checkcaller() and typeof(self) == "Instance" then
                    if method == "Play" then
                        local cls = self.ClassName
                        if (cls == "Sound" or cls == "AudioPlayer") and soundOn then
                            noteStart(self)
                            handleSound(self, "play")
                        end
                    elseif method == "FireServer" then
                        local rName = self.Name
                        if rName == "SkillCheckResultEvent" or rName == "Skillcheckvalidated"
                            or rName == "KingScourgeHit" or rName == "SkillCheckFailEvent" then
                            local okArg = ...
                            if type(okArg) ~= "boolean" then okArg = true end
                            if rName == "SkillCheckFailEvent" then
                                local sc = SharedEnv and SharedEnv.HanxGenSkillSC
                                local st = sc and sc.State
                                okArg = (st and st.Enabled and st.Mode == "Instant") and true or false
                            end
                            onHitSignal(okArg, false)
                        end
                    end
                end
                return oldNamecall(self, ...)
            end))
        end)

        pcall(function()
            local oldNewIndex
            oldNewIndex = hookmetamethod(game, "__newindex", newcclosure(function(self, key, value)
                if not checkcaller() and soundOn and typeof(self) == "Instance" then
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
                return oldNewIndex(self, key, value)
            end))
        end)
    end
end

-- ===== AUTO SKILL CHECK GENERATOR (engine TianHub Premium) =====
-- Mode: Legit | Instant (engine dari TianHub). Toggle, mode, dan speed lewat kartu hub; state disimpan di FeatureState.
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
    return (m == "Instant") and "Instant" or "Legit"
end

local STATE = { Enabled = false, Mode = "Legit", Speed = 1 }
SharedEnv.HanxGenSkill = STATE
STATE.Enabled = FeatureState.GenSkill == true
STATE.Mode = normGenMode(FeatureState.GenSkillMode)
STATE.Speed = math.clamp(math.floor((tonumber(FeatureState.GenSkillSpeed) or 1) + 0.5), 1, 3)

local MasterConnections = {}
local function track(conn) table.insert(MasterConnections, conn); return conn end

-- ===== konstanta engine TianHub =====
local SC_TouchID = 8822
local SC_CENTER = 113.00
local SC_HALF = 7
local SC_LEAD = 0
local SC_INSTANT_OFFSET = 109   -- titik complete (dari TianHub)
local SC_TRIGGER_DELAY = 0.035  -- jeda minimal antar trigger (dari TianHub)
local GUI_NAMES = { "SkillCheckPromptGui", "SkillCheckPromptGui-con" }

local SC = {
    Busy = false,
    Locked = nil,
    PrevRot = nil,
    LastTrigger = 0,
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

-- ===== engine Instant (TianHub: needle lock + action button) =====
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

-- ===== hook remote skill check (TianHub) — hanya aktif saat Auto SkillCheck ON + mode Instant =====
-- Dipasang sekali per executor session; state dibaca dari SharedEnv.HanxGenSkillSC.
local function installHook()
    if SharedEnv.HanxGenSkillHooked then return end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
    SharedEnv.HanxGenSkillHooked = true
    local okHook = pcall(function()
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" and not (type(checkcaller) == "function" and checkcaller()) then
                local sc = SharedEnv.HanxGenSkillSC
                local st = sc and sc.State
                if st and st.Enabled and st.Mode == "Instant" then
                    local okN, rName = pcall(function() return self.Name end)
                    if okN then
                        if rName == "SkillCheckFailEvent" then
                            local valid = self.Parent and (self.Parent:FindFirstChild("Skillcheckvalidated") or self.Parent:FindFirstChild("SkillCheckResultEvent"))
                            if valid then
                                if setnamecallmethod then pcall(setnamecallmethod, method) end
                                return oldNamecall(valid, true)
                            end
                            return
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
        end)
    end)
    if not okHook then SharedEnv.HanxGenSkillHooked = nil end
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
end

-- ===== loop utama (engine TianHub: Legit / Instant) =====
track(RunService.RenderStepped:Connect(function(dt)
    pcall(function()
        local on = STATE.Enabled == true
        if SC.lastApplySpeed ~= on then
            SC.lastApplySpeed = on
            applySpeed(on)
        end
        if not on then return end
        installHook()

        local check = getCheck()
        if not check then
            SC.PrevRot = nil
            SC.Locked = nil
            return
        end
        if isTrapCheck(check) then return end -- skill check trap ditangani card TRAP
        local line = check:FindFirstChild("Line", true)
        local goal = check:FindFirstChild("Goal", true)
        if not line or not goal then return end

        if STATE.Mode == "Instant" then
            -- jarum dikunci di titik complete selama proses hit
            if SC.Locked ~= nil then line.Rotation = SC.Locked end
            if SC.Busy then return end
            SC.Busy = true
            local completeRot = ((tonumber(goal.Rotation) or 0) + SC_INSTANT_OFFSET) % 360
            SC.Locked = completeRot
            SC_TriggerAction(line, completeRot)
            task.delay(0.08, function()
                SC.Locked = nil
                SC.Busy = false
            end)
        else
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
    if STATE.Enabled then
        pcall(installHook)
    end
end

local function setMode(mode)
    STATE.Mode = normGenMode(mode)
    resetSC()
end

getgenv().HanxGenSkill_SetEnabled = setEnabled
getgenv().HanxGenSkill_SetMode = setMode

	-- ===== Bridge hub (toggle, mode, speed, save/load) =====
	local function setGenMode(mode)
		mode = normGenMode(mode)
		FeatureState.GenSkillMode = mode
		if STATE.Mode ~= mode then setMode(mode) end
		pcall(refreshToggleVisuals)
	end

	Callbacks["Survivor / GenSkill"] = function(v)
		FeatureState.GenSkill = (v == true)
		setEnabled(FeatureState.GenSkill)
	end
	Callbacks["Survivor / GenLegit"] = function(v)
		if v == true then
			setGenMode("Legit")
		elseif FeatureState.GenSkillMode == "Legit" then
			-- satu mode harus tetap aktif: matikan Legit = pindah ke Instant
			setGenMode("Instant")
		else
			pcall(refreshToggleVisuals)
		end
	end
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


-- ===== AUTO PALLET (engine TianHub) =====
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
	addLinkCard(GUIRefs.RightColumn, "YOUTUBE", "play-circle", HANX_ENDPOINTS.youtube, "Home / CopyYoutube", Color3.fromRGB(160, 44, 62))
	addLinkCard(GUIRefs.RightColumn, "DISCORD", "message-square", HANX_ENDPOINTS.discord, "Home / CopyDiscord", Color3.fromRGB(64, 78, 170))
	addLinkCard(GUIRefs.RightColumn, "WEBSITE", "globe", HANX_ENDPOINTS.website, "Home / CopyWebsite", Color3.fromRGB(44, 102, 150))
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

	GeneratorEsp    = false,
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
	CachedGenerators = {},
	ESPObjects       = {},
	CachedSCP        = {},
	CachedPallet     = {},
	CachedTrap       = {},
	WindowObjects    = {},
	TrapHighlights   = setmetatable({}, { __mode = "k" }),

	CacheReady   = false,
	Elapsed      = 0,
	LastScan     = 0,
	GenLastScan  = 0,
	TrapLastScan = 0,
	Initialized  = false,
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

local function computeGeneratorProgress(model)
	if not isValidObj(model) then return 0 end
	if model:GetAttribute("Completed") == true or model:GetAttribute("Repaired") == true then
		return 100
	end

	local keys = { "RepairProgress", "ProgressRepair", "Progress", "Repair", "CurrentProgress", "Percent" }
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

local function clearGeneratorESP()
	for obj, h in pairs(HanxFullVisuals.GenHighlights) do
		destroySafe(h)
		HanxFullVisuals.GenHighlights[obj] = nil
	end
	for obj, gui in pairs(HanxFullVisuals.GenLabels) do
		destroySafe(gui)
		HanxFullVisuals.GenLabels[obj] = nil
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
					if not gui or not gui.Parent then
						gui = Instance.new("BillboardGui")
						gui.Name = "Hanx_Gen_Progress"
						gui.Size = UDim2.fromOffset(120, 22)
						gui.StudsOffset = Vector3.new(0, 2.5, 0)
						gui.AlwaysOnTop = true
						gui.Adornee = corePart
						gui.Parent = corePart

						local lbl = Instance.new("TextLabel")
						lbl.Name = "Lbl"
						lbl.Size = UDim2.fromScale(1, 1)
						lbl.BackgroundTransparency = 1
						lbl.Font = Enum.Font.GothamBold
						lbl.TextSize = fsz(10)
						lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
						lbl.TextStrokeTransparency = 0
						lbl.Parent = gui

						HanxFullVisuals.GenLabels[genObj] = gui
					end
					if gui.Adornee ~= corePart then gui.Adornee = corePart end
					if gui.Parent ~= corePart then gui.Parent = corePart end
					local lbl = gui:FindFirstChild("Lbl")
					if lbl and lbl:IsA("TextLabel") then
						lbl.Text = string.format("GEN%d [%d%%]", idx, pct)
						lbl.TextColor3 = col
					end
				else
					local gui = HanxFullVisuals.GenLabels[genObj]
					if gui then
						destroySafe(gui)
						HanxFullVisuals.GenLabels[genObj] = nil
					end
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
		if not root or not root:IsA("BasePart") or not hum or hum.Health <= 0 then return end

		local allowed = (killer and HanxFullVisuals.KillerEsp)
			or ((not killer) and HanxFullVisuals.SurvivorEsp)
		if not allowed then return end

		local dist = (camPos - root.Position).Magnitude
		if dist > (HanxFullVisuals.PlayerMaxDist or 500) then return end

		active[key] = true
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
				applyEsp(inst, inst, isKillerCharacter(inst), inst.Name, nil)
			end
		end
	end

	for key, h in pairs(HanxFullVisuals.PlayerHighlights) do
		if not active[key] then
			destroySafe(h)
			HanxFullVisuals.PlayerHighlights[key] = nil
			destroySafe(HanxFullVisuals.PlayerTags[key])
			HanxFullVisuals.PlayerTags[key] = nil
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

local function ensureVisualRuntime()
	if HanxFullVisuals.Initialized then return end
	HanxFullVisuals.Initialized = true

	trackVisualConn(Workspace.DescendantAdded:Connect(function(obj)
		if isVisualStale() then return end
		if HanxFullVisuals.CacheReady or HanxFullVisuals.Pallet or HanxFullVisuals.SCP or HanxFullVisuals.BearTrap then
			cacheObject(obj)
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
		removeESP(obj)
		if HanxFullVisuals.TrapHighlights[obj] then
			destroySafe(HanxFullVisuals.TrapHighlights[obj])
			HanxFullVisuals.TrapHighlights[obj] = nil
		end
		if HanxFullVisuals.WindowObjects[obj] then
			removeWindowESP(obj)
		end
	end))

	trackVisualConn(RunService.Heartbeat:Connect(function(dt)
		if isVisualStale() then return end
		HanxFullVisuals.Elapsed += dt
		if HanxFullVisuals.Elapsed < (FeatureState.SlowMode and 1.3 or 0.75) then return end
		HanxFullVisuals.Elapsed = 0

		local now = os.clock()
		local cam = Workspace.CurrentCamera
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		local camPos = cam and cam.CFrame.Position or (root and root.Position or Vector3.zero)

		updatePlayerESP(camPos)

		if not root then return end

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
	HanxFullVisuals.SurvivorEsp = (v == true)
	FeatureState.PlayerESP = HanxFullVisuals.SurvivorEsp or HanxFullVisuals.KillerEsp
	if not HanxFullVisuals.SurvivorEsp and not HanxFullVisuals.KillerEsp then clearPlayerESP() end
end
Callbacks["Visuals / KillerESP"] = function(v)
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
	end
end
Callbacks["Visuals / GeneratorESP"] = function(v)
	HanxFullVisuals.GeneratorEsp = (v == true)
	if HanxFullVisuals.GeneratorEsp then
		ensureObjectCache()
		HanxFullVisuals.GenLastScan = 0
	else
		clearGeneratorESP()
	end
end
Callbacks["Visuals / PalletESP"] = function(v)
	HanxFullVisuals.Pallet = (v == true)
	if HanxFullVisuals.Pallet then
		ensureObjectCache()
	else
		for obj in pairs(HanxFullVisuals.CachedPallet) do removeESP(obj) end
	end
end
Callbacks["Visuals / VaultESP"] = function(v)
	HanxFullVisuals.Vault = (v == true)
	if HanxFullVisuals.Vault then
		ensureObjectCache()
		scanAllWindows()
	else
		for model in pairs(HanxFullVisuals.WindowObjects) do removeWindowESP(model) end
	end
end
Callbacks["Visuals / SCPESP"] = function(v)
	HanxFullVisuals.SCP = (v == true)
	if HanxFullVisuals.SCP then
		ensureObjectCache()
	else
		for obj in pairs(HanxFullVisuals.CachedSCP) do removeESP(obj) end
	end
end
Callbacks["Visuals / BearTrapESP"] = function(v)
	HanxFullVisuals.BearTrap = (v == true)
	if HanxFullVisuals.BearTrap then
		ensureObjectCache()
		HanxFullVisuals.TrapLastScan = 0
	else
		clearAllBearTrapESP()
	end
end
Callbacks["Visuals / PlayerMaxDist"] = function(v) HanxFullVisuals.PlayerMaxDist = safeClamp(tonumber(v) or 500, 50, 1000) end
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

	local vSurv = sectionCard(GUIRefs.LeftColumn, "SURVIVOR")
	local vKiller = sectionCard(GUIRefs.LeftColumn, "KILLER")
	local vPlayer = sectionCard(GUIRefs.LeftColumn, "PLAYER & TAG")
	local vGen = sectionCard(GUIRefs.RightColumn, "GENERATOR")
	local vObj = sectionCard(GUIRefs.RightColumn, "OBJECTS")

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
	addVisualSliderControl(vPlayer, {
		Title = "Player Max Distance",
		Min = 50,
		Max = 1000,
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
	addFeatureRow(vGen, {
		Title = "Show Progress Gen",
		Subtitle = "Label progress GEN#",
		Icon = "eye",
		Key = "Visuals / ShowGenProgress",
		Vip = false,
		GetState = function() return HanxFullVisuals.ShowGenProgress end,
		OnToggle = function(v)
			HanxFullVisuals.ShowGenProgress = (v == true)
			if not HanxFullVisuals.ShowGenProgress then
				for _, gui in pairs(HanxFullVisuals.GenLabels) do
					destroySafe(gui)
				end
				table.clear(HanxFullVisuals.GenLabels)
			end
		end,
	})
	addSpectrumBoxColorControl(vGen, {
		Title = "Generator Color",
		Default = HanxFullVisuals.GenColor,
		Get = function() return HanxFullVisuals.GenColor end,
		Callback = function(col) HanxFullVisuals.GenColor = col end,
	})

	addFeatureRow(vObj, {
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
	addSpectrumBoxColorControl(vObj, {
		Title = "Pallet Color",
		Default = HanxFullVisuals.Colors.Pallet,
		Get = function() return HanxFullVisuals.Colors.Pallet end,
		Callback = function(col) HanxFullVisuals.Colors.Pallet = col end,
	})

	addFeatureRow(vObj, {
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
	addSpectrumBoxColorControl(vObj, {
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

	addFeatureRow(vObj, {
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
	addSpectrumBoxColorControl(vObj, {
		Title = "SCP Color",
		Default = HanxFullVisuals.Colors.SCP,
		Get = function() return HanxFullVisuals.Colors.SCP end,
		Callback = function(col) HanxFullVisuals.Colors.SCP = col end,
	})

	addFeatureRow(vObj, {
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
	addSpectrumBoxColorControl(vObj, {
		Title = "Bear Trap Color",
		Default = HanxFullVisuals.Colors.BearTrap,
		Get = function() return HanxFullVisuals.Colors.BearTrap end,
		Callback = function(col) HanxFullVisuals.Colors.BearTrap = col end,
	})

	addVisualSliderControl(vObj, {
		Title = "Object Distance",
		Min = 50,
		Max = 1000,
		Step = 25,
		Default = HanxFullVisuals.Distance,
		Suffix = "m",
		Get = function() return HanxFullVisuals.Distance end,
		Callback = function(v) HanxFullVisuals.Distance = tonumber(v) or 500 end,
	})
	addVisualSliderControl(vObj, {
		Title = "Fill Transparency",
		Min = 0.1,
		Max = 0.95,
		Step = 0.05,
		Default = HanxFullVisuals.Transparency,
		Suffix = "",
		Get = function() return HanxFullVisuals.Transparency end,
		Callback = function(v) HanxFullVisuals.Transparency = tonumber(v) or 0.7 end,
	})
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
	local kLeft = sectionCard(GUIRefs.LeftColumn, "KILLER COMBAT")

	addFeatureRow(kLeft, {
		Title = "Silent Aim Butcher (Free)",
		Subtitle = "Chain Throw auto aim • aim dasar",
		Icon = "target",
		Key = "Killer / ButcherFree",
		Vip = false,
		SyncKey = "ButcherFreeEnabled",
		GetState = function() return FeatureState.ButcherFreeEnabled == true end,
	})

	addFeatureRow(kLeft, {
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


	local kRight = sectionCard(GUIRefs.RightColumn, "KILLER TRACKING")
	addFeatureRow(kRight, {
		Title = "Survivor Tracker",
		Subtitle = "Track survivors on the map",
		Icon = "radar",
		Key = "Killer / Tracker",
		Vip = true,
		SyncKey = "Tracker",
		GetState = function() return FeatureState.Tracker end,
	})

	addFeatureRow(kRight, {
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

	addFeatureRow(kRight, {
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
	trackConn(btn.MouseButton1Click:Connect(function()
		pcall(onClick)
	end))
	return btn
end

local function buildMisc()
	local mLeft = sectionCard(GUIRefs.LeftColumn, "SERVER SETTING")
	addActionRow(mLeft, "Fast Rejoin", "Masuk lagi ke server ini • FREE", "refresh-cw", function()
		Callbacks["Misc / Rejoin"](true)
	end)
	addActionRow(mLeft, "Server Hop", "Pindah ke server lain • FREE", "shuffle", function()
		Callbacks["Misc / ServerHop"](true)
	end)
	addActionRow(mLeft, "Server Low", "Pindah ke server paling sepi • FREE", "users", function()
		Callbacks["Misc / ServerLow"](true)
	end)
	addFeatureRow(mLeft, {
		Title = "FPS Booster",
		Subtitle = "Remove textures, leaves & colors • objects stay • FREE",
		Icon = "gauge",
		Key = "Misc / BoostFPS",
		Vip = false,
		SyncKey = "BoostFPS",
		GetState = function() return FeatureState.BoostFPS == true end,
	})
	addFeatureRow(mLeft, {
		Title = "Ping Booster",
		Subtitle = "Stabilize ping, less lag spike • FREE",
		Icon = "activity",
		Key = "Misc / PingBooster",
		Vip = false,
		SyncKey = "PingBooster",
		GetState = function() return FeatureState.PingBooster == true end,
	})
	addFeatureRow(mLeft, {
		Title = "Fullbright",
		Subtitle = "Full bright, no fog & shadows • FREE",
		Icon = "sun",
		Key = "Misc / Fullbright",
		Vip = false,
		SyncKey = "Fullbright",
		GetState = function() return FeatureState.Fullbright == true end,
	})
	addFeatureRow(mLeft, {
		Title = "Free Cursor",
		Subtitle = "Free mouse cursor • Right Shift key • FREE",
		Icon = "mouse-pointer",
		Key = "Misc / CamDBDFreeCursor",
		Vip = false,
		SyncKey = "CamDBDFreeCursor",
		GetState = function() return FeatureState.CamDBDFreeCursor == true end,
	})
	addFeatureRow(mLeft, {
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
	addFeatureRow(mLeft, {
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
	addFeatureRow(mLeft, {
		Title = "Anti AFK",
		Subtitle = "Anti kick idle • FREE",
		Icon = "clock",
		Key = "Misc / AntiAFK",
		Vip = false,
		SyncKey = "AntiAFK",
		GetState = function() return FeatureState.AntiAFK end,
	})

	local mRight = sectionCard(GUIRefs.RightColumn, "SERVER SETTING VIP")
	addFeatureRow(mRight, {
		Title = "Skip Animation",
		Subtitle = "Skip camera animation when joining map • VIP",
		Icon = "fast-forward",
		Key = "Misc / SkipLoading",
		Vip = true,
		SyncKey = "SkipLoading",
		GetState = function() return FeatureState.SkipLoading == true end,
	})
	addFeatureRow(mRight, {
		Title = "HD Mode",
		Subtitle = "Max graphics, textures & shadows • VIP",
		Icon = "monitor",
		Key = "Misc / HDMode",
		Vip = true,
		SyncKey = "HDMode",
		GetState = function() return FeatureState.HDMode == true end,
	})
end

-- ============================================================================
-- -- CONFIG (SAVE + MULTI LOAD + AUTO LOAD) --
-- ============================================================================
--=====CONFIG PRESETS & AUTO LOAD FREE======----
local function buildConfig()
	local cLeft = sectionCard(GUIRefs.LeftColumn, "CONFIG PRESETS (SAVE & MULTI LOAD)")

	local presetCard = make("Frame", {
		BackgroundColor3 = Theme.Control,
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 232),
	}, cLeft)
	corner(presetCard, 14)
	stroke(presetCard, Theme.Stroke, 1, 0.42)
	pad(presetCard, 10, 10, 10, 10)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 16),
		Text = "Config Name",
		TextColor3 = WHITE,
		TextSize = fsz(11),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 17),
		Size = UDim2.new(1, 0, 0, 13),
		Text = "Type a name, then Save or Load it.",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.8),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	local slotInput = make("TextBox", {
		ClearTextOnFocus = false,
		BackgroundColor3 = Theme.Section,
		BackgroundTransparency = 0.22,
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 0, 30),
		PlaceholderText = "default / survivor / killer...",
		PlaceholderColor3 = Theme.Muted,
		Text = FeatureState.ActiveSlotName or "default",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(slotInput, 9)
	stroke(slotInput, Theme.Stroke, 1, 0.4)

	local saveBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Accent,
		Position = UDim2.fromOffset(0, 70),
		Size = UDim2.new(0.49, -2, 0, 30),
		Text = "Save Config",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(saveBtn, 9)

	local loadBtn = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Theme.AccentDeep,
		Position = UDim2.new(0.51, 2, 0, 70),
		Size = UDim2.new(0.49, -2, 0, 30),
		Text = "Load Config",
		TextColor3 = WHITE,
		TextSize = fsz(10.5),
		Font = Enum.Font.GothamBold,
	}, presetCard)
	corner(loadBtn, 9)
	stroke(loadBtn, Theme.Stroke, 1, 0.35)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 105),
		Size = UDim2.new(1, 0, 0, 12),
		Text = "Saves all features, sliders, colors & modes",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.6),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 123),
		Size = UDim2.new(1, 0, 0, 14),
		Text = "Saved Slots (tap one to Load):",
		TextColor3 = Theme.Muted,
		TextSize = fsz(9.5),
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, presetCard)

	local slotChipsRow = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 140),
		Size = UDim2.new(1, 0, 0, 26),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Stroke,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
	}, presetCard)
	listLayout(slotChipsRow, Enum.FillDirection.Horizontal, 6)

	local cfgStatusLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 170),
		Size = UDim2.new(1, 0, 0, 26),
		Text = "",
		TextColor3 = Color3.fromRGB(150, 150, 175),
		TextSize = fsz(9.2),
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	}, presetCard)

	local slotInfoLbl = make("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 200),
		Size = UDim2.new(1, 0, 0, 14),
		Text = "",
		TextColor3 = Theme.Muted,
		TextSize = fsz(8.8),
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, presetCard)

	local function setStatus(msg, ok)
		cfgStatusLbl.Text = safeToString(msg, "")
		cfgStatusLbl.TextColor3 = ok and Color3.fromRGB(126, 224, 156) or Color3.fromRGB(255, 120, 120)
		pcall(langApplyLabel, cfgStatusLbl)
	end

	local function refreshSlotInfo()
		local autoTxt = FeatureState.AutoLoadEnabled and "ON" or "OFF"
		slotInfoLbl.Text = "Active slot: " .. safeToString(FeatureState.ActiveSlotName, "default") .. " • Auto Load: " .. autoTxt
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
				BackgroundColor3 = isSelected and Theme.Accent or (hasData and Theme.Control or Theme.Section),
				Size = UDim2.fromOffset(84, 24),
				Text = (isSelected and "● " or "") .. slotName,
				TextColor3 = hasData and WHITE or Theme.Muted,
				TextSize = fsz(9.5),
				Font = Enum.Font.GothamBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, slotChipsRow)
			corner(chip, 7)
			stroke(chip, Theme.Stroke, 1, isSelected and 0.15 or 0.45)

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
		if savedCount == 0 then
			local emptyLbl = make("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				Text = "No saved slots yet. Tap Save Config first.",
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
end

Callbacks["Config / AutoLoadToggle"] = function(v)
	local slotName = FeatureState.ActiveSlotName or FeatureState.AutoLoadSlotName or "default"
	if v == true and not SharedEnv.HanxHubV4_ConfigSlots[slotName] then
		ConfigManager.SaveSlot(slotName)
	end
	ConfigManager.SetAutoLoad(v == true, slotName)
end


-- ============================================================================
-- -- AUTO PARRY (FREE + VIP) -- cached ParryController + AnimationPlayed + Heartbeat scanner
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
		Enabled = false,
		Alive = true,
	}
	local T = {
		free = { Range = 5, TimingMs = 150 },
		vip  = { Range = 5, TimingMs = 150, Hitbox = false, PingExtraMs = 0 },
	}
	local conns = {}
	local function track(c) conns[#conns + 1] = c; return c end

	local function activeTier()
		if API.VipOn and isVipUnlocked() then return "vip" end
		if API.FreeOn then return "free" end
		return nil
	end
	local function curCfg()
		local t = activeTier()
		return t and T[t] or nil
	end

	-- ID animasi serangan killer
	local KILLER_ATTACK_ANIMS = {
		SLASHER = { ["129626174716003"] = true, ["113691709436161"] = true },
		ABYS = { ["125430111937587"] = true, ["101636125032002"] = true },
		MYERS = { ["117042998468241"] = true, ["133963973694098"] = true },
		VEIL = { ["84926129581106"] = true, ["81963230963908"] = true },
		JEFF = {
			["93902163029544"] = true, ["75618342544502"] = true,
			["104540716539347"] = true, ["79310600168078"] = true,
		},
		BUTCHER = { ["127417297154354"] = true, ["83333467665074"] = true },
		MASKED = {
			["105374834496520"] = true, ["111920872708571"] = true,
			["106871536134254"] = true, ["138720291317243"] = true,
			["115244153053858"] = true, ["130593238885843"] = true,
		},
		CURE = { ["135002183282873"] = true, ["121216847022485"] = true },
		HIDDEN = {
			["113255068724446"] = true, ["74968262036854"] = true,
			["98163597193511"] = true,
		},
	}
	local ALL_ATTACK_ANIMS = {}
	for _, pool in pairs(KILLER_ATTACK_ANIMS) do
		for id in pairs(pool) do ALL_ATTACK_ANIMS[id] = true end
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
		return scan(LP.Character) or scan(LP:FindFirstChildOfClass("Backpack"))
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
	local pingSec = 0.05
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
			local p = readPing()
			if p > pingSec then pingSec = pingSec + (p - pingSec) * 0.7
			else pingSec = pingSec + (p - pingSec) * 0.25 end
			task.wait(0.25)
		end
	end)

	local function pingEff()
		local c = curCfg()
		local extra = c and ((c.PingExtraMs or 0) / 1000) or 0
		return pingSec + extra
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
			while faceToken == mine and API.Enabled and (os.clock() - t0) < 0.22 do
				local c = LP.Character
				faceKiller(c and c:FindFirstChild("HumanoidRootPart"), killerRoot)
				RunService.Heartbeat:Wait()
			end
		end)
	end

	local function tryClientParry(ctrl, char)
		local ok, res = pcall(function()
			local cc = rawget(ctrl, "character")
			if cc ~= nil and cc ~= char and type(ctrl._bindCharacter) == "function" then
				pcall(ctrl._bindCharacter, ctrl, char)
			end
			if ctrl.isParryOnCooldown == true then return false end
			if type(ctrl.CanUse) == "function" and ctrl:CanUse() == false then return false end
			return ctrl:Parry()
		end)
		return ok and res ~= false
	end

	local function fallbackParry(char, dagger)
		local fired = false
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

	local function ExecuteLegitParry(killerRoot)
		if busy or not API.Enabled or not LP.Character then return false end
		local now = os.clock()
		if (now - lastTry) < 0.03 then return false end
		if (now - lastParryAttempt) < 0.18 then return false end
		lastTry = now
		busy = true
		local didParry = false

		pcall(function()
			local char = LP.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then return end
			local bp = LP:FindFirstChildOfClass("Backpack")
			local dagger = char:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))
			if not dagger then return end

			if dagger.Parent ~= char then
				hum:EquipTool(dagger)
				local t0 = os.clock()
				repeat
					RunService.Heartbeat:Wait()
					pruneClients()
				until (dagger.Parent == char and #cachedParryControllers > 0) or (os.clock() - t0) > 0.25
			end
			if #cachedParryControllers == 0 then refreshParryControllers(true) end

			faceKiller(char:FindFirstChild("HumanoidRootPart"), killerRoot)

			local success = false
			for _, ctrl in ipairs(cachedParryControllers) do
				if tryClientParry(ctrl, char) then success = true; break end
			end

			if not success and (os.clock() - lastScan) > 0.4 then
				refreshParryControllers(true)
				for _, ctrl in ipairs(cachedParryControllers) do
					if tryClientParry(ctrl, char) then success = true; break end
				end
			end

			if not success then
				success = fallbackParry(char, dagger)
			end

			if success then
				didParry = true
				lastParryAttempt = os.clock()
				holdFace(killerRoot)
			end
		end)
		busy = false
		return didParry
	end

	local firedAt = setmetatable({}, { __mode = "k" })
	local function tryParryTrack(trk, killerRoot)
		local c = curCfg()
		if not c then return false end
		local now = os.clock()
		local last = firedAt[trk]
		if last and now - last < 0.5 then return false end
		local fireAt = math.max(0, ((c.TimingMs or 150) / 1000) - pingEff())
		if trk.TimePosition < fireAt then return false end
		if ExecuteLegitParry(killerRoot) then
			firedAt[trk] = now
			return true
		end
		return false
	end

	local trackedAnimators = setmetatable({}, { __mode = "k" })

	local function evaluateKillerTrack(track_, char)
		if not API.Enabled or not LP.Character or not track_ or not track_.Animation then return end
		local animId = tostring(track_.Animation.AnimationId or "")
		local numericId = string.match(animId, "%d+")
		if not numericId or not ALL_ATTACK_ANIMS[numericId] then return end

		local myRoot = LP.Character:FindFirstChild("HumanoidRootPart")
		local killerRoot = char:FindFirstChild("HumanoidRootPart")
		if not (myRoot and killerRoot) then return end
		if threatInRange(myRoot, killerRoot, char) then
			tryParryTrack(track_, killerRoot)
		end
	end

	local function WatchCharacter(char, player)
		local hum = char:WaitForChild("Humanoid", 5)
		local anim = hum and hum:WaitForChild("Animator", 5)
		if not anim then return end
		trackedAnimators[player] = { animator = anim, char = char }

		track(anim.AnimationPlayed:Connect(function(t)
			if not player.Team or player.Team.Name ~= "Killer" then return end
			evaluateKillerTrack(t, char)
		end))
	end

	local v1HeartbeatAt = 0
	track(RunService.Heartbeat:Connect(function()
		if not API.Enabled or not LP.Character then return end
		-- [PRESISI] Polling parry V1 harus tiap frame: TimingMs dihitung dari TimePosition
		-- animasi, jadi jeda polling langsung membuat parry telat/meleset.
		-- 0.012 dtk praktis = tiap frame (60 fps = 0.016 dtk), hanya melewatkan frame ganda.
		local nowHb = os.clock()
		if (nowHb - v1HeartbeatAt) < 0.012 then return end
		v1HeartbeatAt = nowHb
		local myRoot = LP.Character:FindFirstChild("HumanoidRootPart")
		if not myRoot then return end

		for player, info in pairs(trackedAnimators) do
			if player and player.Parent and player.Team and player.Team.Name == "Killer" then
				local char, anim = info.char, info.animator
				if char and char.Parent and anim and anim.Parent then
					local killerRoot = char:FindFirstChild("HumanoidRootPart")
					if killerRoot and threatInRange(myRoot, killerRoot, char) then
						for _, t in ipairs(anim:GetPlayingAnimationTracks()) do
							if t.IsPlaying then
								local animId = tostring((t.Animation and t.Animation.AnimationId) or "")
								local numericId = string.match(animId, "%d+")
								if numericId and ALL_ATTACK_ANIMS[numericId] then
									tryParryTrack(t, killerRoot)
									break
								end
							end
						end
					end
				end
			end
		end
	end))

	local function CheckPlayerParry(plr)
		if plr == LP then return end
		if plr.Character then task.spawn(WatchCharacter, plr.Character, plr) end
		track(plr.CharacterAdded:Connect(function(char)
			WatchCharacter(char, plr)
		end))
	end
	for _, plr in ipairs(Players:GetPlayers()) do CheckPlayerParry(plr) end
	track(Players.PlayerAdded:Connect(CheckPlayerParry))

	-- ===== RING VISUAL (FREE: cincin polos, VIP: ring modern) =====
	local ringModel, ringRoot, ringTier, ringBuiltR = nil, nil, nil, 0
	local ringBaseSegs, ringGlowSegs, ringSpinArcs, ringSpinDots = {}, {}, {}, {}
	local ringT = 0
	local ringColorAt = 0

	local function ringColor(h, sat, val)
		return Color3.fromHSV((h % 1 + 1) % 1, sat or 0.65, val or 1)
	end

	local function newRingPart(anchorOn, parent)
		local pt = Instance.new("Part")
		pt.Anchored = (anchorOn == true)
		pt.CanCollide = false
		pt.CanQuery = false
		pt.CanTouch = false
		pt.Massless = true
		pt.CastShadow = false
		pt.Material = Enum.Material.Neon
		pt.TopSurface = Enum.SurfaceType.Smooth
		pt.BottomSurface = Enum.SurfaceType.Smooth
		pt.Size = Vector3.new(0.1, 0.08, 0.1)
		pt.Parent = parent
		return pt
	end

	local function segLocalCF(angle, radius, height)
		local pos = Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		return CFrame.new(pos, pos + tangent)
	end

	local function addRingSeg(store, rootCF, parent, angle, radius, width, height, segLen, color, transparency, doWeld)
		local pt = newRingPart(not doWeld, parent)
		pt.Color = color
		pt.Transparency = transparency
		pt.Size = Vector3.new(width, height, segLen)
		pt.CFrame = rootCF * segLocalCF(angle, radius, 0)
		if doWeld then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = ringRoot
			weld.Part1 = pt
			weld.Parent = pt
		end
		store[#store + 1] = { part = pt, angle = angle, radius = radius, width = width, height = height, len = segLen, index = #store + 1 }
		return pt
	end

	local function hideRing()
		if ringModel then
			pcall(function() ringModel:Destroy() end)
		end
		ringModel, ringRoot, ringTier, ringBuiltR = nil, nil, nil, 0
		ringBaseSegs, ringGlowSegs, ringSpinArcs, ringSpinDots = {}, {}, {}, {}
	end

	local function buildRing(tier, radius)
		hideRing()
		local model = Instance.new("Model")
		model.Name = "HanxAutoParryRing"
		model.Parent = workspace
		local root = Instance.new("Part")
		root.Name = "RingRoot"
		root.Anchored = true
		root.CanCollide = false
		root.CanQuery = false
		root.CanTouch = false
		root.Transparency = 1
		root.Size = Vector3.new(0.2, 0.2, 0.2)
		root.Parent = model
		model.PrimaryPart = root
		ringModel, ringRoot, ringTier, ringBuiltR = model, root, tier, radius
		local rootCF = CFrame.new(0, 0, 0)

		if tier == "free" then
			-- [RING ENTENG] FREE: cincin polos tipis, 16 potong saja (dulu 28).
			local n = 16
			local len = 2 * radius * math.sin(math.pi / n) * 1.08
			for i = 1, n do
				local a = (i - 0.5) * (2 * math.pi / n)
				addRingSeg(ringBaseSegs, rootCF, model, a, radius, 0.13, 0.07, len, Color3.fromRGB(185, 155, 255), 0.32, true)
			end
			return
		end

		-- [RING ENTENG] VIP: ring berlapis + animasi berputar, tapi jumlah part
		-- dipangkas jauh (dulu 92 part, sekarang 20 + 10 + 9 + 4 = 43 part).
		-- Tampilan VIP tetap beda dari FREE: warna gradient jalan, glow berdenyut,
		-- dua busur berputar berlawanan arah, dan titik cahaya mengorbit.
		local nBase = 20
		local lenBase = 2 * radius * math.sin(math.pi / nBase) * 1.07
		for i = 1, nBase do
			local a = (i - 0.5) * (2 * math.pi / nBase)
			addRingSeg(ringBaseSegs, rootCF, model, a, radius, 0.22, 0.10, lenBase, ringColor(i / nBase), 0.05, true)
		end

		local rGlow = radius * 0.92
		local nGlow = 10
		local lenGlow = 2 * rGlow * math.sin(math.pi / nGlow) * 1.12
		for i = 1, nGlow do
			local a = (i - 0.5) * (2 * math.pi / nGlow)
			addRingSeg(ringGlowSegs, rootCF, model, a, rGlow, 0.10, 0.07, lenGlow, Color3.fromRGB(220, 190, 255), 0.45, true)
		end

		-- dua busur berputar (anchored, di-update per frame; tiap busur 4-5 potong)
		local arcDefs = {
			{ arcs = 1, segs = 5, radius = radius * 1.09, span = 1.05, width = 0.26, len = radius * 0.20, speed = 1.6, color = Color3.fromRGB(150, 240, 255), transparency = 0.05 },
			{ arcs = 1, segs = 4, radius = radius * 1.18, span = 0.85, width = 0.16, len = radius * 0.18, speed = -1.1, color = Color3.fromRGB(255, 140, 220), transparency = 0.15 },
		}
		for adIdx, ad in ipairs(arcDefs) do
			local arcStart = (adIdx - 1) * math.pi
			for j = 1, ad.segs do
				local pt = newRingPart(true, model)
				pt.Color = ad.color
				pt.Transparency = ad.transparency
				pt.Size = Vector3.new(ad.width, 0.09, ad.len)
				ringSpinArcs[#ringSpinArcs + 1] = {
					part = pt,
					base = arcStart + (j - 1) * ad.span / ad.segs,
					radius = ad.radius,
					speed = ad.speed,
				}
			end
		end

		-- titik cahaya berputar arah berlawanan (4 titik)
		local rDot = radius * 0.86
		for k = 1, 4 do
			local pt = newRingPart(true, model)
			pt.Color = Color3.fromRGB(255, 255, 255)
			pt.Transparency = 0.1
			pt.Size = Vector3.new(0.18, 0.18, 0.18)
			ringSpinDots[#ringSpinDots + 1] = { part = pt, base = (k - 1) * (2 * math.pi / 4), radius = rDot, speed = 2.2 }
		end
	end

	local function updateRingVisual(dt)
		local tier = activeTier()
		if not tier or not API.Enabled then
			if ringModel then hideRing() end
			return
		end
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum and hum.Health > 0) then
			if ringModel then hideRing() end
			return
		end
		local cfgTier = T[tier]
		local wantR = math.clamp((cfgTier and cfgTier.Range or 5) + pingBonus(), 2, 34)
		if ringTier ~= tier or not ringModel or not ringModel.Parent or math.abs(wantR - ringBuiltR) > 0.6 then
			buildRing(tier, wantR)
		end
		if not ringModel or not ringRoot then return end
		local center = hrp.Position + Vector3.new(0, -2.55, 0)
		local centerCF = CFrame.new(center)
		ringRoot.CFrame = centerCF

		if tier == "vip" then
			ringT = ringT + dt
			-- warna gradient berjalan
			if os.clock() - ringColorAt > 0.12 then
				ringColorAt = os.clock()
				local n = #ringBaseSegs
				for i = 1, n do
					local seg = ringBaseSegs[i]
					if seg and seg.part and seg.part.Parent then
						seg.part.Color = ringColor((i / n) + ringT * 0.12, 0.62, 1)
					end
				end
				local pulse = 0.42 + 0.18 * math.sin(ringT * 3.2)
				for i = 1, #ringGlowSegs do
					local seg = ringGlowSegs[i]
					if seg and seg.part and seg.part.Parent then
						seg.part.Transparency = pulse
					end
				end
			end
			-- arc berputar
			for _, arc in ipairs(ringSpinArcs) do
				local pt = arc.part
				if pt and pt.Parent then
					local a = arc.base + ringT * arc.speed
					pt.CFrame = centerCF * segLocalCF(a, arc.radius, 0.02)
				end
			end
			for _, dot in ipairs(ringSpinDots) do
				local pt = dot.part
				if pt and pt.Parent then
					local a = dot.base - ringT * dot.speed
					local pos = Vector3.new(math.cos(a) * dot.radius, 0.06, math.sin(a) * dot.radius)
					pt.CFrame = centerCF * CFrame.new(pos)
				end
			end
		end
	end

	local ringVisAcc, ringVisAt = 0, 0
	track(RunService.RenderStepped:Connect(function(dt)
		if not API.Alive then return end
		-- [FIX LAG] Visual ring cukup 30 fps (15 fps saat SlowMode), gerak tetap mulus.
		local nowVis = os.clock()
		ringVisAcc += (dt or 0.016)
		local minVisStep = FeatureState.SlowMode and 0.09 or 0.033
		if (nowVis - ringVisAt) < minVisStep then return end
		ringVisAt = nowVis
		local stepDt = math.min(ringVisAcc, 0.1)
		ringVisAcc = 0
		local ok = pcall(updateRingVisual, stepDt)
		if not ok then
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
	function API.SetFreeRange(v) T.free.Range = math.clamp(tonumber(v) or 5, 1, 15) end
	function API.SetFreeTiming(ms) T.free.TimingMs = math.clamp(tonumber(ms) or 150, 0, 400) end
	function API.SetVipRange(v) T.vip.Range = math.clamp(tonumber(v) or 5, 1, 30) end
	function API.SetVipTiming(ms) T.vip.TimingMs = math.clamp(tonumber(ms) or 150, 0, 400) end
	function API.SetVipHitbox(v) T.vip.Hitbox = (v == true) end
	function API.SetVipPing(ms) T.vip.PingExtraMs = math.clamp(tonumber(ms) or 0, 0, 150) end
	function API.GetClientCount()
		return #cachedParryControllers
	end
	function API.GetTier()
		return activeTier()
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
-- -- AUTO PARRY V2 (FREE + VIP) — attack-only trigger + anti fake hit + Killer FOV
-- ============================================================================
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

HanxAutoParryV2 = (function()
	local engine = {
		Enabled = false,
		Range = 7.5,
		DelayMs = 0,
		FaceSensitivity = 9,
		AggressiveMode = true,
		CircleVisible = true,
		AntiFakeHit = true,
		AntiBug = true,
		StrictBody = false,
		AnyDirection = false,
		PingComp = true,
		AutoDagger = true,
		BehindSurvivorMode = true,
		BehindDistanceMax = 7.5,
		BehindAngleDotMin = -0.35,
		AlwaysLength = 50,
		RangeColor = Color3.fromRGB(255, 255, 255),

		KillerFOV = {
			LineEnabled = false,
			SensorEnabled = false,
			AlwaysLength = 50,
			LineCol = Color3.fromRGB(248, 248, 255),
			AtkCol = Color3.fromRGB(199, 21, 133),
			AtkAnims = {
				[75258958842388] = true, [96744338559260] = true, [137846825408335] = true,
				[139928639611415] = true, [92098503722633] = true, [84093948968516] = true,
				[138045669415653] = true, [137688077908355] = true, [117886494230451] = true,
			},
			LineObjects = {},
			SensorObjects = {}
		},

		CustomIds = {},
		MatchKillerIds = {},
		State = {
			LastAttempt = 0,
			LastSuccess = 0,
			BusyUntil = 0,
			RotateLockUntil = 0,
			SeenAnimators = {},
			SeenModels = {},
			ActiveClient = nil,
			ClientModule = nil,
			ClientHooked = false,
			LastGcScan = 0,
			LastLobbyState = nil,
			HadActiveMatch = false,
			RingFolder = nil,
			RingSegments = {},
			AlertGui = nil
		}
	}
	local HanxAutoParry = engine
	local Players = Players or game:GetService("Players")
	local RunService = RunService or game:GetService("RunService")
	local Stats = Stats or game:GetService("Stats")
	local ReplicatedStorage = ReplicatedStorage or game:GetService("ReplicatedStorage")
	local ProximityPromptService = ProximityPromptService or game:GetService("ProximityPromptService")
	local LocalPlayer = LocalPlayer or Players.LocalPlayer

	local loops = {}
	local function unbindOne(key)
		local c = loops[key]
		if c then pcall(function() c:Disconnect() end); loops[key] = nil end
	end
	local function bindLoop(key, signal, fn)
		unbindOne(key)
		local conn = signal:Connect(fn)
		loops[key] = conn
		return conn
	end
	local function unbindLoop(key) unbindOne(key) end
	local trackConns = {}
	local function cleanupTrackConns()
		for i = 1, #trackConns do
			local c = trackConns[i]
			if c then pcall(function() c:Disconnect() end) end
		end
		table.clear(trackConns)
	end

	local LUNGE_IDS, SKIP_IDS = {}, {}
	for id in string.gmatch("71008020992570,72742711718023,72908958549833,73923929500477,74968262036854,75857500533792,76385865186777,76503974441748,77081789642514,78432063483146,78935059863801,79935565590141,79965656177566,80411309607666,82666958311998,83873880822918,84525330720658,85030641905220,89185525343404,92125118598365,92362656727126,92554564590253,96839438835309,99472251587670,102055678391920,104689417033027,105374834496520,109402730355822,111920872708571,112166042383605,112633191985365,112840768179724,113255068724446,115244153053858,117042998468241,117207742458428,118907603246885,119752564209631,121216847022485,121571390309073,122812055447896,123047897844134,123812278891591,124706657239027,124735239320776,125224839697689,126081405469607,126497551689502,126527634689050,126626340093785,126751859125353,128241974219045,129784271201071,130012819736632,130585295123651,130593238885843,132817836308238,133002120549396,133881825716964,133963973694098,134838390519433,135002183282873,135403091566760,135727476735024,136365031119137,137504605181913,137688077908355,137795837089724,137846825408335,138045669415653,138720291317243,117187218825161,105221485497534,86868198964957,134758728973154,132636403911470,125350153877085,2874840706,110850539331763,72042024,139369275981139,113691709436161,129626174716003,75618342544502,93902163029544,79310600168078,104540716539347,101636125032002,125430111937587,81963230963908,84926129581106,83333467665074,127417297154354,139845102938471,139912847561029,140028374651920,140192837465102,140384756192837,140519283746512,140692837461523,140847561928340,141029384756192,141283746519284", "([^,]+)") do
		LUNGE_IDS[id] = true
	end
	for id in string.gmatch("86266790353635,84093948968516,102746205979822,99210996402874,121108316060822,109928123357793,110466971021611,110355011987939,135181748009911,77210283630654,108211560927158,104192089592095,109257644640676,98163597193511,111223305405046,75258958842388,93136435416899,92098503722633,117886494230451", "([^,]+)") do
		SKIP_IDS[id] = true
	end

	local SPECIAL_NAMES = {
		["101443662521580"] = "Veil Spear Throw 1",
		["127622545856523"] = "Veil Spear Throw 2",
		["76744850905644"]  = "Myers Grab",
		["71001061734896"]  = "Take Out Spear",
		["129669521834246"] = "Put Away Spear"
	}

	local ALL_BODY_PARTS = {
		"Head", "UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso",
		"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg",
		"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg"
	}
	local UNIFIED_HITBOX_PAD = Vector3.new(2.2, 1.8, 2.2)
	local BASE_MAX_TIMEPOS = 1.25
	local BASE_MAX_DURATION = 1.45

	local promptState = { Holding = false, HoldSince = 0, UntilTime = 0 }
	pcall(function()
		if ProximityPromptService then
			ProximityPromptService.PromptButtonHoldBegan:Connect(function(_, plr)
				if plr == LocalPlayer then promptState.Holding = true; promptState.HoldSince = tick() end
			end)
			ProximityPromptService.PromptButtonHoldEnded:Connect(function(_, plr)
				if plr == LocalPlayer then promptState.Holding = false; promptState.UntilTime = math.max(promptState.UntilTime, tick() + 0.25) end
			end)
			ProximityPromptService.PromptTriggered:Connect(function(_, plr)
				if plr == LocalPlayer then promptState.Holding = false; promptState.UntilTime = tick() + 0.6 end
			end)
		end
	end)

	local function ensureHumanoidFree(char)
		local c = char or (LocalPlayer and LocalPlayer.Character)
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function()
				hum.AutoRotate = true
				if hum.PlatformStand then hum.PlatformStand = false end
			end)
		end
	end

	-- [FIX LAG] Cache status "diblokir" (Knocked/IsHooked/dll) per karakter, 0.15 dtk.
	local healthBlockCache = setmetatable({}, { __mode = "k" })
	local function hasAliveHealth(char)
		if not char or not char.Parent then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		local nowC = tick()
		local cached = healthBlockCache[char]
		local blocked
		if cached and (nowC - cached.at) < 0.08 then
			blocked = cached.blocked
		else
			blocked = false
			pcall(function()
				if char:GetAttribute("Knocked") or (LocalPlayer and LocalPlayer:GetAttribute("Knocked"))
					or char:GetAttribute("IsHooked") or (LocalPlayer and LocalPlayer:GetAttribute("IsHooked"))
					or char:GetAttribute("IsCarried") or (LocalPlayer and LocalPlayer:GetAttribute("IsCarried"))
					or char:GetAttribute("IsDead") or (LocalPlayer and LocalPlayer:GetAttribute("IsDead")) then
					blocked = true
				end
			end)
			healthBlockCache[char] = { at = nowC, blocked = blocked }
		end
		return not blocked
	end

	-- [FIX LAG] Status lobi / akhir match / peran killer tidak berubah tiap frame.
	-- Hasilnya di-cache sebentar supaya GetAttribute (pcall) tidak dipanggil ribuan kali.
	local _lobbyCacheAt, _lobbyCacheVal = 0, false
	local function kf_is_in_lobby()
		local nowC = tick()
		if (nowC - _lobbyCacheAt) < (FeatureState.SlowMode and 0.45 or 0.2) then return _lobbyCacheVal end
		local inLobby = false
		pcall(function()
			if workspace:GetAttribute("InLobby") == true or (LocalPlayer and LocalPlayer:GetAttribute("InLobby") == true) then
				inLobby = true
			end
		end)
		if not inLobby then
			local myTeam = (LocalPlayer and LocalPlayer.Team) and string.lower(LocalPlayer.Team.Name) or ""
			if myTeam == "" or string.find(myTeam, "lobby", 1, true) or string.find(myTeam, "spectat", 1, true) or string.find(myTeam, "none", 1, true) then
				inLobby = true
			end
		end
		_lobbyCacheAt, _lobbyCacheVal = nowC, inLobby
		return inLobby
	end

	local _matchEndCacheAt, _matchEndCacheVal = 0, false
	local function isMatchEnded()
		local nowC = tick()
		if (nowC - _matchEndCacheAt) < (FeatureState.SlowMode and 0.45 or 0.2) then return _matchEndCacheVal end
		local ended = false
		pcall(function()
			if workspace:GetAttribute("MatchEnded") == true or workspace:GetAttribute("RoundEnded") == true or workspace:GetAttribute("Intermission") == true then
				ended = true
			end
			local st = string.lower(tostring(workspace:GetAttribute("GameState") or workspace:GetAttribute("MatchState") or ""))
			if string.find(st, "end", 1, true) or string.find(st, "intermission", 1, true) or string.find(st, "lobby", 1, true) then
				ended = true
			end
		end)
		_matchEndCacheAt, _matchEndCacheVal = nowC, ended
		return ended
	end

	local _localKillerCacheAt, _localKillerCacheVal = 0, false
	local function isLocalKiller()
		local nowC = tick()
		if (nowC - _localKillerCacheAt) < 0.25 then return _localKillerCacheVal end
		local result = false
		if LocalPlayer and not kf_is_in_lobby() and not isMatchEnded() then
			local rolePlr, roleCh = "", ""
			local ch = LocalPlayer.Character
			pcall(function()
				rolePlr = string.lower(tostring(LocalPlayer:GetAttribute("Role") or ""))
				if ch then roleCh = string.lower(tostring(ch:GetAttribute("Role") or "")) end
			end)
			if rolePlr == "killer" or roleCh == "killer" then
				result = true
			elseif LocalPlayer.Team then
				local t = string.lower(LocalPlayer.Team.Name)
				if string.find(t, "killer", 1, true) or string.find(t, "slasher", 1, true) or string.find(t, "hunter", 1, true) or string.find(t, "monster", 1, true) then
					result = true
				end
			end
			if not result then
				local killersFolder = workspace:FindFirstChild("Killers")
				if killersFolder and ch and ch:IsDescendantOf(killersFolder) then result = true end
			end
		end
		_localKillerCacheAt, _localKillerCacheVal = nowC, result
		return result
	end

	local function kf_is_valid_killer(plr)
		if not plr or plr == LocalPlayer or not plr.Character then return false end
		if kf_is_in_lobby() then return false end
		local ch = plr.Character
		if not ch:FindFirstChild("Head") or not ch:FindFirstChild("HumanoidRootPart") then return false end
		local rolePlr, roleCh = "", ""
		local okRoleP, roleP = pcall(plr.GetAttribute, plr, "Role")
		if okRoleP and roleP ~= nil then rolePlr = string.lower(tostring(roleP)) end
		local okRoleC, roleC = pcall(ch.GetAttribute, ch, "Role")
		if okRoleC and roleC ~= nil then roleCh = string.lower(tostring(roleC)) end
		if rolePlr == "survivor" or rolePlr == "lobby" or rolePlr == "spectator"
			or roleCh == "survivor" or roleCh == "lobby" or roleCh == "spectator" then
			return false
		end
		if plr.Team then
			local t = string.lower(plr.Team.Name)
			if string.find(t, "survivor", 1, true) or string.find(t, "lobby", 1, true) or string.find(t, "spectat", 1, true) or string.find(t, "none", 1, true) then
				return false
			end
			if string.find(t, "killer", 1, true) or string.find(t, "slasher", 1, true) or string.find(t, "hunter", 1, true) or string.find(t, "monster", 1, true) then
				return true
			end
		end
		if rolePlr == "killer" or roleCh == "killer" then return true end
		local killersFolder = workspace:FindFirstChild("Killers")
		if killersFolder and ch:IsDescendantOf(killersFolder) then return true end
		return false
	end

	function HanxAutoParry:GetPingSec()
		if not self.PingComp then return 0 end
		-- [FIX LAG] Ping tidak berubah tiap frame; cache 0.5 dtk (hemat FindFirstChild + pcall).
		local st = self.State
		local nowP = tick()
		-- [PRESISI] Cache hanya 0.1 dtk (cukup untuk panggilan ganda dalam frame yang sama),
		-- supaya kompensasi ping langsung ikut berubah kalau ping naik/turun.
		if st.PingCacheAt and (nowP - st.PingCacheAt) < 0.1 then return st.PingCacheVal end
		local pingMs = 0
		pcall(function()
			local net = Stats and Stats:FindFirstChild("Network")
			local ssi = net and net:FindFirstChild("ServerStatsItem")
			local dp = ssi and ssi:FindFirstChild("Data Ping")
			if dp and type(dp.GetValue) == "function" then pingMs = tonumber(dp:GetValue()) or 0 end
		end)
		if pingMs <= 0 then
			pcall(function()
				if LocalPlayer and type(LocalPlayer.GetNetworkPing) == "function" then
					pingMs = (LocalPlayer:GetNetworkPing() or 0) * 1000
				end
			end)
		end
		local pingSecVal = math.clamp(pingMs, 0, 500) / 1000
		st.PingCacheAt, st.PingCacheVal = nowP, pingSecVal
		return pingSecVal
	end

	local function getUnifiedBodyBounds(myChar, fallbackHRP)
		local minX, minY, minZ = math.huge, math.huge, math.huge
		local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
		local foundAny = false
		for i = 1, #ALL_BODY_PARTS do
			local part = myChar and myChar:FindFirstChild(ALL_BODY_PARTS[i])
			if part and part:IsA("BasePart") then
				foundAny = true
				local cf, half = part.CFrame, part.Size * 0.5
				local sx = math.abs(cf.XVector.X) * half.X + math.abs(cf.YVector.X) * half.Y + math.abs(cf.ZVector.X) * half.Z
				local sy = math.abs(cf.XVector.Y) * half.X + math.abs(cf.YVector.Y) * half.Y + math.abs(cf.ZVector.Y) * half.Z
				local sz = math.abs(cf.XVector.Z) * half.X + math.abs(cf.YVector.Z) * half.Y + math.abs(cf.ZVector.Z) * half.Z
				local p = cf.Position
				minX = math.min(minX, p.X - sx); maxX = math.max(maxX, p.X + sx)
				minY = math.min(minY, p.Y - sy); maxY = math.max(maxY, p.Y + sy)
				minZ = math.min(minZ, p.Z - sz); maxZ = math.max(maxZ, p.Z + sz)
			end
		end
		if not foundAny and fallbackHRP then
			local p = fallbackHRP.Position
			minX, maxX = p.X - 1.8, p.X + 1.8
			minY, maxY = p.Y - 3.0, p.Y + 2.6
			minZ, maxZ = p.Z - 1.8, p.Z + 1.8
		elseif not foundAny then
			return nil
		end
		local padX, padY, padZ = UNIFIED_HITBOX_PAD.X * 0.5, UNIFIED_HITBOX_PAD.Y * 0.5, UNIFIED_HITBOX_PAD.Z * 0.5
		local bMin = Vector3.new(minX - padX, minY - padY, minZ - padZ)
		local bMax = Vector3.new(maxX + padX, maxY + padY, maxZ + padZ)
		return { Min = bMin, Max = bMax, Center = (bMin + bMax) * 0.5 }
	end

	local function checkSweptHitbox(myChar, myHRP, startPos, endPos, maxBoxDist)
		local box = getUnifiedBodyBounds(myChar, myHRP)
		if not box then return false end
		local steps = 8
		for s = 0, steps do
			local pt = startPos:Lerp(endPos, s / steps)
			local clamped = Vector3.new(
				math.clamp(pt.X, box.Min.X, box.Max.X),
				math.clamp(pt.Y, box.Min.Y, box.Max.Y),
				math.clamp(pt.Z, box.Min.Z, box.Max.Z)
			)
			local inside = (pt.X >= box.Min.X and pt.X <= box.Max.X)
				and (pt.Y >= box.Min.Y and pt.Y <= box.Max.Y)
				and (pt.Z >= box.Min.Z and pt.Z <= box.Max.Z)
			if inside or (pt - clamped).Magnitude <= maxBoxDist then
				return true
			end
		end
		return false
	end

	local function hasParryTool()
		local char = LocalPlayer and LocalPlayer.Character
		local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
		if char then
			local children = char:GetChildren()
			for i = 1, #children do
				local child = children[i]
				if child:IsA("Tool") then
					local n = string.lower(child.Name)
					if string.find(n, "parry", 1, true) or string.find(n, "dagger", 1, true) then
						return child
					end
				end
			end
		end
		if backpack then
			local children = backpack:GetChildren()
			for i = 1, #children do
				local child = children[i]
				if child:IsA("Tool") then
					local n = string.lower(child.Name)
					if string.find(n, "parry", 1, true) or string.find(n, "dagger", 1, true) then
						return child
					end
				end
			end
		end
		local eq = ""
		if LocalPlayer then
			local okEq, eqRaw = pcall(LocalPlayer.GetAttribute, LocalPlayer, "EquippedItem")
			if okEq and eqRaw ~= nil then eq = string.lower(tostring(eqRaw)) end
		end
		if string.find(eq, "parry", 1, true) or string.find(eq, "dagger", 1, true) then return true end
		return nil
	end

	local isKillerContextChar

	-- [FIX LAG2] Baca state AnimationTrack lewat satu fungsi bernama (bukan closure baru
	-- tiap panggilan). Ini dipanggil tiap frame saat ada serangan; di LuaProtect,
	-- membuat closure + pcall berulang itu mahal.
	local function readTrackInfo(track)
		local aid = string.match(tostring(track.Animation and track.Animation.AnimationId or ""), "%d+") or ""
		return track.IsPlaying, track.Speed or 1, track.TimePosition or 0, aid
	end

	function HanxAutoParry:HasActiveAttackAnim(char, explicitTrack)
		if explicitTrack then
			local ok, isPlay, spd, tp, id = pcall(readTrackInfo, explicitTrack)
			if ok and isPlay and spd > 0.05 and tp >= 0 and id ~= "" and self:IsAttackAnim(id) then
				return true
			end
		end
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if ok and type(tracks) == "table" then
				for i = 1, #tracks do
					local tr = tracks[i]
					local okT, isPlay, spd, tp, id = pcall(readTrackInfo, tr)
					if okT and isPlay and spd > 0.05 and tp >= 0 and id ~= "" and not SKIP_IDS[id] and not SPECIAL_NAMES[id] and self:IsAttackAnim(id) then
						return true
					end
				end
			end
		end
		return false
	end

	function HanxAutoParry:FindNearestSurvivorTarget(myHRP)
		if not myHRP or kf_is_in_lobby() or isMatchEnded() then return nil, math.huge end
		local bestChar, bestDist = nil, math.huge
		local maxBehindDist = math.max(tonumber(self.BehindDistanceMax) or 7.5, tonumber(self.Range) or 7.5)
		local myChar = LocalPlayer and LocalPlayer.Character
		local myPos = myHRP.Position

		local plrs = Players:GetPlayers()
		for i = 1, #plrs do
			local plr = plrs[i]
			if plr ~= LocalPlayer and not kf_is_valid_killer(plr) then
				local sChar = plr.Character
				if sChar and sChar ~= myChar then
					local sHRP = sChar:FindFirstChild("HumanoidRootPart")
					if sHRP and hasAliveHealth(sChar) then
						local dist = (sHRP.Position - myPos).Magnitude
						if dist <= maxBehindDist and dist < bestDist then
							bestChar = sChar
							bestDist = dist
						end
					end
				end
			end
		end

		local survFolder = workspace:FindFirstChild("Survivors")
		if survFolder then
			local kids = survFolder:GetChildren()
			for i = 1, #kids do
				local model = kids[i]
				if model:IsA("Model") and model ~= myChar then
					local sHRP = model:FindFirstChild("HumanoidRootPart")
					if sHRP and hasAliveHealth(model) then
						local dist = (sHRP.Position - myPos).Magnitude
						if dist <= maxBehindDist and dist < bestDist then
							bestChar = model
							bestDist = dist
						end
					end
				end
			end
		end

		return bestChar, bestDist
	end

	function HanxAutoParry:IsBehindSurvivor(myHRP, survChar)
		if not self.BehindSurvivorMode or not myHRP or not survChar then return false end
		local sHRP = survChar:FindFirstChild("HumanoidRootPart")
		if not sHRP then return false end
		local dist = (sHRP.Position - myHRP.Position).Magnitude
		local maxDist = math.max(tonumber(self.BehindDistanceMax) or 7.5, tonumber(self.Range) or 7.5)
		if dist > maxDist then return false end

		local sForward = Vector3.new(sHRP.CFrame.LookVector.X, 0, sHRP.CFrame.LookVector.Z)
		local killerToSurv = Vector3.new(sHRP.Position.X - myHRP.Position.X, 0, sHRP.Position.Z - myHRP.Position.Z)
		if sForward.Magnitude < 0.05 or killerToSurv.Magnitude < 0.05 then return true end

		local behindDot = sForward.Unit:Dot(killerToSurv.Unit)
		return behindDot >= (tonumber(self.BehindAngleDotMin) or -0.35)
	end

	local function isGenuineAttackState(self, char, track)
		if track then
			local ok, isPlay, spd, tp, id = pcall(readTrackInfo, track)
			if not ok or not isPlay or spd <= 0.05 or tp < 0 then
				return false
			end
			if id == "" or SKIP_IDS[id] or SPECIAL_NAMES[id] or not self:IsAttackAnim(id) then
				return false
			end
			return true
		end
		return self:HasActiveAttackAnim(char, nil)
	end

	function HanxAutoParry:IsThreatInRange(killerHRP, myHRP, vel, killerChar, track)
		if not killerHRP or not myHRP or kf_is_in_lobby() or isMatchEnded() then return false end
		local myChar = LocalPlayer and LocalPlayer.Character
		if not hasAliveHealth(myChar) then return false end

		local pingSec = self:GetPingSec()
		local kVel = vel or killerHRP.AssemblyLinearVelocity
		local flatVel = Vector3.new(kVel.X, 0, kVel.Z)
		local toMe = myHRP.Position - killerHRP.Position
		local flatToMe = Vector3.new(toMe.X, 0, toMe.Z)
		local approachSpeed = (flatToMe.Magnitude > 0.15 and flatVel.Magnitude > 0.25) and flatVel:Dot(flatToMe.Unit) or 0

		local kLookFlat = Vector3.new(killerHRP.CFrame.LookVector.X, 0, killerHRP.CFrame.LookVector.Z)
		local facingDot = (kLookFlat.Magnitude > 0.05 and flatToMe.Magnitude > 0.15) and kLookFlat.Unit:Dot(flatToMe.Unit) or 1

		local isBehindOrNotFacing = (facingDot < 0.15) or (killerChar and self:IsBehindSurvivor(myHRP, killerChar) and facingDot < 0.35)
		if isBehindOrNotFacing then
			if not isGenuineAttackState(self, killerChar, track) then
				return false
			end
			if self.StrictBody then
				-- VIP: anti fake hit tetap jalan (killer harus mengarah ke kita, bukan ayunan ke arah lain),
				-- tapi tidak perlu nunggu killer mendekat dulu supaya timing tetap cepat.
				if facingDot < 0.05 or approachSpeed < -0.5 then
					return false
				end
			elseif self.AntiFakeHit and (approachSpeed < 0.25 or facingDot < -0.1) then
				return false
			end
		end

		local hasAttackTrack = isGenuineAttackState(self, killerChar, track)
		if self.AntiFakeHit and not hasAttackTrack then
			return false
		end

		if self.AntiFakeHit then
			if self.StrictBody then
				-- VIP: tolak fake hit / lunge yang tidak mengarah ke kita atau menjauh.
				if facingDot < 0.05 or approachSpeed < -0.5 then
					return false
				end
			elseif approachSpeed < -1.0 or facingDot < -0.20 then
				-- Free: killer harus benar-benar mengarah/mendekat ke kita.
				return false
			end
			if flatVel.Magnitude < 0.15 and not hasAttackTrack then
				return false
			end
		end

		if isLocalKiller() and self.AutoDagger and killerChar and self:IsBehindSurvivor(myHRP, killerChar) then
			if not isGenuineAttackState(self, LocalPlayer.Character, nil) then
				return false
			end
			local myLook = Vector3.new(myHRP.CFrame.LookVector.X, 0, myHRP.CFrame.LookVector.Z)
			local toSurv = Vector3.new(killerHRP.Position.X - myHRP.Position.X, 0, killerHRP.Position.Z - myHRP.Position.Z)
			if (not self.AnyDirection) and myLook.Magnitude > 0.05 and toSurv.Magnitude > 0.15 then
				if myLook.Unit:Dot(toSurv.Unit) < 0.30 then
					return false
				end
			end
		end

		local rawDist = (killerHRP.Position - myHRP.Position).Magnitude
		local strikeReach = math.clamp(tonumber(self.Range) or 7.5, 4.0, 13.0)
		if rawDist > strikeReach then
			return false
		end

		local predHorizon = self.PingComp and math.clamp(pingSec * 0.85 + 0.03, 0.03, 0.14) or 0.04
		local posRaw = killerHRP.Position
		local posPred = posRaw + (kVel * predHorizon)

		if kLookFlat.Magnitude > 0.05 then
			posPred = posPred + (kLookFlat.Unit * math.clamp(kVel.Magnitude * 0.03, 0.15, 1.2))
		end

		local maxBoxDist = self.PingComp and math.clamp(3.6 + pingSec * 2.0, 3.6, 4.8) or 3.6
		if self.AnyDirection then maxBoxDist = maxBoxDist + 0.4 end
		local hitNow = checkSweptHitbox(myChar, myHRP, posRaw, posPred, maxBoxDist)
		-- VIP strict: kalau badan kita tidak terancam hitbox, tolak total (tidak ada parry/dagger meleset).
		if self.StrictBody then
			if not hitNow then return false end
		elseif not hitNow then
			local distPred = (posPred - myHRP.Position).Magnitude
			if math.min(rawDist, distPred) > strikeReach then
				return false
			end
		end

		return true
	end

	local function ownedTool(tool)
		if typeof(tool) ~= "Instance" then return false end
		local char = LocalPlayer and LocalPlayer.Character
		local bp = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
		return (char and tool:IsDescendantOf(char)) or (bp and tool:IsDescendantOf(bp))
	end

	local function isValidParryClient(c)
		if type(c) ~= "table" or type(c.Parry) ~= "function" or not c.tool or not ownedTool(c.tool) then return false end
		local char = LocalPlayer and LocalPlayer.Character
		if char and c.character and c.character ~= char and type(c._bindCharacter) ~= "function" then return false end
		return true
	end

	function HanxAutoParry:ResolveClient(forceRescan)
		local st = self.State
		local char = LocalPlayer and LocalPlayer.Character
		if not forceRescan then
			if isValidParryClient(st.ActiveClient) then return st.ActiveClient end
			if isValidParryClient(_G.HanxActiveParryClient) then
				st.ActiveClient = _G.HanxActiveParryClient
				return st.ActiveClient
			end
		end
		if not st.ClientModule then
			pcall(function()
				local M = ReplicatedStorage:FindFirstChild("Modules")
				local I = M and M:FindFirstChild("Items")
				local P = I and I:FindFirstChild("ParryingDagger")
				local PC = P and P:FindFirstChild("ParryClient")
				if PC and type(require) == "function" then st.ClientModule = require(PC) end
			end)
		end
		if type(st.ClientModule) == "table" and not st.ClientHooked then
			st.ClientHooked = true
			pcall(function()
				local origNew = st.ClientModule.new
				if type(origNew) == "function" then
					st.ClientModule.new = function(...)
						local c = origNew(...)
						st.ActiveClient = c
						_G.HanxActiveParryClient = c
						return c
					end
				end
			end)
		end
		if type(getgc) == "function" and (tick() - (st.LastGcScan or 0) > (FeatureState.SlowMode and 20 or 8)) then
			st.LastGcScan = tick()
			local ok, gc = pcall(getgc, true)
			if ok and type(gc) == "table" then
				local fallbackMatch = nil
				for i = 1, #gc do
					local obj = gc[i]
					if isValidParryClient(obj) and (obj.parryEvent or obj.daggerFolder or obj.tool) then
						fallbackMatch = obj
						if char and obj.character == char then
							st.ActiveClient = obj
							_G.HanxActiveParryClient = obj
							return obj
						end
					end
				end
				if fallbackMatch then
					st.ActiveClient = fallbackMatch
					_G.HanxActiveParryClient = fallbackMatch
					return fallbackMatch
				end
			end
		end
		return isValidParryClient(st.ActiveClient) and st.ActiveClient or nil
	end

	function HanxAutoParry:FallbackParry(killerChar)
		if not hasParryTool() then return false end
		local char = LocalPlayer and LocalPlayer.Character
		local myHRP = char and char:FindFirstChild("HumanoidRootPart")
		if not hasAliveHealth(char) or not myHRP or not killerChar or not killerChar.Parent then return false end
		local kHRP = killerChar:FindFirstChild("HumanoidRootPart")
		if not kHRP or not self:IsThreatInRange(kHRP, myHRP, kHRP.AssemblyLinearVelocity, killerChar, nil) then return false end

		local fired = false
		pcall(function()
			local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local mob = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor") or pg:FindFirstChild("Killer-mob") or pg:FindFirstChild("Killer"))
			local ctrl = mob and mob:FindFirstChild("Controls")
			local btn = ctrl and (ctrl:FindFirstChild("Gui-mob") or ctrl:FindFirstChild("action"))
			if btn then
				if type(firesignal) == "function" then
					pcall(function() firesignal(btn.MouseButton1Down) end)
					task.defer(function() pcall(function() firesignal(btn.MouseButton1Up) end) end)
					fired = true
				end
				if type(getconnections) == "function" then
					local evs = { "MouseButton1Down", "MouseButton1Up" }
					for i = 1, #evs do
						local ok, conns = pcall(function() return getconnections(btn[evs[i]]) end)
						if ok and type(conns) == "table" then
							for j = 1, #conns do pcall(function() conns[j]:Fire(); fired = true end) end
						end
					end
				end
			end
		end)
		if not fired then
			pcall(function()
				local tool = hasParryTool()
				if typeof(tool) == "Instance" and tool:IsA("Tool") then
					if tool.Parent ~= char then tool.Parent = char end
					if type(tool.Activate) == "function" then
						tool:Activate()
						fired = true
					end
				end
			end)
		end
		return fired
	end

	local ACTION_KW = { "repair", "generator", "unhook", "hooking", "rescu", "gate", "vault", "pallet", "dropping", "interact", "opening" }
	local ANIM_KW = { "repair", "generator", "unhook", "rescue", "hook", "gate", "exit", "vault", "window", "pallet", "drop" }

	local function hasActionAttr(inst)
		local ok, attrs = pcall(function() return inst:GetAttributes() end)
		if not ok or type(attrs) ~= "table" then return false end
		for k, v in pairs(attrs) do
			if v == true then
				local n = string.lower(tostring(k))
				if not (string.find(n, "^can") or string.find(n, "^has") or string.find(n, "^allow")) then
					for i = 1, #ACTION_KW do
						if string.find(n, ACTION_KW[i], 1, true) then return true end
					end
				end
			end
		end
		return false
	end

	function HanxAutoParry:IsBusyDoingAction()
		local t = tick()
		if t < promptState.UntilTime then return true end
		if promptState.Holding and (t - promptState.HoldSince) < 15 then return true end
		local char = LocalPlayer and LocalPlayer.Character
		if not char then return false end
		if hasActionAttr(char) or (LocalPlayer and hasActionAttr(LocalPlayer)) then return true end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if ok and type(tracks) == "table" then
				for i = 1, #tracks do
					local tr = tracks[i]
					local s = ""
					pcall(function()
						local p = tr.Priority
						if p == Enum.AnimationPriority.Action or p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4 then
							s = string.lower(tostring(tr.Name) .. " " .. tostring(tr.Animation and tr.Animation.Name or ""))
						end
					end)
					if s ~= "" and not string.find(s, "parry", 1, true) and not string.find(s, "dagger", 1, true) then
						for j = 1, #ANIM_KW do
							if string.find(s, ANIM_KW[j], 1, true) then return true end
						end
					end
				end
			end
		end
		return false
	end

	function HanxAutoParry:FaceKillerBriefly(killerChar)
		local char = LocalPlayer and LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		self.State.RotateLockUntil = tick() + 0.03
		pcall(function()
			hum.AutoRotate = true
			if hum.PlatformStand then hum.PlatformStand = false end
		end)
	end

	function HanxAutoParry:ExecuteNow(killerChar, track)
		self.AntiFakeHit = true
		if not self.Enabled then return false end
		local st = self.State
		local now = tick()
		if now < st.BusyUntil or (now - st.LastAttempt) < 0.008 or (now - st.LastSuccess) < 0.06 then return false end
		if not hasParryTool() or self:IsBusyDoingAction() then return false end
		local char = LocalPlayer and LocalPlayer.Character
		local myHRP = char and char:FindFirstChild("HumanoidRootPart")
		if not hasAliveHealth(char) or not myHRP then return false end
		if not killerChar or not killerChar.Parent then return false end
		local kHRP = killerChar:FindFirstChild("HumanoidRootPart")
		if not kHRP or not self:IsThreatInRange(kHRP, myHRP, kHRP.AssemblyLinearVelocity, killerChar, track) then return false end

		st.LastAttempt = now
		st.BusyUntil = now + 0.03

		-- VIP AnyDirection: putar badan menghadap killer sebentar supaya parry kena dari arah mana pun.
		if self.AnyDirection and kHRP then
			pcall(function()
				local myPos = myHRP.Position
				local kPos = kHRP.Position
				local flat = Vector3.new(kPos.X - myPos.X, 0, kPos.Z - myPos.Z)
				if flat.Magnitude > 0.1 then
					myHRP.CFrame = CFrame.lookAt(myPos, Vector3.new(kPos.X, myPos.Y, kPos.Z))
				end
			end)
		end

		local client = self:ResolveClient(false)
		if client then
			local ok, res = pcall(function()
				if client.character ~= char and type(client._bindCharacter) == "function" then
					pcall(function() client:_bindCharacter(char) end)
				end
				return client:Parry()
			end)
			if ok and res ~= false then
				st.LastSuccess = tick()
				self:FaceKillerBriefly(killerChar)
				return true
			end
			local fresh = self:ResolveClient(true)
			if fresh and fresh ~= client then
				local ok2, res2 = pcall(function()
					if fresh.character ~= char and type(fresh._bindCharacter) == "function" then
						pcall(function() fresh:_bindCharacter(char) end)
					end
					return fresh:Parry()
				end)
				if ok2 and res2 ~= false then
					st.LastSuccess = tick()
					self:FaceKillerBriefly(killerChar)
					return true
				end
			end
			local okFb, resFb = pcall(function() return self:FallbackParry(killerChar) end)
			if okFb and resFb then
				st.LastSuccess = tick()
				self:FaceKillerBriefly(killerChar)
				return true
			end
			ensureHumanoidFree(char)
			return false
		end

		local okFb, resFb = pcall(function() return self:FallbackParry(killerChar) end)
		if okFb and resFb then
			st.LastSuccess = tick()
			self:FaceKillerBriefly(killerChar)
			return true
		end
		ensureHumanoidFree(char)
		return false
	end

	function HanxAutoParry:TriggerDelayed(killerChar, track)
		if not self.Enabled or not hasParryTool() then return false end
		local rawSec = math.clamp(tonumber(self.DelayMs) or 0, -200, 350) / 1000
		local pingComp = self.PingComp and (self:GetPingSec() * 0.85) or 0

		-- Timing pas frame kena: jangan parry di awal animasi. Tunggu sampai animasi mendekati
		-- momen pukulan (TimePosition), baru tambah Delay + kompensasi ping milik user.
		-- VIP: pantau kontak tiap frame. Dagger baru keluar saat serangan benar-benar valid
		-- mengenai badan kita (killer sudah masuk jarak kontak / frame pukulan), jadi tidak
		-- keluar keduluan dan tidak telat.
		if self.StrictBody then
			local startT = tick()
			task.spawn(function()
				local extraDelay = rawSec - pingComp
				local earlyShift = extraDelay < 0 and extraDelay or 0
				local lateWait = extraDelay > 0 and extraDelay or 0
				while true do
					if not self.Enabled or not hasParryTool() then return end
					if track and not track.IsPlaying then return end
					if not killerChar or not killerChar.Parent then return end
					local myChar = LocalPlayer and LocalPlayer.Character
					local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
					local kHRP = killerChar:FindFirstChild("HumanoidRootPart")
					if not hasAliveHealth(myChar) or not myHRP or not kHRP then return end
					local tpNow = 0
					if track then
						local okTp, _, _, tpVal = pcall(readTrackInfo, track)
						if okTp then tpNow = tpVal or 0 end
					end
					if tpNow > 0.95 or (tick() - startT) > 1.1 then return end
					local pingNow = self:GetPingSec()
					local rawDist = (kHRP.Position - myHRP.Position).Magnitude
					-- Jangkauan serangan killer di game ini sekitar 4-5 studs dari badan, jadi jangan
					-- tunggu terlalu mepet. Cukup animasi sudah jalan sedikit + badan valid (IsThreatInRange).
					local contactDist = 4.6 + math.clamp(pingNow * 1.5, 0, 0.8) + (earlyShift < 0 and (-earlyShift * 6) or 0)
					local inContact = (rawDist <= contactDist) and (tpNow >= math.max(0, 0.06 + earlyShift))
					local atStrike = tpNow >= math.max(0, 0.20 + earlyShift)
					if inContact or atStrike then
						if self:IsThreatInRange(kHRP, myHRP, kHRP.AssemblyLinearVelocity, killerChar, track) then
							if lateWait > 0.012 then task.wait(lateWait) end
							if self:ExecuteNow(killerChar, track) then return end
						end
					end
					RunService.Heartbeat:Wait()
				end
			end)
			return true
		end
		local tp = 0
		if track then
			local okTp0, _, _, tpVal0 = pcall(readTrackInfo, track)
			if okTp0 then tp = tpVal0 or 0 end
		end
		-- Free: tunggu sampai animasi serangan mendekati frame pukulan.
		local strikeSec = 0.22
		local untilStrike = math.max(0, strikeSec - tp)
		local delaySec = math.max(0, untilStrike + rawSec - pingComp)
		if delaySec <= 0.012 then return self:ExecuteNow(killerChar, track) end

		local waitStart = tick()
		task.spawn(function()
			task.wait(delaySec)
			-- Anti-miss: coba ulang selama animasi masih jalan; saat dikejar killer, ulangi
			-- sampai mendekati akhir waktu serangan supaya tidak lewat begitu saja.
			for _ = 1, 8 do
				if not self.Enabled or not hasParryTool() then return end
				if track and not track.IsPlaying then return end
				if not killerChar or not killerChar.Parent then return end
				if track then
					local tpNow = 0
					local okTp2, _, _, tpVal2 = pcall(readTrackInfo, track)
					if okTp2 then tpNow = tpVal2 or 0 end
					if tpNow > 0.95 then return end
				end
				local myChar = LocalPlayer and LocalPlayer.Character
				local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
				local kHRP = killerChar:FindFirstChild("HumanoidRootPart")
				if not hasAliveHealth(myChar) or not myHRP or not kHRP then return end
				if not self:IsThreatInRange(kHRP, myHRP, kHRP.AssemblyLinearVelocity, killerChar, track) then
					if track and track.IsPlaying and (tick() - waitStart) < 0.9 then
						task.wait(0.025)
						continue
					end
					return
				end
				if self:ExecuteNow(killerChar, track) then return end
				task.wait(0.03)
			end
		end)
		return true
	end

	function HanxAutoParry:IsAttackAnim(id)
		if SKIP_IDS[id] or SPECIAL_NAMES[id] then return false end
		return LUNGE_IDS[id] == true or self.CustomIds[id] == true
	end

	local function stepTrackMonitor(self, track, char, info)
		self.AntiFakeHit = true
		if info.triggered or not self.Enabled or not track or not track.IsPlaying or not char or not char.Parent then
			return false
		end
		local okTpS, _, _, tpS = pcall(readTrackInfo, track)
		local tp = (okTpS and tpS) or 0
		if tp > info.maxTimePos or (tick() - info.startT) >= info.maxDur then return false end

		local myChar = LocalPlayer and LocalPlayer.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local kHRP = char:FindFirstChild("HumanoidRootPart")
		if not hasAliveHealth(myChar) then return false end
		if kHRP then
			local now = tick()
			local pos = kHRP.Position
			if info.lastPos and now > info.lastT then
				local v = (pos - info.lastPos) / (now - info.lastT)
				info.velEst = info.velEst and (info.velEst * 0.35 + v * 0.65) or v
			else
				info.velEst = kHRP.AssemblyLinearVelocity
			end
			info.lastPos = pos
			info.lastT = now
		end

		if myHRP and kHRP and self:IsThreatInRange(kHRP, myHRP, info.velEst, char, track) then
			if self:TriggerDelayed(char, track) then
				info.triggered = true
				return false
			end
		end
		return true
	end

	function HanxAutoParry:HandleTrack(track, char)
		self.AntiFakeHit = true
		if not self.Enabled or not track or not char or not char.Parent or not hasAliveHealth(LocalPlayer and LocalPlayer.Character) then
			return
		end
		local id = ""
		local okHId, _, _, _, idH = pcall(readTrackInfo, track)
		if okHId then id = idH or "" end
		if id == "" or SKIP_IDS[id] or SPECIAL_NAMES[id] then return end
		if string.find(string.lower(tostring(char.Name or "")), "veil", 1, true) then
			local s = ""
			pcall(function() s = string.lower(tostring(track.Name or "") .. " " .. tostring(track.Animation and track.Animation.Name or "")) end)
			if string.find(s, "spear", 1, true) or string.find(s, "throw", 1, true) or string.find(s, "charge", 1, true) then return end
		end
		if not self:IsAttackAnim(id) then return end

		local pingSec = self:GetPingSec()
		local maxTimePos = math.min(0.65, BASE_MAX_TIMEPOS) + (pingSec * 0.15)
		local maxDur = math.min(0.85, BASE_MAX_DURATION) + (pingSec * 0.15)
		local okHt, _, _, tpH = pcall(readTrackInfo, track)
		local timePos = (okHt and tpH) or 0
		if timePos > maxTimePos then return end

		local myChar0 = LocalPlayer and LocalPlayer.Character
		local myHRP0 = myChar0 and myChar0:FindFirstChild("HumanoidRootPart")
		local kHRP0 = char:FindFirstChild("HumanoidRootPart")
		if myChar0 and myHRP0 and kHRP0 and self:IsThreatInRange(kHRP0, myHRP0, kHRP0.AssemblyLinearVelocity, char, track) then
			if self:TriggerDelayed(char, track) then return end
		end

		local info = {
			startT = tick(), lastPos = nil, lastT = 0, velEst = nil,
			maxTimePos = maxTimePos, maxDur = maxDur, triggered = false
		}
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not stepTrackMonitor(self, track, char, info) then
				if conn then conn:Disconnect(); conn = nil end
			end
		end)
		trackConns[#trackConns + 1] = conn
	end

	local function isSafeAutoKillerAnim(track, char)
		if not track then return false end
		local id, name, prio = "", "", nil
		pcall(function()
			id = string.match(tostring(track.Animation and track.Animation.AnimationId or ""), "%d+") or ""
			name = string.lower(tostring(track.Name or "") .. " " .. tostring(track.Animation and track.Animation.Name or ""))
			prio = track.Priority
		end)
		if id == "" or SKIP_IDS[id] or SPECIAL_NAMES[id] then return false end
		for _, bad in ipairs({
			"idle", "walk", "run", "sprint", "strafe", "jump", "fall", "land",
			"swim", "climb", "sit", "crouch", "emote", "dance", "stun", "carry",
			"hook", "generator", "repair", "vault", "pallet", "spear", "throw"
		}) do
			if string.find(name, bad, 1, true) then
				return false
			end
		end
		for _, kw in ipairs({
			"attack", "slash", "swing", "hit", "lunge", "strike", "stab", "cleave", "chop", "bite", "claw"
		}) do
			if string.find(name, kw, 1, true) then
				return true
			end
		end
		if prio == Enum.AnimationPriority.Action or prio == Enum.AnimationPriority.Action2
			or prio == Enum.AnimationPriority.Action3 or prio == Enum.AnimationPriority.Action4 then
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local spd = hum and hum.WalkSpeed or 16
			if spd >= 14 then
				return true
			end
		end
		return false
	end

	function HanxAutoParry:AutoDiscoverKillerAnim(track, char)
		if not track or not char then return end
		local id = ""
		local okAId, _, _, _, idA = pcall(readTrackInfo, track)
		if okAId then id = idA or "" end
		if id == "" or LUNGE_IDS[id] or SKIP_IDS[id] or SPECIAL_NAMES[id] then return end
		if isSafeAutoKillerAnim(track, char) and isKillerContextChar and isKillerContextChar(char) then
			self:AddAttackId(id, char, true)
		end
	end

	function HanxAutoParry:HookAnimator(animator, char)
		if not animator or self.State.SeenAnimators[animator] then return end
		self.State.SeenAnimators[animator] = true
		pcall(function()
			animator.AnimationPlayed:Connect(function(track)
				pcall(function()
					self:AutoDiscoverKillerAnim(track, char)
					self:HandleTrack(track, char)
				end)
			end)
			local playing = animator:GetPlayingAnimationTracks()
			for i = 1, #playing do
				pcall(function()
					self:AutoDiscoverKillerAnim(playing[i], char)
					self:HandleTrack(playing[i], char)
				end)
			end
		end)
	end

	function HanxAutoParry:HookKillerModel(char)
		if not char or self.State.SeenModels[char] then return end
		self.State.SeenModels[char] = true
		local function bindChild(inst)
			if inst:IsA("Humanoid") then
				local anim = inst:FindFirstChildOfClass("Animator")
				if anim then self:HookAnimator(anim, char) end
				inst.ChildAdded:Connect(function(c)
					if c:IsA("Animator") then self:HookAnimator(c, char) end
				end)
			end
		end
		local children = char:GetChildren()
		for i = 1, #children do pcall(bindChild, children[i]) end
		char.ChildAdded:Connect(function(c) pcall(bindChild, c) end)
	end

	function HanxAutoParry:SilentScanKillerAssets()
		if self.State.AssetsScanned then return end
		self.State.AssetsScanned = true
		pcall(function()
			local roots = { ReplicatedStorage }
			local kf = workspace:FindFirstChild("Killers")
			if kf then roots[#roots + 1] = kf end
			for _, root in ipairs(roots) do
				for _, inst in ipairs(root:GetDescendants()) do
					if inst:IsA("Animation") then
						local id = string.match(tostring(inst.AnimationId or ""), "%d+") or ""
						local s = string.lower(tostring(inst.Name or ""))
						if id ~= "" and not SKIP_IDS[id] and not SPECIAL_NAMES[id] then
							for _, kw in ipairs({ "attack", "slash", "swing", "lunge", "strike", "stab", "hit" }) do
								if string.find(s, kw, 1, true) then
									self.CustomIds[id] = true
									LUNGE_IDS[id] = true
									self.KillerFOV.AtkAnims[tonumber(id) or id] = true
									break
								end
							end
						end
					end
				end
			end
		end)
	end

	function HanxAutoParry:ScanKillers()
		local st = self.State
		local now = tick()
		if st._cachedKillers and (now - (st._cachedKillersAt or 0)) < 0.25 then
			return st._cachedKillers
		end
		local list, seen = {}, {}
		local plrs = Players:GetPlayers()
		for i = 1, #plrs do
			local plr = plrs[i]
			if kf_is_valid_killer(plr) and plr.Character and not seen[plr.Character] then
				seen[plr.Character] = true
				list[#list + 1] = plr.Character
			end
		end
		local kFolder = workspace:FindFirstChild("Killers")
		if kFolder then
			local kids = kFolder:GetChildren()
			for i = 1, #kids do
				local d = kids[i]
				if d:IsA("Model") and not seen[d] and d:FindFirstChild("HumanoidRootPart") then
					seen[d] = true
					list[#list + 1] = d
				end
			end
		end
		st._cachedKillers = list
		st._cachedKillersAt = now
		return list
	end

	function HanxAutoParry:CleanupRing()
		for i = 1, #self.State.RingSegments do
			local seg = self.State.RingSegments[i]
			if seg then pcall(function() seg:Destroy() end) end
		end
		self.State.RingSegments = {}
		if self.State.RingFolder then pcall(function() self.State.RingFolder:Destroy() end); self.State.RingFolder = nil end
		if self.State.AlertGui then pcall(function() self.State.AlertGui:Destroy() end); self.State.AlertGui = nil end
	end

	function HanxAutoParry:UpdateRing()
		local myChar = LocalPlayer and LocalPlayer.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not self.Enabled or not self.CircleVisible or not hasAliveHealth(myChar) or not myHRP then
			self:CleanupRing()
			return
		end
		local r = math.clamp(tonumber(self.Range) or 14, 5, 35)
		local inRing = false
		local killers = self:ScanKillers()
		for i = 1, #killers do
			local kHRP = killers[i] and killers[i]:FindFirstChild("HumanoidRootPart")
			if kHRP then
				local flatD = (Vector3.new(kHRP.Position.X, 0, kHRP.Position.Z) - Vector3.new(myHRP.Position.X, 0, myHRP.Position.Z)).Magnitude
				if flatD <= r and math.abs(kHRP.Position.Y - myHRP.Position.Y) <= 12 then
					inRing = true
					break
				end
			end
		end
		if not inRing and isLocalKiller() then
			local _, sDist = self:FindNearestSurvivorTarget(myHRP)
			if sDist <= r then inRing = true end
		end
		local ringCol = inRing and Color3.fromRGB(255, 50, 50) or Color3.fromRGB(255, 255, 255)
		self.RangeColor = ringCol
		local head = myChar:FindFirstChild("Head") or myHRP
		if inRing and head then
			if not self.State.AlertGui or not self.State.AlertGui.Parent or self.State.AlertGui.Adornee ~= head then
				if self.State.AlertGui then pcall(function() self.State.AlertGui:Destroy() end) end
				local bg = Instance.new("BillboardGui")
				bg.Name = "HanxInRingAlert"; bg.Adornee = head; bg.AlwaysOnTop = true
				bg.Size = UDim2.new(0, 42, 0, 42); bg.StudsOffset = Vector3.new(0, 2.3, 0); bg.Parent = head
				local lbl = Instance.new("TextLabel")
				lbl.BackgroundTransparency = 1; lbl.Size = UDim2.new(1, 0, 1, 0); lbl.Font = Enum.Font.GothamBlack
				lbl.Text = "!"; lbl.TextScaled = true; lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
				lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); lbl.TextStrokeTransparency = 0; lbl.Parent = bg
				self.State.AlertGui = bg
			else
				self.State.AlertGui.Enabled = true
			end
		elseif self.State.AlertGui then
			self.State.AlertGui.Enabled = false
		end
		-- [RING ENTENG] V2: 12 potong (dulu 16) + update hanya kalau posisi/warna berubah.
		local count = 12
		if #self.State.RingSegments ~= count or not self.State.RingFolder or not self.State.RingFolder.Parent then
			for i = 1, #self.State.RingSegments do
				if self.State.RingSegments[i] then pcall(function() self.State.RingSegments[i]:Destroy() end) end
			end
			self.State.RingSegments = {}
			if self.State.RingFolder then pcall(function() self.State.RingFolder:Destroy() end) end
			local folder = Instance.new("Folder"); folder.Name = "HanxParryRingV2"; folder.Parent = workspace
			self.State.RingFolder = folder
			for i = 1, count do
				local part = Instance.new("Part")
				part.Name = "Seg" .. tostring(i); part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false; part.CastShadow = false
				part.Material = Enum.Material.Neon; part.Color = ringCol; part.Transparency = 0.25; part.Size = Vector3.new(0.24, 0.08, 1); part.Parent = folder
				self.State.RingSegments[i] = part
			end
			self.State._ringC, self.State._ringR, self.State._ringColor = nil, nil, nil
		end
		local center = myHRP.Position + Vector3.new(0, -2.8, 0)
		local st2 = self.State
		local moved = st2._ringR ~= r or not st2._ringC or (st2._ringC - center).Magnitude > 0.08
		local recol = st2._ringColor ~= ringCol
		if moved or recol then
			local segLen = (2 * math.pi * r / count) * 1.05
			local baseCF = CFrame.new(center)
			for i = 1, count do
				local part = st2.RingSegments[i]
				if part then
					if recol then part.Color = ringCol end
					if moved then
						local theta = ((i - 1) / count) * math.pi * 2
						part.Size = Vector3.new(0.24, 0.08, segLen)
						part.CFrame = baseCF * CFrame.Angles(0, theta, 0) * CFrame.new(r, 0, 0)
					end
				end
			end
			st2._ringColor = ringCol
			st2._ringC = center
			st2._ringR = r
		end
	end

	local function kfDestroyLineFor(ch)
		local d = engine.KillerFOV.LineObjects[ch]
		if d then
			local objs = { d.Beam, d.Endpoint, d.A0, d.A1 }
			for i = 1, #objs do if objs[i] then pcall(function() objs[i]:Destroy() end) end end
			engine.KillerFOV.LineObjects[ch] = nil
		end
	end

	local function kfDestroySensorFor(ch)
		local list = engine.KillerFOV.SensorObjects[ch]
		if list then
			for i = 1, #list do if list[i] then pcall(function() list[i]:Destroy() end) end end
			engine.KillerFOV.SensorObjects[ch] = nil
		end
	end

	local function kfSetSegment(p, a, b)
		local delta = b - a
		if delta.Magnitude <= 0.001 then p.Transparency = 1; return end
		p.Transparency = 0.02; p.Size = Vector3.new(0.0825, 0.0825, delta.Magnitude); p.CFrame = CFrame.lookAt((a + b) * 0.5, b)
	end

	local function kfUpdateCharVisuals(self, ch, kf, len)
		local head = ch:FindFirstChild("Head")
		local root = ch:FindFirstChild("HumanoidRootPart")
		if not head or not root then return end
		if kf.LineEnabled then
			local d = kf.LineObjects[ch]
			if not d or not d.Endpoint or not d.Endpoint.Parent then
				kfDestroyLineFor(ch)
				local ep = Instance.new("Part")
				ep.Name = "HanxKF2_Endpoint"; ep.Anchored = true; ep.CanCollide = false; ep.CanTouch = false; ep.CanQuery = false; ep.CastShadow = false
				ep.Shape = Enum.PartType.Ball; ep.Material = Enum.Material.Neon; ep.Size = Vector3.new(0.26, 0.26, 0.26); ep.Parent = workspace
				local a0 = Instance.new("Attachment"); a0.Parent = head
				local a1 = Instance.new("Attachment"); a1.Parent = ep
				local bm = Instance.new("Beam")
				bm.Attachment0 = a0; bm.Attachment1 = a1; bm.FaceCamera = true; bm.LightEmission = 1; bm.LightInfluence = 0
				bm.Width0 = 0.12; bm.Width1 = 0.12; bm.Transparency = NumberSequence.new(0.45); bm.Parent = ep
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude; rp.IgnoreWater = true
				rp.FilterDescendantsInstances = { ch, LocalPlayer and LocalPlayer.Character }
				d = { Beam = bm, Endpoint = ep, A0 = a0, A1 = a1, RayParams = rp }
				kf.LineObjects[ch] = d
			end
			local look = root.CFrame.LookVector.Unit
			local hit = workspace:Raycast(head.Position, look * len, d.RayParams)
			d.Endpoint.CFrame = CFrame.new(head.Position + look * (hit and math.clamp(hit.Distance - 0.13, 0.12, len) or len))
			local col = kf.LineCol
			local hum = ch:FindFirstChildOfClass("Humanoid")
			local anim = hum and hum:FindFirstChildOfClass("Animator")
			if anim then
				local tracks = anim:GetPlayingAnimationTracks()
				for i = 1, #tracks do
					local tr = tracks[i]
					if tr.IsPlaying then
						local aid = tonumber(string.match(tostring(tr.Animation and tr.Animation.AnimationId or ""), "%d+"))
						if aid and kf.AtkAnims[aid] then col = kf.AtkCol; break end
					end
				end
			end
			d.Endpoint.Color = col; d.Beam.Color = ColorSequence.new(col)
		else
			kfDestroyLineFor(ch)
		end
		if kf.SensorEnabled then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.01 then
				look = look.Unit
				local right = Vector3.new(-look.Z, 0, look.X)
				local y = root.Position.Y - 3
				local parts = kf.SensorObjects[ch]
				if not parts or #parts ~= 9 then
					kfDestroySensorFor(ch)
					parts = {}
					for i = 1, 9 do
						local p = Instance.new("Part")
						p.Name = "HanxKF2_Sensor"; p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false
						p.Material = Enum.Material.Neon; p.Color = kf.LineCol; p.Transparency = 0.02; p.Parent = workspace
						parts[i] = p
					end
					kf.SensorObjects[ch] = parts
				end
				local s_pt = Vector3.new(root.Position.X + look.X * 0.8, y, root.Position.Z + look.Z * 0.8)
				local l_end = Vector3.new(root.Position.X + look.X * 11.5 - right.X * 7.85, y, root.Position.Z + look.Z * 11.5 - right.Z * 7.85)
				local r_end = Vector3.new(root.Position.X + look.X * 11.5 + right.X * 7.85, y, root.Position.Z + look.Z * 11.5 + right.Z * 7.85)
				kfSetSegment(parts[1], s_pt, l_end); kfSetSegment(parts[2], s_pt, r_end)
				local pts = {}
				for i = 0, 7 do
					local t = i / 7
					local w_pt = root.Position + look * (11.5 + math.sin(math.pi * t) * 3) + right * (-7.85 + 15.7 * t)
					pts[i + 1] = Vector3.new(w_pt.X, y, w_pt.Z)
				end
				for i = 1, 7 do kfSetSegment(parts[i + 2], pts[i], pts[i + 1]) end
			end
		else
			kfDestroySensorFor(ch)
		end
	end

	function HanxAutoParry:CleanupKillerFOV()
		local kf = self.KillerFOV
		for ch in pairs(kf.LineObjects) do kfDestroyLineFor(ch) end
		for ch in pairs(kf.SensorObjects) do kfDestroySensorFor(ch) end
	end

	function HanxAutoParry:SyncKillerFOV()
		local kf = self.KillerFOV
		if not kf.LineEnabled and not kf.SensorEnabled then
			if loops["v2_kfov"] then
				unbindLoop("v2_kfov")
			end
			self:CleanupKillerFOV()
			return
		end
		-- [FIX LAG] Loop sudah aktif: jangan di-disconnect lalu connect ulang tiap 0.4 dtk.
		if loops["v2_kfov"] then return end
		local function stepFOV()
			local activeChars = {}
			local len = math.clamp(tonumber(kf.AlwaysLength) or tonumber(self.AlwaysLength) or 50, 10, 100)
			if not kf_is_in_lobby() and not isMatchEnded() then
				local killers = self:ScanKillers()
				for i = 1, #killers do
					local ch = killers[i]
					activeChars[ch] = true
					kfUpdateCharVisuals(self, ch, kf, len)
				end
			end
			for ch in pairs(kf.LineObjects) do if not activeChars[ch] then kfDestroyLineFor(ch) end end
			for ch in pairs(kf.SensorObjects) do if not activeChars[ch] then kfDestroySensorFor(ch) end end
		end
		local lastFovStep = 0
		bindLoop("v2_kfov", RunService.Heartbeat, function()
			local t = tick()
			if (t - lastFovStep) >= (FeatureState.SlowMode and 0.09 or 0.05) then
				lastFovStep = t
				stepFOV()
			end
		end)
	end

	function HanxAutoParry:SetTraceLine(v) self.KillerFOV.LineEnabled = (v == true); self:SyncKillerFOV() end
	function HanxAutoParry:SetThreatScope(v) self.KillerFOV.SensorEnabled = (v == true); self:SyncKillerFOV() end
	function HanxAutoParry:SetTraceRange(v)
		local len = math.clamp(tonumber(v) or 50, 10, 100)
		self.AlwaysLength = len; self.KillerFOV.AlwaysLength = len
	end

	function HanxAutoParry:SetEnabled(state)
		local wantEnabled = (state == true)
		self.Enabled = wantEnabled
		self.AntiFakeHit = true
		self.State.BusyUntil = 0; self.State.LastAttempt = 0; self.State.LastSuccess = 0
		self.State.LastSync = 0; self.State.LastKillerScan = 0; self.State.LastRingUpdate = 0
		promptState.Holding = false; promptState.UntilTime = 0
		ensureHumanoidFree(LocalPlayer and LocalPlayer.Character)

		unbindLoop("v2_scanner")

		if wantEnabled then
			local inLobby = kf_is_in_lobby()
			self.State.LastLobbyState = inLobby; self.State.HadActiveMatch = not inLobby
			if not inLobby then
				task.defer(function()
					if self.Enabled then pcall(function() self:SilentScanKillerAssets() end) end
				end)
				task.defer(function()
					if self.Enabled then pcall(function() self:ResolveClient(false) end) end
				end)
			end
			self:SyncKillerFOV()

			local cachedKillers = {}
			bindLoop("v2_scanner", RunService.Heartbeat, function()
				if not self.Enabled then return end
				local now = tick()
				-- [FIX LAG] EnforceAutoAntiBug (AutoRotate/PlatformStand + cek lobi) cukup 10x/dtk.
				if (now - (self.State.LastSlowWork or 0)) >= (FeatureState.SlowMode and 0.25 or 0.1) then
					self.State.LastSlowWork = now
					self:EnforceAutoAntiBug()
				end
				local char = LocalPlayer and LocalPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum and hum.AutoRotate == false and now > self.State.RotateLockUntil then
					pcall(function() hum.AutoRotate = true end)
				end
				local lobbyNow = kf_is_in_lobby()
				if self.State.LastLobbyState ~= lobbyNow then
					self.State.LastLobbyState = lobbyNow; self:ResetCache()
					if lobbyNow then self:ClearMatchKillerIds() end
					self.State.HadActiveMatch = not lobbyNow
					self:SyncKillerFOV()
					if not lobbyNow then
						pcall(function() self:ResolveClient(true) end)
						task.defer(function()
							if self.Enabled then
								pcall(function() self:SilentScanKillerAssets() end)
								pcall(function() self:ScanMatchKillerIds() end)
							end
						end)
					end
				end
				if not lobbyNow then
					if (now - (self.State.LastKillerScan or 0)) >= (FeatureState.SlowMode and 0.25 or 0.07) then
						self.State.LastKillerScan = now
						cachedKillers = self:ScanKillers()
						if #cachedKillers > 0 then
							if not self.State.HadActiveMatch then
								self:ScanMatchKillerIds(cachedKillers)
							end
							self.State.HadActiveMatch = true
						elseif self.State.HadActiveMatch then
							self.State.HadActiveMatch = false
							self:ClearMatchKillerIds()
							self:ResetCache()
						end
						for i = 1, #cachedKillers do self:HookKillerModel(cachedKillers[i]) end
					end

					local myHRP = char and char:FindFirstChild("HumanoidRootPart")
					if isLocalKiller() and self.AutoDagger and myHRP and hasAliveHealth(char) then
						local survChar = self:FindNearestSurvivorTarget(myHRP)
						local sHRP = survChar and survChar:FindFirstChild("HumanoidRootPart")
						if survChar and sHRP and self:IsBehindSurvivor(myHRP, survChar) and isGenuineAttackState(self, char, nil) then
							local myLook = Vector3.new(myHRP.CFrame.LookVector.X, 0, myHRP.CFrame.LookVector.Z)
							local toSurv = Vector3.new(sHRP.Position.X - myHRP.Position.X, 0, sHRP.Position.Z - myHRP.Position.Z)
							if myLook.Magnitude > 0.05 and toSurv.Magnitude > 0.15 and myLook.Unit:Dot(toSurv.Unit) >= 0.25 then
								self:TriggerDelayed(survChar, nil)
							end
						end
					end

					if hasParryTool() and (now - (self.State.LastGcScan or 0)) >= (FeatureState.SlowMode and 2.0 or 0.8) then
						pcall(function() self:ResolveClient(false) end)
					end
				elseif self.State.HadActiveMatch or isMatchEnded() then
					self.State.HadActiveMatch = false
					self:ClearMatchKillerIds()
					self:ResetCache()
				end
				if (now - (self.State.LastRingUpdate or 0)) >= (FeatureState.SlowMode and 0.3 or 0.12) then
					self.State.LastRingUpdate = now
					self:UpdateRing()
				end
			end)
		else
			cleanupTrackConns()
			unbindLoop("v2_kfov")
			self.State.HadActiveMatch = false
			self:CleanupRing(); self:CleanupKillerFOV()
			ensureHumanoidFree(LocalPlayer and LocalPlayer.Character)
		end
	end

	function HanxAutoParry:EnforceAutoAntiBug()
		self.AntiBug = true
		local char = LocalPlayer and LocalPlayer.Character
		ensureHumanoidFree(char)
		if kf_is_in_lobby() or isMatchEnded() then
			self.State.BusyUntil = 0
			self.State.LastAttempt = 0
			self.State.RotateLockUntil = 0
			promptState.Holding = false
			promptState.UntilTime = 0
		end
	end

	function HanxAutoParry:SetAntiBug(state)
		self.AntiBug = true
		self:EnforceAutoAntiBug()
	end

	isKillerContextChar = function(char)
		if not char or typeof(char) ~= "Instance" then return false end
		if char == (LocalPlayer and LocalPlayer.Character) then
			return isLocalKiller()
		end
		local plr = Players:GetPlayerFromCharacter(char)
		if plr and kf_is_valid_killer(plr) then return true end
		local kFolder = workspace:FindFirstChild("Killers")
		if kFolder and char:IsDescendantOf(kFolder) then return true end
		local roleCh = ""
		pcall(function() roleCh = string.lower(tostring(char:GetAttribute("Role") or "")) end)
		return roleCh == "killer"
	end

	function HanxAutoParry:ClearMatchKillerIds()
		for id in pairs(self.MatchKillerIds) do
			self.CustomIds[id] = nil
			self.KillerFOV.AtkAnims[tonumber(id) or id] = nil
		end
		self.MatchKillerIds = {}
	end

	function HanxAutoParry:AddAttackId(animId, killerChar, isMatchDynamic)
		if killerChar ~= nil and not isKillerContextChar(killerChar) then
			return false
		end
		local clean = string.match(tostring(animId), "%d+")
		if clean then
			self.CustomIds[clean] = true
			LUNGE_IDS[clean] = true
			self.KillerFOV.AtkAnims[tonumber(clean) or clean] = true
			if isMatchDynamic then
				self.MatchKillerIds[clean] = true
			end
			return true
		end
		return false
	end

	function HanxAutoParry:ScanMatchKillerIds(killersList)
		if kf_is_in_lobby() or isMatchEnded() then return end
		local killers = killersList or self:ScanKillers()
		for i = 1, #killers do
			local kChar = killers[i]
			if kChar and isKillerContextChar(kChar) then
				self:HookKillerModel(kChar)
				local hum = kChar:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				if animator then
					local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
					if ok and type(tracks) == "table" then
						for t = 1, #tracks do
							local tr = tracks[t]
							local aid = ""
							pcall(function() aid = string.match(tostring(tr.Animation and tr.Animation.AnimationId or ""), "%d+") or "" end)
							if aid ~= "" and not SKIP_IDS[aid] and not SPECIAL_NAMES[aid] and isSafeAutoKillerAnim(tr, kChar) then
								self:AddAttackId(aid, kChar, true)
							end
						end
					end
				end
			end
		end
		pcall(function()
			local kFolder = workspace:FindFirstChild("Killers")
			if kFolder then
				for _, inst in ipairs(kFolder:GetDescendants()) do
					if inst:IsA("Animation") then
						local id = string.match(tostring(inst.AnimationId or ""), "%d+") or ""
						local s = string.lower(tostring(inst.Name or ""))
						if id ~= "" and not SKIP_IDS[id] and not SPECIAL_NAMES[id] then
							for _, kw in ipairs({ "attack", "slash", "swing", "lunge", "strike", "stab", "hit" }) do
								if string.find(s, kw, 1, true) then
									self:AddAttackId(id, nil, true)
									break
								end
							end
						end
					end
				end
			end
		end)
	end

	function HanxAutoParry:ResetCache()
		cleanupTrackConns()
		self.State.ActiveClient = nil; _G.HanxActiveParryClient = nil
		self.State.LastGcScan = 0; self.State.BusyUntil = 0; self.State.LastAttempt = 0; self.State.LastSuccess = 0
		self.State.RotateLockUntil = 0; self.State.SeenAnimators = {}; self.State.SeenModels = {}
		promptState.Holding = false; promptState.UntilTime = 0
		self:EnforceAutoAntiBug()
		self:CleanupKillerFOV(); self:CleanupRing()
	end

	pcall(function()
		if LocalPlayer then
			LocalPlayer.CharacterAdded:Connect(function(ch) HanxAutoParry:ResetCache(); HanxAutoParry:EnforceAutoAntiBug(); ensureHumanoidFree(ch) end)
			LocalPlayer.CharacterRemoving:Connect(function() HanxAutoParry:ResetCache() end)
		end
	end)

	-- ===== FREE manager (semua fitur gratis) =====
	local API = {
		FreeOn = false,
		VipOn = false,
		Enabled = false,
		_last = 0,
		_dead = false,
	}
	local function applyTier()
		if API._dead then return end
		local vipOn = API.VipOn and isVipUnlocked()
		local want = API.FreeOn == true or vipOn
		local fs = FeatureState
		if vipOn then
			engine.StrictBody = true
			engine.AnyDirection = true
			engine.Range = safeClamp(tonumber(fs.AutoParryV2VipRange) or 6, 4, 12)
			engine.DelayMs = safeClamp(tonumber(fs.AutoParryV2VipDelay) or 0, -200, 350)
			engine.CircleVisible = (fs.AutoParryV2VipRing ~= false)
			engine.PingComp = (fs.AutoParryV2VipPing ~= false)
			engine.AutoDagger = true
			engine.BehindSurvivorMode = true
			engine.KillerFOV.LineEnabled = (fs.AutoParryV2VipLine == true)
			engine.KillerFOV.SensorEnabled = (fs.AutoParryV2VipSensor == true)
			local tl = safeClamp(tonumber(fs.AutoParryV2VipTraceLen) or 50, 10, 100)
			engine.AlwaysLength = tl
			engine.KillerFOV.AlwaysLength = tl
		else
			engine.StrictBody = false
			engine.AnyDirection = false
			engine.Range = safeClamp(tonumber(fs.AutoParryV2FreeRange) or 8, 4, 30)
			engine.DelayMs = safeClamp(tonumber(fs.AutoParryV2FreeDelay) or 0, 0, 350)
			engine.CircleVisible = (fs.AutoParryV2FreeRing ~= false)
			engine.PingComp = (fs.AutoParryV2FreePing ~= false)
			engine.AutoDagger = (fs.AutoParryV2FreeDagger ~= false)
			engine.BehindSurvivorMode = (fs.AutoParryV2FreeBehind ~= false)
			engine.KillerFOV.LineEnabled = (fs.AutoParryV2FreeLine == true)
			engine.KillerFOV.SensorEnabled = (fs.AutoParryV2FreeSensor == true)
			local tl = safeClamp(tonumber(fs.AutoParryV2FreeTraceLen) or 50, 10, 100)
			engine.AlwaysLength = tl
			engine.KillerFOV.AlwaysLength = tl
		end
		engine.BehindDistanceMax = engine.Range
		if API.Enabled ~= want then
			API.Enabled = want
			engine:SetEnabled(want)
		end
		if engine.Enabled then engine:SyncKillerFOV() end
	end
	function API.Refresh() applyTier() end
	function API.SetFree(v) API.FreeOn = (v == true); applyTier() end
	function API.SetVip(v) API.VipOn = (v == true); applyTier() end
	function API.Destroy()
		API._dead = true
		unbindLoop("v2_scanner")
		unbindLoop("v2_kfov")
		pcall(function() engine:SetEnabled(false) end)
		pcall(function() engine:CleanupRing() end)
		pcall(function() engine:CleanupKillerFOV() end)
	end
	bindLoop("v2_manager", RunService.Heartbeat, function()
		local t = tick()
		if (t - (API._last or 0)) >= (FeatureState.SlowMode and 0.8 or 0.4) then
			API._last = t
			pcall(applyTier)
		end
	end)

	API.Engine = engine
	SharedEnv.HanxAutoParryV2Engine = engine
	SharedEnv.HanxAutoParryV2 = API
	return API
end)()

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

	Callbacks["Survivor / AutoParryFree"] = function(v)
		FeatureState.AutoParryFreeEnable = (v == true)
		if HanxAutoParry then HanxAutoParry.SetFree(FeatureState.AutoParryFreeEnable) end
	end
	Callbacks["Survivor / AutoParryFreeRange"] = function(v)
		FeatureState.AutoParryFreeRange = safeClamp(tonumber(v) or 5, 1, 15)
		if HanxAutoParry then HanxAutoParry.SetFreeRange(FeatureState.AutoParryFreeRange) end
	end
	Callbacks["Survivor / AutoParryFreeTiming"] = function(v)
		FeatureState.AutoParryFreeTiming = safeClamp(tonumber(v) or 150, 0, 400)
		if HanxAutoParry then HanxAutoParry.SetFreeTiming(FeatureState.AutoParryFreeTiming) end
	end
	Callbacks["Survivor / AutoParryVip"] = function(v)
		FeatureState.AutoParryVipEnable = (v == true) and isVipUnlocked()
		if HanxAutoParry then HanxAutoParry.SetVip(FeatureState.AutoParryVipEnable) end
	end
	Callbacks["Survivor / AutoParryVipRange"] = function(v)
		FeatureState.AutoParryVipRange = safeClamp(tonumber(v) or 5, 1, 30)
		if HanxAutoParry then HanxAutoParry.SetVipRange(FeatureState.AutoParryVipRange) end
	end
	Callbacks["Survivor / AutoParryVipTiming"] = function(v)
		FeatureState.AutoParryVipTiming = safeClamp(tonumber(v) or 150, 0, 400)
		if HanxAutoParry then HanxAutoParry.SetVipTiming(FeatureState.AutoParryVipTiming) end
	end
	Callbacks["Survivor / AutoParryVipHitbox"] = function(v)
		FeatureState.AutoParryVipHitbox = (v == true)
		if HanxAutoParry then HanxAutoParry.SetVipHitbox(FeatureState.AutoParryVipHitbox) end
	end
	Callbacks["Survivor / AutoParryVipPing"] = function(v)
		FeatureState.AutoParryVipPing = safeClamp(tonumber(v) or 0, 0, 150)
		if HanxAutoParry then HanxAutoParry.SetVipPing(FeatureState.AutoParryVipPing) end
	end
	Callbacks["Survivor / AutoParryV2Free"] = function(v)
		FeatureState.AutoParryV2FreeEnable = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.SetFree(FeatureState.AutoParryV2FreeEnable) end
	end
	Callbacks["Survivor / AutoParryV2FreeRange"] = function(v)
		FeatureState.AutoParryV2FreeRange = safeClamp(tonumber(v) or 8, 4, 30)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeDelay"] = function(v)
		FeatureState.AutoParryV2FreeDelay = safeClamp(tonumber(v) or 0, 0, 350)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeRing"] = function(v)
		FeatureState.AutoParryV2FreeRing = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreePing"] = function(v)
		FeatureState.AutoParryV2FreePing = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeDagger"] = function(v)
		FeatureState.AutoParryV2FreeDagger = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeBehind"] = function(v)
		FeatureState.AutoParryV2FreeBehind = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeLine"] = function(v)
		FeatureState.AutoParryV2FreeLine = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeSensor"] = function(v)
		FeatureState.AutoParryV2FreeSensor = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2FreeTraceLen"] = function(v)
		FeatureState.AutoParryV2FreeTraceLen = safeClamp(tonumber(v) or 50, 10, 100)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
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
	Callbacks["Survivor / AutoParryV2Vip"] = function(v)
		FeatureState.AutoParryV2VipEnable = (v == true) and isVipUnlocked()
		if HanxAutoParryV2 then HanxAutoParryV2.SetVip(FeatureState.AutoParryV2VipEnable) end
	end
	Callbacks["Survivor / AutoParryV2VipRange"] = function(v)
		FeatureState.AutoParryV2VipRange = safeClamp(tonumber(v) or 6, 4, 12)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipDelay"] = function(v)
		FeatureState.AutoParryV2VipDelay = safeClamp(tonumber(v) or 0, -200, 350)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipRing"] = function(v)
		FeatureState.AutoParryV2VipRing = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipPing"] = function(v)
		FeatureState.AutoParryV2VipPing = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipLine"] = function(v)
		FeatureState.AutoParryV2VipLine = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipSensor"] = function(v)
		FeatureState.AutoParryV2VipSensor = (v == true)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
	end
	Callbacks["Survivor / AutoParryV2VipTraceLen"] = function(v)
		FeatureState.AutoParryV2VipTraceLen = safeClamp(tonumber(v) or 50, 10, 100)
		if HanxAutoParryV2 then HanxAutoParryV2.Refresh() end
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

				local parent = (type(gethui) == "function" and gethui()) or CoreGui or LP:FindFirstChildOfClass("PlayerGui")
				if not parent then bb:Destroy(); return end
				bb.Parent = parent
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
		local parent = (type(gethui) == "function" and gethui()) or CoreGui or LP:FindFirstChildOfClass("PlayerGui")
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
		local parent = (type(gethui) == "function" and gethui()) or CoreGui or LP:FindFirstChildOfClass("PlayerGui")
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
							if getgenv().HANX_TOF_DEBUG then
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
			if HanxAutoParry then HanxAutoParry.SetFree(v == true) end
		end,
		Controls = {
			{
				Type = "slider",
				Label = "Parry Range",
				Min = 1,
				Max = 15,
				Default = 5,
				Suffix = " studs",
				Key = "Survivor / AutoParryFreeRange",
				GetState = function() return FeatureState.AutoParryFreeRange or 5 end,
			},
			{
				Type = "slider",
				Label = "Parry Timing",
				Min = 0,
				Max = 400,
				Default = 150,
				Suffix = " ms",
				Key = "Survivor / AutoParryFreeTiming",
				GetState = function() return FeatureState.AutoParryFreeTiming or 150 end,
			},
		},
	})

	local autoRunSec = sectionCard(GUIRefs.LeftColumn, "AUTO RUN")
	addFeatureRow(autoRunSec, {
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

	local ap2FreeSec = sectionCard(GUIRefs.LeftColumn, "AUTO PARRY V2 (FREE)")
	addFeatureRow(ap2FreeSec, {
		Title = "Auto Parry V2 (Free)",
		Subtitle = "Attack-only + anti fake hit + anti miss + Killer FOV",
		Icon = "shield",
		Key = "Survivor / AutoParryV2Free",
		Vip = false,
		SyncKey = "AutoParryV2FreeEnable",
		GetState = function() return FeatureState.AutoParryV2FreeEnable == true end,
		OnToggle = function(v)
			if HanxAutoParryV2 then HanxAutoParryV2.SetFree(v == true) end
		end,
		Controls = {
			{ Type = "slider", Label = "Parry Range", Min = 4, Max = 30, Default = 8, Suffix = " studs", Key = "Survivor / AutoParryV2FreeRange", GetState = function() return FeatureState.AutoParryV2FreeRange or 8 end },
			{ Type = "slider", Label = "Parry Delay", Min = 0, Max = 350, Default = 0, Suffix = " ms", Key = "Survivor / AutoParryV2FreeDelay", GetState = function() return FeatureState.AutoParryV2FreeDelay or 0 end },
			{ Type = "toggle", Label = "Range Circle", Default = true, Key = "Survivor / AutoParryV2FreeRing", GetState = function() return FeatureState.AutoParryV2FreeRing ~= false end },
			{ Type = "toggle", Label = "Ping Compensation", Default = true, Key = "Survivor / AutoParryV2FreePing", GetState = function() return FeatureState.AutoParryV2FreePing ~= false end },
			{ Type = "toggle", Label = "Auto Dagger", Default = true, Key = "Survivor / AutoParryV2FreeDagger", GetState = function() return FeatureState.AutoParryV2FreeDagger ~= false end },
			{ Type = "toggle", Label = "Behind Survivor", Default = true, Key = "Survivor / AutoParryV2FreeBehind", GetState = function() return FeatureState.AutoParryV2FreeBehind ~= false end },
			{ Type = "toggle", Label = "Killer FOV Trace Line", Default = false, Key = "Survivor / AutoParryV2FreeLine", GetState = function() return FeatureState.AutoParryV2FreeLine == true end },
			{ Type = "toggle", Label = "Killer Threat Scope", Default = false, Key = "Survivor / AutoParryV2FreeSensor", GetState = function() return FeatureState.AutoParryV2FreeSensor == true end },
			{ Type = "slider", Label = "Trace Length", Min = 10, Max = 100, Default = 50, Suffix = " studs", Key = "Survivor / AutoParryV2FreeTraceLen", GetState = function() return FeatureState.AutoParryV2FreeTraceLen or 50 end },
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
		Subtitle = "Legit • Instant (TianHub Premium) • FREE",
		Icon = "wrench",
		Key = "Survivor / GenSkill",
		Vip = false,
		SyncKey = "GenSkill",
		GetState = function() return FeatureState.GenSkill == true end,
		Controls = {
			{
				Type = "toggle",
				Label = "Mode Legit",
				Default = true,
				Key = "Survivor / GenLegit",
				GetState = function() return (FeatureState.GenSkillMode or "Legit") == "Legit" end,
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
		},
	})

	local palletSec = sectionCard(GUIRefs.LeftColumn, "AUTO PALLET")
	addFeatureRow(palletSec, {
		Title = "Auto Pallet",
		Subtitle = "Drop instan saat killer masuk area pallet • TianHub • FREE",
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


	local apVipSec = sectionCard(GUIRefs.RightColumn, "AUTO PARRY (VIP)")
	addFeatureRow(apVipSec, {
		Title = "Auto Parry (VIP)",
		Subtitle = "Longer range • hitbox detect • extra ping offset",
		Icon = "shield",
		Key = "Survivor / AutoParryVip",
		Vip = true,
		SyncKey = "AutoParryVipEnable",
		GetState = function() return isVipUnlocked() and FeatureState.AutoParryVipEnable == true end,
		OnToggle = function(v)
			if HanxAutoParry then HanxAutoParry.SetVip(v == true) end
		end,
		Controls = {
			{
				Type = "slider",
				Label = "Parry Range",
				Min = 1,
				Max = 30,
				Default = 5,
				Suffix = " studs",
				Key = "Survivor / AutoParryVipRange",
				GetState = function() return FeatureState.AutoParryVipRange or 5 end,
			},
			{
				Type = "toggle",
				Label = "Hitbox Detect",
				Default = false,
				Key = "Survivor / AutoParryVipHitbox",
				GetState = function() return FeatureState.AutoParryVipHitbox == true end,
			},
			{
				Type = "slider",
				Label = "Parry Timing",
				Min = 0,
				Max = 400,
				Default = 150,
				Suffix = " ms",
				Key = "Survivor / AutoParryVipTiming",
				GetState = function() return FeatureState.AutoParryVipTiming or 150 end,
			},
			{
				Type = "slider",
				Label = "Extra Ping Offset",
				Min = 0,
				Max = 150,
				Default = 0,
				Suffix = " ms",
				Key = "Survivor / AutoParryVipPing",
				GetState = function() return FeatureState.AutoParryVipPing or 0 end,
			},
		},
	})

	local ap2VipSec = sectionCard(GUIRefs.RightColumn, "AUTO PARRY V2 (VIP)")
	addFeatureRow(ap2VipSec, {
		Title = "Auto Parry V2 (VIP)",
		Subtitle = "Strict anti fake hit • close range • no miss dagger",
		Icon = "shield",
		Key = "Survivor / AutoParryV2Vip",
		Vip = true,
		SyncKey = "AutoParryV2VipEnable",
		GetState = function() return isVipUnlocked() and FeatureState.AutoParryV2VipEnable == true end,
		OnToggle = function(v)
			if HanxAutoParryV2 then HanxAutoParryV2.SetVip(v == true) end
		end,
		Controls = {
			{ Type = "slider", Label = "Parry Range", Min = 4, Max = 12, Default = 6, Suffix = " studs", Key = "Survivor / AutoParryV2VipRange", GetState = function() return FeatureState.AutoParryV2VipRange or 6 end },
			{ Type = "slider", Label = "Parry Timing", Min = -200, Max = 350, Default = 0, Suffix = " ms", Key = "Survivor / AutoParryV2VipDelay", GetState = function() return FeatureState.AutoParryV2VipDelay or 0 end },
			{ Type = "toggle", Label = "Range Circle", Default = true, Key = "Survivor / AutoParryV2VipRing", GetState = function() return FeatureState.AutoParryV2VipRing ~= false end },
			{ Type = "toggle", Label = "Ping Compensation", Default = true, Key = "Survivor / AutoParryV2VipPing", GetState = function() return FeatureState.AutoParryV2VipPing ~= false end },
			{ Type = "toggle", Label = "Killer FOV Trace Line", Default = false, Key = "Survivor / AutoParryV2VipLine", GetState = function() return FeatureState.AutoParryV2VipLine == true end },
			{ Type = "toggle", Label = "Killer Threat Scope", Default = false, Key = "Survivor / AutoParryV2VipSensor", GetState = function() return FeatureState.AutoParryV2VipSensor == true end },
			{ Type = "slider", Label = "Trace Length", Min = 10, Max = 100, Default = 50, Suffix = " studs", Key = "Survivor / AutoParryV2VipTraceLen", GetState = function() return FeatureState.AutoParryV2VipTraceLen or 50 end },
		},
	})


end

-- ============================================================================
-- -- NAVIGASI HALAMAN --
-- ============================================================================
GUIRefs.Pages = {
	{ Name = "Home",     Subtitle = "Script information, links & redeem key",        Icon = "home",     Color = Color3.fromRGB(150, 142, 190), Build = buildHome },
	{ Name = "Survivor", Subtitle = "Twist of Fate • Skill Check", Icon = "shield",   Color = Color3.fromRGB(116, 152, 178), Build = buildSurvivor },
	{ Name = "Visuals",  Subtitle = "Player, killer & object ESP",                   Icon = "eye",      Color = Color3.fromRGB(104, 144, 172), Build = buildVisuals },
	{ Name = "Killer",   Subtitle = "Combat & killer tracking tools",                Icon = "flame",    Color = Color3.fromRGB(168, 128, 132), Build = buildKiller },
	{ Name = "Misc",     Subtitle = "Server settings, FPS booster & anti AFK",        Icon = "layers",   Color = Color3.fromRGB(160, 148, 122), Build = buildMisc },
	{ Name = "Config",   Subtitle = "Save presets, multi load & auto load",          Icon = "settings", Color = Color3.fromRGB(118, 160, 142), Build = buildConfig },
}

local NAV_TEXT = Color3.fromRGB(234, 236, 242)

GUIRefs.navButtons = {}
GUIRefs.activePageName = nil

local function selectPage(page)
	if not page or GUIRefs.activePageName == page.Name then return end
	GUIRefs.activePageName = page.Name
	GUIRefs.PageTitle.Text = page.Name
	GUIRefs.PageSubTitle.Text = page.Subtitle
	GUIRefs.pageColor = page.Color or Color3.fromRGB(234, 236, 242)
	clearColumns()
	local ok, err = pcall(page.Build)
	if not ok then
		warn("Page build failed [" .. safeToString(page.Name, "?") .. "]:", safeToString(err, "unknown"))
	end
	for _, fn in ipairs(PageSyncHooks) do
		pcall(fn)
	end
	tickVipState()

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

for idx, page in ipairs(GUIRefs.Pages) do
	local navBtn = make("TextButton", {
		Name = "Nav_" .. page.Name,
		LayoutOrder = idx,
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = navRowHeight,
		Text = "",
	}, GUIRefs.NavScroll)
	corner(navBtn, 12)
	local nStroke = stroke(navBtn, WHITE, 1.15, 0.92)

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
	end))
	trackConn(navBtn.MouseButton1Click:Connect(function()
		selectPage(page)
	end))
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

	for _, col in ipairs({ GUIRefs.LeftColumn, GUIRefs.RightColumn }) do
		for _, sec in ipairs(col:GetChildren()) do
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
	if GUIRefs.ScreenGui and not GUIRefs.ScreenGui.Enabled then GUIRefs.ScreenGui.Enabled = true end
	if HanxSplashGui then pcall(function() HanxSplashGui:Destroy() end); HanxSplashGui = nil end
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
-- GUI baru ditampilkan setelah halaman pertama siap, baru splash loading ditutup.
if GUIRefs.ScreenGui then GUIRefs.ScreenGui.Enabled = true end
if HanxSplashGui then pcall(function() HanxSplashGui:Destroy() end); HanxSplashGui = nil end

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

task.spawn(function()
	task.wait(2) -- GUI tampil dulu, baru cek VIP ke server
	if unloaded then return end
	runAutoActivate()
end)
tickVipState()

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
			local netItem = Stats and Stats.Network and Stats.Network.ServerStatsItem and Stats.Network.ServerStatsItem["Data Ping"]
			if netItem and type(netItem.GetValue) == "function" then
				pingMs = math.max(0, math.floor(netItem:GetValue() + 0.5))
			end
		end)
		GUIRefs.PingLabel.Text = "PING: " .. tostring(pingMs) .. "ms"

		if uiVisible or (now - (GUIRefs.lastHiddenVipTick or 0)) >= 2 then
			GUIRefs.lastHiddenVipTick = now
			tickVipState()
		end
	end
end))
