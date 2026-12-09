--[[
  Neighborhood  (ModuleScript in ServerStorage.MapTools)
  Keeps players inside the school and builds a local community around it
  (place v52, asked for on 9 Dec 2026).

  1. CampusBounds: tall invisible walls on all four fence lines, the front
     gate included, so nobody can walk out the gate or jump over the fence
     (even from a roof). ServerScriptService.CampusBoundsServer is a safety
     net that sends anyone who still ends up outside back to the lobby.
  2. Neighborhood: scenery outside the fence to look at only. Houses with
     tin roofs, small stores (sari-sari, carinderia, bakery...), a chapel,
     a barangay hall, a basketball court, roads, electric posts with wires,
     trees, parked jeepneys and tricycles, and green hills far away.
     Nothing out there can be touched or walked on, and everything is
     simple blocks to keep the game fast.

  Run once from the command bar:
      require(game.ServerStorage.MapTools.Neighborhood).run()
  Undo:
      require(game.ServerStorage.MapTools.Neighborhood).undo()
]]

local M = {}

local FOLDER = "Neighborhood"
local BOUNDS = "CampusBounds"

-- the school fence (from MapTools.PerimeterWall)
local FENCE_X = 166                  -- west fence at -166, east fence at +166
local FENCE_BACK, FENCE_FRONT = -218, 141
local WALL_H = 300                   -- invisible walls are this tall
local WALL_T = 2

-- roads (the front road already exists in School.Street: z 154..176, x -200..200)
local ROAD_Y, ROAD_T = 0.15, 0.3
local SIDE_ROAD_X = 184              -- side roads at x -184 and +184
local BACK_ROAD_Z = -236
local ROAD_W = 16
local FAR = 420                      -- how far the neighborhood goes

local WALLS = {
	Color3.fromRGB(238, 228, 204), Color3.fromRGB(242, 204, 172), Color3.fromRGB(192, 226, 202),
	Color3.fromRGB(190, 214, 236), Color3.fromRGB(246, 226, 150), Color3.fromRGB(240, 192, 200),
	Color3.fromRGB(242, 242, 236), Color3.fromRGB(214, 202, 236), Color3.fromRGB(250, 214, 140),
}
local ROOFS = {
	Color3.fromRGB(168, 62, 46), Color3.fromRGB(52, 92, 150), Color3.fromRGB(52, 112, 82),
	Color3.fromRGB(132, 136, 142), Color3.fromRGB(42, 122, 126), Color3.fromRGB(122, 42, 46),
	Color3.fromRGB(190, 110, 50),
}
local LEAVES = { Color3.fromRGB(62, 128, 52), Color3.fromRGB(78, 146, 60), Color3.fromRGB(50, 110, 48) }
local GLASS = Color3.fromRGB(46, 62, 82)
local TRIM = Color3.fromRGB(150, 146, 138)
local WOOD = Color3.fromRGB(110, 74, 46)
local GATE = Color3.fromRGB(40, 96, 70)
local CONCRETE = Color3.fromRGB(176, 172, 164)
local ASPHALT = Color3.fromRGB(58, 58, 62)

-- stores in the front row, by x
local FRONT_SPECIAL = {
	[-330] = { Kind = "Store", Sign = "VULCANIZING", SignColor = Color3.fromRGB(40, 40, 44) },
	[-240] = { Kind = "Store", Sign = "BARBERSHOP", SignColor = Color3.fromRGB(30, 80, 160) },
	[-120] = { Kind = "Hall" },
	[-30] = { Kind = "Store", Sign = "SARI-SARI STORE", SignColor = Color3.fromRGB(200, 40, 40) },
	[0] = { Kind = "Store", Sign = "CARINDERIA", SignColor = Color3.fromRGB(230, 120, 20) },
	[30] = { Kind = "Store", Sign = "BAKERY - PANDESAL", SignColor = Color3.fromRGB(150, 90, 40) },
	[120] = { Kind = "Chapel" },
	[210] = { Kind = "Store", Sign = "WATER REFILLING", SignColor = Color3.fromRGB(30, 130, 190) },
	[300] = { Kind = "Store", Sign = "SARI-SARI STORE", SignColor = Color3.fromRGB(40, 140, 60) },
}
local SIDE_SIGNS = { "SARI-SARI STORE", "LOADING STATION", "PRINTING - XEROX", "TAILORING", "SARI-SARI STORE", "ICE FOR SALE" }

