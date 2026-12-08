--[[
  PartyStageClient  (LocalScript in StarterPlayerScripts)
  Makes the party corner come alive (built by ServerStorage.MapTools.PartyStage):
   - the dance floor tiles change colors in fun patterns
   - the stage lights change colors
   - a "Dances" button shows up when you are on the dance floor or the stage.
     It opens a list with two tabs, Dances and Poses: pick one, "Random" for a
     surprise, "Stop" to stop. Walking also stops it.
   - the DJ Batchmate list: press E at the DJ table to pick the party song
     (PartyDJServer plays it for everyone). Picking is locked until you own
     the DJ Pass or have earned enough Legend Titles; the list shows how.
  The dances are Roblox's own emote animations (made by Roblox, so every game
  may play them). To add one, put its animation id in DANCES or POSES below.
  The party music is played by LobbyMusicClient (the "Party" zone), so the
  Music: On / Off button works here too.
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- the party area: dance floor + stage (studs)
local AREA_MIN = Vector3.new(54, -5, -154)
local AREA_MAX = Vector3.new(108, 20, -104)

local COLORS = {
	Color3.fromRGB(230, 60, 70), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 130, 230),
	Color3.fromRGB(70, 190, 100), Color3.fromRGB(240, 120, 200), Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(150, 100, 240), Color3.fromRGB(40, 210, 220),
}

