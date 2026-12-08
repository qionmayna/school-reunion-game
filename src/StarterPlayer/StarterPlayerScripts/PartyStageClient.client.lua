--[[
  PartyStageClient  (LocalScript in StarterPlayerScripts)
  Makes the party corner come alive (built by ServerStorage.MapTools.PartyStage):
   - the dance floor tiles change colors in fun patterns
   - the stage lights and LED screens change colors
   - the DJ Batchmate list: press E at the DJ table to pick the party song
     (PartyDJServer plays it for everyone). Picking is locked until you own
     the DJ Pass or have earned enough Legend Titles; the list shows how.
  The Dance menu lives in its own script now: StarterPlayerScripts.DanceClient
  (dances are listed in ReplicatedStorage.Dance.DanceCatalog).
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

------------------------------------------------------------------ shared UI helpers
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
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and inArea(root.Position)) then
		djPanel.Visible = false
	end
	task.wait(0.25)
end