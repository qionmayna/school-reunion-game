--[[
  UniformGalleryBuilder  (a ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  Builds the UNIFORM GALLERY on the lobby's left wall: 4 display bays,
  8 display characters with Roblox heads, smiling faces and hair, and one
  "Preview & Wear" prompt per character. It only BUILDS things. It never
  runs during play. (The outfit system itself is in ReplicatedStorage,
  ServerScriptService and StarterPlayerScripts.)

  Run it from Studio:  require(game.ServerStorage.MapTools.UniformGalleryBuilder:Clone()).build()
  The old uniform display is not deleted: it is moved to ServerStorage > Backups.

  Layout (studs): gallery along the left wall, x -29.2..-24.4 (platforms),
  z 71..112 (4 bays, each 9.8 wide). Walking space in front: x -24.4..-14.
]]

local ServerStorage = game:GetService("ServerStorage")

local M = {}

local FT = 2.1            -- lobby floor top
local WALL_X = -29.2      -- front of the left wall's trim (gallery is built from here toward the room)
local PLAT_FRONT = -24.4  -- front edge of the platforms
local Y0 = FT + 1         -- platform top: where the display characters stand

local C = {
	Cream = Color3.fromRGB(242, 230, 205), CreamLight = Color3.fromRGB(250, 244, 230),
	Walnut = Color3.fromRGB(92, 56, 36), WalnutLight = Color3.fromRGB(128, 82, 52),
	Plum = Color3.fromRGB(92, 38, 76), Gold = Color3.fromRGB(214, 172, 72), GoldText = Color3.fromRGB(236, 204, 130),
	Warm = Color3.fromRGB(255, 226, 170), White = Color3.fromRGB(248, 248, 248),
	Navy = Color3.fromRGB(28, 38, 82), LightBlue = Color3.fromRGB(176, 202, 236),
	Green = Color3.fromRGB(24, 92, 52), Maroon = Color3.fromRGB(112, 30, 48), MaroonDark = Color3.fromRGB(78, 20, 34),
	ShirtCream = Color3.fromRGB(240, 230, 206), Charcoal = Color3.fromRGB(42, 42, 46), Black = Color3.fromRGB(24, 24, 26),
	Barong = Color3.fromRGB(242, 234, 212), PlumSkirt = Color3.fromRGB(96, 30, 74),
}
local okFont = pcall(function() return Enum.Font.Merriweather end)
local SERIF = okFont and Enum.Font.Merriweather or Enum.Font.Garamond

-- one anchored block
local function part(s)
	local p = Instance.new(s.Class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = s.Name or "Part"
	if s.Shape then p.Shape = s.Shape end
	p.Size = s.Size
	p.CFrame = s.CFrame or CFrame.new(s.Position)
	p.Color = s.Color or C.Cream
	p.Material = s.Material or Enum.Material.SmoothPlastic
	p.Transparency = s.Transparency or 0
	if s.Solid == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Parent = s.Parent
	return p
end
local function deco(s) s.Solid = false; return part(s) end

-- a flat sign facing the room (+X) with text on it
local function sign(parent, text, pos, w, h, bg, textColor, font, transparentBg)
	local p = deco{ Name = "Sign", Size = Vector3.new(w, h, 0.12), CFrame = CFrame.lookAt(pos, pos + Vector3.new(1, 0, 0)), Color = bg or C.Plum,
		Transparency = transparentBg and 1 or 0, Parent = parent }
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 70
	gui.LightInfluence = 0.15
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Label"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.78)
	t.Position = UDim2.fromScale(0.03, 0.11)
	t.Text = text
	t.TextScaled = true
	t.Font = font or SERIF
	t.TextColor3 = textColor or C.GoldText
	t.Parent = gui
	return p, t
end

------------------------------------------------------------------------
-- DISPLAY CHARACTER: a Roblox-style figure (R6 proportions: legs 1x2x1,
-- torso 2x2x1, arms 1x2x1, classic head) wearing a uniform made of parts.
-- It faces the room (+X). Its parts can't be bumped into or clicked.
------------------------------------------------------------------------
local function displayCharacter(parent, d, cz)
	local cx = -26.9
	local m = Instance.new("Model")
	m.Name = "Display_" .. d.id
	m:SetAttribute("OutfitId", d.id)
	m:SetAttribute("IsDisplayCharacter", true)
	m.Parent = parent
	local function P(dx, dy, dz) return Vector3.new(cx + dx, Y0 + dy, cz + dz) end
	local function block(name, size, dx, dy, dz, color, material, shape)
		return deco{ Name = name, Size = size, Position = P(dx, dy, dz), Color = color, Material = material, Shape = shape, Parent = m }
	end
	local function blockCF(name, size, cf, color, material, shape)
		return deco{ Name = name, Size = size, CFrame = cf, Color = color, Material = material, Shape = shape, Parent = m }
	end
	local FAB = Enum.Material.Fabric

	-- small round stand
	blockCF("Stand", Vector3.new(0.12, 3.2, 3.2), CFrame.new(P(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), C.CreamLight, nil, Enum.PartType.Cylinder)

	-- legs, socks, shoes
	for _, s in ipairs({ -1, 1 }) do
		block("Leg", Vector3.new(1, 2, 1), 0, 1, s * 0.5, d.legs, (d.legs == d.skin) and Enum.Material.SmoothPlastic or FAB)
		if d.socks then block("Sock", Vector3.new(1.03, 0.55, 1.03), 0, 0.62, s * 0.5, C.White, FAB) end
		if d.legStripe then block("LegStripe", Vector3.new(0.6, 1.7, 0.06), 0, 1.15, s * 1.0, C.White, FAB) end
		block("Shoe", Vector3.new(1.25, 0.36, 0.98), 0.12, 0.18, s * 0.5, d.shoes)
	end

	-- skirt or long skirt
	if d.skirt == "pleated" or d.skirt == "plaid" then
		block("Skirt", Vector3.new(1.45, 1.2, 2.3), 0, 1.6, 0, d.skirtColor, FAB)
		for k = -3, 3 do
			block("Pleat", Vector3.new(0.04, 1.18, 0.07), 0.735, 1.6, k * 0.32, d.pleatColor or C.Black, FAB)
		end
		if d.skirt == "plaid" then
			for _, y in ipairs({ 1.25, 1.65, 2.05 }) do block("PlaidLine", Vector3.new(1.47, 0.07, 2.32), 0, y, 0, C.MaroonDark, FAB) end
		else
			block("HemStripe", Vector3.new(1.47, 0.07, 2.32), 0, 1.1, 0, C.White, FAB)
			block("HemStripe", Vector3.new(1.47, 0.05, 2.32), 0, 1.2, 0, C.White, FAB)
		end
	elseif d.skirt == "long" then
		block("LongSkirt", Vector3.new(1.6, 2.1, 2.35), 0, 1.15, 0, d.skirtColor, FAB)
		block("SkirtFlare", Vector3.new(1.9, 0.55, 2.7), 0, 0.33, 0, d.skirtColor, FAB)
		block("Waistband", Vector3.new(1.62, 0.16, 2.37), 0, 2.15, 0, C.Gold, FAB)
	end

	-- torso and shirt details
	block("Torso", Vector3.new(1, 2, 2), 0, 3, 0, d.shirt, FAB)
	if d.belt then block("Belt", Vector3.new(1.03, 0.2, 2.03), 0, 2.12, 0, C.Black) end
	if d.shoulders then block("Shoulders", Vector3.new(1.03, 0.55, 2.03), 0, 3.73, 0, d.shoulders, FAB) end
	if d.sideStripe then
		for _, s in ipairs({ -1, 1 }) do block("SideStripe", Vector3.new(0.6, 1.4, 0.06), 0, 3.0, s * 1.0, d.sideStripe, FAB) end
	end
	if d.collar == "pointed" then
		for _, s in ipairs({ -1, 1 }) do
			blockCF("Collar", Vector3.new(0.07, 0.5, 0.42), CFrame.new(P(0.52, 3.78, s * 0.22)) * CFrame.Angles(math.rad(s * 35), 0, 0), d.collarColor or d.shirt, FAB)
		end
	elseif d.collar == "sailor" then
		block("SailorCollar", Vector3.new(1.05, 0.4, 2.05), 0, 3.82, 0, C.White, FAB)
		block("CollarTrim", Vector3.new(1.06, 0.06, 2.06), 0, 3.66, 0, d.trim, FAB)
	elseif d.collar == "round" then
		block("Neckline", Vector3.new(0.06, 0.12, 0.8), 0.52, 3.92, 0, d.trim or d.shirt, FAB)
	end
	if d.tie then
		block("TieKnot", Vector3.new(0.09, 0.22, 0.28), 0.55, 3.82, 0, d.tie, FAB)
		block("Tie", Vector3.new(0.06, 1.25, 0.26), 0.54, 3.08, 0, d.tie, FAB)
		block("TieStripe", Vector3.new(0.07, 0.06, 0.27), 0.545, 3.3, 0, C.Gold)
	end
	if d.bow then
		for _, s in ipairs({ -1, 1 }) do
			blockCF("Bow", Vector3.new(0.08, 0.2, 0.34), CFrame.new(P(0.55, 3.72, s * 0.17)) * CFrame.Angles(math.rad(s * 20), 0, 0), d.bow, FAB)
			blockCF("Ribbon", Vector3.new(0.06, 0.5, 0.08), CFrame.new(P(0.55, 3.42, s * 0.1)) * CFrame.Angles(math.rad(s * 12), 0, 0), d.bow, FAB)
		end
	end
	if d.emblem then block("Emblem", Vector3.new(0.06, 0.36, 0.34), 0.53, 3.35, -0.55, d.emblem) end
	if d.buttons then
		for k = 0, 3 do block("Button", Vector3.new(0.05, 0.1, 0.1), 0.53, 2.45 + k * 0.38, 0, d.buttons) end
	end
	if d.embroidery then
		block("Embroidery", Vector3.new(0.05, 1.7, 0.75), 0.52, 3.05, 0, d.embroidery, FAB)
		for _, z in ipairs({ -0.25, 0, 0.25 }) do block("Stitch", Vector3.new(0.06, 1.6, 0.04), 0.535, 3.05, z, Color3.fromRGB(214, 200, 168)) end
	end
	if d.necklace then
		for k = -3, 3 do
			block("Bead", Vector3.new(0.12, 0.12, 0.12), 0.54, 3.72 - math.abs(k) * 0.03 - (3 - math.abs(k)) * 0.04, k * 0.13, C.Gold, Enum.Material.Metal, Enum.PartType.Ball)
		end
	end

	-- arms (a small welcoming angle away from the body)
	for _, s in ipairs({ -1, 1 }) do
		local armCF = CFrame.new(P(0, 3.95, s * 1.5)) * CFrame.Angles(math.rad(-s * 7), 0, 0) * CFrame.new(0, -0.95, 0)
		if d.sleeves == "short" then
			blockCF("Arm", Vector3.new(1, 2, 1), armCF, d.skin)
			blockCF("Sleeve", Vector3.new(1.05, 0.85, 1.05), armCF * CFrame.new(0, 0.58, 0), d.sleeveColor or d.shirt, FAB)
			if d.cuff then blockCF("SleeveBand", Vector3.new(1.07, 0.12, 1.07), armCF * CFrame.new(0, 0.2, 0), d.cuff, FAB) end
		else
			blockCF("Arm", Vector3.new(1, 2, 1), armCF, d.sleeveColor or d.shirt, FAB)
			blockCF("Hand", Vector3.new(1.02, 0.36, 1.02), armCF * CFrame.new(0, -0.83, 0), d.skin)
			if d.armStripe then blockCF("ArmStripe", Vector3.new(1.06, 1.3, 0.12), armCF * CFrame.new(0, 0.15, 0), d.armStripe, FAB) end
		end
		if d.puffSleeves then
			blockCF("ButterflySleeve", Vector3.new(1.08, 0.8, 0.62), CFrame.new(P(0, 4.1, s * 1.42)) * CFrame.Angles(math.rad(-s * 15), 0, 0), d.shirt, FAB)
		end
	end

	-- classic Roblox head with the classic smiling face
	local headPos = P(0, 4.5, 0)
	local head = blockCF("Head", Vector3.new(2, 1, 1), CFrame.lookAt(headPos, headPos + Vector3.new(1, 0, 0)), d.skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Face = Enum.NormalId.Front
	face.Texture = "rbxasset://textures/face.png"   -- the built-in classic Roblox smile
	face.Parent = head

	-- hair
	local hc = d.hairColor
	block("HairTop", Vector3.new(1.32, 0.32, 1.32), -0.04, 5.12, 0, hc)
	if d.hair == "short" or d.hair == "sporty" then
		block("HairBack", Vector3.new(0.3, 0.75, 1.3), -0.56, 4.8, 0, hc)
		for _, s in ipairs({ -1, 1 }) do block("HairSide", Vector3.new(0.85, 0.42, 0.12), -0.15, 4.88, s * 0.64, hc) end
		if d.hair == "short" then block("Fringe", Vector3.new(0.28, 0.2, 1.25), 0.5, 5.0, 0, hc) end
	else
		block("HairBack", Vector3.new(0.34, 1.25, 1.36), -0.56, 4.5, 0, hc)
		for _, s in ipairs({ -1, 1 }) do block("HairSide", Vector3.new(1.0, 0.9, 0.14), -0.12, 4.58, s * 0.66, hc) end
		block("Fringe", Vector3.new(0.28, 0.26, 1.26), 0.5, 4.98, 0, hc)
		if d.hair == "ponytail" then
			block("Ponytail", Vector3.new(0.55, 0.55, 0.55), -0.85, 4.7, 0, hc, nil, Enum.PartType.Ball)
			block("PonytailEnd", Vector3.new(0.34, 0.85, 0.34), -0.92, 4.15, 0, hc)
			block("HairTie", Vector3.new(0.2, 0.2, 0.2), -0.7, 4.75, 0, C.White, nil, Enum.PartType.Ball)
		elseif d.hair == "bun" then
			block("Bun", Vector3.new(0.75, 0.75, 0.75), -0.62, 5.05, 0, hc, nil, Enum.PartType.Ball)
			block("HairPin", Vector3.new(0.08, 0.08, 0.6), -0.66, 5.35, 0, C.Gold, Enum.Material.Metal)
		elseif d.hair == "headband" then
			block("Headband", Vector3.new(1.34, 0.12, 1.36), 0, 5.1, 0, d.trim or C.Navy)
		end
	end
	return m
end

-- the 8 display characters, in bay order (Blue, PE, Maroon, Alumni), two per bay
local SKIN = { Color3.fromRGB(234, 192, 150), Color3.fromRGB(205, 150, 110), Color3.fromRGB(224, 172, 128), Color3.fromRGB(190, 135, 95) }
local HAIR_BLACK, HAIR_BROWN = Color3.fromRGB(28, 24, 22), Color3.fromRGB(62, 42, 30)
local BAYS = {
	{ title = "BLUE UNIFORM", chars = {
		{ id = "BluePolo", skin = SKIN[2], hair = "short", hairColor = HAIR_BLACK, shirt = C.White, sleeves = "short", cuff = C.Navy, collar = "pointed", tie = C.Navy,
		  emblem = C.Gold, legs = C.Navy, shoes = C.Black, belt = true },
		{ id = "BlueBlouse", skin = SKIN[1], hair = "headband", trim = C.Navy, hairColor = HAIR_BROWN, shirt = C.LightBlue, sleeves = "short", cuff = C.Navy, collar = "sailor",
		  bow = C.Navy, emblem = C.Gold, legs = SKIN[1], socks = true, shoes = C.Black, skirt = "pleated", skirtColor = C.Navy, pleatColor = Color3.fromRGB(18, 26, 60) },
	} },
	{ title = "PE UNIFORM", chars = {
		{ id = "PERaglan", skin = SKIN[3], hair = "sporty", hairColor = HAIR_BLACK, shirt = C.White, sleeves = "short", sleeveColor = C.Green, shoulders = C.Green, collar = "round", trim = C.Green,
		  emblem = C.Green, legs = C.Green, legStripe = true, shoes = C.White },
		{ id = "PEStripe", skin = SKIN[4], hair = "ponytail", hairColor = HAIR_BLACK, shirt = C.White, sleeves = "short", sleeveColor = C.Green, sideStripe = C.Green, collar = "round", trim = C.Green,
		  emblem = C.Green, legs = C.Green, legStripe = true, shoes = C.White },
	} },
	{ title = "MAROON UNIFORM", chars = {
		{ id = "MaroonPolo", skin = SKIN[4], hair = "short", hairColor = HAIR_BROWN, shirt = C.ShirtCream, sleeves = "short", cuff = C.Maroon, collar = "pointed", tie = C.Maroon,
		  emblem = C.Maroon, legs = C.Charcoal, shoes = C.Black, belt = true },
		{ id = "MaroonBlouse", skin = SKIN[2], hair = "long", hairColor = HAIR_BLACK, shirt = C.ShirtCream, sleeves = "short", cuff = C.Maroon, collar = "pointed", collarColor = C.ShirtCream,
		  bow = C.Maroon, emblem = C.Maroon, legs = SKIN[2], socks = true, shoes = C.Black, skirt = "plaid", skirtColor = C.Maroon, pleatColor = C.MaroonDark },
	} },
	{ title = "ALUMNI FORMAL", chars = {
		{ id = "AlumniBarong", skin = SKIN[3], hair = "short", hairColor = HAIR_BLACK, shirt = C.Barong, sleeves = "long", collar = "pointed", embroidery = Color3.fromRGB(232, 222, 196),
		  buttons = C.CreamLight, legs = C.Black, shoes = C.Black },
		{ id = "AlumniFilipiniana", skin = SKIN[1], hair = "bun", hairColor = HAIR_BLACK, shirt = C.Barong, sleeves = "short", puffSleeves = true, necklace = true,
		  legs = C.PlumSkirt, shoes = C.Black, skirt = "long", skirtColor = C.PlumSkirt },
	} },
}

function M.build()
	local lobby = workspace.School:FindFirstChild("Lobby")
	if not (lobby and lobby:GetAttribute("Placed")) then return "The new lobby is not in place." end
	local markers = workspace:FindFirstChild("GameplayMarkers")

	-- keep the old pieces as a backup instead of deleting them
	local backups = ServerStorage:FindFirstChild("Backups") or Instance.new("Folder")
	backups.Name = "Backups"
	backups.Parent = ServerStorage
	local oldDisplay = lobby:FindFirstChild("UniformDisplay")
	if oldDisplay then oldDisplay.Name = "UniformDisplay_Old"; oldDisplay.Parent = backups end
	local oldStations = markers and markers:FindFirstChild("UniformStations")
	if oldStations and not oldStations:GetAttribute("Gallery") then oldStations.Name = "UniformStations_Old"; oldStations.Parent = backups end
	local existing = lobby:FindFirstChild("UniformGallery")
	if existing then existing:Destroy() end
	if oldStations and oldStations:GetAttribute("Gallery") then oldStations:Destroy() end

	local g = Instance.new("Model")
	g.Name = "UniformGallery"
	local stations = Instance.new("Folder")
	stations.Name = "UniformStations"
	stations:SetAttribute("Gallery", true)

	-- big sign with an arch and crest, and the subtitle
	local midZ = 91.5
	deco{ Name = "SignGoldEdge", Size = Vector3.new(20.5, 2.35, 0.1), CFrame = CFrame.lookAt(Vector3.new(WALL_X + 0.05, 14.9, midZ), Vector3.new(WALL_X + 1.05, 14.9, midZ)), Color = C.Gold, Material = Enum.Material.Metal, Parent = g }
	deco{ Name = "SignArchGold", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.3, 3.3), CFrame = CFrame.new(WALL_X + 0.05, 15.95, midZ), Color = C.Gold, Material = Enum.Material.Metal, Parent = g }
	deco{ Name = "SignArch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.0, 3.0), CFrame = CFrame.new(WALL_X + 0.12, 15.95, midZ), Color = C.Plum, Parent = g }
	sign(g, "UNIFORM GALLERY", Vector3.new(WALL_X + 0.17, 14.9, midZ), 20, 2.05, C.Plum, C.GoldText)
	for _, s in ipairs({ -1, 1 }) do
		deco{ Name = "CrestBook", Size = Vector3.new(0.06, 0.5, 0.55), CFrame = CFrame.new(WALL_X + 0.22, 16.55, midZ + s * 0.28) * CFrame.Angles(math.rad(s * 12), 0, 0), Color = C.CreamLight, Parent = g }
		for k = 0, 3 do
			local a = math.rad(200 + k * 25)
			deco{ Name = "Laurel", Size = Vector3.new(0.06, 0.32, 0.14), CFrame = CFrame.new(WALL_X + 0.22, 16.6 + math.sin(a) * 0.6, midZ + s * math.cos(a) * -0.6) * CFrame.Angles(math.rad(s * (k * 25 - 20)), 0, 0), Color = C.Gold, Material = Enum.Material.Metal, Parent = g }
		end
		deco{ Name = "SubtitleLine", Size = Vector3.new(0.05, 0.06, 4.5), Position = Vector3.new(WALL_X + 0.1, 13.35, midZ + s * 6.8), Color = C.Gold, Material = Enum.Material.Metal, Parent = g }
	end
	sign(g, "CHOOSE YOUR SCHOOL STYLE", Vector3.new(WALL_X + 0.1, 13.35, midZ), 8.5, 0.55, C.Plum, C.Plum, Enum.Font.SourceSansSemibold, true)

	-- cream wall cover over the tops of the two side windows that peek out above the bays
	for _, z in ipairs({ 73, 105 }) do
		deco{ Name = "WindowCover", Size = Vector3.new(0.12, 1.4, 9.6), Position = Vector3.new(WALL_X - 0.05, 13.2, z), Color = C.Cream, Material = Enum.Material.Plaster, Parent = g }
	end

	-- walnut slat pillars with wall lights at both ends
	for _, z in ipairs({ 70.0, 113.0 }) do
		part{ Name = "EndPillar", Size = Vector3.new(0.8, 15.3, 2.0), Position = Vector3.new(WALL_X + 0.4, FT + 7.65, z), Color = C.Walnut, Material = Enum.Material.Wood, Parent = g }
		for k = -2, 2 do
			deco{ Name = "Slat", Size = Vector3.new(0.25, 15.1, 0.22), Position = Vector3.new(WALL_X + 0.9, FT + 7.65, z + k * 0.4), Color = C.WalnutLight, Material = Enum.Material.WoodPlanks, Parent = g }
		end
		deco{ Name = "SconceBase", Size = Vector3.new(0.3, 1.4, 0.5), Position = Vector3.new(WALL_X + 1.2, 10.4, z), Color = C.Gold, Material = Enum.Material.Metal, Parent = g }
		deco{ Name = "SconceGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.0, 0.45, 0.45), CFrame = CFrame.new(WALL_X + 1.45, 10.5, z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.Warm, Material = Enum.Material.Neon, Parent = g }
	end

	-- the 4 bays
	local order = 0
	for b, bay in ipairs(BAYS) do
		local zc = 107.1 - (b - 1) * 10.4      -- Blue at the right end as you face the wall... first from the entrance side
		local bm = Instance.new("Model")
		bm.Name = "Bay" .. b .. "_" .. bay.title:gsub(" ", "")
		bm.Parent = g
		-- platform (solid: you can't walk through it)
		part{ Name = "Platform", Size = Vector3.new(PLAT_FRONT - WALL_X, 1, 9.8), Position = Vector3.new((WALL_X + PLAT_FRONT) / 2, FT + 0.5, zc), Color = C.CreamLight, Parent = bm }
		deco{ Name = "PlatformTrim", Size = Vector3.new(0.12, 0.12, 9.8), Position = Vector3.new(PLAT_FRONT + 0.03, FT + 0.95, zc), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		deco{ Name = "PlatformTrim", Size = Vector3.new(0.12, 0.1, 9.8), Position = Vector3.new(PLAT_FRONT + 0.03, FT + 0.08, zc), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		-- walnut back panel and side frames
		part{ Name = "BackPanel", Size = Vector3.new(0.3, 9.6, 9.8), Position = Vector3.new(WALL_X + 0.15, FT + 5.8, zc), Color = C.Walnut, Material = Enum.Material.Wood, Parent = bm }
		for _, s in ipairs({ -1, 1 }) do
			part{ Name = "SideFrame", Size = Vector3.new(1.4, 10.6, 0.45), Position = Vector3.new(WALL_X + 0.7, FT + 5.3, zc + s * 4.68), Color = C.WalnutLight, Material = Enum.Material.Wood, Parent = bm }
			deco{ Name = "GoldEdge", Size = Vector3.new(0.06, 10.6, 0.16), Position = Vector3.new(WALL_X + 1.42, FT + 5.3, zc + s * 4.68), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		end
		-- header with the bay name, gold trim and two warm downlights
		part{ Name = "Header", Size = Vector3.new(1.5, 1.7, 9.8), Position = Vector3.new(WALL_X + 0.75, FT + 9.75, zc), Color = C.WalnutLight, Material = Enum.Material.Wood, Parent = bm }
		deco{ Name = "HeaderTrim", Size = Vector3.new(0.08, 0.1, 9.8), Position = Vector3.new(WALL_X + 1.52, FT + 10.55, zc), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		deco{ Name = "HeaderTrim", Size = Vector3.new(0.08, 0.1, 9.8), Position = Vector3.new(WALL_X + 1.52, FT + 8.95, zc), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		deco{ Name = "BayNameGold", Size = Vector3.new(0.06, 1.05, 6.4), Position = Vector3.new(WALL_X + 1.53, FT + 9.75, zc), Color = C.Gold, Material = Enum.Material.Metal, Parent = bm }
		sign(bm, bay.title, Vector3.new(WALL_X + 1.58, FT + 9.75, zc), 6.1, 0.85, C.Plum, C.GoldText)
		for _, s in ipairs({ -1, 1 }) do
			deco{ Name = "Downlight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 0.6, 0.6), CFrame = CFrame.new(WALL_X + 1.0, FT + 8.88, zc + s * 2.3) * CFrame.Angles(0, 0, math.rad(90)), Color = C.Warm, Material = Enum.Material.Neon, Parent = bm }
		end
		local lp = deco{ Name = "Spotlight", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.lookAt(Vector3.new(WALL_X + 1.6, FT + 8.7, zc), Vector3.new(-26.5, Y0 + 2.5, zc)), Transparency = 1, Parent = bm }
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 75
		sl.Range = 11
		sl.Brightness = 1.6
		sl.Color = C.Warm
		sl.Shadows = false
		sl.Parent = lp

		-- the two display characters, their SELECT plaques and prompts
		for i, d in ipairs(bay.chars) do
			order += 1
			local cz = zc + (i == 1 and 2.3 or -2.3)
			local model = displayCharacter(bm, d, cz)
			sign(bm, "SELECT", Vector3.new(PLAT_FRONT + 0.08, FT + 0.5, cz), 2.2, 0.55, C.Plum, C.GoldText, Enum.Font.SourceSansBold)
			local st = part{ Name = "UniformStation_" .. d.id, Size = Vector3.new(2, 4, 3), Position = Vector3.new(PLAT_FRONT + 0.9, FT + 2.5, cz), Transparency = 1, Solid = false, Parent = stations }
			st:SetAttribute("OutfitId", d.id)
			local link = Instance.new("ObjectValue")
			link.Name = "Display"
			link.Value = model
			link.Parent = st
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "UniformPrompt"
			pr.ActionText = "Preview & Wear"
			pr.ObjectText = bay.title
			pr.HoldDuration = 0
			pr.MaxActivationDistance = 7
			pr.RequiresLineOfSight = false
			pr:SetAttribute("OutfitId", d.id)
			pr.Parent = st
		end
	end

	-- plum floor band in front of the gallery
	deco{ Name = "FloorBand", Size = Vector3.new(0.3, 0.03, 43), Position = Vector3.new(-23.0, FT + 0.015, 91.5), Color = C.Plum, Parent = g }

	g.Parent = lobby
	if markers then stations.Parent = markers else stations.Parent = g end
	local n = 0
	for _, dsc in ipairs(g:GetDescendants()) do if dsc:IsA("BasePart") then n += 1 end end
	return "Uniform Gallery built: " .. n .. " parts, " .. order .. " display characters."
end

return M