-- Dances for normal (R15) avatars: only Roblox's real, non-stop dance animations
-- (poses and gestures like Salute or Hello were taken out)
local DANCES = {
	{ "Party Dance", 507771019 }, { "Groove", 507776043 }, { "Hip Hop", 507777268 },
	{ "Floss", 10714340543 }, { "Line Dance", 10714383856 }, { "Cha Cha", 6862001787 },
	{ "Samba", 10714386947 }, { "Shuffle", 10714371274 }, { "Break Dance", 10714003221 },
	{ "Top Rock", 10714336041 }, { "Robot", 10714392151 }, { "Fancy Feet", 10714076981 },
	{ "Side to Side", 10714366910 }, { "Block Partier", 10713988674 }, { "Around Town", 10713981723 },
	{ "Dorky Dance", 10714069471 }, { "Swan Dance", 10714352930 }, { "Air Dance", 10713957138 },
	{ "Fast Hands", 10714100539 }, { "Keeping Time", 10714380563 }, { "Twirl", 10714293450 },
	{ "Swish", 10714349738 }, { "Rock On", 10714403700 }, { "Dolphin Dance", 10714068222 },
	{ "Baby Dance", 10713983178 }, { "Flowing Breeze", 10714342957 }, { "Quiet Waves", 10714390497 },
	-- more fun moves (place v48)
	{ "Monkey", 10714388352 }, { "Zombie", 10714089137 }, { "Jumping Jacks", 10714375667 },
	{ "Bodybuilder", 10713990381 }, { "Fashionable", 10714091938 }, { "Godlike", 10714347256 },
	{ "Idol", 10714372526 }, { "Louder", 10714385204 }, { "Stadium", 10714356920 },
	{ "Celebrate", 10714016223 }, { "Jumping Cheer", 5895324424 }, { "Happy", 10714352626 },
	{ "Sneaky", 10714358528 }, { "Dizzy", 10714066964 }, { "Applaud", 10713966026 }, { "Tilt", 10714338461 },
}
-- Poses and gestures (also Roblox's own emotes). They repeat until you stop or walk.
local POSES = {
	{ "Wave", 507770239 }, { "Hello", 10714359093 }, { "High Wave", 10714362852 }, { "Jumping Wave", 10714378156 },
	{ "Salute", 10714389988 }, { "Curtsy", 10714061912 }, { "Point", 507770453 }, { "Point Out", 10714395441 },
	{ "Cheer", 507770677 }, { "Laugh", 507770818 }, { "Haha", 10714350889 }, { "Greatest", 10714349037 },
	{ "Hero Landing", 10714360164 }, { "Power Blast", 10714389396 }, { "Shrug", 10714374484 }, { "Agree", 10713954623 },
	{ "Disagree", 10714065135 }, { "Confused", 4940561610 }, { "Beckon", 10713984554 }, { "Get Out", 10714345862 },
	{ "Shy", 10714369325 }, { "Sad", 10714392876 }, { "Cower", 4940563117 }, { "Tantrum", 10714340558 },
	{ "Bored", 10713992055 }, { "Sleep", 10714360343 }, { "Tree", 10714330764 }, { "Fishing", 10714101749 },
	{ "Y", 10714164866 }, { "T", 10714347453 },
}
local POSE_NAMES = {}
for _, p in ipairs(POSES) do POSE_NAMES[p[1]] = true end
-- Older blocky (R6) avatars can only do these three
local DANCES_R6 = { { "Dance 1", 182435998 }, { "Dance 2", 182491037 }, { "Dance 3", 182491065 } }

------------------------------------------------------------------ floor + lights
local step = 0
local function floorColor(c, r, mode, mc, mr)
	if mode == 1 then          -- checkerboard that swaps
		return COLORS[((c + r + step) % 2 == 0) and (step % #COLORS + 1) or ((step + 3) % #COLORS + 1)]
	elseif mode == 2 then      -- rainbow wave rolling toward the stage
		return COLORS[((r + step) % #COLORS) + 1]
	elseif mode == 3 then      -- rings from the middle
		local d = math.floor(math.abs(c - mc) + math.abs(r - mr))
		return COLORS[((d - step) % #COLORS) + 1]
	else                       -- confetti
		return COLORS[math.random(#COLORS)]
	end
end

task.spawn(function()
	while true do
		step += 1
		local mode = math.floor(step / 16) % 4 + 1
		for _, t in ipairs(CollectionService:GetTagged("DanceTile")) do
			local f = t.Parent
			local mc = ((f and f:GetAttribute("Cols") or 5) - 1) / 2
			local mr = ((f and f:GetAttribute("Rows") or 6) - 1) / 2
			t.Color = floorColor(t:GetAttribute("Col") or 0, t:GetAttribute("Row") or 0, mode, mc, mr)
		end
		-- the LED screens on the stage glow in the party colors
		for k, s in ipairs(CollectionService:GetTagged("PartyScreen")) do
			local bg = s:FindFirstChild("Bg", true)
			if bg then
				local col = COLORS[((step + k * 3) % #COLORS) + 1]
				bg.BackgroundColor3 = col:Lerp(Color3.fromRGB(40, 10, 50), 0.35)
			end
		end
		for _, lens in ipairs(CollectionService:GetTagged("PartyLightLens")) do
			local i = lens:GetAttribute("Index") or 1
			local col = COLORS[((i + step) % #COLORS) + 1]
			lens.Color = col
			for _, c in ipairs(CollectionService:GetTagged("PartyLight")) do
				if c:GetAttribute("Index") == i then
					local spot = c:FindFirstChildOfClass("SpotLight")
					if spot then spot.Color = col end
				end
			end
		end
		for _, ball in ipairs(CollectionService:GetTagged("PartyMirrorBall")) do
			ball.CFrame = ball.CFrame * CFrame.Angles(0, math.rad(25), 0)
			local light = ball:FindFirstChildOfClass("PointLight")
			if light then light.Color = COLORS[(step % #COLORS) + 1] end
		end
		task.wait(0.5)
	end
end)

------------------------------------------------------------------ dance menu
local PLUM_DARK = Color3.fromRGB(46, 30, 52)
local MAROON = Color3.fromRGB(172, 36, 64)
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 240, 220)
local CHIP = Color3.fromRGB(84, 58, 88)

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

local gui = new("ScreenGui", { Name = "PartyGui", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))

local button = new("TextButton", { Name = "DanceButton", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(200, 52), BackgroundColor3 = MAROON, Font = Enum.Font.GothamBlack, TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1), Text = "💃 Dances", Visible = false }, gui)
round(button, 14)
outline(button, GOLD, 3)
new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, button)

-- the dance list sits on the right side so you can still see yourself dancing
local MENU_W, MENU_H = 290, 380
local menu = new("Frame", { Name = "DanceMenu", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
	Size = UDim2.fromOffset(MENU_W, MENU_H), BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.08, Visible = false }, gui)
round(menu, 16)
outline(menu, GOLD, 2)
new("UISizeConstraint", { MaxSize = Vector2.new(MENU_W, MENU_H) }, menu)
local title = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24),
	Font = Enum.Font.GothamBlack, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD,
	Text = "PICK A DANCE" }, menu)
local nowLabel = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 36),
	Size = UDim2.new(1, -32, 0, 16), Font = Enum.Font.GothamMedium, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = CREAM, Text = "" }, menu)

-- Random, Stop and Close on top
local function topChip(text, x, color, onClick)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, 58), Size = UDim2.fromOffset(80, 30), BackgroundColor3 = color,
		Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = text }, menu)
	round(b, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, b)
	b.Activated:Connect(onClick)
	return b
end

-- Dances / Poses tabs
local tab = "Dances"
local tabButtons = {}
for i, name in ipairs({ "Dances", "Poses" }) do
	local b = new("TextButton", { Name = name .. "Tab", Position = UDim2.new((i - 1) * 0.5, i == 1 and 16 or 4, 0, 96),
		Size = UDim2.new(0.5, -20, 0, 30), BackgroundColor3 = CHIP, Font = Enum.Font.GothamBlack, TextScaled = true,
		TextColor3 = CREAM, Text = name }, menu)
	round(b, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
	tabButtons[name] = b
end

local list = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 134), Size = UDim2.new(1, -24, 1, -146), BackgroundTransparency = 1,
	ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BorderSizePixel = 0 }, menu)
new("UIGridLayout", { CellSize = UDim2.fromOffset(122, 32), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 8) }, list)

