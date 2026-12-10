--[[
  DanceClient  (LocalScript in StarterPlayerScripts)
  The Dance menu at the party corner (dance floor + stage).
   - "💃 Dance" button (or G on a keyboard, Y on a controller) opens the menu
     on the right, so you can still see your avatar.
   - Search, filters (All, Favorites, Recent, New, the categories, Together,
     Poses), a 🎲 Random button, ☆ favorites, a speed control and a big Stop.
   - "Now dancing" bar at the bottom shows what you dance, with its own Stop.
   - 🔗 Sync: join another player's dance (same moves, same beat). Only if you
     choose to. Moving, jumping or pressing Leave ends it.
  Every dance comes from ReplicatedStorage.Dance.DanceCatalog. The server
  (DanceServer) checks each request and tells everyone what you dance.
  The animation plays on your own avatar, so other players see it too.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Dance")
local Catalog = require(folder:WaitForChild("DanceCatalog"))
local remote = folder:WaitForChild("DanceRemote")

local FADE = 0.25          -- seconds to blend from one dance to the next
local SYNC_DISTANCE = 40   -- same as the server

-- colors (same plum and gold look as the rest of the party corner)
local PLUM_DARK = Color3.fromRGB(46, 30, 52)
local PLUM = Color3.fromRGB(66, 44, 72)
local MAROON = Color3.fromRGB(172, 36, 64)
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 240, 220)
local CHIP = Color3.fromRGB(84, 58, 88)
local MUTED = Color3.fromRGB(190, 170, 190)
local BLUE = Color3.fromRGB(70, 110, 170)
local GREEN = Color3.fromRGB(60, 160, 90)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function outline(o, color, t)
	new("UIStroke", { Color = color, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function pad(o, t, l)
	new("UIPadding", { PaddingTop = UDim.new(0, t), PaddingBottom = UDim.new(0, t), PaddingLeft = UDim.new(0, l), PaddingRight = UDim.new(0, l) }, o)
end
local function label(props, parent)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or CREAM
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextTruncate = Enum.TextTruncate.AtEnd
	return new("TextLabel", props, parent)
end
local function button(props, parent)
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.AutoButtonColor = true
	local b = new("TextButton", props, parent)
	round(b, 10)
	return b
end

------------------------------------------------------------------ state
local rig = "R15"
local favorites, favSet, recent = {}, {}, {}
local filter = "All"
local query = ""
local speed = 1
local current = nil   -- { entry, track, speed }
local want = nil      -- the dance id we asked the server for (nil = follow the server)
local cache, cacheAnimator = {}, nil
local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

------------------------------------------------------------------ the screen
local gui = new("ScreenGui", { Name = "DanceGui", ResetOnSpawn = false, DisplayOrder = 4,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player:WaitForChild("PlayerGui"))

local openBtn = button({ Name = "DanceButton", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(200, 52), BackgroundColor3 = MAROON, TextSize = 24, Text = "💃 Dance", Visible = false }, gui)
outline(openBtn, GOLD, 3)
openBtn.UICorner.CornerRadius = UDim.new(0, 14)

-- small "Now dancing" pill above the button
local pill = new("Frame", { Name = "NowDancing", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -84),
	Size = UDim2.fromOffset(290, 34), BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.1, Visible = false }, gui)
round(pill, 17)
outline(pill, GOLD, 1)
local pillText = label({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -62, 1, 0), TextSize = 15, Text = "" }, pill)
local pillStop = button({ Name = "PillStop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(44, 26), BackgroundColor3 = MAROON, TextSize = 14, Text = "■" }, pill)

-- the menu
local panel = new("Frame", { Name = "DanceMenu", BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.06,
	Visible = false, Active = true }, gui)
round(panel, 16)
outline(panel, GOLD, 2)
local scale = new("UIScale", {}, panel)

label({ Name = "Title", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -110, 0, 24), Font = Enum.Font.GothamBlack,
	TextSize = 22, TextColor3 = GOLD, Text = "💃 DANCE MOVES" }, panel)
local countLbl = label({ Name = "Count", Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -110, 0, 16),
	Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = MUTED, Text = "" }, panel)
local closeBtn = button({ Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(78, 32), BackgroundColor3 = Color3.fromRGB(90, 80, 96), TextSize = 15, Text = "Close" }, panel)

-- now dancing bar: name, speed, Stop
local nowBar = new("Frame", { Name = "NowBar", Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 0, 58),
	BackgroundColor3 = PLUM }, panel)
round(nowBar, 12)
local nowName = label({ Name = "NowName", Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -112, 0, 20),
	Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = GOLD, Text = "Not dancing" }, nowBar)
