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

-- "WEAR COMPLETE LOOK": the display character's whole appearance, not just its clothes.
-- It always gives the uniform above, the display figure's skin tone, and the classic
-- blocky Roblox body and head. Hair and face need real Roblox items you supply:
--   HairAccessoryId = id of a hair accessory you own or made   (0 = PLACEHOLDER: player keeps own hair)
--   FaceId          = id of a classic face item                 (0 = the classic Roblox smile)
-- The display figures' hair and faces are built from parts, so they can't be worn directly.
Catalog.Looks = {
	BluePolo          = { SkinColor = Color3.fromRGB(205, 150, 110), HairAccessoryId = 0, FaceId = 0 },
	BlueBlouse        = { SkinColor = Color3.fromRGB(234, 192, 150), HairAccessoryId = 0, FaceId = 0 },
	PERaglan          = { SkinColor = Color3.fromRGB(224, 172, 128), HairAccessoryId = 0, FaceId = 0 },
	PEStripe          = { SkinColor = Color3.fromRGB(190, 135, 95),  HairAccessoryId = 0, FaceId = 0 },
	MaroonPolo        = { SkinColor = Color3.fromRGB(190, 135, 95),  HairAccessoryId = 0, FaceId = 0 },
	MaroonBlouse      = { SkinColor = Color3.fromRGB(205, 150, 110), HairAccessoryId = 0, FaceId = 0 },
	AlumniBarong      = { SkinColor = Color3.fromRGB(224, 172, 128), HairAccessoryId = 0, FaceId = 0 },
	AlumniFilipiniana = { SkinColor = Color3.fromRGB(234, 192, 150), HairAccessoryId = 0, FaceId = 0 },
}

function Catalog.GetLook(id)
	if typeof(id) ~= "string" then return nil end
	return Catalog.Looks[id]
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
