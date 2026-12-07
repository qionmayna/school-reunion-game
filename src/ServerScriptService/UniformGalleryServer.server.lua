--[[
  UniformGalleryServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  The "dressing room attendant". Players' screens ask it to put a uniform on
  or take it off; this script checks the request and does the dressing.

  - Only outfits listed in OutfitCatalog are accepted.
  - It only ever changes the player who asked (never anyone else).
  - A short cooldown stops button spam; one change at a time per player.
  - Before the first change it remembers the player's own look
    (a HumanoidDescription), so "Restore My Outfit" can put it back.
  - Face, head, hair, skin tone and hats are kept. 3D layered clothing
    (jackets, 3D pants) is taken off while the uniform is worn, because it
    would cover the uniform. Restore brings it all back.
  - The chosen uniform is put back on after respawning (this visit only).
  - "Complete Look" also gives the display character's skin tone, the classic
    blocky body and head, and its face/hair items when they are set in the catalog.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:WaitForChild("UniformGallery")
local Catalog = require(folder:WaitForChild("OutfitCatalog"))
local RequestOutfit = folder:WaitForChild("RequestOutfit")
local OutfitNotice = folder:WaitForChild("OutfitNotice")

local UNIFORM_MARK = "FromUniformGallery"   -- attribute on clothing this script adds

local selected = {}     -- [player] = outfit id they chose (kept through respawns)
local originals = {}    -- [player] = their own look for the current character
local ownClothes = {}   -- [player] = copies of their own classic shirt/pants (put back on restore)
local lastChange = {}   -- [player] = time of their last request
local busy = {}         -- [player] = true while a change is in progress

local function getHumanoid(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then return character, humanoid end
end

-- remove classic clothing (the uniform's or the player's own)
local function removeClassicClothing(character)
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then item:Destroy() end
	end
end

local function rememberOriginal(player, humanoid)
	if not originals[player] then
		originals[player] = humanoid:GetAppliedDescription()
		local copies = {}
		for _, item in ipairs(humanoid.Parent:GetChildren()) do
			if (item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic")) and not item:GetAttribute(UNIFORM_MARK) then
				table.insert(copies, item:Clone())
			end
		end
		ownClothes[player] = copies
	end
	return originals[player]
end

-- Puts the outfit on this player's current character. Returns ok, message.
local function dress(player, outfit, look)
	local character, humanoid = getHumanoid(player)
	if not humanoid then return false, "Your character isn't ready yet. Try again in a moment." end
	local original = rememberOriginal(player, humanoid)

	-- start from the player's own look: keep face, head, hair, skin, hats
	local desc = original:Clone()
	local keep = {}
	for _, acc in ipairs(desc:GetAccessories(true)) do
		if not acc.IsLayered then   -- 3D layered clothing always comes off (it would cover the uniform)
			-- Complete Look: only the player's hair may stay, and only if the look has no hair of its own
			if not look or (acc.AccessoryType == Enum.AccessoryType.Hair and (look.HairAccessoryId or 0) == 0) then
				table.insert(keep, acc)
			end
		end
	end
	if look and (look.HairAccessoryId or 0) > 0 then
		table.insert(keep, { AssetId = look.HairAccessoryId, AccessoryType = Enum.AccessoryType.Hair, IsLayered = false })
	end
	for i, extra in ipairs(outfit.Accessories or {}) do
		if (extra.AssetId or 0) > 0 then
			table.insert(keep, { AssetId = extra.AssetId, AccessoryType = Enum.AccessoryType[extra.Type or "Unknown"],
				IsLayered = extra.Layered == true, Order = extra.Layered and (10 + i) or nil })
		end
	end
	desc:SetAccessories(keep, true)
	desc.Shirt = outfit.ShirtAssetId or 0
	desc.Pants = outfit.PantsAssetId or 0
	desc.GraphicTShirt = 0
	if look then
		-- the display character's skin tone and the classic blocky Roblox body and head
		for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do desc[k] = look.SkinColor end
		for _, k in ipairs({ "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do desc[k] = 0 end
		desc.Face = look.FaceId or 0
		desc.BodyTypeScale, desc.ProportionScale = 0, 0
		desc.HeightScale, desc.WidthScale, desc.DepthScale, desc.HeadScale = 1, 1, 1, 1
	end

	local ok, err = pcall(function() humanoid:ApplyDescription(desc) end)
	if not ok then
		warn("[UniformGallery] Could not apply outfit for", player.Name, err)
		return false, "That uniform couldn't load. Please try again."
	end
	if character.Parent == nil then return false, "Your character changed. Try again." end

	-- free uploaded templates are added as Shirt / Pants objects
	if (outfit.ShirtTemplate or 0) > 0 or (outfit.PantsTemplate or 0) > 0 then
		if (outfit.ShirtTemplate or 0) > 0 then
			for _, item in ipairs(character:GetChildren()) do if item:IsA("Shirt") or item:IsA("ShirtGraphic") then item:Destroy() end end
			local shirt = Instance.new("Shirt")
			shirt.Name = "UniformShirt"
			shirt.ShirtTemplate = "rbxassetid://" .. outfit.ShirtTemplate
			shirt:SetAttribute(UNIFORM_MARK, true)
			shirt.Parent = character
		end
		if (outfit.PantsTemplate or 0) > 0 then
			for _, item in ipairs(character:GetChildren()) do if item:IsA("Pants") then item:Destroy() end end
			local pants = Instance.new("Pants")
			pants.Name = "UniformPants"
			pants.PantsTemplate = "rbxassetid://" .. outfit.PantsTemplate
			pants:SetAttribute(UNIFORM_MARK, true)
			pants.Parent = character
		end
	end
	return true
end

-- Puts the player's own look back.
local function undress(player)
	local character, humanoid = getHumanoid(player)
	if not humanoid then return false, "Your character isn't ready yet. Try again in a moment." end
	local original = originals[player]
	if not original then return true, "You're already wearing your own outfit." end
	removeClassicClothing(character)
	local ok, err = pcall(function() humanoid:ApplyDescription(original) end)
	if not ok then
		warn("[UniformGallery] Could not restore outfit for", player.Name, err)
		return false, "Couldn't restore your outfit. Please try again."
	end
	-- ApplyDescription doesn't always bring classic shirts/pants back, so put our copies back on
	for _, copy in ipairs(ownClothes[player] or {}) do
		if not character:FindFirstChildOfClass(copy.ClassName) then copy:Clone().Parent = character end
	end
	return true, "Your own avatar is back!"
end

-- The screen calls this: RequestOutfit:InvokeServer("Wear", outfitId) / ("Restore") / ("Current")
RequestOutfit.OnServerInvoke = function(player, action, outfitId)
	if action == "Current" then
		return true, selected[player] and selected[player].Id
	end
	if action ~= "Wear" and action ~= "WearLook" and action ~= "Restore" then return false, "Unknown request." end
	if busy[player] then return false, "Hang on, still changing your outfit..." end
	local now = os.clock()
	if lastChange[player] and now - lastChange[player] < Catalog.COOLDOWN then
		return false, "One moment... you can change again in a second."
	end

	local outfit, look
	if action == "Wear" or action == "WearLook" then
		outfit = Catalog.Get(outfitId)
		if not outfit then return false, "That uniform isn't in the gallery." end
		if action == "WearLook" then
			look = Catalog.GetLook(outfitId)
			if not look then return false, "This complete look isn't set up yet." end
		end
		local ready, why = Catalog.IsReady(outfit)
		if not ready then return false, why end
	end

	lastChange[player] = now
	busy[player] = true
	local ok, result, message = pcall(function()
		if action ~= "Restore" then
			local done, msg = dress(player, outfit, look)
			if done then
				selected[player] = { Id = outfitId, Look = look ~= nil }
				-- counts toward the "Fashion Icon" Legend Title
				local award = game:GetService("ServerStorage"):FindFirstChild("LegendsAward")
				if award then award:Fire(player, "Outfits", outfitId) end
				if look then
					local hairNote = (look.HairAccessoryId or 0) == 0 and " (You keep your own hair until this look's hair is added.)" or ""
					return true, "Complete " .. outfit.Name .. " look on!" .. hairNote
				end
				return true, "You're now wearing the " .. outfit.Name .. "!"
			end
			return false, msg
		else
			selected[player] = nil
			return undress(player)
		end
	end)
	busy[player] = nil
	if not ok then
		warn("[UniformGallery] Error:", result)
		return false, "Something went wrong. Please try again."
	end
	return result, message
end

-- After a respawn: remember the fresh look, then put the chosen uniform back on
local function onCharacter(player, character)
	originals[player] = nil
	ownClothes[player] = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	local waited = 0
	while not player:HasAppearanceLoaded() and waited < 8 do
		waited += task.wait(0.25)
	end
	task.wait(0.2)
	if player.Character ~= character or humanoid.Health <= 0 then return end
	rememberOriginal(player, humanoid)
	local sel = selected[player]
	local outfit = sel and Catalog.Get(sel.Id)
	if outfit and Catalog.IsReady(outfit) then
		busy[player] = true
		local ok, done = pcall(dress, player, outfit, sel.Look and Catalog.GetLook(sel.Id) or nil)
		busy[player] = nil
		if ok and done then
			OutfitNotice:FireClient(player, true, "Your " .. outfit.Name .. " is back on.")
		else
			OutfitNotice:FireClient(player, false, "Couldn't put your uniform back on. Visit the gallery to try again.")
		end
	end
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(character) onCharacter(player, character) end)
	if player.Character then task.spawn(onCharacter, player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayer, p) end

Players.PlayerRemoving:Connect(function(player)
	selected[player], originals[player], lastChange[player], busy[player], ownClothes[player] = nil, nil, nil, nil, nil
end)
