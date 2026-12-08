--[[
  PartyDJServer  (Script in ServerScriptService)
  The "DJ Batchmate" booth on the party stage:
   - walk up to the DJ table and press E ("Pick a Song")
   - pick a song from ReplicatedStorage.PartySongs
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

-- shared state everyone's screen reads
local folder = Instance.new("Folder")
folder.Name = "PartyDJ"
local songIndex = Instance.new("IntValue"); songIndex.Name = "SongIndex"; songIndex.Parent = folder
local startTime = Instance.new("NumberValue"); startTime.Name = "StartTime"; startTime.Parent = folder
local pickedBy = Instance.new("StringValue"); pickedBy.Name = "PickedBy"; pickedBy.Parent = folder
local openEvent = Instance.new("RemoteEvent"); openEvent.Name = "Open"; openEvent.Parent = folder
local pickEvent = Instance.new("RemoteEvent"); pickEvent.Name = "Pick"; pickEvent.Parent = folder
folder.Parent = ReplicatedStorage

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
	local now = os.clock()
	if lastPick[player] and now - lastPick[player] < PICK_COOLDOWN then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and djTable) or (root.Position - djTable.Position).Magnitude > MAX_DISTANCE then return end
	lastPick[player] = now
	play(i, player.DisplayName)
end)
Players.PlayerRemoving:Connect(function(p) lastPick[p] = nil end)

------------------------------------------------------------------ next song by itself
play(math.random(#Songs), nil)
while true do
	task.wait(1)
	local s = Songs[songIndex.Value]
	if s and Workspace:GetServerTimeNow() - startTime.Value > s.Length + 1 then
		play(songIndex.Value % #Songs + 1, nil)
	end
end