local minusBtn = button({ Name = "Slower", Position = UDim2.fromOffset(10, 30), Size = UDim2.fromOffset(30, 22),
	BackgroundColor3 = CHIP, TextSize = 16, Text = "−" }, nowBar)
local speedLbl = label({ Name = "Speed", Position = UDim2.fromOffset(42, 30), Size = UDim2.fromOffset(52, 22),
	TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, Text = "1x" }, nowBar)
local plusBtn = button({ Name = "Faster", Position = UDim2.fromOffset(96, 30), Size = UDim2.fromOffset(30, 22),
	BackgroundColor3 = CHIP, TextSize = 16, Text = "+" }, nowBar)
local syncLbl = label({ Name = "SyncInfo", Position = UDim2.fromOffset(132, 30), Size = UDim2.new(1, -230, 0, 22),
	Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, Text = "speed" }, nowBar)
local stopBtn = button({ Name = "Stop", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(86, 42), BackgroundColor3 = MAROON, TextSize = 17, Text = "■ Stop" }, nowBar)

-- search and random
local search = new("TextBox", { Name = "Search", Position = UDim2.fromOffset(10, 122), Size = UDim2.new(1, -78, 0, 34),
	BackgroundColor3 = CHIP, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = CREAM, PlaceholderText = "🔍 Search dances",
	PlaceholderColor3 = MUTED, Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, panel)
round(search, 10)
pad(search, 0, 10)
local randomBtn = button({ Name = "Random", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 122),
	Size = UDim2.fromOffset(60, 34), BackgroundColor3 = BLUE, TextSize = 20, Text = "🎲" }, panel)

-- filter chips (scroll sideways)
local chipBar = new("ScrollingFrame", { Name = "Filters", Position = UDim2.fromOffset(10, 164), Size = UDim2.new(1, -20, 0, 36),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3,
	ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X }, panel)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, chipBar)

-- the list
local list = new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(10, 206), Size = UDim2.new(1, -20, 1, -214),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 10) }, list)
local emptyLbl = label({ Name = "Empty", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 60), TextWrapped = true, Font = Enum.Font.GothamMedium,
	TextSize = 14, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Visible = false }, list)
emptyLbl.TextTruncate = Enum.TextTruncate.None

-- toast messages
local toastLbl = new("TextLabel", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.fromOffset(440, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.05,
	Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = CREAM, TextWrapped = true, Text = "", Visible = false }, gui)
round(toastLbl, 12)
outline(toastLbl, GOLD, 1)
pad(toastLbl, 10, 14)
local toastToken = 0
local function toast(text)
	if not text or text == "" then return end
	toastToken += 1
	local my = toastToken
	toastLbl.Text = text
	toastLbl.Visible = true
	task.delay(3.5, function()
		if my == toastToken then toastLbl.Visible = false end
	end)
end

------------------------------------------------------------------ layout (phones, tablets, computers)
-- on short screens the menu gets a compact top (no count line, one-line speed bar)
local function setCompact(c)
	countLbl.Visible = not c
	nowName.Visible = not c
	local y = c and 7 or 30
	nowBar.Position = UDim2.fromOffset(10, c and 44 or 56)
	nowBar.Size = UDim2.new(1, -20, 0, c and 36 or 58)
	for _, o in ipairs({ minusBtn, speedLbl, plusBtn, syncLbl }) do
		o.Position = UDim2.fromOffset(o.Position.X.Offset, y)
	end
	stopBtn.Size = UDim2.fromOffset(c and 76 or 86, c and 28 or 42)
	local top = c and 88 or 122
	search.Position = UDim2.fromOffset(10, top)
	randomBtn.Position = UDim2.new(1, -10, 0, top)
	chipBar.Position = UDim2.fromOffset(10, top + 42)
	list.Position = UDim2.fromOffset(10, top + 84)
	list.Size = UDim2.new(1, -20, 1, -(top + 92))
