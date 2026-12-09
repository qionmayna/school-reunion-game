--[[
  DevPanelServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  The 🛠 Dev panel: testing tools only the game's owner can use.
  The screen is in StarterPlayerScripts.DevPanelClient.

  WHO CAN USE IT
   - the accounts in DEV_USER_IDS (Qionmayna),
   - the owner of the group that owns the game,
   - anyone testing in Roblox Studio.
  The server checks this on every button press, so other players
  can't use it even if they find the panel.

  Buttons that need the server go through ReplicatedStorage.DevPanel.Request:
   - Titles: give yourself every title / reset your titles and progress
   - DJ booth: force unlock, force lock, normal rules, skip to the next song
   - Pageant: finish today's task, clear today's task and votes, preview the sash and crown,
     play the coronation effect
   - Heal, Respawn
  Teleport, Fly and Speed run on your own screen (DevPanelClient).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local DEV_USER_IDS = { 10798182966 }   -- Qionmayna
local OWNER_GROUP_ID = 15520147         -- the group that owns the game (rank 255 = owner)

local folder = Instance.new("Folder")
folder.Name = "DevPanel"
local request = Instance.new("RemoteFunction")
request.Name = "Request"
request.Parent = folder
folder.Parent = ReplicatedStorage

local devs = {}

local function isDev(player)
	if RunService:IsStudio() then return true end
	if table.find(DEV_USER_IDS, player.UserId) then return true end
	local ok, rank = pcall(player.GetRankInGroup, player, OWNER_GROUP_ID)
	return ok and rank == 255
end

local function onJoin(player)
	devs[player] = isDev(player)
	player:SetAttribute("IsDev", devs[player])
end
Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end
Players.PlayerRemoving:Connect(function(p) devs[p] = nil end)

local lastCall = {}

request.OnServerInvoke = function(player, action, arg)
	if not devs[player] then return false, "Not allowed" end
	if type(action) ~= "string" then return false, "Bad request" end
	if lastCall[player] and os.clock() - lastCall[player] < 0.3 then return false, "Slow down" end
	lastCall[player] = os.clock()

	if action == "GrantAllTitles" or action == "ResetTitles" then
		local hook = ServerStorage:FindFirstChild("LegendsDev")
		if not hook then return false, "Titles aren't ready yet" end
		return hook:Invoke(player, action)

	elseif action == "DJForce" then
		if arg ~= "unlock" and arg ~= "lock" and arg ~= "normal" then return false, "Bad request" end
		player:SetAttribute("DJOverride", arg ~= "normal" and arg or nil)
		return true, "DJ booth: " .. arg

	elseif action == "DJNext" then
		local hook = ServerStorage:FindFirstChild("PartyDJDev")
		if not hook then return false, "DJ booth isn't ready yet" end
		hook:Fire("next", player.DisplayName)
		return true, "Skipped to the next song"

	elseif action == "Pageant" then
		local hook = ServerStorage:FindFirstChild("PageantDev")
		if not hook then return false, "Pageant isn't ready yet" end
		if arg ~= "CompleteTask" and arg ~= "ResetToday" and arg ~= "CrownMe" and arg ~= "Coronation" then return false, "Bad request" end
		return hook:Invoke(player, arg)

	elseif action == "Heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = hum.MaxHealth end
		return true, "Healed"

	elseif action == "Respawn" then
		player:LoadCharacter()
		return true, "Respawned"
	end
	return false, "Unknown button"
end
