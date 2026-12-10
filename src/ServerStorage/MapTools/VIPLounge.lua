--[[
  VIPLounge  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  Builds the VIP ALUMNI ROOFTOP LOUNGE on top of the back building's
  white entrance tower, plus the glass VIP elevator that goes up to it.

  Run once from the command bar:
      require(game.ServerStorage.MapTools.VIPLounge:Clone()).run()
  Remove it again:
      require(game.ServerStorage.MapTools.VIPLounge:Clone()).undo()

  Everything goes in Workspace.School.VIPLounge. The elevator buttons
  (ProximityPrompts) are worked by ServerScriptService.PassServer:
  only players with the VIP Alumni pass can ride up.
]]

local M = {}

local Y0 = 38.6                       -- top of the deck floor
local X1, X2 = -15, 15                -- deck edges (west, east)
local Z1, Z2 = -204, -168             -- deck edges (back, front)
local EL = Vector3.new(-10.2, 0, -173) -- elevator shaft centre on the ground
local EL_HALF = 2                     -- shaft is 4 x 4
local EL_TOP = Y0 + 8

local GOLD = Color3.fromRGB(222, 178, 72)
local MAROON = Color3.fromRGB(122, 28, 46)
local WOOD = Color3.fromRGB(146, 100, 66)
local WHITE = Color3.fromRGB(245, 243, 236)
local CREAM = Color3.fromRGB(240, 228, 205)

local folder