end

local function layout()
	local size = gui.AbsoluteSize
	if size.X < 10 then return end
	local s = math.clamp(math.min(size.X / 1000, size.Y / 600), 0.75, 1)
	scale.Scale = s
	-- keep the bottom free: the Dance button on computers, the jump button on phones
	-- (the run / slide buttons hide while the menu is open on phones)
	local reserve = isTouch and 108 or 140
	local h = math.clamp((size.Y - reserve) / s, 260, 500)
	panel.Size = UDim2.fromOffset(320, h)
	setCompact(h < 420)
	if isTouch then
		-- top right, above the jump / run buttons
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Position = UDim2.new(1, -10, 0, 6)
	else
		panel.AnchorPoint = Vector2.new(1, 0.5)
		panel.Position = UDim2.new(1, -16, 0.5, -30)
	end
	toastLbl.Size = UDim2.fromOffset(math.min(440, size.X - 40), 0)
	local bs = math.clamp(s, 0.8, 1)
	openBtn.Size = UDim2.fromOffset(200 * bs, 52 * bs)
	openBtn.TextSize = math.floor(24 * bs)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
task.defer(layout)

------------------------------------------------------------------ rows
local rows = {}        -- [entry id] = row button
local chips = {}       -- [filter key] = chip
local syncRows = {}

local function setFav(entry, on)
	remote:FireServer("Fav", entry.Id, on)
	-- show it right away; the server sends the saved list back
	if on and not favSet[entry.Id] then
		favSet[entry.Id] = true
		table.insert(favorites, 1, entry.Id)
	elseif not on and favSet[entry.Id] then
		favSet[entry.Id] = nil
		for i = #favorites, 1, -1 do
			if favorites[i] == entry.Id then table.remove(favorites, i) end
		end
	end
end

local refreshList, paint, playEntry -- defined below

local function makeRow(entry)
	local row = button({ Name = entry.Id, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = CHIP, Text = "", Visible = false }, list)
	row:SetAttribute("Name", entry.Name)
	label({ Name = "DanceName", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -130, 1, 0), TextSize = 16, Text = entry.Name }, row)
	local tag = label({ Name = "Tag", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.fromOffset(74, 20),
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right,
		Text = (entry.Partner and "👯 " or "") .. (entry.Kind == "Pose" and "Pose" or entry.Category) }, row)
	tag.Name = "Tag"
	local star = button({ Name = "Star", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(34, 32),
		BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.4, TextSize = 18, TextColor3 = GOLD, Text = "☆" }, row)
	star.Activated:Connect(function()
		setFav(entry, not favSet[entry.Id])
		if filter == "Fav" then refreshList() else paint() end
	end)
	row.Activated:Connect(function() playEntry(entry) end)
	rows[entry.Id] = row
	return row
end

local function buildRows()
	for _, r in pairs(rows) do r:Destroy() end
	rows = {}
	for _, e in ipairs(Catalog.ForRig(rig)) do makeRow(e) end
end

-- filters: key, label
local FILTERS = { { "All", "All" }, { "Fav", "★ Favorites" }, { "Recent", "🕘 Recent" }, { "New", "✨ New" } }
for _, c in ipairs(Catalog.CATEGORIES) do table.insert(FILTERS, { c, c }) end
table.insert(FILTERS, { "Together", "👯 Together" })
table.insert(FILTERS, { "Poses", "🙋 Poses" })
table.insert(FILTERS, { "Sync", "🔗 Sync" })