local rng

----------------------------------------------------------------- helpers
local function P(parent, name, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if math.max(size.X, size.Y, size.Z) < 4 then p.CastShadow = false end
	p.Parent = parent
	return p
end

local function cylinder(parent, name, length, dia, cf, color, material)
	local p = P(parent, name, Vector3.new(length, dia, dia), cf, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function vertical(pos)
	return CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local function sign(parent, text, size, cf, bg, fg)
	local p = P(parent, "Sign", size, cf, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = fg or Color3.new(1, 1, 1)
	t.Parent = g
	g.Parent = p
	return p
end

local function wire(parent, a, b)
	local len = (b - a).Magnitude
	P(parent, "Wire", Vector3.new(0.12, 0.12, len), CFrame.lookAt((a + b) / 2, b), Color3.fromRGB(25, 25, 25))
end

----------------------------------------------------------------- buildings
-- cf: ground point in the middle of the front wall, looking at the street.
-- The house goes back from there (local +Z).
local function gableRoof(m, cf, w, d, h, color, pitch)
	local a = math.rad(pitch or 22)
	local hd = d / 2
	local rise = hd * math.tan(a)
	local over = 1.5
	local L = (hd + over) / math.cos(a)
	local zm = (hd - over) / 2
	local ym = h + zm * math.tan(a) + 0.25
	P(m, "Roof", Vector3.new(w + 2 * over, 0.4, L), cf * CFrame.new(0, ym, zm) * CFrame.Angles(-a, 0, 0), color, Enum.Material.Metal)
	P(m, "Roof", Vector3.new(w + 2 * over, 0.4, L), cf * CFrame.new(0, ym, d - zm) * CFrame.Angles(a, 0, 0), color, Enum.Material.Metal)
	-- the triangle walls under the roof, on both sides
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * (w / 2 - 0.2)
		P(m, "Gable", Vector3.new(0.4, rise, hd), cf * CFrame.new(x, h + rise / 2, hd / 2), m:GetAttribute("Wall"), Enum.Material.Plaster, "WedgePart")
		P(m, "Gable", Vector3.new(0.4, rise, hd), cf * CFrame.new(x, h + rise / 2, hd + hd / 2) * CFrame.Angles(0, math.pi, 0), m:GetAttribute("Wall"), Enum.Material.Plaster, "WedgePart")
	end
end

local function window(m, cf, x, y, wide)
	local ww = wide or 5
	P(m, "Window", Vector3.new(ww, 4, 0.3), cf * CFrame.new(x, y, -0.1), GLASS, Enum.Material.Glass)
	P(m, "Sill", Vector3.new(ww + 0.6, 0.4, 0.8), cf * CFrame.new(x, y - 2.2, -0.3), Color3.fromRGB(235, 235, 230))
end

local function frontWall(m, cf, w, gateX)
	local half = (w + 4) / 2
	local gap = 2.6
	local left = (gateX - gap) - (-half)
	local right = half - (gateX + gap)
	local wall = Color3.fromRGB(226, 222, 214)
	if left > 0.5 then P(m, "FrontWall", Vector3.new(left, 3.5, 0.6), cf * CFrame.new(-half + left / 2, 1.75, -3), wall, Enum.Material.Concrete) end
	if right > 0.5 then P(m, "FrontWall", Vector3.new(right, 3.5, 0.6), cf * CFrame.new(half - right / 2, 1.75, -3), wall, Enum.Material.Concrete) end
	P(m, "Gate", Vector3.new(gap * 2, 4.2, 0.3), cf * CFrame.new(gateX, 2.1, -3), GATE, Enum.Material.DiamondPlate)
end

local function house(parent, cf, opts)
	local m = Instance.new("Model")
	m.Name = opts.Name or "House"
	local w, d = opts.W, opts.D
	local stories = opts.Stories or 1
	local wall = opts.Wall or pick(WALLS)
	m:SetAttribute("Wall", wall)
	local h = stories * 10
	P(m, "Body", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, d / 2), wall, Enum.Material.Plaster)
	P(m, "Trim", Vector3.new(w + 0.3, 1.2, d + 0.3), cf * CFrame.new(0, 0.6, d / 2), TRIM, Enum.Material.Concrete)
	if stories > 1 then
		P(m, "Band", Vector3.new(w + 0.6, 0.6, d + 0.6), cf * CFrame.new(0, 10, d / 2), Color3.fromRGB(235, 235, 228), Enum.Material.Concrete)
	end
	gableRoof(m, cf, w, d, h, opts.Roof or pick(ROOFS), opts.Pitch)

	local doorX = w * 0.25 * (rng:NextNumber() < 0.5 and -1 or 1)
	if opts.Sign then
		-- a store: big counter window with an awning and a sign
		P(m, "Counter", Vector3.new(w * 0.5, 3.6, 0.3), cf * CFrame.new(-doorX * 0.6, 4.8, -0.1), Color3.fromRGB(30, 30, 34))
		P(m, "Grille", Vector3.new(w * 0.5 + 0.4, 0.5, 1.2), cf * CFrame.new(-doorX * 0.6, 2.9, -0.5), WOOD, Enum.Material.Wood)
		P(m, "Awning", Vector3.new(w + 1, 0.3, 4), cf * CFrame.new(0, 7.6, -1.8) * CFrame.Angles(math.rad(-15), 0, 0), opts.SignColor, Enum.Material.Fabric)
		sign(m, opts.Sign, Vector3.new(w * 0.8, 2.2, 0.3), cf * CFrame.new(0, 9.1, -0.3), opts.SignColor, Color3.new(1, 1, 1))
	else
		window(m, cf, -doorX, 5.5)
		P(m, "Awning", Vector3.new(6.4, 0.3, 2.2), cf * CFrame.new(-doorX, 8.2, -1) * CFrame.Angles(math.rad(-18), 0, 0), opts.Roof or ROOFS[1], Enum.Material.Metal)
	end
	P(m, "Door", Vector3.new(3.6, 7, 0.3), cf * CFrame.new(doorX, 3.5, -0.1), WOOD, Enum.Material.Wood)
	for s = 2, stories do
		local y = (s - 1) * 10 + 5.5
		window(m, cf, -w * 0.25, y)
		window(m, cf, w * 0.25, y)
	end
	if opts.FrontWall then frontWall(m, cf, w, doorX) end
	m.Parent = parent
	return m
end

-- far houses: just a box and a roof
local function boxHouse(parent, cf, w, d, h)
	local m = Instance.new("Model")
	m.Name = "FarHouse"
	P(m, "Body", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, d / 2), pick(WALLS), Enum.Material.Plaster)
	P(m, "Roof", Vector3.new(w + 2, 0.5, d + 2), cf * CFrame.new(0, h + 1.2, d / 2) * CFrame.Angles(math.rad(-8), 0, 0), pick(ROOFS), Enum.Material.Metal)
	m.Parent = parent
end

local function chapel(parent, cf)
	local m = Instance.new("Model")
	m.Name = "Chapel"
	local wall = Color3.fromRGB(246, 244, 236)
	m:SetAttribute("Wall", wall)
	local w, d, h = 20, 24, 13
	P(m, "Body", Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, d / 2), wall, Enum.Material.Plaster)
	gableRoof(m, cf, w, d, h, Color3.fromRGB(150, 40, 40), 35)
	P(m, "Tower", Vector3.new(6, 26, 6), cf * CFrame.new(0, 13, -2), wall, Enum.Material.Plaster)
	P(m, "TowerRoof", Vector3.new(7, 1, 7), cf * CFrame.new(0, 26.5, -2), Color3.fromRGB(150, 40, 40), Enum.Material.Metal)
	P(m, "Cross", Vector3.new(0.6, 6, 0.6), cf * CFrame.new(0, 30, -2), Color3.fromRGB(240, 220, 120), Enum.Material.Metal)
	P(m, "Cross", Vector3.new(3.4, 0.6, 0.6), cf * CFrame.new(0, 31, -2), Color3.fromRGB(240, 220, 120), Enum.Material.Metal)
	P(m, "Bell", Vector3.new(2.4, 3.6, 0.4), cf * CFrame.new(0, 20, -5.1), Color3.fromRGB(40, 40, 44))
	P(m, "Door", Vector3.new(4, 8, 0.4), cf * CFrame.new(0, 4, -5.1), WOOD, Enum.Material.Wood)
	for _, x in ipairs({ -7, 7 }) do
		P(m, "Window", Vector3.new(2.4, 6, 0.3), cf * CFrame.new(x, 6, -0.1), Color3.fromRGB(70, 110, 170), Enum.Material.Glass)
	end
	sign(m, "BARANGAY CHAPEL", Vector3.new(12, 1.6, 0.3), cf * CFrame.new(0, 11.2, -0.2), Color3.fromRGB(120, 30, 30))
	m.Parent = parent
