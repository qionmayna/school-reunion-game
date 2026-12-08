--[[
  PartyStageClient  (LocalScript in StarterPlayerScripts)
  Makes the party corner come alive (built by ServerStorage.MapTools.PartyStage):
   - the dance floor tiles change colors in fun patterns
   - the stage lights change colors
   - a "Dances" button shows up when you are on the dance floor or the stage.
     It opens a list of dances: pick one to dance, "Random" for a surprise,
     "Stop" to stop. Walking also stops the dance.
  The dances are Roblox's own emote animations (made by Roblox, so every game
  may play them). To add one, put its animation id in DANCES below.
  The party music is played by LobbyMusicClient (the "Party" zone), so the
  Music: On / Off button works here too.
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- the party area: dance floor + stage (studs)
local AREA_MIN = Vector3.new(54, -5, -154)
local AREA_MAX = Vector3.new(80, 20, -111)

local COLORS = {
	Color3.fromRGB(230, 60, 70), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 130, 230),
	Color3.fromRGB(70, 190, 100), Color3.fromRGB(240, 120, 200), Color3.fromRGB(255, 140, 40),
	Color3.fromRGB(150, 100, 240), Color3.fromRGB(40, 210, 220),
}

-- Dances for normal (R15) avatars: Roblox's emote animations
local DANCES = {
	{ "Dance 1", 507771019 }, { "Dance 2", 507776043 }, { "Dance 3", 507777268 },
	{ "Floss", 10714340543 }, { "Line Dance", 10714383856 }, { "Cha Cha", 6862001787 },
	{ "Samba", 10714386947 }, { "Shuffle", 10714371274 }, { "Break Dance", 10714003221 },
	{ "Top Rock", 10714336041 }, { "Robot", 10714392151 }, { "Baby Dance", 10713983178 },
	{ "Dorky Dance", 10714069471 }, { "Dolphin Dance", 10714068222 }, { "Swan Dance", 10714352930 },
	{ "Air Dance", 10713957138 }, { "Side to Side", 10714366910 }, { "Fancy Feet", 10714076981 },
	{ "Fast Hands", 10714100539 }, { "Block Partier", 10713988674 }, { "Around Town", 10713981723 },
	{ "Keeping Time", 10714380563 }, { "Twirl", 10714293450 }, { "Swish", 10714349738 },
	{ "Rock On", 10714403700 }, { "Louder", 10714385204 }, { "Idol", 10714372526 },
	{ "Fashionable", 10714091938 }, { "Flowing Breeze", 10714342957 }, { "Quiet Waves", 10714390497 },
	{ "Celebrate", 10714016223 }, { "Jumping Cheer", 5895324424 }, { "Stadium", 10714356920 },
	{ "Applaud", 10713966026 }, { "Happy", 10714352626 }, { "Haha", 10714350889 },
	{ "Jacks", 10714375667 }, { "Monkey", 10714388352 }, { "Zombie", 10714089137 },
	{ "Bodybuilder", 10713990381 }, { "Hero Landing", 10714360164 }, { "Godlike", 10714347256 },
	{ "Greatest", 10714349037 }, { "Hello", 10714359093 }, { "High Wave", 10714362852 },
	{ "Jumping Wave", 10714378156 }, { "Salute", 10714389988 }, { "Curtsy", 10714061912 },
}
-- Older blocky (R6) avatars can only do these three
local DANCES_R6 = { { "Dance 1", 182435998 }, { "Dance 2", 182491037 }, { "Dance 3", 182491065 } }

------------------------------------------------------------------ floor + lights
local step = 0
local function floorColor(c, r, mode)
	if mode == 1 then          -- checkerboard that swaps
		return COLORS[((c + r + step) % 2 == 0) and (step % #COLORS + 1) or ((step + 3) % #COLORS + 1)]
	elseif mode == 2 then      -- rainbow wave rolling toward the stage
		return COLORS[((r + step) % #COLORS) + 1]
	elseif mode == 3 then      -- rings from the middle
		local d = math.floor(math.abs(c - 2) + math.abs(r - 2.5))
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
			t.Color = floorColor(t:GetAttribute("Col") or 0, t:GetAttribute("Row") or 0, mode)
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

local MENU_W, MENU_H = 420, 300
local menu = new("Frame", { Name = "DanceMenu", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -86),
	Size = UDim2.fromOffset(MENU_W, MENU_H), BackgroundColor3 = PLUM_DARK, Visible = false }, gui)
round(menu, 16)
outline(menu, GOLD, 2)
new("UISizeConstraint", { MaxSize = Vector2.new(MENU_W, MENU_H) }, menu)
local title = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24),
	Font = Enum.Font.GothamBlack, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD,
	Text = "PICK A DANCE" }, menu)
local nowLabel = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(1, -16, 0, 14), AnchorPoint = Vector2.new(1, 0),
	Size = UDim2.fromOffset(200, 18), Font = Enum.Font.GothamMedium, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = CREAM, Text = "" }, menu)

-- Random and Stop on top
local function topChip(text, x, color, onClick)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, 42), Size = UDim2.fromOffset(120, 30), BackgroundColor3 = color,
		Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = text }, menu)
	round(b, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, b)
	b.Activated:Connect(onClick)
	return b
end

local list = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 82), Size = UDim2.new(1, -24, 1, -94), BackgroundTransparency = 1,
	ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	BorderSizePixel = 0 }, menu)
new("UIGridLayout", { CellSize = UDim2.fromOffset(124, 32), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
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
	nowLabel.Text = playingName and ("Dancing: " .. playingName) or ""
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
	return (hum and hum.RigType == Enum.HumanoidRigType.R6) and DANCES_R6 or DANCES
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
		local b = new("TextButton", { LayoutOrder = i, BackgroundColor3 = CHIP, Font = Enum.Font.GothamBold, TextScaled = true,
			TextColor3 = CREAM, Text = d[1] }, list)
		round(b, 10)
		outline(b, Color3.fromRGB(130, 100, 130), 1)
		new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
		new("UITextSizeConstraint", { MaxTextSize = 15 }, b)
		b.Activated:Connect(function() playDance(d[1], d[2]) end)
		chips[d[1]] = b
	end
	title.Text = "PICK A DANCE  (" .. #dances .. ")"
	paint()
end

topChip("🎲 Random", 16, Color3.fromRGB(70, 110, 170), function()
	local dances = currentList()
	local d = dances[math.random(#dances)]
	playDance(d[1], d[2])
end)
topChip("■ Stop", 144, MAROON, stopDance)
local closeBtn = topChip("Close", MENU_W - 136, Color3.fromRGB(90, 80, 96), function() menu.Visible = false end)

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
	if not here then menu.Visible = false end
	if track and (not here or (hum and hum.MoveDirection.Magnitude > 0.1)) then
		stopDance()
	end
	task.wait(0.15)
end