local function buildChips()
	for _, c in pairs(chips) do c:Destroy() end
	chips = {}
	local all = Catalog.ForRig(rig)
	for i, f in ipairs(FILTERS) do
		local key = f[1]
		local has = true
		if table.find(Catalog.CATEGORIES, key) then
			has = false
			for _, e in ipairs(all) do if e.Kind == "Dance" and e.Category == key then has = true break end end
		elseif key == "Poses" or key == "Together" then
			has = false
			for _, e in ipairs(all) do
				if (key == "Poses" and e.Kind == "Pose") or (key == "Together" and e.Partner) then has = true break end
			end
		end
		if has then
			local c = button({ Name = "Chip_" .. key, LayoutOrder = i, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = CHIP, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = CREAM, Text = f[2] }, chipBar)
			pad(c, 0, 12)
			c.Activated:Connect(function()
				filter = key
				if query ~= "" then search.Text = "" end
				refreshList()
				list.CanvasPosition = Vector2.zero
			end)
			chips[key] = c
		end
	end
end

local function updateCount()
	local d = #Catalog.ForRig(rig, "Dance")
	local p = #Catalog.ForRig(rig, "Pose")
	if rig == "R6" then
		countLbl.Text = d .. " classic dances (blocky R6 avatar)"
	else
		countLbl.Text = d .. " dances  •  " .. p .. " poses"
	end
end

------------------------------------------------------------------ playing
local function getHum()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	return hum, animator
end

local function trackFor(animator, entry)
	if cacheAnimator ~= animator then
		cache = {}
		cacheAnimator = animator
	end
	local t = cache[entry.Id]
	if t then return t end
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. entry.AnimationId
	local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
	if not ok or not track then return nil end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = entry.Looped
	cache[entry.Id] = track
	return track
end

-- jump to a spot in the dance (used by Sync Dance)
local function seek(track, pos)
	local function go()
		if track.Length > 0 then
			local target = pos % track.Length
			local diff = math.abs(track.TimePosition - target)
			if diff > 0.12 and diff < track.Length - 0.12 then
				track.TimePosition = target
			end
		end
	end
	if track.Length > 0 then
		go()
	else
		local conn
		conn = track:GetPropertyChangedSignal("Length"):Connect(function()
			conn:Disconnect()
			go()
		end)
		task.delay(5, function() if conn.Connected then conn:Disconnect() end end)
	end
end

local loadToken = 0
local stopLocal

local function startLocal(entry, spd, pos)
	local hum, animator = getHum()
	if not hum or not animator or hum.Health <= 0 then return false end
	local track = trackFor(animator, entry)
	if not track then
		toast("⚠ " .. entry.Name .. " couldn't load. Try another dance.")
		return false
	end
	-- only one dance at a time: stop the old one (it blends out while the new one blends in)
	for _, t in pairs(cache) do
		if t ~= track and t.IsPlaying then t:Stop(FADE) end
	end
	local rate = spd * entry.Speed
	if track.IsPlaying then
		track:AdjustSpeed(rate)
	else
		track:Play(FADE, 1, rate)
	end
	current = { entry = entry, track = track, speed = spd }
	if pos then seek(track, pos) end
	loadToken += 1
	local my = loadToken
	task.delay(4, function()
		if my == loadToken and current and current.track == track and track.Length == 0 then
			toast("⚠ " .. entry.Name .. " didn't load. Try another dance.")
			stopLocal()
			want = ""
			remote:FireServer("Stop")
		end
	end)
	paint()
	return true
end

stopLocal = function()
	if current then current.track:Stop(FADE) end
	current = nil
	loadToken += 1
	paint()
end

local function stopDance()
	if not current and (player:GetAttribute("DanceId") or "") == "" then return end
	stopLocal()
	want = ""
	remote:FireServer("Stop")
end

playEntry = function(entry)
	local hum = getHum()
	if not hum or hum.Health <= 0 then return end
	if hum.Sit then
		toast("Stand up first to dance.")
		return
	end
	if entry.Rig ~= rig then
		toast(entry.Name .. " doesn't work with your avatar type.")
		return
	end
	if startLocal(entry, speed) then
		want = entry.Id
		remote:FireServer("Play", entry.Id, speed)
		-- remember it in Recent right away
		local i = table.find(recent, entry.Id)
		if i then table.remove(recent, i) end
		table.insert(recent, 1, entry.Id)
	end
