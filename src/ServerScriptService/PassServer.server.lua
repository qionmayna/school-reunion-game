--[[
  PassServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  Looks after the Game Passes listed in ReplicatedStorage > Passes > PassConfig:

  - When a player joins (or buys a pass in the game), it checks which passes
    they own and sets the player attribute "Pass_<Key>" = true.
    Other scripts read it: LegendsServer (2x Batch Points, Yearbook Pro),
    LegendsClient (the Shop, photo frames).
  - VIP Alumni: puts the gold "VIP ALUMNI" tag above the player's head and
    runs the VIP elevator up to the Rooftop Lounge. Anyone in the lounge
    without VIP is sent back down.
  - Private Reunion Servers: when the game runs on a private server, it
    tells every player whose reunion it is and tags the host.
]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Passes"):WaitForChild("PassConfig"))
local passFolder = ReplicatedStorage.Passes
local LegendsEvent = ReplicatedStorage:WaitForChild("Legends"):WaitForChild("LegendsEvent")

local GOLD = Color3.fromRGB(240, 196, 80)

local function notice(player, msg, kind)
	LegendsEvent:FireClient(player, "Notice", msg, kind or "info")
end

------------------------------------------------------------------------
-- Who owns what
------------------------------------------------------------------------
local function owns(player, pass)
	if pass.Id == 0 then return false end
	for _ = 1, 3 do
		local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
		if ok then return result end
		task.wait(1)
	end
	return false
end

local function checkPasses(player)
	for _, pass in ipairs(Config.PASSES) do
		task.spawn(function()
			-- never take a pass away once it's true (a purchase may have just set it)
			if player:GetAttribute(Config.Attr(pass.Key)) ~= true then
				player:SetAttribute(Config.Attr(pass.Key), owns(player, pass))
			end
		end)
	end
end

------------------------------------------------------------------------
-- Name tags above the head (VIP Alumni, Reunion Host)
------------------------------------------------------------------------
local function tag(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then return end
	local text
	if player:GetAttribute("ReunionHost") then
		text = "🎓 REUNION HOST" .. (Config.Has(player, "VIP") and "  •  👑 VIP" or "")
	elseif Config.Has(player, "VIP") then
		text = "👑 VIP ALUMNI"
	end
	local gui = head:FindFirstChild("PassTag")
	if not text then
		if gui then gui:Destroy() end
		return
	end
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "PassTag"
		gui.Size = UDim2.new(4.5, 0, 0.5, 0)
		gui.StudsOffset = Vector3.new(0, 2.85, 0)
		gui.MaxDistance = 90
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Name = "TagText"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = GOLD
		label.TextStrokeTransparency = 0.3
		label.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
		label.Parent = gui
		gui.Parent = head
	end
	gui.TagText.Text = text
end

------------------------------------------------------------------------
-- VIP Rooftop Lounge and its elevator
------------------------------------------------------------------------
local lounge = workspace:WaitForChild("School"):WaitForChild("VIPLounge", 30)
local elevator = lounge and lounge:FindFirstChild("VIPElevator")
local arriveTop = elevator and elevator:FindFirstChild("ArriveTop")
local arriveGround = elevator and elevator:FindFirstChild("ArriveGround")
local riding = {}

local function canEnter(player)
	return Config.Has(player, "VIP") or player:GetAttribute("IsDev") == true
end

local function ride(player, target, msg)
	if riding[player] or not target then return end
	local character = player.Character
	if not (character and character:FindFirstChild("HumanoidRootPart")) then return end
	riding[player] = true
	LegendsEvent:FireClient(player, "Fade")          -- the screen fades out and back in
	task.wait(0.45)
	if character.Parent then
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Sit = false end
		character:PivotTo(target.CFrame + Vector3.new(0, 3, 0))
	end
	if msg then notice(player, msg, "good") end
	task.wait(0.8)
	riding[player] = nil
end

local function offerVIP(player)
	local vip = Config.Get("VIP")
	if vip.Id > 0 then
		notice(player, "👑 The Rooftop Lounge is for VIP Alumni. Get the pass to go up!", "info")
		MarketplaceService:PromptGamePassPurchase(player, vip.Id)
	else
		notice(player, "👑 The VIP Rooftop Lounge opens soon. Watch for the VIP Alumni pass in the Shop!", "info")
	end
end

if elevator then
	local up = elevator:FindFirstChild("ElevatorUp")
	local down = elevator:FindFirstChild("ElevatorDown")
	if up and up:FindFirstChild("Prompt") then
		up.Prompt.Triggered:Connect(function(player)
			if canEnter(player) then
				ride(player, arriveTop, "👑 Welcome to the VIP Rooftop Lounge!")
			else
				offerVIP(player)
			end
		end)
	end
	if down and down:FindFirstChild("Prompt") then
		down.Prompt.Triggered:Connect(function(player)
			ride(player, arriveGround)
		end)
	end
	-- anyone in the lounge without VIP goes back down
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and not riding[player] and Config.InLounge(root.Position) and not canEnter(player) then
					task.spawn(ride, player, arriveGround, "The Rooftop Lounge is for VIP Alumni only.")
				end
			end
		end
	end)
else
	warn("[Passes] Workspace.School.VIPLounge not found: run MapTools.VIPLounge")
end

------------------------------------------------------------------------
-- Private Reunion Servers (Roblox private servers, set up on Creator Hub)
------------------------------------------------------------------------
local isPrivate = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0
if isPrivate then
	passFolder:SetAttribute("PrivateOwnerId", game.PrivateServerOwnerId)
	task.spawn(function()
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, game.PrivateServerOwnerId)
		passFolder:SetAttribute("PrivateHost", ok and name or "a batchmate")
	end)
end

------------------------------------------------------------------------
-- Players
------------------------------------------------------------------------
local function onPlayer(player)
	if isPrivate and player.UserId == game.PrivateServerOwnerId then
		player:SetAttribute("ReunionHost", true)
	end
	checkPasses(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		task.wait(0.5)
		tag(player)
	end)
	player:GetAttributeChangedSignal(Config.Attr("VIP")):Connect(function() tag(player) end)
	if player.Character then task.spawn(tag, player) end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayer, p) end
Players.PlayerRemoving:Connect(function(p) riding[p] = nil end)

-- bought in the game: switch it on right away
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	local pass = Config.GetById(passId)
	if not pass then return end
	player:SetAttribute(Config.Attr(pass.Key), true)
	notice(player, ("🎉 Thank you! %s %s is now yours."):format(pass.Icon, pass.Name), "title")
end)
