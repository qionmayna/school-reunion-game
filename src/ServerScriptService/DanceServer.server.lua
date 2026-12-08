--[[
  DanceServer  (Script in ServerScriptService)
  The server side of the Dance menu (DanceClient):
   - checks every dance request against ReplicatedStorage.Dance.DanceCatalog
     (only listed, verified dances for your avatar type, in the party area,
     at an allowed speed, and not too many requests at once)
   - remembers what each player is dancing in player attributes:
       DanceId (catalog Id, "" = not dancing), DanceStart (server time),
       DanceSpeed, DanceSync (UserId of the player you are synced with, 0 = none)
     The animation itself plays on the player's own avatar, so everyone sees it.
   - Sync Dance: a player can choose to join someone's dance. They copy the
     same dance, speed and beat, and follow along until they leave, move,
     or the other player stops. Nobody is ever pulled into a sync.
   - saves each player's favorites and recently used dances (DataStore).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local folder = ReplicatedStorage:WaitForChild("Dance")
local Catalog = require(folder:WaitForChild("DanceCatalog"))

local remote = folder:FindFirstChild("DanceRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "DanceRemote"
	remote.Parent = folder
end

local MAX_FAVORITES = 40
local MAX_RECENT = 12
local SYNC_DISTANCE = 40
local RATE_COUNT, RATE_WINDOW = 10, 4 -- at most 10 requests every 4 seconds

local okStore, store = pcall(function() return DataStoreService:GetDataStore("HallwayLegends_Dance_v1") end)
if not okStore then store = nil end

local data = {}   -- [player] = { f = {ids}, r = {ids}, loaded = bool, dirty = bool }
local calls = {}  -- [player] = { times }

local function msg(plr, text)
	remote:FireClient(plr, "Msg", text)
end

local function sendData(plr)
	local d = data[plr]
	if d then remote:FireClient(plr, "Data", { Favorites = d.f, Recent = d.r }) end
end

local function rigOf(plr)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return nil, nil end
	return (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15", hum
end

local function inArea(plr)
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and Catalog.InArea(root.Position, 6)
end

local function allowed(plr)
	local now = os.clock()
	local t = calls[plr]
	if not t then t = {}; calls[plr] = t end
	while t[1] and now - t[1] > RATE_WINDOW do table.remove(t, 1) end
	if #t >= RATE_COUNT then return false end
	table.insert(t, now)
	return true
end

local function setDance(plr, id, start, speed, sync)
	plr:SetAttribute("DanceId", id)
	plr:SetAttribute("DanceStart", start)
	plr:SetAttribute("DanceSpeed", speed)
	plr:SetAttribute("DanceSync", sync)
end

local function clearDance(plr)
	setDance(plr, "", 0, 1, 0)
end

-- copy a leader's dance to everyone synced with them
local function updateFollowers(leader, stopped)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= leader and p:GetAttribute("DanceSync") == leader.UserId then
			if stopped then
				clearDance(p)
				msg(p, leader.DisplayName .. " stopped dancing, so the Sync Dance ended.")
			else
				local id = leader:GetAttribute("DanceId")
				local entry = Catalog.ById[id]
				local rig = rigOf(p)
				if entry and entry.Rig == rig then
					setDance(p, id, leader:GetAttribute("DanceStart"), leader:GetAttribute("DanceSpeed"), leader.UserId)
				else
					p:SetAttribute("DanceSync", 0)
					msg(p, "Sync ended: your avatar type can't do " .. (entry and entry.Name or "that dance") .. ".")
				end
			end
		end
	end
end

local function pushRecent(plr, id)
	local d = data[plr]
	if not d then return end
	for i = #d.r, 1, -1 do
		if d.r[i] == id then table.remove(d.r, i) end
	end
	table.insert(d.r, 1, id)
	while #d.r > MAX_RECENT do table.remove(d.r) end
	d.dirty = true
end

local handlers = {}

function handlers.Play(plr, id, speed)
	if type(id) ~= "string" then return end
	local entry = Catalog.ById[id]
	if not entry or not entry.Verified then
		remote:FireClient(plr, "Reject", "That dance isn't in the list.")
		return
	end
	local rig, hum = rigOf(plr)
	if not hum or hum.Health <= 0 then
		remote:FireClient(plr, "Reject", "")
		return
	end
	if entry.Rig ~= rig then
		remote:FireClient(plr, "Reject", entry.Name .. " doesn't work with your avatar type (" .. tostring(rig) .. ").")
		return
	end
	if not inArea(plr) then
		remote:FireClient(plr, "Reject", "Dances work on the dance floor and the party stage.")
		return
	end
	if hum.Sit then
		remote:FireClient(plr, "Reject", "Stand up first to dance.")
		return
	end
	speed = Catalog.ClampSpeed(speed)
	setDance(plr, id, workspace:GetServerTimeNow(), speed, 0)
	pushRecent(plr, id)
	sendData(plr)
	updateFollowers(plr, false)
end

function handlers.Stop(plr)
	if plr:GetAttribute("DanceId") == "" then return end
	clearDance(plr)
	updateFollowers(plr, true)
end

function handlers.Speed(plr, speed)
	local id = plr:GetAttribute("DanceId")
	if not id or id == "" then return end
	if plr:GetAttribute("DanceSync") ~= 0 then
		remote:FireClient(plr, "Reject", "While synced, the speed follows your partner.")
		return
	end
	speed = Catalog.ClampSpeed(speed)
	local old = plr:GetAttribute("DanceSpeed") or 1
	local now = workspace:GetServerTimeNow()
	-- keep the dance at the same spot: (now - start) * speed stays the same
	local pos = (now - (plr:GetAttribute("DanceStart") or now)) * old
	plr:SetAttribute("DanceStart", now - pos / speed)
	plr:SetAttribute("DanceSpeed", speed)
	updateFollowers(plr, false)
end

function handlers.Fav(plr, id, on)
	local d = data[plr]
	if not d or type(id) ~= "string" or not Catalog.ById[id] then return end
	for i = #d.f, 1, -1 do
		if d.f[i] == id then table.remove(d.f, i) end
	end
	if on then
		if #d.f >= MAX_FAVORITES then
			msg(plr, "You can have up to " .. MAX_FAVORITES .. " favorites.")
		else
			table.insert(d.f, 1, id)
		end
	end
	d.dirty = true
	sendData(plr)
end

function handlers.Sync(plr, leaderUserId)
	if type(leaderUserId) ~= "number" then return end
	if leaderUserId == plr.UserId then
		remote:FireClient(plr, "Reject", "You can't sync with yourself.")
		return
	end
	local leader = Players:GetPlayerByUserId(leaderUserId)
	-- joining someone who is synced joins the person they follow
	if leader and leader:GetAttribute("DanceSync") ~= 0 then
		leader = Players:GetPlayerByUserId(leader:GetAttribute("DanceSync")) or leader
	end
	if not leader then
		remote:FireClient(plr, "Reject", "That player isn't here anymore.")
		return
	end
	if leader == plr then
		remote:FireClient(plr, "Reject", "They're already synced with you!")
		return
	end
	local id = leader:GetAttribute("DanceId")
	local entry = Catalog.ById[id or ""]
	if not entry then
		remote:FireClient(plr, "Reject", leader.DisplayName .. " isn't dancing right now.")
		return
	end
	local rig, hum = rigOf(plr)
	if not hum or hum.Health <= 0 or entry.Rig ~= rig then
		remote:FireClient(plr, "Reject", "Your avatar type can't do " .. entry.Name .. ".")
		return
	end
	local a = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local b = leader.Character and leader.Character:FindFirstChild("HumanoidRootPart")
	if not a or not b or (a.Position - b.Position).Magnitude > SYNC_DISTANCE or not inArea(plr) then
		remote:FireClient(plr, "Reject", "Get closer to " .. leader.DisplayName .. " to sync.")
		return
	end
	setDance(plr, id, leader:GetAttribute("DanceStart"), leader:GetAttribute("DanceSpeed"), leader.UserId)
	pushRecent(plr, id)
	sendData(plr)
	msg(plr, "🔗 Synced with " .. leader.DisplayName .. ". Move or press Leave to stop.")
	msg(leader, "🔗 " .. plr.DisplayName .. " joined your dance!")
end

-- leave the sync but keep dancing the same dance
function handlers.Unsync(plr)
	if plr:GetAttribute("DanceSync") ~= 0 then
		plr:SetAttribute("DanceSync", 0)
	end
end

remote.OnServerEvent:Connect(function(plr, kind, a, b)
	local h = type(kind) == "string" and handlers[kind]
	if not h then return end
	if not allowed(plr) then
		remote:FireClient(plr, "Reject", "Slow down a little!")
		return
	end
	h(plr, a, b)
end)

------------------------------------------------------------------ players
local function load(plr)
	local d = { f = {}, r = {}, loaded = false, dirty = false }
	data[plr] = d
	if store then
		local ok, saved = pcall(function() return store:GetAsync("u_" .. plr.UserId) end)
		if ok then
			d.loaded = true
			if type(saved) == "table" then
				for _, id in ipairs(saved.f or {}) do
					if Catalog.ById[id] and #d.f < MAX_FAVORITES then table.insert(d.f, id) end
				end
				for _, id in ipairs(saved.r or {}) do
					if Catalog.ById[id] and #d.r < MAX_RECENT then table.insert(d.r, id) end
				end
			end
		end
	end
	if plr.Parent then sendData(plr) end
end

local function save(plr)
	local d = data[plr]
	if not d or not store or not d.loaded or not d.dirty then return end
	d.dirty = false
	pcall(function()
		store:SetAsync("u_" .. plr.UserId, { f = d.f, r = d.r })
	end)
end

local function onPlayer(plr)
	clearDance(plr)
	plr.CharacterAdded:Connect(function(char)
		if plr:GetAttribute("DanceId") ~= "" then updateFollowers(plr, true) end
		clearDance(plr)
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then
			hum.Died:Connect(function()
				if plr:GetAttribute("DanceId") ~= "" then
					clearDance(plr)
					updateFollowers(plr, true)
				end
			end)
		end
	end)
	task.spawn(load, plr)
end

for _, p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)

Players.PlayerRemoving:Connect(function(plr)
	updateFollowers(plr, true)
	save(plr)
	data[plr] = nil
	calls[plr] = nil
end)

-- the client asks for its favorites once its menu is ready
remote.OnServerEvent:Connect(function(plr, kind)
	if kind == "Hello" then sendData(plr) end
end)

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(save, p)
	end
	task.wait(2)
end)
