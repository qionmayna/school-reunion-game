--[[
  OutfitCatalog  (ModuleScript in ReplicatedStorage > UniformGallery)
  ---------------------------------------------------------------
  The list of uniforms players are allowed to wear. Both the server and the
  players' screens read this list. The server ONLY accepts outfit ids found
  here, so nobody can ask for something that isn't in the gallery.

  HOW TO MAKE AN OUTFIT WEARABLE
  Each outfit needs clothing pictures uploaded to Roblox. Fill in ONE of:

    ShirtTemplate / PantsTemplate  = the IMAGE id of a shirt / pants template
        you uploaded (free: Asset Manager > Import, or Creator Hub > Images).
        Example: ShirtTemplate = 1234567890

    ShirtAssetId / PantsAssetId    = the id of a classic Shirt / Pants ITEM you
        published on the Marketplace (costs Robux to publish). These go
        through HumanoidDescription.

  Optional 3D extras (for a real flowing skirt or butterfly sleeves) go in
  Accessories as { AssetId = 123, Type = "DressSkirt", Layered = true }.
  These must be 3D clothing items you made and uploaded yourself.

  0 means "not uploaded yet": the outfit stays a PLACEHOLDER. Players can
  still preview it, but the Wear button explains it isn't available yet.
]]

local Catalog = {}

Catalog.COOLDOWN = 1.5   -- seconds a player must wait between outfit changes

-- Bays in the gallery (left to right as you face the wall)
Catalog.Bays = {
	{ Id = "Blue", Name = "Blue Uniform" },
	{ Id = "PE", Name = "PE Uniform" },
	{ Id = "Maroon", Name = "Maroon Uniform" },
	{ Id = "Alumni", Name = "Alumni Formal" },
}