end

local function hall(parent, cf)
	local m = house(parent, cf, {
		Name = "BarangayHall", W = 26, D = 20, Stories = 2,
		Wall = Color3.fromRGB(246, 236, 200), Roof = Color3.fromRGB(52, 92, 150), FrontWall = false,
	})
	sign(m, "BARANGAY HALL", Vector3.new(16, 2.4, 0.3), cf * CFrame.new(0, 12, -0.4), Color3.fromRGB(30, 60, 140))
	cylinder(m, "FlagPole", 22, 0.4, vertical((cf * CFrame.new(-16, 11, -6)).Position), Color3.fromRGB(220, 220, 220), Enum.Material.Metal)
	P(m, "Flag", Vector3.new(0.1, 3, 5), cf * CFrame.new(-16, 20, -8.6), Color3.fromRGB(30, 60, 160))
end

local function court(parent, cf)
	local m = Instance.new("Model")
	m.Name = "BasketballCourt"
	P(m, "Slab", Vector3.new(26, 0.3, 22), cf * CFrame.new(0, 0.15, 11), Color3.fromRGB(150, 150, 150), Enum.Material.Concrete)
	P(m, "Line", Vector3.new(14, 0.05, 0.4), cf * CFrame.new(0, 0.32, 6), Color3.new(1, 1, 1))
	cylinder(m, "Pole", 12, 0.6, vertical((cf * CFrame.new(0, 6, 20)).Position), Color3.fromRGB(40, 60, 120), Enum.Material.Metal)
	P(m, "Board", Vector3.new(6, 4, 0.3), cf * CFrame.new(0, 11, 19), Color3.new(1, 1, 1))
	P(m, "Rim", Vector3.new(2, 0.2, 2), cf * CFrame.new(0, 9.6, 17.8), Color3.fromRGB(230, 90, 30), Enum.Material.Metal)
	m.Parent = parent
