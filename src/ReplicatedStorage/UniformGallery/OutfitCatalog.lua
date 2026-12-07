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
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload BluePolo_Shirt.png and BluePolo_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	BlueBlouse = {
		Name = "Blue Uniform", Style = "Sailor Blouse & Pleated Skirt", Bay = "Blue",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload BlueBlouse_Shirt.png and BlueBlouse_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	PERaglan = {
		Name = "PE Uniform", Style = "Raglan Shirt & Joggers", Bay = "PE",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload PERaglan_Shirt.png and PERaglan_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	PEStripe = {
		Name = "PE Uniform", Style = "Striped Shirt & Joggers", Bay = "PE",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload PEStripe_Shirt.png and PEStripe_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	MaroonPolo = {
		Name = "Maroon Uniform", Style = "Polo, Maroon Tie & Trousers", Bay = "Maroon",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload MaroonPolo_Shirt.png and MaroonPolo_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	MaroonBlouse = {
		Name = "Maroon Uniform", Style = "Blouse & Plaid Skirt", Bay = "Maroon",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload MaroonBlouse_Shirt.png and MaroonBlouse_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	AlumniBarong = {
		Name = "Alumni Formal", Style = "Barong Tagalog & Black Trousers", Bay = "Alumni",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload AlumniBarong_Shirt.png and AlumniBarong_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		Accessories = {},
	},
	AlumniFilipiniana = {
		Name = "Alumni Formal", Style = "Filipiniana & Long Plum Skirt", Bay = "Alumni",
		ShirtTemplate = 0, PantsTemplate = 0,       -- PLACEHOLDER: upload AlumniFilipiniana_Shirt.png and AlumniFilipiniana_Pants.png
		ShirtAssetId = 0, PantsAssetId = 0,
		-- Optional: a 3D long skirt and butterfly sleeves you made yourself, e.g.
		-- { AssetId = 0, Type = "DressSkirt", Layered = true }
		Accessories = {},
	},
}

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