end

-- follow what the server says we dance (it can change because of Sync Dance)
local function apply()
	local id = player:GetAttribute("DanceId") or ""
	if want ~= nil then
		if id ~= want then return end
		want = nil
	end
	local spd = player:GetAttribute("DanceSpeed") or 1
	local sync = player:GetAttribute("DanceSync") or 0
	if id == "" then
		if current then stopLocal() end
		paint()
		return
	end
	local entry = Catalog.ById[id]
	if not entry then return end
	local pos = nil
	if sync ~= 0 then
		pos = (workspace:GetServerTimeNow() - (player:GetAttribute("DanceStart") or 0)) * spd * entry.Speed
	end
	if not current or current.entry ~= entry then
		startLocal(entry, spd, pos)
	else
		if current.speed ~= spd then
			current.track:AdjustSpeed(spd * entry.Speed)
			current.speed = spd
		end
		if pos then seek(current.track, pos) end
	end
	speed = spd
	paint()
end

local pending = false
local function applySoon()
	if pending then return end
	pending = true
	task.defer(function()
		pending = false
		apply()
	end)
end
for _, a in ipairs({ "DanceId", "DanceStart", "DanceSpeed", "DanceSync" }) do
	player:GetAttributeChangedSignal(a):Connect(applySoon)
end

local function changeSpeed(dir)
	if (player:GetAttribute("DanceSync") or 0) ~= 0 then
		toast("While synced, the speed follows your partner.")
		return
	end
	local s = Catalog.ClampSpeed(speed + dir * Catalog.SPEED_STEP)
	if s == speed then return end
	speed = s
	if current then
		current.track:AdjustSpeed(s * current.entry.Speed)
		current.speed = s
		remote:FireServer("Speed", s)
	end
	paint()
end
minusBtn.Activated:Connect(function() changeSpeed(-1) end)
plusBtn.Activated:Connect(function() changeSpeed(1) end)

------------------------------------------------------------------ the list
local function nameOf(userId)
	local p = Players:GetPlayerByUserId(userId)
	return p and p.DisplayName or "your partner"
end

local function fmtSpeed(s)
	local t = string.format("%.2f", s):gsub("0+$", ""):gsub("%.$", "")
	return t .. "x"
end

paint = function()
	local id = current and current.entry.Id
	for eid, row in pairs(rows) do
		local on = eid == id
		row.BackgroundColor3 = on and GOLD or CHIP
		row.DanceName.TextColor3 = on and PLUM_DARK or CREAM
		row.Tag.TextColor3 = on and PLUM or MUTED
		row.Star.Text = favSet[eid] and "★" or "☆"
	end
	for key, c in pairs(chips) do
		local on = key == filter and query == ""
		c.BackgroundColor3 = on and GOLD or CHIP
		c.TextColor3 = on and PLUM_DARK or CREAM
	end
	local sync = player:GetAttribute("DanceSync") or 0
	speedLbl.Text = fmtSpeed(speed)
	if current then
		nowName.Text = (current.entry.Kind == "Pose" and "🙋 " or "🎵 ") .. current.entry.Name
		pillText.Text = (sync ~= 0 and "🔗 " or "🎵 ") .. current.entry.Name .. "  •  " .. fmtSpeed(current.speed)
		syncLbl.Text = sync ~= 0 and ("🔗 with " .. nameOf(sync)) or "speed"
	else
		nowName.Text = "Not dancing"
		syncLbl.Text = "speed"
	end
	stopBtn.AutoButtonColor = current ~= nil
	stopBtn.BackgroundTransparency = current and 0 or 0.5
	openBtn.Text = current and "💃 Dance  •  On" or "💃 Dance"
end

local function clearSyncRows()
	for _, r in ipairs(syncRows) do r:Destroy() end
	syncRows = {}
end