end

local function tree(parent, pos)
	local m = Instance.new("Model")
	m.Name = "Tree"
	local h = rng:NextNumber(8, 13)
	cylinder(m, "Trunk", h, 1.4, vertical(pos + Vector3.new(0, h / 2, 0)), Color3.fromRGB(100, 72, 48), Enum.Material.Wood)
	local leaf = pick(LEAVES)
	local s = rng:NextNumber(9, 13)
	P(m, "Leaves", Vector3.new(s, s * 0.8, s), CFrame.new(pos + Vector3.new(0, h + s * 0.2, 0)), leaf, Enum.Material.LeafyGrass, "Part").Shape = Enum.PartType.Ball
	P(m, "Leaves", Vector3.new(s * 0.7, s * 0.6, s * 0.7), CFrame.new(pos + Vector3.new(s * 0.3, h + s * 0.55, -s * 0.2)), leaf, Enum.Material.LeafyGrass).Shape = Enum.PartType.Ball
	m.Parent = parent
end

local function palm(parent, pos)
	local m = Instance.new("Model")
	m.Name = "Palm"
	local h = rng:NextNumber(16, 22)
	local lean = CFrame.Angles(math.rad(rng:NextNumber(-6, 6)), 0, math.rad(rng:NextNumber(-6, 6)))
	local base = CFrame.new(pos) * lean
	P(m, "Trunk", Vector3.new(1.1, h, 1.1), base * CFrame.new(0, h / 2, 0), Color3.fromRGB(120, 100, 76), Enum.Material.Wood)
	local top = base * CFrame.new(0, h, 0)
	for i = 1, 6 do
		local yaw = i * math.pi / 3 + rng:NextNumber(-0.2, 0.2)
		P(m, "Frond", Vector3.new(1.8, 0.3, 8), top * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, 0, -3.6), Color3.fromRGB(70, 130, 50), Enum.Material.LeafyGrass)
	end
	m.Parent = parent
