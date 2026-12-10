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
local Y0 = FT + 0.95      -- top of the round platforms: where the display characters stand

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
-- DISPLAY CHARACTER: a real modern Roblox avatar (R15, a free Roblox
-- "Base Body" with a moving head, plus free Roblox hair) wearing the
-- uniform's uploaded shirt and pants. Body, skin and hair come from
-- OutfitCatalog.Looks, so "Wear Complete Look" gives players the same look.
-- It faces the room (+X). Its parts can't be bumped into or clicked.
------------------------------------------------------------------------
-- (a fresh copy, so Studio never uses an older saved version of the catalog)
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("UniformGallery"):WaitForChild("OutfitCatalog"):Clone())

local function realCharacter(parent, d, cz)
	local look = Catalog.GetLook(d.id)
	local outfit = Catalog.Get(d.id)
	local desc = Catalog.ApplyLook(Instance.new("HumanoidDescription"), look)
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	m.Name = "Display_" .. d.id
	m:SetAttribute("OutfitId", d.id)
	m:SetAttribute("IsDisplayCharacter", true)
	local animate = m:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	if outfit then
		local shirt = Instance.new("Shirt")
		shirt.Name = "UniformShirt"
		shirt.ShirtTemplate = "rbxassetid://" .. outfit.ShirtTemplate
		shirt.Parent = m
		local pants = Instance.new("Pants")
		pants.Name = "UniformPants"
		pants.PantsTemplate = "rbxassetid://" .. outfit.PantsTemplate
		pants.Parent = m
	end
	-- stand on the platform, facing the room
	local root = m:FindFirstChild("HumanoidRootPart")
	local y = Y0 + hum.HipHeight + root.Size.Y / 2
	m:PivotTo(CFrame.lookAt(Vector3.new(-26.3, y, cz), Vector3.new(0, y, cz)))
	-- only the root is anchored: the joints hold the rest of the body in place
	-- (anchoring every part would freeze them before the joints line them up)
	root.Anchored = true
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	m.Parent = parent
	return m
end

