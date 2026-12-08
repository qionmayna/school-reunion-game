--[[
  PartyDJServer  (Script in ServerScriptService)
  The "DJ Batchmate" booth on the party stage:
   - walk up to the DJ table and press E ("Pick a Song")
   - pick a song from ReplicatedStorage.PartySongs (unlocked by the DJ Pass
     or by earning Legend Titles, see WHO MAY PICK SONGS below)
   - everyone at the party hears the same song at the same time
  When a song ends, the next one in the list starts by itself.
  A sign above the DJ table shows what's playing and who picked it.

  The music itself is played on each player's screen by LobbyMusicClient
  (the "Party" zone), so the Music: On / Off button still works.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Songs = require(ReplicatedStorage:WaitForChild("PartySongs"))

local PICK_COOLDOWN = 8      -- seconds between picks for one player
local MAX_DISTANCE = 16      -- how close you must be to the DJ table

-- WHO MAY PICK SONGS
-- Everyone can open the list and hear the music, but picking a song is unlocked by EITHER:
--   1. owning the "DJ Pass" Game Pass, or
--   2. earning TITLES_NEEDED Legend Titles (the starting "Batchmate" title doesn't count).
-- Make the Game Pass on the Creator Dashboard, then put its number here (0 = no pass yet).
local DJ_PASS_ID = 0
local TITLES_NEEDED = 5

-- shared state everyone's screen reads
local folder = Instance.new("Folder")
folder.Name = "PartyDJ"
local songIndex = Instance.new("IntValue"); songIndex.Name = "SongIndex"; songIndex.Parent = folder
local startTime = Instance.new("NumberValue"); startTime.Name = "StartTime"; startTime.Parent = folder
local pickedBy = Instance.new("StringValue"); pickedBy.Name = "PickedBy"; pickedBy.Parent = folder
local openEvent = Instance.new("RemoteEvent"); openEvent.Name = "Open"; openEvent.Parent = folder
local pickEvent = Instance.new("RemoteEvent"); pickEvent.Name = "Pick"; pickEvent.Parent = folder
folder:SetAttribute("PassId", DJ_PASS_ID)
folder:SetAttribute("TitlesNeeded", TITLES_NEEDED)
folder.Parent = ReplicatedStorage

------------------------------------------------------------------ unlocking
local MarketplaceService = game:GetService("MarketplaceService")
local hasPass = {}

local function refreshUnlock(player)
	local titles = player:GetAttribute("TitlesEarned") or 0
	local unlocked = hasPass[player] == true or titles >= TITLES_NEEDED
	-- the dev panel can force it for testing: "unlock" / "lock" (nothing = normal rules)
	local force = player:GetAttribute("DJOverride")
	if force == "unlock" then unlocked = true elseif force == "lock" then unlocked = false end
	player:SetAttribute("DJUnlocked", unlocked)
end

local function onJoin(player)
	player:GetAttributeChangedSignal("TitlesEarned"):Connect(function() refreshUnlock(player) end)
	player:GetAttributeChangedSignal("DJOverride"):Connect(function() refreshUnlock(player) end)
	refreshUnlock(player)
	if DJ_PASS_ID > 0 then
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, DJ_PASS_ID)
		if ok and owns then
			hasPass[player] = true
			refreshUnlock(player)
		end
	end
end
Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end
Players.PlayerRemoving:Connect(function(p) hasPass[p] = nil end)

-- bought the pass just now (works right away, no rejoin needed)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == DJ_PASS_ID then
		hasPass[player] = true
		refreshUnlock(player)
	end
end)

local stage = Workspace:WaitForChild("School"):WaitForChild("PartyStage", 30)
local djTable = stage and stage:WaitForChild("DJTable", 10)

------------------------------------------------------------------ now playing sign
local nowText
if djTable then
	local board = Instance.new("BillboardGui")
	board.Name = "NowPlaying"
	board.Size = UDim2.fromOffset(260, 56)
	board.StudsOffset = Vector3.new(0, 3.2, 0)
	board.MaxDistance = 70
	board.LightInfluence = 0
	board.Parent = djTable
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(46, 30, 52)
	bg.BackgroundTransparency = 0.1
	bg.Parent = board
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 10)
	local stroke = Instance.new("UIStroke", bg)
	stroke.Color = Color3.fromRGB(222, 178, 70)
	stroke.Thickness = 2
	nowText = Instance.new("TextLabel")
	nowText.BackgroundTransparency = 1
	nowText.Size = UDim2.new(1, -16, 1, -8)
	nowText.Position = UDim2.fromOffset(8, 4)
	nowText.Font = Enum.Font.GothamBold
	nowText.TextScaled = true
	nowText.TextColor3 = Color3.fromRGB(250, 240, 220)
	nowText.Parent = bg

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DJPrompt"
	prompt.ActionText = "Pick a Song"
	prompt.ObjectText = "DJ Batchmate"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = djTable
	prompt.Triggered:Connect(function(player)
		openEvent:FireClient(player)
	end)
end

local function play(i, who)
	songIndex.Value = i
	pickedBy.Value = who or ""
	startTime.Value = Workspace:GetServerTimeNow()
	if nowText then
		local s = Songs[i]
		nowText.Text = "♪ " .. s.Name .. (who and who ~= "" and ("\npicked by " .. who) or "")
	end
end

------------------------------------------------------------------ picking a song
local lastPick = {}
pickEvent.OnServerEvent:Connect(function(player, i)
	if type(i) ~= "number" or i ~= math.floor(i) or not Songs[i] then return end
	if player:GetAttribute("DJUnlocked") ~= true then return end
	local now = os.clock()
	if lastPick[player] and now - lastPick[player] < PICK_COOLDOWN then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and djTable) or (root.Position - djTable.Position).Magnitude > MAX_DISTANCE then return end
	lastPick[player] = now
	play(i, player.DisplayName)
end)
Players.PlayerRemoving:Connect(function(p) lastPick[p] = nil end)

-- dev panel: "next" skips to the next song (DevPanelServer checks who may do this)
local devHook = game:GetService("ServerStorage"):FindFirstChild("PartyDJDev") or Instance.new("BindableEvent")
devHook.Name = "PartyDJDev"
devHook.Parent = game:GetService("ServerStorage")
devHook.Event:Connect(function(action, who)
	if action == "next" then
		play(songIndex.Value % #Songs + 1, who)
	end
end)

------------------------------------------------------------------ next song by itself
play(math.random(#Songs), nil)
while true do
	task.wait(1)
	local s = Songs[songIndex.Value]
	if s and Workspace:GetServerTimeNow() - startTime.Value > s.Length + 1 then
		play(songIndex.Value % #Songs + 1, nil)
	end
end