local function part(name, size, cf, color, material, props, parent)
	local p = Instance.new((props and props.Class) or "Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color or WHITE
	p.Material = material or Enum.Material.SmoothPlastic
	if props then
		for k, v in pairs(props) do
			if k ~= "Class" then p[k] = v end
		end
	end
	p.Parent = parent or folder
	return p
end

local function model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or folder
	return m
end

local function label(p, face, txt, color, bg, font, ppsu)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppsu or 50
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	if bg then t.BackgroundColor3 = bg end
	t.Text = txt
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = color or GOLD
	t.Parent = g
	return g, t
end

------------------------------------------------------------------------
-- pieces
------------------------------------------------------------------------
local function deck()
	local m = model("Deck")
	local cx, cz = (X1 + X2) / 2, (Z1 + Z2) / 2
	local w, d = X2 - X1, Z2 - Z1
	part("Floor", Vector3.new(w, 0.8, d), CFrame.new(cx, Y0 - 0.4, cz), WOOD, Enum.Material.WoodPlanks, nil, m)
	-- plank lines
	for x = X1 + 2, X2 - 2, 2 do
		part("PlankLine", Vector3.new(0.08, 0.04, d - 0.4), CFrame.new(x, Y0 + 0.01, cz), Color3.fromRGB(110, 74, 48), Enum.Material.Wood, { CanCollide = false }, m)
	end
	-- gold inlay border
	local inset = 1.4
	part("Inlay", Vector3.new(w - inset * 2, 0.05, 0.3), CFrame.new(cx, Y0 + 0.02, Z1 + inset), GOLD, Enum.Material.Metal, { CanCollide = false }, m)
	part("Inlay", Vector3.new(w - inset * 2, 0.05, 0.3), CFrame.new(cx, Y0 + 0.02, Z2 - inset), GOLD, Enum.Material.Metal, { CanCollide = false }, m)
	part("Inlay", Vector3.new(0.3, 0.05, d - inset * 2), CFrame.new(X1 + inset, Y0 + 0.02, cz), GOLD, Enum.Material.Metal, { CanCollide = false }, m)
	part("Inlay", Vector3.new(0.3, 0.05, d - inset * 2), CFrame.new(X2 - inset, Y0 + 0.02, cz), GOLD, Enum.Material.Metal, { CanCollide = false }, m)
	-- maroon fascia with a gold stripe all around the edge
	local fy = Y0 - 1.7
	part("Fascia", Vector3.new(w + 0.8, 1.8, 0.4), CFrame.new(cx, fy, Z2 + 0.2), MAROON, Enum.Material.SmoothPlastic, nil, m)
	part("Fascia", Vector3.new(w + 0.8, 1.8, 0.4), CFrame.new(cx, fy, Z1 - 0.2), MAROON, Enum.Material.SmoothPlastic, nil, m)
	part("Fascia", Vector3.new(0.4, 1.8, d), CFrame.new(X1 - 0.2, fy, cz), MAROON, Enum.Material.SmoothPlastic, nil, m)
	part("Fascia", Vector3.new(0.4, 1.8, d), CFrame.new(X2 + 0.2, fy, cz), MAROON, Enum.Material.SmoothPlastic, nil, m)
	part("FasciaStripe", Vector3.new(w + 0.9, 0.25, 0.45), CFrame.new(cx, Y0 - 0.95, Z2 + 0.22), GOLD, Enum.Material.Metal, nil, m)
	part("FasciaStripe", Vector3.new(w + 0.9, 0.25, 0.45), CFrame.new(cx, Y0 - 0.95, Z1 - 0.22), GOLD, Enum.Material.Metal, nil, m)
	part("FasciaStripe", Vector3.new(0.45, 0.25, d), CFrame.new(X1 - 0.22, Y0 - 0.95, cz), GOLD, Enum.Material.Metal, nil, m)
	part("FasciaStripe", Vector3.new(0.45, 0.25, d), CFrame.new(X2 + 0.22, Y0 - 0.95, cz), GOLD, Enum.Material.Metal, nil, m)
	-- the sign facing the campus
	local sign = part("FrontSign", Vector3.new(18, 1.5, 0.12), CFrame.new(cx, fy, Z2 + 0.47), MAROON, Enum.Material.SmoothPlastic, { CanCollide = false }, m)
	label(sign, Enum.NormalId.Back, "👑  VIP ALUMNI ROOFTOP LOUNGE  👑", GOLD, nil, Enum.Font.GothamBlack, 40)
	-- white columns holding the deck up
	for _, c in ipairs({ { -13.5, -175.5, 0 }, { 13.5, -175.5, 0 }, { -13.5, -202.5, 27 }, { 13.5, -202.5, 27 } }) do
		local x, z, bottom = c[1], c[2], c[3]
		local h = (Y0 - 0.8) - bottom
		part("Column", Vector3.new(1.3, h, 1.3), CFrame.new(x, bottom + h / 2, z), WHITE, Enum.Material.Concrete, nil, m)
		part("ColumnCap", Vector3.new(1.8, 0.4, 1.8), CFrame.new(x, Y0 - 1, z), GOLD, Enum.Material.Metal, nil, m)
		if bottom == 0 then
			part("ColumnBase", Vector3.new(1.9, 0.6, 1.9), CFrame.new(x, 0.3, z), WHITE, Enum.Material.Concrete, nil, m)
		end
	end
end

local function railLine(a, b, parent)
	local dir = b - a
	local len = dir.Magnitude
	local n = math.max(1, math.ceil(len / 4))
	local look = CFrame.lookAt(a, b)
	for i = 0, n do
		local p = a + dir * (i / n)
		part("RailPost", Vector3.new(0.3, 3.8, 0.3), CFrame.new(p.X, Y0 + 1.9, p.Z), GOLD, Enum.Material.Metal, nil, parent)
	end
	for i = 1, n do
		local p = a + dir * ((i - 0.5) / n)
		part("RailGlass", Vector3.new(0.12, 3.1, len / n - 0.35), (look - look.Position) + Vector3.new(p.X, Y0 + 1.85, p.Z),
			Color3.fromRGB(200, 230, 240), Enum.Material.Glass, { Transparency = 0.6 }, parent)
	end
	local mid = (a + b) / 2
	part("RailTop", Vector3.new(0.5, 0.25, len + 0.3), (look - look.Position) + Vector3.new(mid.X, Y0 + 3.85, mid.Z), GOLD, Enum.Material.Metal, nil, parent)
end

local function railings()
	local m = model("Railing")
	local i = 0.35
	local a, b, c, d = Vector3.new(X1 + i, 0, Z2 - i), Vector3.new(X2 - i, 0, Z2 - i), Vector3.new(X2 - i, 0, Z1 + i), Vector3.new(X1 + i, 0, Z1 + i)
	railLine(a, b, m)
	railLine(b, c, m)
	railLine(c, d, m)
	railLine(d, a, m)
	-- an invisible wall a bit higher so nobody jumps off by accident
	local w, dd = X2 - X1, Z2 - Z1
	for _, s in ipairs({
		{ Vector3.new(w, 8, 0.5), Vector3.new(0, 0, Z2 - 0.2) }, { Vector3.new(w, 8, 0.5), Vector3.new(0, 0, Z1 + 0.2) },
		{ Vector3.new(0.5, 8, dd), Vector3.new(X1 + 0.2, 0, (Z1 + Z2) / 2) }, { Vector3.new(0.5, 8, dd), Vector3.new(X2 - 0.2, 0, (Z1 + Z2) / 2) },
	}) do
		part("SafetyWall", s[1], CFrame.new(s[2].X, Y0 + 4, s[2].Z), WHITE, Enum.Material.SmoothPlastic, { Transparency = 1, CastShadow = false }, m)
	end
end

-- sofa: cf is where the middle of the seat is; sitters face cf.LookVector
local function sofa(cf, len, parent, color)
	local m = model("Sofa", parent)
	color = color or MAROON
	part("Base", Vector3.new(len, 1.1, 2.6), cf * CFrame.new(0, 0.75, 0.2), color, Enum.Material.Fabric, nil, m)
	part("Back", Vector3.new(len, 2, 0.7), cf * CFrame.new(0, 2.1, 1.3), color, Enum.Material.Fabric, nil, m)
	part("Arm", Vector3.new(0.6, 1.8, 2.6), cf * CFrame.new(-len / 2 - 0.3, 1.1, 0.2), color, Enum.Material.Fabric, nil, m)
	part("Arm", Vector3.new(0.6, 1.8, 2.6), cf * CFrame.new(len / 2 + 0.3, 1.1, 0.2), color, Enum.Material.Fabric, nil, m)
	for _, x in ipairs({ -len / 2, len / 2 }) do
		for _, z in ipairs({ -0.9, 1.3 }) do
			part("Leg", Vector3.new(0.25, 0.3, 0.25), cf * CFrame.new(x, 0.15, z), GOLD, Enum.Material.Metal, nil, m)
		end
	end
	local n = math.max(1, math.floor(len / 2.2))
	for i = 1, n do
		local x = -len / 2 + (i - 0.5) * (len / n)
		part("Cushion", Vector3.new(len / n - 0.15, 0.45, 2.1), cf * CFrame.new(x, 1.5, 0.05), Color3.fromRGB(150, 44, 62), Enum.Material.Fabric,
			{ Class = "Seat" }, m)
		part("Pillow", Vector3.new(1.1, 1, 0.35), cf * CFrame.new(x, 2.1, 0.85) * CFrame.Angles(math.rad(-12), 0, 0),
			(i % 2 == 0) and GOLD or CREAM, Enum.Material.Fabric, { CanCollide = false }, m)
	end
	return m
end

local function roundTable(pos, r, parent)
	local m = model("Table", parent)
	part("Top", Vector3.new(0.2, r * 2, r * 2), CFrame.new(pos + Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(250, 250, 250), Enum.Material.Marble, { Shape = Enum.PartType.Cylinder }, m)
	part("Rim", Vector3.new(0.12, r * 2 + 0.15, r * 2 + 0.15), CFrame.new(pos + Vector3.new(0, 2.48, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder }, m)
	part("Stem", Vector3.new(0.3, 2.4, 0.3), CFrame.new(pos + Vector3.new(0, 1.3, 0)), GOLD, Enum.Material.Metal, nil, m)
	part("Foot", Vector3.new(0.15, 1.4, 1.4), CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder }, m)
	return m
end

-- an armchair facing cf.LookVector
local function chair(cf, parent, color)
	local m = model("Chair", parent)
	color = color or CREAM
	part("Base", Vector3.new(2, 0.9, 2), cf * CFrame.new(0, 0.75, 0.1), color, Enum.Material.Fabric, nil, m)
	part("Back", Vector3.new(2, 1.8, 0.4), cf * CFrame.new(0, 1.9, 1), color, Enum.Material.Fabric, nil, m)
	part("Seat", Vector3.new(1.6, 0.35, 1.6), cf * CFrame.new(0, 1.35, 0), color, Enum.Material.Fabric, { Class = "Seat" }, m)
	return m
end

local function plant(pos, parent, tall)
	local m = model("Plant", parent)
	local h = tall and 2.4 or 1.6
	part("Pot", Vector3.new(h, 1.6, 1.6), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(245, 245, 240), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Cylinder }, m)
	part("PotRim", Vector3.new(0.2, 1.75, 1.75), CFrame.new(pos + Vector3.new(0, h, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder }, m)
	local rng = Random.new(math.floor(pos.X * 7 + pos.Z * 13))
	local leaf = Color3.fromRGB(64, 132, 70)
	if tall then
		-- a small palm: trunk + drooping fronds
		part("Trunk", Vector3.new(0.35, 4.5, 0.35), CFrame.new(pos + Vector3.new(0, h + 2.25, 0)), Color3.fromRGB(120, 92, 60), Enum.Material.Wood, { CanCollide = false }, m)
		for i = 1, 7 do
			local a = (i / 7) * math.pi * 2
			part("Frond", Vector3.new(0.6, 0.1, 3.2), CFrame.new(pos + Vector3.new(0, h + 4.4, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(-28), 0, 0) * CFrame.new(0, 0, -1.5),
				leaf, Enum.Material.Grass, { CanCollide = false }, m)
		end
	else
		for i = 1, 6 do
			local o = Vector3.new(rng:NextNumber(-0.5, 0.5), h + rng:NextNumber(0.4, 1.1), rng:NextNumber(-0.5, 0.5))
			part("Leaf", Vector3.new(1.1, 1.1, 1.1) * rng:NextNumber(0.8, 1.2), CFrame.new(pos + o), leaf, Enum.Material.Grass,
				{ Shape = Enum.PartType.Ball, CanCollide = false }, m)
		end
	end
	return m
end

local function umbrella(pos, parent)
	local m = model("Umbrella", parent)
	part("Pole", Vector3.new(0.25, 7, 0.25), CFrame.new(pos + Vector3.new(0, 3.5, 0)), GOLD, Enum.Material.Metal, { CanCollide = false }, m)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		part("Canopy", Vector3.new(2.5, 0.12, 4.2), CFrame.new(pos + Vector3.new(0, 6.6, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -1.7) * CFrame.Angles(math.rad(14), 0, 0),
			(i % 2 == 0) and MAROON or CREAM, Enum.Material.Fabric, { CanCollide = false }, m)
	end
	part("Top", Vector3.new(0.5, 0.5, 0.5), CFrame.new(pos + Vector3.new(0, 7.2, 0)), GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Ball, CanCollide = false }, m)
end

local function frontLounge()
	local m = model("ViewLounge")
	local c = Vector3.new(3, Y0, -177.5)
	part("Rug", Vector3.new(11, 0.06, 8), CFrame.new(c + Vector3.new(0, 0.03, 0)), Color3.fromRGB(235, 222, 196), Enum.Material.Fabric, { CanCollide = false }, m)
	part("RugBorder", Vector3.new(11.6, 0.05, 8.6), CFrame.new(c + Vector3.new(0, 0.02, 0)), GOLD, Enum.Material.Fabric, { CanCollide = false }, m)
	-- the big sofa faces the campus (north, +Z)
	sofa(CFrame.new(c + Vector3.new(0, 0, -3.4)) * CFrame.Angles(0, math.pi, 0), 8, m)
	sofa(CFrame.new(c + Vector3.new(-5.2, 0, 0.4)) * CFrame.Angles(0, -math.pi / 2, 0), 4.4, m)
	sofa(CFrame.new(c + Vector3.new(5.2, 0, 0.4)) * CFrame.Angles(0, math.pi / 2, 0), 4.4, m)
	-- coffee table
	part("CoffeeTop", Vector3.new(4.2, 0.25, 2.4), CFrame.new(c + Vector3.new(0, 1.3, 0.2)), Color3.fromRGB(250, 250, 250), Enum.Material.Marble, nil, m)
	part("CoffeeFrame", Vector3.new(4, 1.05, 2.2), CFrame.new(c + Vector3.new(0, 0.65, 0.2)), GOLD, Enum.Material.Metal, { Transparency = 0.15 }, m)
	part("Vase", Vector3.new(0.5, 0.9, 0.5), CFrame.new(c + Vector3.new(0.8, 1.9, 0.2)), Color3.fromRGB(30, 30, 40), Enum.Material.Glass, nil, m)
	for i = 1, 3 do
		part("Flower", Vector3.new(0.35, 0.35, 0.35), CFrame.new(c + Vector3.new(0.65 + i * 0.1, 2.45 + (i % 2) * 0.15, 0.1 + i * 0.08)),
			Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false }, m)
	end
	-- a telescope looking over the school
	local t = Vector3.new(11.5, Y0, -170.8)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		part("TripodLeg", Vector3.new(0.15, 3, 0.15), CFrame.new(t + Vector3.new(math.cos(a) * 0.6, 1.4, math.sin(a) * 0.6)) * CFrame.Angles(math.sin(a) * 0.35, 0, -math.cos(a) * 0.35),
			Color3.fromRGB(40, 40, 46), Enum.Material.Metal, nil, m)
	end
	part("Scope", Vector3.new(2.6, 0.45, 0.45), CFrame.new(t + Vector3.new(0, 3.1, 0.3)) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(15)),
		GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder }, m)