end

-- a row of posts from a to b with wires between them
local function postLine(parent, a, b, gap)
	local dir = (b - a)
	local n = math.floor(dir.Magnitude / gap)
	local prev
	local yaw = math.atan2(dir.X, dir.Z)
	for i = 0, n do
		local p = a + dir.Unit * (i * gap)
		local m = Instance.new("Model")
		m.Name = "ElectricPost"
		cylinder(m, "Pole", 22, 0.9, vertical(p + Vector3.new(0, 11, 0)), Color3.fromRGB(150, 148, 142), Enum.Material.Concrete)
		local arm = CFrame.new(p + Vector3.new(0, 20.5, 0)) * CFrame.Angles(0, yaw + math.pi / 2, 0)
		P(m, "Arm", Vector3.new(0.4, 0.4, 6), arm, Color3.fromRGB(90, 70, 50), Enum.Material.Wood)
		if i % 3 == 1 then
			cylinder(m, "Transformer", 3, 1.8, vertical(p + Vector3.new(0, 16, 0)), Color3.fromRGB(120, 124, 128), Enum.Material.Metal)
		end
		m.Parent = parent
		local tops = { (arm * CFrame.new(0, 0.3, -2.6)).Position, (arm * CFrame.new(0, 0.3, 2.6)).Position }
		if prev then
			wire(parent, prev[1], tops[1])
			wire(parent, prev[2], tops[2])
		end
		prev = tops
	end
end

local function jeepney(parent, cf, color)
	local m = Instance.new("Model")
	m.Name = "Jeepney"
	P(m, "Body", Vector3.new(6, 4.4, 16), cf * CFrame.new(0, 3.6, 0), color, Enum.Material.Metal)
	P(m, "Windows", Vector3.new(6.1, 1.6, 13), cf * CFrame.new(0, 5.2, 1), Color3.fromRGB(30, 30, 34))
	P(m, "Roof", Vector3.new(6.4, 0.5, 16.6), cf * CFrame.new(0, 6.1, 0), Color3.fromRGB(235, 235, 235), Enum.Material.Metal)
	P(m, "Hood", Vector3.new(5.4, 2.6, 4), cf * CFrame.new(0, 2.7, -9.8), color, Enum.Material.Metal)
	P(m, "Grille", Vector3.new(4.6, 2, 0.3), cf * CFrame.new(0, 2.8, -11.9), Color3.fromRGB(200, 200, 205), Enum.Material.Metal)
	P(m, "Stripe", Vector3.new(6.2, 0.6, 16.1), cf * CFrame.new(0, 3, 0), Color3.fromRGB(240, 200, 40))
	P(m, "Windshield", Vector3.new(5.4, 2, 0.3), cf * CFrame.new(0, 5, -7.9), GLASS, Enum.Material.Glass)
	for _, z in ipairs({ -8.6, 5.5 }) do
		for _, x in ipairs({ -2.8, 2.8 }) do
			cylinder(m, "Wheel", 1, 2.6, cf * CFrame.new(x, 1.3, z), Color3.fromRGB(25, 25, 25))
		end
	end
	m.Parent = parent
end