local track = nil
local playingName = nil
local cache = {}         -- [animation id] = { animator, track }
local chips = {}         -- [name] = button

local function paint()
	for name, b in pairs(chips) do
		local on = name == playingName
		b.BackgroundColor3 = on and GOLD or CHIP
		b.TextColor3 = on and PLUM_DARK or CREAM
	end
	nowLabel.Text = playingName and ((POSE_NAMES[playingName] and "Posing: " or "Dancing: ") .. playingName) or ""
	button.Text = playingName and "💃 Dances  •  On" or "💃 Dances"
end

local function stopDance()
	if track then
		track:Stop(0.3)
		track = nil
	end
	playingName = nil
	paint()
end

local function currentList()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.RigType == Enum.HumanoidRigType.R6 then return DANCES_R6 end
	return tab == "Poses" and POSES or DANCES
end

local function playDance(name, id)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	if track then track:Stop(0.2) end
	local c = cache[id]
	if not c or c.animator ~= animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = "rbxassetid://" .. id
		local ok, t = pcall(function() return animator:LoadAnimation(anim) end)
		if not ok then return end
		c = { animator = animator, track = t }
		cache[id] = c
	end
	track = c.track
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0.2)
	playingName = name
	paint()
end

local builtFor = nil
local function buildChips()
	local dances = currentList()
	if builtFor == dances then return end
	builtFor = dances
	for _, b in pairs(chips) do b:Destroy() end
	chips = {}
	for i, d in ipairs(dances) do
		local b = new("TextButton", { Name = d[1], LayoutOrder = i, BackgroundColor3 = CHIP, Font = Enum.Font.GothamBold, TextScaled = true,
			TextColor3 = CREAM, Text = d[1] }, list)
		round(b, 10)
		outline(b, Color3.fromRGB(130, 100, 130), 1)
		new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
		new("UITextSizeConstraint", { MaxTextSize = 15 }, b)
		b.Activated:Connect(function() playDance(d[1], d[2]) end)
		chips[d[1]] = b
	end
	title.Text = (dances == POSES and "PICK A POSE  (" or "PICK A DANCE  (") .. #dances .. ")"
	for name, b in pairs(tabButtons) do
		local on = name == tab
		b.BackgroundColor3 = on and GOLD or CHIP
		b.TextColor3 = on and PLUM_DARK or CREAM
		b.Text = name .. "  " .. (name == "Poses" and #POSES or #DANCES)
	end
	list.CanvasPosition = Vector2.zero
	paint()
end

for name, b in pairs(tabButtons) do
	b.Activated:Connect(function()
		tab = name
		buildChips()
	end)
end

topChip("🎲 Random", 16, Color3.fromRGB(70, 110, 170), function()
	local dances = currentList()
	local d = dances[math.random(#dances)]
	playDance(d[1], d[2])
end)
topChip("■ Stop", 104, MAROON, stopDance)
topChip("Close", 192, Color3.fromRGB(90, 80, 96), function() menu.Visible = false end)

button.Activated:Connect(function()
	buildChips()
	menu.Visible = not menu.Visible
	button.Size = UDim2.fromOffset(186, 48)
	TweenService:Create(button, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(200, 52) }):Play()
end)

player.CharacterAdded:Connect(function()
	track = nil
	playingName = nil
	cache = {}
	builtFor = nil
	paint()
end)

------------------------------------------------------------------ DJ Batchmate booth
-- Press E at the DJ table to open this list. The song you pick plays for everyone at the party.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Songs = require(ReplicatedStorage:WaitForChild("PartySongs"))
local dj = ReplicatedStorage:WaitForChild("PartyDJ", 15)

local DJ_W, DJ_H = 360, 400
local djPanel = new("Frame", { Name = "DJPanel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(DJ_W, DJ_H), BackgroundColor3 = PLUM_DARK, Visible = false }, gui)
round(djPanel, 16)
outline(djPanel, GOLD, 3)
local djHead = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = MAROON }, djPanel)
round(djHead, 16)
new("Frame", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16), BackgroundColor3 = MAROON, BorderSizePixel = 0 }, djHead)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -110, 0, 26), Font = Enum.Font.GothamBlack,
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "🎧 DJ BATCHMATE" }, djHead)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(17, 34), Size = UDim2.new(1, -110, 0, 15), Font = Enum.Font.GothamMedium,
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CREAM, Text = "Pick a song for the whole party" }, djHead)
local djClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 13), Size = UDim2.fromOffset(78, 32),
	BackgroundColor3 = PLUM_DARK, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = CREAM, Text = "Close" }, djHead)