end

local function bar()
	local m = model("JuiceBar")
	local x = 12.6
	part("Counter", Vector3.new(1.6, 3.4, 11), CFrame.new(x, Y0 + 1.7, -190), Color3.fromRGB(40, 30, 36), Enum.Material.Marble, nil, m)
	part("CounterTop", Vector3.new(2.2, 0.25, 11.5), CFrame.new(x - 0.2, Y0 + 3.5, -190), Color3.fromRGB(250, 250, 250), Enum.Material.Marble, nil, m)
	part("CounterTrim", Vector3.new(0.1, 0.3, 11), CFrame.new(x - 0.85, Y0 + 2.9, -190), GOLD, Enum.Material.Neon, nil, m)
	-- back shelf with drinks
	part("BackShelf", Vector3.new(0.6, 5.5, 11), CFrame.new(14.4, Y0 + 2.75, -190), Color3.fromRGB(70, 46, 36), Enum.Material.Wood, nil, m)
	local drinkColors = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(250, 220, 80), Color3.fromRGB(120, 210, 90), Color3.fromRGB(240, 90, 120), Color3.fromRGB(110, 190, 255) }
	for row = 0, 1 do
		part("Shelf", Vector3.new(0.9, 0.15, 10.6), CFrame.new(14, Y0 + 3.3 + row * 1.3, -190), GOLD, Enum.Material.Metal, nil, m)
		for i = 0, 9 do
			part("Bottle", Vector3.new(0.3, 0.9, 0.3), CFrame.new(14, Y0 + 3.8 + row * 1.3, -194.6 + i * 1.02),
				drinkColors[(i + row) % #drinkColors + 1], Enum.Material.Glass, { Transparency = 0.15, CanCollide = false }, m)
		end
	end
	local sign = part("BarSign", Vector3.new(0.2, 1.4, 7), CFrame.new(14.05, Y0 + 6.2, -190), MAROON, Enum.Material.SmoothPlastic, nil, m)
	label(sign, Enum.NormalId.Left, "🥤 VIP JUICE BAR", GOLD, MAROON, Enum.Font.GothamBlack, 40)
	-- stools face the counter (+X)
	for _, z in ipairs({ -194, -191.3, -188.6, -185.9 }) do
		local s = model("Stool", m)
		part("Pole", Vector3.new(0.25, 2.3, 0.25), CFrame.new(10.6, Y0 + 1.15, z), GOLD, Enum.Material.Metal, nil, s)
		part("Foot", Vector3.new(0.12, 1.2, 1.2), CFrame.new(10.6, Y0 + 0.06, z) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder }, s)
		part("Seat", Vector3.new(1.3, 0.35, 1.3), CFrame.lookAt(Vector3.new(10.6, Y0 + 2.45, z), Vector3.new(20, Y0 + 2.45, z)), MAROON, Enum.Material.Fabric, { Class = "Seat" }, s)
	end
	-- juice glasses on the counter
	for i, z in ipairs({ -193, -189.5, -186.5 }) do
		part("Glass", Vector3.new(0.35, 0.6, 0.35), CFrame.new(11.9, Y0 + 3.92, z), drinkColors[i], Enum.Material.Glass, { Transparency = 0.2, CanCollide = false }, m)
	end
end

local function backLounge()
	local m = model("BackLounge")
	sofa(CFrame.new(-1, Y0, -201.2) * CFrame.Angles(0, math.pi, 0), 10, m)
	chair(CFrame.new(-7.6, Y0, -197.4) * CFrame.Angles(0, math.rad(-120), 0), m)
	chair(CFrame.new(5.5, Y0, -196) * CFrame.Angles(0, math.rad(120), 0), m)
	part("Rug", Vector3.new(13, 0.06, 6), CFrame.new(-1, Y0 + 0.03, -197.5), MAROON, Enum.Material.Fabric, { CanCollide = false }, m)
	roundTable(Vector3.new(-1, Y0, -197.3), 1.6, m)
	-- the big lounge sign behind the sofa
	local board = part("LoungeSign", Vector3.new(14, 3, 0.3), CFrame.new(-1, Y0 + 6.2, -203.4), MAROON, Enum.Material.SmoothPlastic, nil, m)
	label(board, Enum.NormalId.Back, "👑 VIP ALUMNI LOUNGE 👑\nHallway Legends National High School", GOLD, nil, Enum.Font.GothamBlack, 40)
	part("SignFrame", Vector3.new(14.6, 3.6, 0.2), CFrame.new(-1, Y0 + 6.2, -203.6), GOLD, Enum.Material.Metal, nil, m)
	for _, x in ipairs({ -7.6, 5.6 }) do
		part("SignPost", Vector3.new(0.35, 7.8, 0.35), CFrame.new(x, Y0 + 3.9, -203.6), GOLD, Enum.Material.Metal, nil, m)
	end
end

local function cabanas()
	local m = model("Cabanas")
	for _, z in ipairs({ -184, -192 }) do
		local c = Vector3.new(-9.5, Y0, z)
		roundTable(c, 1.2, m)
		umbrella(c, m)
		chair(CFrame.lookAt(c + Vector3.new(0, 0, 2.4), c), m, CREAM)
		chair(CFrame.lookAt(c + Vector3.new(0, 0, -2.4), c), m, CREAM)
	end
end

local function photoWall()
	local m = model("PhotoWall")
	local c = Vector3.new(4.5, Y0, -190.5)
	local wall = part("Backdrop", Vector3.new(7, 5, 0.3), CFrame.new(c + Vector3.new(0, 2.9, 0)), Color3.fromRGB(250, 246, 236), Enum.Material.SmoothPlastic, nil, m)
	part("BackdropFrame", Vector3.new(7.4, 5.4, 0.2), CFrame.new(c + Vector3.new(0, 2.9, -0.15)), GOLD, Enum.Material.Metal, nil, m)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	g.Parent = wall
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(1 / 4, 1 / 4)
	grid.CellPadding = UDim2.new()
	grid.Parent = g
	for i = 1, 16 do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		local row = math.floor((i - 1) / 4)
		local odd = (i + row) % 2 == 0
		t.Text = odd and "👑 VIP" or "HL '26"
		t.TextColor3 = odd and GOLD or MAROON
		t.Parent = g
	end
	part("Carpet", Vector3.new(3, 0.06, 5), CFrame.new(c + Vector3.new(0, 0.04, 2.8)), Color3.fromRGB(170, 20, 40), Enum.Material.Fabric, { CanCollide = false }, m)
	for _, x in ipairs({ -1.8, 1.8 }) do
		part("Stanchion", Vector3.new(0.2, 2.6, 0.2), CFrame.new(c + Vector3.new(x, 1.3, 5)), GOLD, Enum.Material.Metal, nil, m)
		part("StanchionTop", Vector3.new(0.4, 0.4, 0.4), CFrame.new(c + Vector3.new(x, 2.7, 5)), GOLD, Enum.Material.Metal, { Shape = Enum.PartType.Ball }, m)
	end
end

local function lights()
	local m = model("StringLights")
	local h = Y0 + 8.5
	local poles = {
		Vector3.new(-14.3, 0, -168.9), Vector3.new(14.3, 0, -168.9), Vector3.new(-14.3, 0, -182), Vector3.new(14.3, 0, -182),
		Vector3.new(-14.3, 0, -203.1), Vector3.new(14.3, 0, -203.1),
	}
	for _, p in ipairs(poles) do
		part("LightPole", Vector3.new(0.3, 8.6, 0.3), CFrame.new(p.X, Y0 + 4.3, p.Z), Color3.fromRGB(40, 40, 46), Enum.Material.Metal, nil, m)
	end
	local strands = { { 1, 4 }, { 2, 3 }, { 3, 6 }, { 4, 5 }, { 1, 2 }, { 5, 6 } }
	local n = 0
	for _, s in ipairs(strands) do
		local a, b = poles[s[1]] + Vector3.new(0, h, 0), poles[s[2]] + Vector3.new(0, h, 0)
		local len = (b - a).Magnitude
		local count = math.floor(len / 2)
		local prev
		for i = 0, count do
			local t = i / count
			local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 1.4, 0)
			if prev then
				local mid = (prev + p) / 2
				part("Wire", Vector3.new(0.05, 0.05, (p - prev).Magnitude), CFrame.lookAt(mid, p), Color3.fromRGB(30, 30, 30), Enum.Material.SmoothPlastic,
					{ CanCollide = false, CastShadow = false }, m)
			end
			if i > 0 and i < count then
				n += 1
				local bulb = part("Bulb", Vector3.new(0.35, 0.35, 0.35), CFrame.new(p - Vector3.new(0, 0.25, 0)), Color3.fromRGB(255, 214, 140), Enum.Material.Neon,
					{ Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false }, m)
				if n % 4 == 0 then
					local l = Instance.new("PointLight")
					l.Brightness = 0.7
					l.Range = 12
					l.Color = Color3.fromRGB(255, 205, 140)
					l.Parent = bulb
				end
			end
			prev = p
		end
	end