-- (the old blocky display character, kept for reference; no longer used)
local function displayCharacter(parent, d, cz)
	local cx = -26.3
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

	-- (each character stands on its own round platform, built by roundPlatform below)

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

	-- big block head with a friendly face made of small shapes (these also show in the preview window)
	local skin = d.skin
	block("Head", Vector3.new(1.35, 1.3, 1.35), 0, 4.62, 0, skin)
	local FX = 0.69   -- just in front of the face
	local function oval(name, size, dx, dy, dz, color, transparency)
		local e = deco{ Name = name, Size = size, Position = P(dx, dy, dz), Color = color, Transparency = transparency, Parent = m }
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere   -- stretches into an oval that fits the part's size
		sm.Parent = e
		return e
	end
	local EYE, IRIS, WHITE = Color3.fromRGB(46, 28, 22), Color3.fromRGB(122, 70, 44), Color3.new(1, 1, 1)
	for _, s in ipairs({ -1, 1 }) do
		local z = s * 0.3
		oval("Eye", Vector3.new(0.04, 0.34, 0.24), FX, 4.7, z, EYE)
		oval("Iris", Vector3.new(0.05, 0.2, 0.16), FX + 0.005, 4.65, z, IRIS)
		oval("EyeShine", Vector3.new(0.06, 0.11, 0.1), FX + 0.01, 4.79, z - 0.05, WHITE)
		oval("EyeShineSmall", Vector3.new(0.06, 0.05, 0.05), FX + 0.01, 4.6, z + 0.06, WHITE)
		oval("Blush", Vector3.new(0.03, 0.1, 0.22), FX - 0.005, 4.5, s * 0.5, Color3.fromRGB(255, 132, 140), 0.35)
		if d.female then
			blockCF("Lashes", Vector3.new(0.04, 0.05, 0.3), CFrame.new(P(FX, 4.88, z + s * 0.02)) * CFrame.Angles(math.rad(s * 14), 0, 0), EYE)
		else
			blockCF("Eyebrow", Vector3.new(0.04, 0.06, 0.26), CFrame.new(P(FX, 4.96, z)) * CFrame.Angles(math.rad(-s * 6), 0, 0), d.hairColor)
		end
	end
	-- open smile: a dark oval whose top half is hidden behind a skin-coloured strip
	oval("Mouth", Vector3.new(0.04, 0.26, 0.36), FX, 4.4, 0, Color3.fromRGB(120, 28, 40))
	oval("Tongue", Vector3.new(0.05, 0.09, 0.18), FX + 0.005, 4.32, 0, Color3.fromRGB(240, 118, 128))
	block("MouthTop", Vector3.new(0.05, 0.13, 0.4), FX + 0.012, 4.465, 0, skin)

	-- hair: fluffy layers for the boys; long waves, a ponytail or an updo for the girls
	local hc = d.hairColor
	local function puff(name, size, dx, dy, dz, color)
		return block(name, Vector3.new(size, size, size), dx, dy, dz, color or hc, nil, Enum.PartType.Ball)
	end
	block("HairCap", Vector3.new(1.45, 0.32, 1.45), -0.04, 5.36, 0, hc)
	block("HairBack", Vector3.new(0.3, d.female and 1.3 or 0.95, 1.45), -0.66, d.female and 4.7 or 4.85, 0, hc)
	for _, s in ipairs({ -1, 1 }) do block("HairSide", Vector3.new(1.0, 0.55, 0.14), -0.17, 5.02, s * 0.71, hc) end
	if not d.female then
		for _, xz in ipairs({ { -0.4, -0.42 }, { -0.4, 0 }, { -0.4, 0.42 }, { 0.05, -0.45 }, { 0.05, 0 }, { 0.05, 0.45 }, { -0.65, -0.3 }, { -0.65, 0.3 } }) do
			puff("Fluff", 0.62, xz[1], 5.5, xz[2])
		end
		for k, z in ipairs({ -0.5, -0.2, 0.12, 0.45 }) do puff("Fringe", 0.46, 0.5, 5.2 + (k % 2) * 0.05, z) end
		for _, s in ipairs({ -1, 1 }) do
			blockCF("Strand", Vector3.new(0.12, 0.34, 0.16), CFrame.new(P(0.64, 5.0, s * 0.56)) * CFrame.Angles(math.rad(s * 18), 0, 0), hc)
			puff("SideFluff", 0.42, -0.2, 4.85, s * 0.72)
		end
	else
		for _, z in ipairs({ -0.48, -0.16, 0.16, 0.48 }) do puff("Fringe", 0.4, 0.52, 5.22, z) end
		puff("TopFluff", 0.7, -0.25, 5.45, -0.3)
		puff("TopFluff", 0.7, -0.25, 5.45, 0.3)
		if d.hair == "long" then
			block("LongBack", Vector3.new(0.36, 2.0, 1.55), -0.72, 4.15, 0, hc)
			for _, s in ipairs({ -1, 1 }) do
				block("SideLock", Vector3.new(0.4, 1.25, 0.3), 0.05, 4.65, s * 0.83, hc)
				for k = 0, 2 do puff("Wave", 0.42, -0.72 + k * 0.38, 4.0 + (k == 1 and 0.08 or 0), s * 0.8) end
				puff("WaveBottom", 0.45, -0.72, 3.25, s * 0.55)
			end
			puff("WaveBottom", 0.45, -0.72, 3.2, 0)
		elseif d.hair == "ponytail" then
			for k = 0, 4 do puff("Ponytail", 0.62 - k * 0.04, -0.85 - k * 0.07, 5.25 - k * 0.38, (k % 2 == 0) and 0.05 or -0.05) end
			puff("Scrunchie", 0.5, -0.72, 5.32, 0, d.accent or C.CreamLight)
			for _, s in ipairs({ -1, 1 }) do block("SideLock", Vector3.new(0.3, 0.8, 0.24), 0.1, 4.85, s * 0.78, hc) end
		elseif d.hair == "bun" then
			puff("Bun", 0.85, -0.72, 5.3, 0)
			for _, s in ipairs({ -1, 1 }) do
				blockCF("Wisp", Vector3.new(0.12, 0.6, 0.14), CFrame.new(P(0.45, 4.7, s * 0.74)) * CFrame.Angles(math.rad(s * 8), 0, 0), hc)
			end
			for k = 0, 4 do
				local a = k * math.pi * 2 / 5
				puff("Flower", 0.2, -0.55 + math.cos(a) * 0.12, 5.55 + math.sin(a) * 0.12, 0.55, C.White)
			end
			puff("FlowerCenter", 0.14, -0.5, 5.55, 0.58, C.Gold)
		end
		if d.hairBow then
			for _, s in ipairs({ -1, 1 }) do
				blockCF("HairBow", Vector3.new(0.16, 0.36, 0.42), CFrame.new(P(-0.45, 5.4, 0.62 + s * 0.24)) * CFrame.Angles(math.rad(s * 25), 0, 0), d.hairBow)
			end
			puff("HairBowKnot", 0.2, -0.45, 5.4, 0.64, d.hairBow)
		end
	end
	return m