local function tricycle(parent, cf, color)
	local m = Instance.new("Model")
	m.Name = "Tricycle"
	P(m, "Sidecar", Vector3.new(3.6, 3.4, 4.6), cf * CFrame.new(-1.6, 2.6, 0), color, Enum.Material.Metal)
	P(m, "Top", Vector3.new(3.9, 0.3, 5), cf * CFrame.new(-1.6, 5, 0), Color3.fromRGB(30, 30, 34))
	P(m, "Bike", Vector3.new(0.8, 2, 5), cf * CFrame.new(1, 2, 0), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	P(m, "Seat", Vector3.new(1, 0.5, 2), cf * CFrame.new(1, 3.2, 0.6), Color3.fromRGB(20, 20, 20))
	for _, z in ipairs({ -2.2, 2.2 }) do
		cylinder(m, "Wheel", 0.5, 1.8, cf * CFrame.new(1, 0.9, z), Color3.fromRGB(25, 25, 25))
	end
	cylinder(m, "Wheel", 0.5, 1.8, cf * CFrame.new(-3.2, 0.9, 1), Color3.fromRGB(25, 25, 25))
	m.Parent = parent
end

----------------------------------------------------------------- parts of the map
local function buildBounds()
	local f = Instance.new("Folder")
	f.Name = BOUNDS
	local function wall(size, pos)
		local p = Instance.new("Part")
		p.Name = "InvisibleWall"
		p.Anchored = true
		p.CanCollide = true
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = size
		p.Position = pos
		p.Parent = f
	end
	local y = WALL_H / 2 - 2
	local zMid = (FENCE_BACK + FENCE_FRONT) / 2
	local zLen = FENCE_FRONT - FENCE_BACK + 6
	local xLen = FENCE_X * 2 + 6
	-- just outside the fence posts, so players can still walk up to the fence
	wall(Vector3.new(WALL_T, WALL_H, zLen), Vector3.new(-(FENCE_X + 1.7), y, zMid))
	wall(Vector3.new(WALL_T, WALL_H, zLen), Vector3.new(FENCE_X + 1.7, y, zMid))
	wall(Vector3.new(xLen, WALL_H, WALL_T), Vector3.new(0, y, FENCE_BACK - 1.7))
	wall(Vector3.new(xLen, WALL_H, WALL_T), Vector3.new(0, y, FENCE_FRONT + 1.7)) -- also closes the front gate
	f.Parent = workspace.School
end

local function buildRoads(root)
	local f = Instance.new("Folder")
	f.Name = "Roads"
	local function road(cx, cz, sx, sz)
		P(f, "Road", Vector3.new(sx, ROAD_T, sz), CFrame.new(cx, ROAD_Y, cz), ASPHALT, Enum.Material.Asphalt)
		local along = sx > sz
		P(f, "RoadLine", along and Vector3.new(sx, 0.05, 0.4) or Vector3.new(0.4, 0.05, sz), CFrame.new(cx, ROAD_Y + 0.17, cz), Color3.fromRGB(240, 200, 60))
	end
	-- the front road goes on past the school both ways
	local len = FAR - 200
	road(-(200 + len / 2), 165, len, 22)
	road(200 + len / 2, 165, len, 22)
	P(f, "Sidewalk", Vector3.new(len, 0.5, 12), CFrame.new(-(200 + len / 2), 0.25, 147), CONCRETE, Enum.Material.Pavement)
	P(f, "Sidewalk", Vector3.new(len, 0.5, 12), CFrame.new(200 + len / 2, 0.25, 147), CONCRETE, Enum.Material.Pavement)
	-- sidewalk on the far side of the front road
	P(f, "Sidewalk", Vector3.new(FAR * 2, 0.5, 6), CFrame.new(0, 0.25, 179), CONCRETE, Enum.Material.Pavement)
	-- side roads along the west and east fences, and a back road
	local sideLen = 154 + FAR
	for _, sx in ipairs({ -1, 1 }) do
		road(sx * SIDE_ROAD_X, 154 - sideLen / 2, ROAD_W, sideLen)
		P(f, "Sidewalk", Vector3.new(5, 0.5, sideLen - 12), CFrame.new(sx * (SIDE_ROAD_X - ROAD_W / 2 - 2.5), 0.25, 148 - sideLen / 2), CONCRETE, Enum.Material.Pavement)
	end
	road(0, BACK_ROAD_Z, (SIDE_ROAD_X - ROAD_W / 2) * 2, ROAD_W)
	P(f, "Sidewalk", Vector3.new((SIDE_ROAD_X - ROAD_W / 2) * 2, 0.5, 5), CFrame.new(0, 0.25, BACK_ROAD_Z + ROAD_W / 2 + 2.5), CONCRETE, Enum.Material.Pavement)
	-- concrete alleys between the rows of houses
	P(f, "Alley", Vector3.new(FAR * 2, 0.2, 6), CFrame.new(0, 0.1, 216), CONCRETE, Enum.Material.Concrete)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, "Alley", Vector3.new(6, 0.2, 560), CFrame.new(sx * 229, 0.1, -135), CONCRETE, Enum.Material.Concrete)
	end
	P(f, "Alley", Vector3.new(330, 0.2, 6), CFrame.new(0, 0.1, -278), CONCRETE, Enum.Material.Concrete)
	f.Parent = root
