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

  DJ PASS EXTRA: players who own the DJ Pass can also type any Roblox music ID
  and play it for the party. The server checks the ID first (it must be audio
  that Roblox lets this game play) and tells the player if it can't.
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
local DJ_PASS_ID = 2117676874   -- "DJ Pass", 100 Robux
local TITLES_NEEDED = 5

-- music IDs typed by DJ Pass owners
local CUSTOM_COOLDOWN = 20   -- seconds between typed IDs for one player
local CUSTOM_MAX_LENGTH = 600 -- longest song allowed (seconds)
local LOAD_TIMEOUT = 8       -- how long to wait for Roblox to load the sound

-- shared state everyone's screen reads
local folder = Instance.new("Folder")
folder.Name = "PartyDJ"
local songIndex = Instance.new("IntValue"); songIndex.Name = "SongIndex"; songIndex.Parent = folder
local startTime = Instance.new("NumberValue"); startTime.Name = "StartTime"; startTime.Parent = folder
local pickedBy = Instance.new("StringValue"); pickedBy.Name = "PickedBy"; pickedBy.Parent = folder
local openEvent = Instance.new("RemoteEvent"); openEvent.Name = "Open"; openEvent.Parent = folder
local pickEvent = Instance.new("RemoteEvent"); pickEvent.Name = "Pick"; pickEvent.Parent = folder
-- a typed music ID (0 = a song from the list is playing)
local customId = Instance.new("IntValue"); customId.Name = "CustomId"; customId.Parent = folder
local customName = Instance.new("StringValue"); customName.Name = "CustomName"; customName.Parent = folder
local customLength = Instance.new("NumberValue"); customLength.Name = "CustomLength"; customLength.Parent = folder
local playIdFunc = Instance.new("RemoteFunction"); playIdFunc.Name = "PlayId"; playIdFunc.Parent = folder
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
	-- typing music IDs is only for DJ Pass owners ("unlock" in the dev panel also allows it, for testing)
	local pass = hasPass[player] == true
	if force == "unlock" then pass = true elseif force == "lock" then pass = false end
	player:SetAttribute("DJPass", pass)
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

local function setSign(name, who)
	if nowText then
		nowText.Text = "♪ " .. name .. (who and who ~= "" and ("\npicked by " .. who) or "")
	end
end

local function play(i, who)
	customId.Value = 0
	customName.Value = ""
	customLength.Value = 0
	songIndex.Value = i
	pickedBy.Value = who or ""
	startTime.Value = Workspace:GetServerTimeNow()
	setSign(Songs[i].Name, who)
end

local function playCustom(id, name, length, who)
	customId.Value = id
	customName.Value = name
	customLength.Value = length
	pickedBy.Value = who or ""
	startTime.Value = Workspace:GetServerTimeNow()  -- clients listen for this, so set it last
	setSign(name, who)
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

------------------------------------------------------------------ typing a music ID (DJ Pass)
-- Roblox only plays audio that is public or that this game has permission to use.
-- So the server tries to load the sound first, and only plays it for everyone if that works.
local lastCustom = {}   -- last time this player's ID started playing (the 20 second wait)
local lastTry = {}      -- last time this player tried an ID (a short wait, even if it failed)
local busy = {}

local function loadLength(id)
	local s = Instance.new("Sound")
	s.Name = "DJCheck"
	s.Volume = 0
	s.SoundId = "rbxassetid://" .. id
	s.Parent = game:GetService("SoundService")
	local t0 = os.clock()
	while not s.IsLoaded and os.clock() - t0 < LOAD_TIMEOUT do
		task.wait(0.2)
	end
	local length = s.IsLoaded and s.TimeLength or 0
	s:Destroy()
	return length
end

playIdFunc.OnServerInvoke = function(player, id)
	if player:GetAttribute("DJPass") ~= true then
		return false, "🎟 Only DJ Pass owners can play their own music ID."
	end
	if type(id) ~= "number" or id ~= id or id < 1 or id > 1e15 or id ~= math.floor(id) then
		return false, "That doesn't look like a music ID. Type only the numbers."
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and djTable) or (root.Position - djTable.Position).Magnitude > MAX_DISTANCE then
		return false, "Stand at the DJ table to play a song."
	end
	local now = os.clock()
	if lastCustom[player] and now - lastCustom[player] < CUSTOM_COOLDOWN then
		return false, "Wait " .. math.ceil(CUSTOM_COOLDOWN - (now - lastCustom[player])) .. " seconds before playing another ID."
	end
	if busy[player] then return false, "Still checking your last ID..." end
	if lastTry[player] and now - lastTry[player] < 3 then return false, "Slow down a little, then try again." end
	busy[player] = true
	lastTry[player] = now

	-- 1. is it really audio?
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Asset)
	if not ok or type(info) ~= "table" then
		busy[player] = nil
		return false, "Couldn't find that ID. Check the number and try again."
	end
	if info.AssetTypeId ~= Enum.AssetType.Audio.Value then
		busy[player] = nil
		return false, "That ID isn't music. Use the ID of an audio from the Creator Store."
	end
	-- 2. can this game play it? (private or not-allowed audio won't load)
	local length = loadLength(id)
	busy[player] = nil
	if length <= 0 then
		return false, "Roblox won't let this song play in our game (it may be private). Try a song from the Creator Store's free Music list."
	end
	if length > CUSTOM_MAX_LENGTH then
		return false, "That song is too long (the limit is " .. math.floor(CUSTOM_MAX_LENGTH / 60) .. " minutes)."
	end
	local name = tostring(info.Name or ("Song " .. id))
	if #name > 40 then name = string.sub(name, 1, 40) .. "..." end
	lastCustom[player] = os.clock()
	playCustom(id, name, length, player.DisplayName)
	return true, "♪ Now playing: " .. name
end
Players.PlayerRemoving:Connect(function(p) lastCustom[p] = nil; lastTry[p] = nil; busy[p] = nil end)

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
	local length = customId.Value > 0 and customLength.Value or (Songs[songIndex.Value] and Songs[songIndex.Value].Length)
	if length and Workspace:GetServerTimeNow() - startTime.Value > length + 1 then
		play(songIndex.Value % #Songs + 1, nil)
	end
end