end

-- a round walnut platform with a soft cyan glowing edge and a SELECT plaque
local CYAN = Color3.fromRGB(120, 228, 240)
local function roundPlatform(parent, x, z)
	local upright = CFrame.Angles(0, 0, math.rad(90))   -- stands a cylinder on its end
	local pm = Instance.new("Model")
	pm.Name = "RoundPlatform"
	pm.Parent = parent
	part{ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 3.8, 3.8), CFrame = CFrame.new(x, FT + 0.45, z) * upright, Color = C.Walnut, Material = Enum.Material.Wood, Parent = pm }
	deco{ Name = "Top", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 3.55, 3.55), CFrame = CFrame.new(x, FT + 0.925, z) * upright, Color = C.CreamLight, Material = Enum.Material.Marble, Parent = pm }
	deco{ Name = "CyanEdge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.9, 3.9), CFrame = CFrame.new(x, FT + 0.86, z) * upright, Color = CYAN, Material = Enum.Material.Neon, Transparency = 0.45, Parent = pm }
	deco{ Name = "GoldBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 3.86, 3.86), CFrame = CFrame.new(x, FT + 0.12, z) * upright, Color = C.Gold, Material = Enum.Material.Metal, Parent = pm }
	deco{ Name = "PlaqueFrame", Size = Vector3.new(1.7, 0.5, 0.06), CFrame = CFrame.lookAt(Vector3.new(x + 1.9, FT + 0.48, z), Vector3.new(x + 3, FT + 0.48, z)), Color = C.Gold, Material = Enum.Material.Metal, Parent = pm }
	sign(pm, "SELECT", Vector3.new(x + 1.94, FT + 0.48, z), 1.55, 0.38, C.Plum, C.GoldText, Enum.Font.SourceSansBold)
end

-- the 8 display characters, in bay order (Blue, PE, Maroon, Alumni), two per bay
local SKIN = { Color3.fromRGB(234, 192, 150), Color3.fromRGB(205, 150, 110), Color3.fromRGB(224, 172, 128), Color3.fromRGB(190, 135, 95) }
local HAIR_BLACK, HAIR_BROWN = Color3.fromRGB(28, 24, 22), Color3.fromRGB(62, 42, 30)
local BAYS = {
	{ title = "BLUE UNIFORM", chars = {
		{ id = "BluePolo", skin = SKIN[2], hairColor = HAIR_BLACK, shirt = C.White, sleeves = "short", cuff = C.Navy, collar = "pointed", tie = C.Navy,
		  emblem = C.Gold, legs = C.Navy, shoes = C.Black, belt = true },
		{ id = "BlueBlouse", female = true, skin = SKIN[1], hair = "long", hairBow = Color3.fromRGB(196, 182, 236), trim = C.Navy, hairColor = HAIR_BROWN, shirt = C.LightBlue, sleeves = "short", cuff = C.Navy, collar = "sailor",
		  bow = C.Navy, emblem = C.Gold, legs = SKIN[1], socks = true, shoes = C.Black, skirt = "pleated", skirtColor = C.Navy, pleatColor = Color3.fromRGB(18, 26, 60) },
	} },
	{ title = "PE UNIFORM", chars = {
		{ id = "PERaglan", skin = SKIN[3], hairColor = HAIR_BROWN, shirt = C.White, sleeves = "short", sleeveColor = C.Green, shoulders = C.Green, collar = "round", trim = C.Green,
		  emblem = C.Green, legs = C.Green, legStripe = true, shoes = C.White },
		{ id = "PEStripe", female = true, skin = SKIN[4], hair = "ponytail", accent = C.CreamLight, hairColor = HAIR_BROWN, shirt = C.White, sleeves = "short", sleeveColor = C.Green, sideStripe = C.Green, collar = "round", trim = C.Green,
		  emblem = C.Green, legs = C.Green, legStripe = true, shoes = C.White },
	} },
	{ title = "MAROON UNIFORM", chars = {
		{ id = "MaroonPolo", skin = SKIN[4], hairColor = HAIR_BROWN, shirt = C.ShirtCream, sleeves = "short", cuff = C.Maroon, collar = "pointed", tie = C.Maroon,
		  emblem = C.Maroon, legs = C.Charcoal, shoes = C.Black, belt = true },
		{ id = "MaroonBlouse", female = true, skin = SKIN[2], hair = "long", hairBow = C.Maroon, hairColor = HAIR_BROWN, shirt = C.ShirtCream, sleeves = "short", cuff = C.Maroon, collar = "pointed", collarColor = C.ShirtCream,
		  bow = C.Maroon, emblem = C.Maroon, legs = SKIN[2], socks = true, shoes = C.Black, skirt = "plaid", skirtColor = C.Maroon, pleatColor = C.MaroonDark },
	} },
	{ title = "ALUMNI FORMAL", chars = {
		{ id = "AlumniBarong", skin = SKIN[3], hairColor = HAIR_BLACK, shirt = C.Barong, sleeves = "long", collar = "pointed", embroidery = Color3.fromRGB(232, 222, 196),
		  buttons = C.CreamLight, legs = C.Black, shoes = C.Black },
		{ id = "AlumniFilipiniana", female = true, skin = SKIN[1], hair = "bun", hairColor = HAIR_BLACK, shirt = C.Barong, sleeves = "short", puffSleeves = true, necklace = true,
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
		-- thin cream floor inside the bay (each character gets its own round platform)
		deco{ Name = "BayFloor", Size = Vector3.new(PLAT_FRONT - WALL_X, 0.04, 9.4), Position = Vector3.new((WALL_X + PLAT_FRONT) / 2, FT + 0.02, zc), Color = C.CreamLight, Parent = bm }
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
			local model = realCharacter(bm, d, cz)
			roundPlatform(bm, -26.3, cz)
			local st = part{ Name = "UniformStation_" .. d.id, Size = Vector3.new(2, 4, 3), Position = Vector3.new(-23.4, FT + 2.5, cz), Transparency = 1, Solid = false, Parent = stations }
			st:SetAttribute("OutfitId", d.id)
			local link = Instance.new("ObjectValue")
			link.Name = "Display"
			link.Value = model
			link.Parent = st
			local pr = Instance.new("ProximityPrompt")
			pr.Name = "UniformPrompt"
			pr.ActionText = "Select"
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

-- Swaps only the 8 display characters for fresh real avatars (keeps the rest of the gallery).
-- Run:  require(game.ServerStorage.MapTools.UniformGalleryBuilder:Clone()).swapCharacters()
function M.swapCharacters()
	local lobby = workspace.School:FindFirstChild("Lobby")
	local gallery = lobby and lobby:FindFirstChild("UniformGallery")
	if not gallery then return "No Uniform Gallery found." end
	local done = 0
	for _, bay in ipairs(BAYS) do
		for _, d in ipairs(bay.chars) do
			local old
			for _, x in ipairs(gallery:GetDescendants()) do
				if x:IsA("Model") and x.Name == "Display_" .. d.id then old = x break end
			end
			local station
			for _, st in ipairs(workspace:GetDescendants()) do
				if st.Name == "UniformStation_" .. d.id and st:FindFirstChild("Display") then station = st break end
			end
			if old and station then
				local parent = old.Parent
				old:Destroy()
				station.Display.Value = realCharacter(parent, d, station.Position.Z)
				done += 1
			end
		end
	end
	return "Swapped " .. done .. " display characters for real avatars."
end

return M