end

local function plants()
	local m = model("Plants")
	for _, p in ipairs({ { -12.8, -169.9, true }, { 13.6, -170.5, false }, { -13.6, -202.6, true }, { 13.4, -202.6, true },
		{ -13.6, -181, false }, { 13.6, -182, false }, { 7.6, -202.6, false }, { -9.5, -202.6, false } }) do
		plant(Vector3.new(p[1], Y0, p[2]), m, p[3])
	end
end

local function elevator()
	local m = model("VIPElevator")
	local cx, cz = EL.X, EL.Z
	local hw = EL_HALF
	local bottom = 0
	local glass = Color3.fromRGB(190, 225, 240)
	-- corner posts
	for _, dx in ipairs({ -hw, hw }) do
		for _, dz in ipairs({ -hw, hw }) do
			part("Post", Vector3.new(0.4, EL_TOP - bottom, 0.4), CFrame.new(cx + dx, (bottom + EL_TOP) / 2, cz + dz), GOLD, Enum.Material.Metal, nil, m)
		end
	end
	-- floor rings every 6 studs for the "lift shaft" look
	for y = bottom + 9, EL_TOP, 6 do
		part("Ring", Vector3.new(hw * 2 + 0.2, 0.25, 0.3), CFrame.new(cx, y, cz + hw), GOLD, Enum.Material.Metal, nil, m)
		part("Ring", Vector3.new(hw * 2 + 0.2, 0.25, 0.3), CFrame.new(cx, y, cz - hw), GOLD, Enum.Material.Metal, nil, m)
		part("Ring", Vector3.new(0.3, 0.25, hw * 2 + 0.2), CFrame.new(cx - hw, y, cz), GOLD, Enum.Material.Metal, nil, m)
		part("Ring", Vector3.new(0.3, 0.25, hw * 2 + 0.2), CFrame.new(cx + hw, y, cz), GOLD, Enum.Material.Metal, nil, m)
	end
	local function glassPanel(name, size, pos)
		part(name, size, CFrame.new(pos), glass, Enum.Material.Glass, { Transparency = 0.55 }, m)
	end
	local doorTop = 8   -- ground door height
	-- north side (+Z): door at the bottom, glass above
	glassPanel("Glass", Vector3.new(hw * 2, EL_TOP - doorTop, 0.15), Vector3.new(cx, (doorTop + EL_TOP) / 2, cz + hw))
	-- south and west sides: glass all the way
	glassPanel("Glass", Vector3.new(hw * 2, EL_TOP - bottom, 0.15), Vector3.new(cx, (bottom + EL_TOP) / 2, cz - hw))
	glassPanel("Glass", Vector3.new(0.15, EL_TOP - bottom, hw * 2), Vector3.new(cx - hw, (bottom + EL_TOP) / 2, cz))
	-- east side (+X): glass, with the rooftop door at the top (on the deck)
	glassPanel("Glass", Vector3.new(0.15, Y0 - bottom, hw * 2), Vector3.new(cx + hw, (bottom + Y0) / 2, cz))
	glassPanel("Glass", Vector3.new(0.15, EL_TOP - (Y0 + 7), hw * 2), Vector3.new(cx + hw, (Y0 + 7 + EL_TOP) / 2, cz))
	-- roof cap and the car waiting at the bottom
	part("Cap", Vector3.new(hw * 2 + 0.8, 0.6, hw * 2 + 0.8), CFrame.new(cx, EL_TOP + 0.3, cz), MAROON, Enum.Material.SmoothPlastic, nil, m)
	part("CapTrim", Vector3.new(hw * 2 + 0.9, 0.2, hw * 2 + 0.9), CFrame.new(cx, EL_TOP + 0.05, cz), GOLD, Enum.Material.Metal, nil, m)
	part("CarFloor", Vector3.new(hw * 2 - 0.2, 0.3, hw * 2 - 0.2), CFrame.new(cx, bottom + 0.15, cz), Color3.fromRGB(40, 30, 36), Enum.Material.Marble, nil, m)
	part("CarRoof", Vector3.new(hw * 2 - 0.2, 0.3, hw * 2 - 0.2), CFrame.new(cx, bottom + doorTop, cz), GOLD, Enum.Material.Metal, nil, m)
	local lamp = part("CarLight", Vector3.new(1.2, 0.1, 1.2), CFrame.new(cx, bottom + doorTop - 0.2, cz), Color3.fromRGB(255, 240, 210), Enum.Material.Neon, nil, m)
	local pl = Instance.new("PointLight")
	pl.Brightness = 1
	pl.Range = 10
	pl.Parent = lamp
	-- sign over the ground door
	local sign = part("GroundSign", Vector3.new(hw * 2 + 0.6, 1.3, 0.2), CFrame.new(cx, bottom + doorTop + 0.9, cz + hw + 0.2), MAROON, Enum.Material.SmoothPlastic, nil, m)
	label(sign, Enum.NormalId.Back, "👑 VIP LOUNGE", GOLD, nil, Enum.Font.GothamBlack, 40)
	-- red carpet to the door
	part("Carpet", Vector3.new(3, 0.08, 5), CFrame.new(cx, 0.06, cz + hw + 2.6), Color3.fromRGB(170, 20, 40), Enum.Material.Fabric, { CanCollide = false }, m)
	-- buttons (worked by PassServer)
	local up = part("ElevatorUp", Vector3.new(0.5, 0.8, 0.2), CFrame.new(cx + hw - 0.5, bottom + 4, cz + hw + 0.12), GOLD, Enum.Material.Neon, { CanCollide = false }, m)
	local pu = Instance.new("ProximityPrompt")
	pu.Name = "Prompt"
	pu.ActionText = "Ride Up"
	pu.ObjectText = "VIP Rooftop Lounge"
	pu.HoldDuration = 0.3
	pu.MaxActivationDistance = 9
	pu.RequiresLineOfSight = false
	pu.Parent = up
	local down = part("ElevatorDown", Vector3.new(0.2, 0.8, 0.5), CFrame.new(cx + hw + 0.12, Y0 + 4, cz - hw + 0.5), GOLD, Enum.Material.Neon, { CanCollide = false }, m)
	local pd = Instance.new("ProximityPrompt")
	pd.Name = "Prompt"
	pd.ActionText = "Go Down"
	pd.ObjectText = "VIP Elevator"
	pd.HoldDuration = 0.3
	pd.MaxActivationDistance = 9
	pd.RequiresLineOfSight = false
	pd.Parent = down
	-- where riders arrive
	part("ArriveTop", Vector3.new(2, 0.2, 2), CFrame.new(cx + hw + 3, Y0 + 0.1, cz) * CFrame.Angles(0, -math.pi / 2, 0), WHITE, Enum.Material.SmoothPlastic,
		{ Transparency = 1, CanCollide = false, CanQuery = false }, m)
	part("ArriveGround", Vector3.new(2, 0.2, 2), CFrame.new(cx, 0.1, cz + hw + 4), WHITE, Enum.Material.SmoothPlastic,
		{ Transparency = 1, CanCollide = false, CanQuery = false }, m)
	-- a rooftop "doorway" frame on the deck side
	part("DoorHeader", Vector3.new(0.3, 0.5, hw * 2 + 0.4), CFrame.new(cx + hw + 0.1, Y0 + 7.2, cz), GOLD, Enum.Material.Metal, nil, m)
end

function M.run()
	M.undo()
	folder = Instance.new("Folder")
	folder.Name = "VIPLounge"
	deck()
	railings()
	frontLounge()
	bar()
	backLounge()
	cabanas()
	photoWall()
	plants()
	lights()
	elevator()
	folder.Parent = workspace.School
	local n = 0
	for _, d in ipairs(folder:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return "VIP Lounge built: " .. n .. " parts"
end

function M.undo()
	local old = workspace.School:FindFirstChild("VIPLounge")
	if old then old:Destroy() end
end

return M