end

local function lotSize()
	return rng:NextInteger(18, 24), rng:NextInteger(16, 22), (rng:NextNumber() < 0.45) and 2 or 1
end

-- one row of houses. at(i) gives the front-middle point, face is the direction to the street
local function row(root, name, list, at, face, detailed, signs)
	local f = Instance.new("Folder")
	f.Name = name
	for i, v in ipairs(list) do
		local p = at(v)
		local cf = CFrame.lookAt(p, p + face)
		local w, d, st = lotSize()
		if detailed == "far" then
			boxHouse(f, cf, w, d, rng:NextInteger(9, 18))
		else
			local spec = signs and signs[v]
			if spec and spec.Kind == "Chapel" then
				chapel(f, cf)
			elseif spec and spec.Kind == "Hall" then
				hall(f, cf)
			elseif spec and spec.Kind == "Court" then
				court(f, cf)
			elseif spec then
				house(f, cf, { Name = "Store", W = 22, D = 18, Stories = 1, Sign = spec.Sign, SignColor = spec.SignColor, FrontWall = false })
			elseif detailed == "front" and i % 6 == 3 then
				house(f, cf, { Name = "Store", W = w, D = d, Stories = st, Sign = SIDE_SIGNS[(i // 6) % #SIDE_SIGNS + 1], SignColor = pick(ROOFS), FrontWall = false })
			else
				house(f, cf, { W = w, D = d, Stories = st, FrontWall = detailed == "front" })
			end
		end
		-- a tree in some yards
		if detailed ~= "far" and rng:NextNumber() < 0.35 then
			local side = (rng:NextNumber() < 0.5) and -1 or 1
			local yard = cf * CFrame.new(side * 14, 0, 4)
			if rng:NextNumber() < 0.5 then palm(f, yard.Position) else tree(f, yard.Position) end
		end
	end
	f.Parent = root
	task.wait()
end

local function range(a, b, step, skip)
	local t = {}
	for v = a, b, step do
		if not (skip and skip(v)) then table.insert(t, v) end
	end
	return t
end

local function buildHouses(root)
	local xs = range(-390, 390, 30)
	-- front, across the road from the gate
	row(root, "FrontRow1", xs, function(x) return Vector3.new(x, 0, 186) end, Vector3.new(0, 0, -1), "front", FRONT_SPECIAL)
	row(root, "FrontRow2", xs, function(x) return Vector3.new(x + 15, 0, 222) end, Vector3.new(0, 0, -1), "back")
	row(root, "FrontRow3", xs, function(x) return Vector3.new(x, 0, 252) end, Vector3.new(0, 0, -1), "far")
	-- west and east sides
	local zs = range(-390, 130, 30)
	for _, sx in ipairs({ -1, 1 }) do
		local n = sx < 0 and "West" or "East"
		row(root, n .. "Row1", zs, function(z) return Vector3.new(sx * 196, 0, z) end, Vector3.new(-sx, 0, 0), "front")
		row(root, n .. "Row2", zs, function(z) return Vector3.new(sx * 236, 0, z + 15) end, Vector3.new(-sx, 0, 0), "back")
		row(root, n .. "Row3", zs, function(z) return Vector3.new(sx * 266, 0, z) end, Vector3.new(-sx, 0, 0), "far")
	end
	-- behind the school, between the side roads
	local bx = range(-150, 150, 30)
	row(root, "BackRow1", bx, function(x) return Vector3.new(x, 0, -248) end, Vector3.new(0, 0, 1), "front", { [0] = { Kind = "Court" } })
	row(root, "BackRow2", bx, function(x) return Vector3.new(x + 15, 0, -284) end, Vector3.new(0, 0, 1), "back")
	row(root, "BackRow3", bx, function(x) return Vector3.new(x, 0, -314) end, Vector3.new(0, 0, 1), "far")
end

local function buildStreetLife(root)
	local f = Instance.new("Folder")
	f.Name = "StreetLife"
	-- electric posts along the far side of the front road and the side roads
	postLine(f, Vector3.new(-FAR, 0, 180), Vector3.new(FAR, 0, 180), 40)
	for _, sx in ipairs({ -1, 1 }) do
		postLine(f, Vector3.new(sx * (SIDE_ROAD_X - ROAD_W / 2 - 3), 0, 140), Vector3.new(sx * (SIDE_ROAD_X - ROAD_W / 2 - 3), 0, -400), 40)
	end
	postLine(f, Vector3.new(-160, 0, BACK_ROAD_Z + ROAD_W / 2 + 2.5), Vector3.new(160, 0, BACK_ROAD_Z + ROAD_W / 2 + 2.5), 40)
	-- parked jeepneys and tricycles
	jeepney(f, CFrame.new(70, ROAD_Y, 171) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(200, 40, 40))
	jeepney(f, CFrame.new(-270, ROAD_Y, 171) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(40, 110, 190))
	jeepney(f, CFrame.new(-SIDE_ROAD_X - 4, ROAD_Y, -60), Color3.fromRGB(30, 140, 80))
	tricycle(f, CFrame.new(-28, ROAD_Y, 174) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(40, 90, 180))
	tricycle(f, CFrame.new(-18, ROAD_Y, 174) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(220, 60, 50))
	tricycle(f, CFrame.new(SIDE_ROAD_X + 4, ROAD_Y, 40) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(240, 180, 30))
	-- trees on the grass between the fence and the side and back roads
	for z = -200, 120, 40 do
		palm(f, Vector3.new(-(FENCE_X + 5), 0, z + rng:NextNumber(-6, 6)))
		palm(f, Vector3.new(FENCE_X + 5, 0, z + rng:NextNumber(-6, 6)))
	end
	for x = -140, 140, 40 do
		tree(f, Vector3.new(x + rng:NextNumber(-6, 6), 0, FENCE_BACK - 6))
	end
	f.Parent = root
	task.wait()
end

local function buildHills(root)
	local m = Instance.new("Model")
	m.Name = "Hills"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local spots = {
		{ -650, 620, 420 }, { -150, 760, 520 }, { 380, 700, 460 }, { 760, 380, 400 },
		{ 820, -220, 520 }, { 560, -720, 480 }, { -40, -820, 560 }, { -600, -640, 460 },
		{ -820, -60, 520 }, { -780, 360, 380 },
	}
	for i, s in ipairs(spots) do
		local size = s[3]
		local p = P(m, "Hill", Vector3.new(size, size, size), CFrame.new(s[1], -size * 0.32, s[2]), (i % 2 == 0) and Color3.fromRGB(70, 120, 66) or Color3.fromRGB(84, 134, 72), Enum.Material.Grass)
		p.Shape = Enum.PartType.Ball
		p.CastShadow = false
	end
	m.Parent = root
end

function M.run()
	M.undo()
	rng = Random.new(52)
	buildBounds()
	local root = Instance.new("Folder")
	root.Name = FOLDER
	root.Parent = workspace
	buildRoads(root)
	task.wait()
	buildHouses(root)
	buildStreetLife(root)
	buildHills(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then n += 1 end
	end
	return "Neighborhood built (" .. n .. " parts) and the school is closed in"
end

function M.undo()
	local a = workspace:FindFirstChild(FOLDER)
	if a then a:Destroy() end
	local b = workspace:FindFirstChild("School") and workspace.School:FindFirstChild(BOUNDS)
	if b then b:Destroy() end
	return "Neighborhood removed"
end

return M