round(djClose, 10)
new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, djClose)
djClose.Activated:Connect(function() djPanel.Visible = false end)

local djNow = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 66), Size = UDim2.new(1, -32, 0, 34), Font = Enum.Font.GothamBold,
	TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "" }, djPanel)
-- DJ Pass owners: type any Roblox music ID and play it for the party (PartyDJServer checks it first)
local djCustom = new("Frame", { Name = "DJCustom", Position = UDim2.fromOffset(12, 106), Size = UDim2.new(1, -24, 0, 38),
	BackgroundTransparency = 1, Visible = false }, djPanel)
local idBox = new("TextBox", { Name = "MusicId", Size = UDim2.new(1, -92, 1, 0), BackgroundColor3 = CHIP, Font = Enum.Font.GothamBold,
	TextScaled = true, TextColor3 = CREAM, PlaceholderText = "🎟 Type a music ID", PlaceholderColor3 = Color3.fromRGB(190, 170, 190),
	Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, djCustom)
round(idBox, 10)
outline(idBox, GOLD, 1)
new("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, idBox)
local idPlay = new("TextButton", { Name = "PlayId", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(84, 38),
	BackgroundColor3 = Color3.fromRGB(60, 160, 90), Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "▶ Play" }, djCustom)
round(idPlay, 10)
new("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, idPlay)

local djList = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 106), Size = UDim2.new(1, -24, 1, -118), BackgroundTransparency = 1,
	ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, djPanel)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, djList)
new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) }, djList)

local songRows = {}
local lastPickAt = 0
for i, s in ipairs(Songs) do
	local row = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = CHIP, Text = "", AutoButtonColor = true }, djList)
	round(row, 10)
	local name = new("TextLabel", { Name = "SongName", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -110, 0, 20),
		Font = Enum.Font.GothamBold, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CREAM, Text = s.Name }, row)
	new("UITextSizeConstraint", { MaxTextSize = 16 }, name)
	local tag = new("TextLabel", { Name = "Tag", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(88, 22),
		BackgroundColor3 = Color3.fromRGB(110, 80, 110), Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = CREAM, Text = s.Tag }, row)
	round(tag, 11)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, tag)
	row.Activated:Connect(function()
		if not dj then return end
		if not player:GetAttribute("DJUnlocked") then
			djNow.Text = "🔒 Locked: earn " .. (dj:GetAttribute("TitlesNeeded") or 5) .. " Titles or get the DJ Pass to pick songs"
			return
		end
		if os.clock() - lastPickAt < 8 then
			djNow.Text = "Wait a few seconds before picking again"
			return
		end
		lastPickAt = os.clock()
		dj.Pick:FireServer(i)
	end)
	songRows[i] = row
end

-- Locked box: song picking unlocks with the DJ Pass (Game Pass) or by earning enough Legend Titles.
-- Until then you can still open the list and see what's playing.
local MarketplaceService = game:GetService("MarketplaceService")
local djLock = new("Frame", { Name = "DJLock", Position = UDim2.fromOffset(12, 104), Size = UDim2.new(1, -24, 0, 150),
	BackgroundColor3 = Color3.fromRGB(70, 40, 70), Visible = false }, djPanel)
round(djLock, 12)
outline(djLock, GOLD, 2)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 22), Font = Enum.Font.GothamBlack,
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = "🔒 SONG PICKING IS LOCKED" }, djLock)
new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 15), Font = Enum.Font.GothamMedium,
	TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CREAM, Text = "Unlock it one of two ways:" }, djLock)
local lockTitles = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 0, 36), Font = Enum.Font.GothamBold,
	TextScaled = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = CREAM, Text = "" }, djLock)