local function syncRow(order, text, btnText, btnColor, onClick)
	local row = new("Frame", { Name = "SyncRow", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = CHIP }, list)
	round(row, 10)
	label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -100, 1, 0), TextSize = 14, Text = text }, row)
	if btnText then
		local b = button({ Name = "SyncButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(80, 32), BackgroundColor3 = btnColor, TextSize = 14, Text = btnText }, row)
		b.Activated:Connect(onClick)
	end
	table.insert(syncRows, row)
end

local function buildSync()
	clearSyncRows()
	local mySync = player:GetAttribute("DanceSync") or 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local order = 1
	if mySync ~= 0 then
		syncRow(order, "🔗 You're synced with " .. nameOf(mySync), "Leave", MAROON, function()
			remote:FireServer("Unsync")
			toast("You left the Sync Dance. You keep dancing on your own.")
		end)
		order += 1
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local id = p:GetAttribute("DanceId")
		local entry = id and Catalog.ById[id]
		local theirRoot = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if p ~= player and entry and theirRoot and root and (theirRoot.Position - root.Position).Magnitude <= SYNC_DISTANCE
			and p.UserId ~= mySync then
			local ok = entry.Rig == rig
			syncRow(order, p.DisplayName .. "  •  " .. entry.Name, ok and "Join" or nil, GREEN, function()
				want = nil
				remote:FireServer("Sync", p.UserId)
			end)
			order += 1
		end
	end
	emptyLbl.Visible = order == 1
	emptyLbl.Text = "Nobody near you is dancing yet.\nWhen a batchmate dances, tap Join to dance in sync with them."
end

refreshList = function()
	local items
	local all = Catalog.ForRig(rig)
	clearSyncRows()
	if query ~= "" then
		items = {}
		local q = string.lower(query)
		for _, e in ipairs(all) do
			if string.find(string.lower(e.Name), q, 1, true) or string.find(string.lower(e.Category), q, 1, true) then
				table.insert(items, e)
			end
		end
	elseif filter == "Sync" then
		for _, r in pairs(rows) do r.Visible = false end
		buildSync()
		paint()
		return
	elseif filter == "Fav" or filter == "Recent" then
		items = {}
		for _, id in ipairs(filter == "Fav" and favorites or recent) do
			local e = Catalog.ById[id]
			if e and e.Rig == rig and e.Verified then table.insert(items, e) end
		end
	elseif filter == "New" then
		items = Catalog.RecentlyAdded(rig)
	else
		items = {}
		for _, e in ipairs(all) do
			if filter == "All" or (filter == "Poses" and e.Kind == "Pose") or (filter == "Together" and e.Partner)
				or (e.Kind == "Dance" and e.Category == filter) then
				table.insert(items, e)
			end
		end
	end
	for _, r in pairs(rows) do r.Visible = false end
	for i, e in ipairs(items) do
		local r = rows[e.Id]
		if r then
			r.LayoutOrder = i
			r.Visible = true
		end
	end
	emptyLbl.Visible = #items == 0
	if query ~= "" then
		emptyLbl.Text = "No dance called \"" .. query .. "\"."
	elseif filter == "Fav" then
		emptyLbl.Text = "No favorites yet. Tap ☆ next to a dance to add it here."
	elseif filter == "Recent" then
		emptyLbl.Text = "Dances you use show up here."
	else
		emptyLbl.Text = "Nothing here yet."
	end
	paint()
end

search:GetPropertyChangedSignal("Text"):Connect(function()
	query = string.gsub(search.Text, "^%s+", ""):gsub("%s+$", "")
	refreshList()
	list.CanvasPosition = Vector2.zero
end)

randomBtn.Activated:Connect(function()
	local pool = {}
	for id, r in pairs(rows) do
		if r.Visible and (not current or current.entry.Id ~= id) then table.insert(pool, Catalog.ById[id]) end
	end
	if #pool == 0 then
		for _, e in ipairs(Catalog.ForRig(rig, "Dance")) do
			if not current or current.entry ~= e then table.insert(pool, e) end
		end
	end
	if #pool > 0 then playEntry(pool[math.random(#pool)]) end
end)

stopBtn.Activated:Connect(stopDance)
pillStop.Activated:Connect(stopDance)

------------------------------------------------------------------ open / close
local function inArea()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and Catalog.InArea(root.Position)
end

local function setOpen(open, fromGamepad)
	if open and not inArea() then return end
	panel.Visible = open
	-- phones: hide the run / slide buttons under the menu while it is open
	local sprint = isTouch and player.PlayerGui:FindFirstChild("SprintGui")
	if sprint then sprint.Enabled = not open end
	if open then
		refreshList()
		if fromGamepad then
			local first = nil
			for _, r in pairs(rows) do
				if r.Visible and (not first or r.LayoutOrder < first.LayoutOrder) then first = r end
			end
			GuiService.SelectedObject = first or closeBtn
		end
	elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
end

openBtn.Activated:Connect(function()
	setOpen(not panel.Visible)
	openBtn.Size = UDim2.fromOffset(openBtn.Size.X.Offset * 0.93, openBtn.Size.Y.Offset * 0.93)
	task.defer(layout)
end)
closeBtn.Activated:Connect(function() setOpen(false) end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.ButtonY then
		if openBtn.Visible then setOpen(not panel.Visible, input.KeyCode == Enum.KeyCode.ButtonY) end
	elseif input.KeyCode == Enum.KeyCode.ButtonB and panel.Visible then
		setOpen(false)
	end
end)

-- the DJ list and the dance menu don't open at the same time
local dj = ReplicatedStorage:FindFirstChild("PartyDJ")
if dj and dj:FindFirstChild("Open") then
	dj.Open.OnClientEvent:Connect(function() setOpen(false) end)
end

------------------------------------------------------------------ server messages
remote.OnClientEvent:Connect(function(kind, a)
	if kind == "Data" and type(a) == "table" then
		favorites = a.Favorites or {}
		recent = a.Recent or {}
		favSet = {}
		for _, id in ipairs(favorites) do favSet[id] = true end
		if panel.Visible and (filter == "Fav" or filter == "Recent") then refreshList() else paint() end
	elseif kind == "Msg" then
		toast(a)
		if panel.Visible and filter == "Sync" then refreshList() end
	elseif kind == "Reject" then
		want = nil
		toast(a)
		apply()
		local id = player:GetAttribute("DanceId") or ""
		if id == "" and current then stopLocal() end
	end
end)
remote:FireServer("Hello")

------------------------------------------------------------------ your avatar
local function onCharacter(char)
	current = nil
	want = nil
	cache = {}
	cacheAnimator = nil
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local newRig = (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15"
	if newRig ~= rig or next(rows) == nil then
		rig = newRig
		buildRows()
		buildChips()
		updateCount()
		filter = "All"
		if rig == "R6" then
			task.delay(2, function()
				toast("Your avatar is the classic blocky type (R6), so 3 dances work. Switch to R15 in the Avatar editor for all of them.")
			end)
		end
	end
	-- jumping, falling, sitting or dying stops the dance (walking is checked below)
	hum.StateChanged:Connect(function(_, state)
		if current and (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall
			or state == Enum.HumanoidStateType.Seated or state == Enum.HumanoidStateType.Swimming
			or state == Enum.HumanoidStateType.Climbing) then
			stopDance()
		end
	end)
	hum.Died:Connect(function()
		stopLocal()
		setOpen(false)
	end)
	refreshList()
end
if player.Character then task.spawn(onCharacter, player.Character) end
player.CharacterAdded:Connect(onCharacter)

-- the button only shows at the party; walking or leaving stops the dance
local lastSync = 0
while true do
	local hum = getHum()
	local here = inArea()
	openBtn.Visible = here
	-- on phones the dance name and speed show only inside the dance menu,
	-- so the screen stays clear while you dance
	pill.Visible = current ~= nil and not isTouch
	if not here and panel.Visible then setOpen(false) end
	if current and hum and (not here or hum.MoveDirection.Magnitude > 0.1) then
		stopDance()
	end
	-- keep the Sync list fresh while it's open
	if panel.Visible and filter == "Sync" and query == "" and os.clock() - lastSync > 1 then
		lastSync = os.clock()
		buildSync()
	end
	task.wait(0.1)
end