-- The outfits. The key (like "BluePolo") is the outfit's stable id: don't rename it.
Catalog.Outfits = {
	BluePolo = {
		Name = "Blue Uniform", Style = "Polo, Navy Tie & Trousers", Bay = "Blue",
		ShirtTemplate = 137632006686623, PantsTemplate = 130088491432895,   -- uploaded BluePolo_Shirt.png / BluePolo_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	BlueBlouse = {
		Name = "Blue Uniform", Style = "Sailor Blouse & Pleated Skirt", Bay = "Blue",
		ShirtTemplate = 101780860507963, PantsTemplate = 110234994794804,   -- uploaded BlueBlouse_Shirt.png / BlueBlouse_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	PERaglan = {
		Name = "PE Uniform", Style = "Raglan Shirt & Joggers", Bay = "PE",
		ShirtTemplate = 120274941180586, PantsTemplate = 109051427206015,   -- uploaded PERaglan_Shirt.png / PERaglan_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	PEStripe = {
		Name = "PE Uniform", Style = "Striped Shirt & Joggers", Bay = "PE",
		ShirtTemplate = 72002990148732, PantsTemplate = 132738206220466,    -- uploaded PEStripe_Shirt.png / PEStripe_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	MaroonPolo = {
		Name = "Maroon Uniform", Style = "Polo, Maroon Tie & Trousers", Bay = "Maroon",
		ShirtTemplate = 128392720606426, PantsTemplate = 81101932887642,    -- uploaded MaroonPolo_Shirt.png / MaroonPolo_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	MaroonBlouse = {
		Name = "Maroon Uniform", Style = "Blouse & Plaid Skirt", Bay = "Maroon",
		ShirtTemplate = 125279895305641, PantsTemplate = 72608402474372,    -- uploaded MaroonBlouse_Shirt.png / MaroonBlouse_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	AlumniBarong = {
		Name = "Alumni Formal", Style = "Barong Tagalog & Black Trousers", Bay = "Alumni",
		ShirtTemplate = 97320201649906, PantsTemplate = 92175567444057,     -- uploaded AlumniBarong_Shirt.png / AlumniBarong_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	AlumniFilipiniana = {
		Name = "Alumni Formal", Style = "Filipiniana & Long Plum Skirt", Bay = "Alumni",
		ShirtTemplate = 85184679585470, PantsTemplate = 111858567500225,    -- uploaded AlumniFilipiniana_Shirt.png / AlumniFilipiniana_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		-- Optional: a 3D long skirt and butterfly sleeves you made yourself, e.g.
		-- { AssetId = 0, Type = "DressSkirt", Layered = true }
		Accessories = {},
	},
}

-- Modern R15 bodies with moving (dynamic) heads, from Roblox's FREE avatar
-- bundles in the Marketplace (made by Roblox, free for everyone). Each lists the
-- body parts, the head, the face mood, and eyebrows/eyelashes (0 = built into the head).
-- (These bodies show classic Shirt/Pants. The newer "Base Body" bundles use PBR skin
-- that hides classic clothing, so they can't wear the uniforms.)
Catalog.Bodies = {
	-- boys
	Kenneth = { Head = 15093144795, Torso = 4637290950, LeftArm = 4637157175, RightArm = 4637286849, LeftLeg = 4637285693, RightLeg = 4637289137, Mood = 15093151872, Eyebrow = 0, Eyelash = 0, Proportion = 0, BodyType = 0 },
	Oliver  = { Head = 12778883791, Torso = 3963871432, LeftArm = 3963861732, RightArm = 3963867514, LeftLeg = 3963864909, RightLeg = 3963869770, Mood = 79356521114937, Eyebrow = 12778888565, Eyelash = 0, Proportion = 0, BodyType = 1 },
	Denny   = { Head = 128985581083096, Torso = 6445268819, LeftArm = 6445260402, RightArm = 6445263379, LeftLeg = 6445262286, RightLeg = 6445265102, Mood = 110708190434263, Eyebrow = 0, Eyelash = 0, Proportion = 0, BodyType = 1 },
	Dennis  = { Head = 11822635053, Torso = 4637244207, LeftArm = 4637116155, RightArm = 4637242874, LeftLeg = 4637242166, RightLeg = 4637243648, Mood = 11822637523, Eyebrow = 0, Eyelash = 0, Proportion = 1, BodyType = 0 },
	-- girls
	Lindsey = { Head = 12945228337, Torso = 4637265517, LeftArm = 4637262680, RightArm = 4637263998, LeftLeg = 4637263492, RightLeg = 4637264878, Mood = 12954144780, Eyebrow = 0, Eyelash = 0, Proportion = 1, BodyType = 0 },
	Summer  = { Head = 12853000475, Torso = 3963485362, LeftArm = 3963476651, RightArm = 3963481369, LeftLeg = 3963479563, RightLeg = 3963483107, Mood = 11573370910, Eyebrow = 12853002044, Eyelash = 12853004141, Proportion = 1, BodyType = 1 },
	Cindy   = { Head = 13253943097, Torso = 4637151279, LeftArm = 4637119437, RightArm = 4637120775, LeftLeg = 4637120072, RightLeg = 4637122096, Mood = 13253945492, Eyebrow = 0, Eyelash = 0, Proportion = 1, BodyType = 0 },
	Linlin  = { Head = 85216210917123, Torso = 6494056892, LeftArm = 6494051962, RightArm = 6494055013, LeftLeg = 6494053789, RightLeg = 6494055897, Mood = 80204915687167, Eyebrow = 0, Eyelash = 0, Proportion = 0, BodyType = 1 },
}

-- "WEAR COMPLETE LOOK": the display character's whole appearance, not just its clothes:
-- the uniform above, plus its body, head, skin tone and hair.
--   Body            = a name from Catalog.Bodies
--   HairAccessoryId = a free Roblox hair (these are 3D "layered" hairs)
Catalog.Looks = {
	BluePolo          = { Body = "Kenneth", SkinColor = Color3.fromRGB(205, 150, 110), HairAccessoryId = 9244021842 }, -- Side Part - Black
	BlueBlouse        = { Body = "Lindsey", SkinColor = Color3.fromRGB(234, 192, 150), HairAccessoryId = 6993754725 }, -- Straight Bangs - Black
	PERaglan          = { Body = "Oliver",  SkinColor = Color3.fromRGB(224, 172, 128), HairAccessoryId = 7193405096 }, -- Curly Fade - Black
	PEStripe          = { Body = "Summer",  SkinColor = Color3.fromRGB(190, 135, 95),  HairAccessoryId = 7193442167 }, -- Pony Tail - Black
	MaroonPolo        = { Body = "Denny",   SkinColor = Color3.fromRGB(190, 135, 95),  HairAccessoryId = 7193401217 }, -- Short Fringe - Black
	MaroonBlouse      = { Body = "Cindy",   SkinColor = Color3.fromRGB(205, 150, 110), HairAccessoryId = 9244111257 }, -- Wavy Middle Part - Black
	AlumniBarong      = { Body = "Dennis",  SkinColor = Color3.fromRGB(224, 172, 128), HairAccessoryId = 9243992729 }, -- Short and Sleek - Black
	AlumniFilipiniana = { Body = "Linlin",  SkinColor = Color3.fromRGB(234, 192, 150), HairAccessoryId = 7193454569 }, -- Braided Hair - Black
}

function Catalog.GetLook(id)
	if typeof(id) ~= "string" then return nil end
	return Catalog.Looks[id]
end

-- Puts a look's body, head, skin and hair into a HumanoidDescription (keeps the rest).
-- Used by the gallery builder (the display characters) and by "Wear Complete Look".
function Catalog.ApplyLook(desc, look)
	local body = Catalog.Bodies[look.Body]
	for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do desc[k] = look.SkinColor end
	if body then
		for _, k in ipairs({ "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do desc[k] = body[k] end
		desc.MoodAnimation = body.Mood
		desc.Face = 0
		desc.HeightScale, desc.WidthScale, desc.DepthScale, desc.HeadScale = 1, 1, 1, 1
		desc.BodyTypeScale, desc.ProportionScale = body.BodyType, body.Proportion
	end
	local acc = {}
	for _, a in ipairs(desc:GetAccessories(true)) do
		local t = a.AccessoryType
		-- the look brings its own hair, eyebrows and eyelashes
		if t ~= Enum.AccessoryType.Hair and t ~= Enum.AccessoryType.Eyebrow and t ~= Enum.AccessoryType.Eyelash then table.insert(acc, a) end
	end
	if body and body.Eyebrow > 0 then
		table.insert(acc, { AssetId = body.Eyebrow, AccessoryType = Enum.AccessoryType.Eyebrow, IsLayered = true, Order = 1 })
	end
	if body and body.Eyelash > 0 then
		table.insert(acc, { AssetId = body.Eyelash, AccessoryType = Enum.AccessoryType.Eyelash, IsLayered = true, Order = 2 })
	end
	if (look.HairAccessoryId or 0) > 0 then
		table.insert(acc, { AssetId = look.HairAccessoryId, AccessoryType = Enum.AccessoryType.Hair, IsLayered = true, Order = 3 })
	end
	desc:SetAccessories(acc, true)
	return desc
end

-- Returns the outfit with this id, or nil if it isn't in the catalog.
function Catalog.Get(id)
	if typeof(id) ~= "string" then return nil end
	return Catalog.Outfits[id]
end

-- Is the clothing for this outfit uploaded? Returns true, or false + a reason.
function Catalog.IsReady(outfit)
	local hasShirt = (outfit.ShirtTemplate or 0) > 0 or (outfit.ShirtAssetId or 0) > 0
	local hasPants = (outfit.PantsTemplate or 0) > 0 or (outfit.PantsAssetId or 0) > 0
	if hasShirt and hasPants then return true end
	return false, "Coming soon: this uniform's clothing hasn't been uploaded yet."
end

return Catalog