local lockBuy = new("TextButton", { Name = "BuyDJPass", Position = UDim2.fromOffset(12, 98), Size = UDim2.new(1, -24, 0, 40),
	BackgroundColor3 = Color3.fromRGB(60, 160, 90), Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "" }, djLock)
round(lockBuy, 10)
new("UIPadding", { PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, lockBuy)
lockBuy.Activated:Connect(function()
	local id = dj and dj:GetAttribute("PassId") or 0
	if id > 0 then
		MarketplaceService:PromptGamePassPurchase(player, id)
	end
end)

local function paintLock()
	if not dj then return end
	local unlocked = player:GetAttribute("DJUnlocked") == true
	local need = dj:GetAttribute("TitlesNeeded") or 5
	local have = player:GetAttribute("TitlesEarned") or 0
	djLock.Visible = not unlocked
	lockTitles.Text = "★ 1. Earn " .. need .. " Legend Titles (you have " .. math.min(have, need) .. "/" .. need .. ").  Tap ★ Titles to see how."
	local id = dj:GetAttribute("PassId") or 0
	lockBuy.Text = id > 0 and "🎟 2. Get the DJ Pass" or "🎟 2. DJ Pass: coming soon"
	lockBuy.AutoButtonColor = id > 0
	lockBuy.BackgroundColor3 = id > 0 and Color3.fromRGB(60, 160, 90) or Color3.fromRGB(110, 100, 110)
	local pass = player:GetAttribute("DJPass") == true
	djCustom.Visible = pass
	local top = (not unlocked) and 262 or (pass and 150 or 106)
	djList.Position = UDim2.fromOffset(12, top)
	djList.Size = UDim2.new(1, -24, 1, -(top + 12))
	for _, row in pairs(songRows) do row.BackgroundTransparency = unlocked and 0 or 0.35 end
end

local function paintDJ()
	if not dj then return end
	local custom = dj:FindFirstChild("CustomId") and dj.CustomId.Value > 0
	local i = custom and 0 or dj.SongIndex.Value
	for k, row in pairs(songRows) do
		local on = k == i
		row.BackgroundColor3 = on and GOLD or CHIP
		row.SongName.TextColor3 = on and PLUM_DARK or CREAM
	end
	local name = custom and dj.CustomName.Value or (Songs[i] and Songs[i].Name)
	local who = dj.PickedBy.Value
	djNow.Text = name and ("♪ Now playing: " .. name .. (who ~= "" and ("  •  picked by " .. who) or "")) or ""
	paintLock()
end

if dj then
	dj.Open.OnClientEvent:Connect(function()
		menu.Visible = false
		paintDJ()
		djPanel.Visible = true
	end)
	dj.SongIndex.Changed:Connect(paintDJ)
	dj.StartTime.Changed:Connect(paintDJ)
	dj.PickedBy.Changed:Connect(paintDJ)
	player:GetAttributeChangedSignal("DJUnlocked"):Connect(paintLock)
	player:GetAttributeChangedSignal("TitlesEarned"):Connect(paintLock)
	player:GetAttributeChangedSignal("DJPass"):Connect(paintLock)

	-- Play button for a typed music ID
	local checking = false
	idPlay.Activated:Connect(function()
		if checking then return end
		local digits = string.match(idBox.Text, "%d+")
		local id = digits and tonumber(digits)
		if not id then
			djNow.Text = "Type the music ID (only the numbers)"
			return
		end
		checking = true
		idPlay.Text = "..."
		djNow.Text = "Checking that song..."
		local ok, played, msg = pcall(function() return dj.PlayId:InvokeServer(id) end)
		checking = false
		idPlay.Text = "▶ Play"
		if not ok then
			djNow.Text = "Something went wrong. Try again."
		elseif played then
			idBox.Text = ""
			paintDJ()
		else
			djNow.Text = "⚠ " .. tostring(msg)
		end
	end)
	dj:GetAttributeChangedSignal("PassId"):Connect(paintLock)
end

local function inArea(p)
	return p.X >= AREA_MIN.X and p.X <= AREA_MAX.X and p.Y >= AREA_MIN.Y and p.Y <= AREA_MAX.Y
		and p.Z >= AREA_MIN.Z and p.Z <= AREA_MAX.Z
end

while true do
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local here = root ~= nil and inArea(root.Position)
	button.Visible = here
	if not here then
		menu.Visible = false
		djPanel.Visible = false
	end
	if track and (not here or (hum and hum.MoveDirection.Magnitude > 0.1)) then
		stopDance()
	end
	task.wait(0.15)
end
