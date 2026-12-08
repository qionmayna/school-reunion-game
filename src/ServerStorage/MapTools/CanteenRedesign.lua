--[[
  CanteenRedesign  (ModuleScript in ServerStorage > MapTools)
  Turns the canteen into a modern, movie-style school cafeteria:
   - checkered tile floor, two-tone painted walls with a color stripe
   - stainless-steel serving line: maroon front panel, tray rail,
     sneeze guard with steel posts, heat lamps, hotel pans with food,
     tray stack + cutlery bin at the start, cash register at the end
   - 2 hanging digital menu boards above the line (prices + foods)
   - glass-door drinks fridge with shelves, bottles, cans and a light inside
   - warm pendant lamps over every table, lights in the ceiling lamps
   - posters on the walls, a wall clock, trash + recycling bins
   - takes the red cups and white trays off the tables
  Seats, NPCs, quests and the quest board (CanteenNPCServer) are not touched.

  Run in the Command Bar:
    require(game.ServerStorage.MapTools.CanteenRedesign).run()
  Undo (puts the old kitchen, fridges, cups and trays back):
    require(game.ServerStorage.MapTools.CanteenRedesign).undo()
]]

local M = {}

-- canteen box: x -70..-10, z -40..40, floor top y 0.5, ceiling y 14.45
local FLOOR_Y = 0.5
local CEIL_Y = 14.45

local STEEL = Color3.fromRGB(196, 200, 206)
local STEEL_DARK = Color3.fromRGB(120, 125, 132)
local MAROON = Color3.fromRGB(128, 28, 40)
local GOLD = Color3.fromRGB(245, 190, 60)
local CREAM = Color3.fromRGB(246, 240, 228)
local TEAL = Color3.fromRGB(40, 120, 125)
local BLACK = Color3.fromRGB(25, 25, 28)
local WHITE = Color3.fromRGB(250, 250, 250)

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then for k, v in pairs(props) do p[k] = v end end
	p.Parent = parent
	return p
end

local function deco(parent, name, size, cf, color, material, props)
	local p = part(parent, name, size, cf, color, material, props)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function cyl(parent, name, length, diameter, cf, color, material, props)
	-- a cylinder standing up (Roblox cylinders lie along X, so turn it)
	local p = deco(parent, name, Vector3.new(length, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color, material, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function surface(p, face, ppS)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 50
	g.LightInfluence = 0
	g.Parent = p
	return g
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = WHITE
	l.TextScaled = false
	for k, v in pairs(props) do l[k] = v end
	l.Parent = parent
	return l
end

------------------------------------------------------------------------
-- Floor and walls
------------------------------------------------------------------------
local function buildFloor(root)
	local f = Instance.new("Folder"); f.Name = "TileFloor"; f.Parent = root
	local T = 4
	for ix = 0, 14 do
		for iz = 0, 19 do
			if (ix + iz) % 2 == 0 then
				deco(f, "Tile", Vector3.new(T, 0.04, T),
					Vector3.new(-70 + T * ix + T / 2, FLOOR_Y + 0.02, -40 + T * iz + T / 2),
					Color3.fromRGB(70, 75, 85), Enum.Material.SmoothPlastic, { Reflectance = 0.05 })
			end
		end
		if ix % 5 == 4 then task.wait() end
	end
end

local function buildWalls(root)
	local f = Instance.new("Folder"); f.Name = "WallPaint"; f.Parent = root
	-- lower wall color (teal) + maroon/gold stripe, on the north, south and west walls
	-- (the windows start at y 4.7, so the paint stops below them)
	local walls = {
		{ cf = CFrame.new(-40, 0, -39.45), len = 59, axis = "X" },  -- south (inside face z -39.5)
		{ cf = CFrame.new(-40, 0, 39.45), len = 59, axis = "X" },   -- north (inside face z 39.5)
		{ cf = CFrame.new(-69.45, 0, 0), len = 79, axis = "Z" },    -- west (inside face x -69.5)
	}
	for _, w in ipairs(walls) do
		local p = w.cf.Position
		local function strip(name, y0, y1, color, mat)
			local h = y1 - y0
			local size = w.axis == "X" and Vector3.new(w.len, h, 0.12) or Vector3.new(0.12, h, w.len)
			deco(f, name, size, Vector3.new(p.X, y0 + h / 2, p.Z), color, mat or Enum.Material.SmoothPlastic)
		end
		strip("LowerPaint", 1.75, 3.9, TEAL)
		strip("StripeMaroon", 3.9, 4.15, MAROON)
		strip("StripeGold", 4.15, 4.3, GOLD)
	end
end

------------------------------------------------------------------------
-- Serving line (counter at x -62, z -18..18; players stand east of it)
------------------------------------------------------------------------
local FOOD_COLORS = {
	{ Color3.fromRGB(225, 175, 80), Enum.Material.Sand, "Pancit" },
	{ Color3.fromRGB(110, 60, 35), Enum.Material.Pebble, "Adobo" },
	{ Color3.fromRGB(250, 248, 240), Enum.Material.Pebble, "Rice" },
	{ Color3.fromRGB(205, 135, 50), Enum.Material.Sand, "Turon" },
	{ Color3.fromRGB(230, 120, 40), Enum.Material.Pebble, "KwekKwek" },
	{ Color3.fromRGB(60, 140, 60), Enum.Material.Grass, "Veggies" },
}

local function buildServingLine(root, kitchen)
	local f = Instance.new("Folder"); f.Name = "ServingLine"; f.Parent = root
	local counter = kitchen:FindFirstChild("ServingCounter")
	local top = kitchen:FindFirstChild("CounterTop")
	if counter then counter.Color = STEEL; counter.Material = Enum.Material.Metal; counter.Reflectance = 0.15 end
	if top then top.Color = Color3.fromRGB(225, 228, 232); top.Material = Enum.Material.Metal; top.Reflectance = 0.25 end

	-- maroon front panel with a gold stripe and the canteen name
	local front = deco(f, "FrontPanel", Vector3.new(0.12, 3.2, 36), Vector3.new(-60.19, 2.25, 0), MAROON)
	deco(f, "FrontStripe", Vector3.new(0.14, 0.25, 36), Vector3.new(-60.18, 3.55, 0), GOLD)
	local g = surface(front, Enum.NormalId.Right, 40)
	label(g, { Size = UDim2.fromScale(1, 0.55), Position = UDim2.fromScale(0, 0.12), Text = "HALLWAY LEGENDS CANTEEN  •  KAIN TAYO!",
		Font = Enum.Font.GothamBlack, TextSize = 52, TextColor3 = Color3.fromRGB(255, 235, 200) })

	-- tray rail (steel tubes on brackets) along the front
	for _, y in ipairs({ 3.45, 3.95 }) do
		local rail = deco(f, "TrayRail", Vector3.new(36, 0.18, 0.18), CFrame.new(-59.35, y, 0) * CFrame.Angles(0, math.rad(90), 0), STEEL, Enum.Material.Metal, { Reflectance = 0.3 })
		rail.Shape = Enum.PartType.Cylinder
	end
	deco(f, "TrayShelf", Vector3.new(1.2, 0.12, 36), Vector3.new(-59.65, 4.05, 0), Color3.fromRGB(225, 228, 232), Enum.Material.Metal, { Reflectance = 0.2 })
	for z = -17, 17, 6.8 do
		deco(f, "RailBracket", Vector3.new(1, 0.15, 0.15), Vector3.new(-59.8, 3.7, z), STEEL_DARK, Enum.Material.Metal)
	end

	-- sneeze guard: steel posts, slanted glass, glass top shelf with heat lamps
	local old = kitchen:FindFirstChild("SneezeGlass")
	if old then old.Transparency = 1; old.CanCollide = false end
	for z = -17, 17, 8.5 do
		cyl(f, "GuardPost", 2.6, 0.22, CFrame.new(-61.1, 5.65, z), STEEL, Enum.Material.Metal, { Reflectance = 0.3 })
	end
	deco(f, "GuardGlass", Vector3.new(0.12, 1.9, 34.5), CFrame.new(-60.75, 5.45, 0) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(200, 230, 245), Enum.Material.Glass, { Transparency = 0.7 })
	deco(f, "GuardShelf", Vector3.new(1.8, 0.12, 35), Vector3.new(-61.6, 6.95, 0), Color3.fromRGB(200, 230, 245), Enum.Material.Glass, { Transparency = 0.55 })
	for z = -12, 12, 6 do
		local lamp = deco(f, "HeatLamp", Vector3.new(0.6, 0.12, 4.2), Vector3.new(-62.3, 6.83, z), Color3.fromRGB(255, 150, 70), Enum.Material.Neon)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Color = Color3.fromRGB(255, 170, 100)
		light.Brightness = 1.2
		light.Range = 5
		light.Angle = 80
		light.Parent = lamp
	end

	-- hotel pans with food (replaces the old flat trays)
	for _, d in ipairs(kitchen:GetChildren()) do
		if d.Name == "FoodTray" or d.Name == "Food" then d.Transparency = 1; d.CanCollide = false end
	end
	local i = 0
	for z = -12, 12, 6 do
		i += 1
		for half = -1, 1, 2 do
			local fc = FOOD_COLORS[(i * 2 + half) % #FOOD_COLORS + 1]
			local zz = z + half * 1.3
			deco(f, "HotelPan", Vector3.new(2.3, 0.45, 2.4), Vector3.new(-62.3, 4.55, zz), STEEL, Enum.Material.Metal, { Reflectance = 0.25 })
			deco(f, "PanFood_" .. fc[3], Vector3.new(2.0, 0.3, 2.1), Vector3.new(-62.3, 4.68, zz), fc[1], fc[2])
		end
		-- a serving spoon in every other pan
		if i % 2 == 0 then
			deco(f, "Spoon", Vector3.new(0.12, 0.12, 1.8), CFrame.new(-62.0, 5.05, z + 1.3) * CFrame.Angles(math.rad(25), 0, 0), STEEL_DARK, Enum.Material.Metal)
		end
	end

	-- tray stack + cutlery bin at the north end, cash register at the south end
	for k = 0, 5 do
		deco(f, "Tray", Vector3.new(1.6, 0.1, 2.2), Vector3.new(-59.7, 4.17 + k * 0.11, 15.5), k % 2 == 0 and Color3.fromRGB(200, 70, 60) or Color3.fromRGB(185, 60, 50))
	end
	deco(f, "CutleryBin", Vector3.new(1, 0.6, 1.4), Vector3.new(-61.5, 4.65, 17.3), STEEL, Enum.Material.Metal)
	for k = -1, 1 do
		deco(f, "Fork", Vector3.new(0.08, 0.7, 0.08), CFrame.new(-61.5 + k * 0.25, 5.1, 17.3) * CFrame.Angles(0, 0, math.rad(k * 8)), STEEL_DARK, Enum.Material.Metal)
	end
	deco(f, "Register", Vector3.new(1.4, 0.8, 1.5), Vector3.new(-61.6, 4.75, -16.6), BLACK)
	deco(f, "RegisterScreen", Vector3.new(0.1, 0.7, 1.1), CFrame.new(-61.3, 5.5, -16.6) * CFrame.Angles(0, 0, math.rad(-15)), Color3.fromRGB(90, 200, 255), Enum.Material.Neon)
end

------------------------------------------------------------------------
-- Hanging digital menu boards (left and right of the quest board)
------------------------------------------------------------------------
local BOARDS = {
	{ z = -12, title = "HOT MEALS", items = { { "Pancit", 35 }, { "Adobo Rice", 45 }, { "Siopao", 30 }, { "Lumpia (3 pcs)", 20 } } },
	{ z = 12, title = "MERIENDA & DRINKS", items = { { "Turon", 15 }, { "Banana Cue", 15 }, { "Kwek-Kwek", 20 }, { "Fishball", 10 }, { "Palamig", 15 } } },
}

local function buildMenuBoards(root)
	local f = Instance.new("Folder"); f.Name = "MenuBoards"; f.Parent = root
	for _, b in ipairs(BOARDS) do
		local W, H = 11, 2.9
		local cy = 12.0
		local board = deco(f, "MenuScreen", Vector3.new(0.3, H, W), Vector3.new(-61, cy, b.z), BLACK)
		deco(f, "ScreenFrame", Vector3.new(0.25, H + 0.3, W + 0.3), Vector3.new(-61.08, cy, b.z), STEEL_DARK, Enum.Material.Metal)
		for _, dz in ipairs({ -W / 2 + 1, W / 2 - 1 }) do
			deco(f, "Cable", Vector3.new(0.06, CEIL_Y - (cy + H / 2), 0.06), Vector3.new(-61, (CEIL_Y + cy + H / 2) / 2, b.z + dz), BLACK, Enum.Material.Metal)
		end
		local g = surface(board, Enum.NormalId.Right, 60)
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
		bg.BorderSizePixel = 0
		bg.Parent = g
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(Color3.fromRGB(40, 30, 50), Color3.fromRGB(15, 15, 22))
		grad.Rotation = 90
		grad.Parent = bg
		label(bg, { Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 6), Text = b.title,
			Font = Enum.Font.GothamBlack, TextSize = 40, TextColor3 = GOLD })
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = MAROON
		bar.BorderSizePixel = 0
		bar.Position = UDim2.new(0.1, 0, 0, 54)
		bar.Size = UDim2.new(0.8, 0, 0, 4)
		bar.Parent = bg
		local n = #b.items
		local colW = 1 / math.min(n, 3)
		for idx, it in ipairs(b.items) do
			local col = (idx - 1) % 3
			local row = math.floor((idx - 1) / 3)
			local rowsTotal = math.ceil(n / 3)
			local inRow = (row < rowsTotal - 1) and 3 or (n - row * 3)
			local x0 = (1 - inRow * colW) / 2 + col * colW
			label(bg, { Position = UDim2.new(x0, 0, 0, 66 + row * 52), Size = UDim2.new(colW, 0, 0, 28),
				Text = it[1], Font = Enum.Font.GothamBold, TextSize = 26, TextColor3 = WHITE })
			label(bg, { Position = UDim2.new(x0, 0, 0, 92 + row * 52), Size = UDim2.new(colW, 0, 0, 22),
				Text = "₱" .. it[2], Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = Color3.fromRGB(255, 200, 90) })
		end
	end
end

------------------------------------------------------------------------
-- Glass-door drinks fridge (replaces the 2 grey boxes at x -67.8, z -32..-23)
------------------------------------------------------------------------
local DRINK_COLORS = {
	Color3.fromRGB(220, 40, 40), Color3.fromRGB(255, 160, 30), Color3.fromRGB(60, 170, 70),
	Color3.fromRGB(70, 130, 230), Color3.fromRGB(240, 220, 60), Color3.fromRGB(150, 70, 200),
}

local function buildFridge(root)
	local f = Instance.new("Model"); f.Name = "DrinksFridge"
	local X0 = -69.4           -- back of the fridge (against the wall)
	local D = 3.2              -- depth
	local W = 9.6              -- width (z)
	local Z = -27.5            -- center
	local H = 9.4
	local xFront = X0 + D
	local xc = X0 + D / 2
	local RED = Color3.fromRGB(200, 30, 40)
	-- body: back, sides, top header, bottom base
	part(f, "Back", Vector3.new(0.2, H, W), Vector3.new(X0 + 0.1, FLOOR_Y + H / 2, Z), WHITE)
	for _, s in ipairs({ -1, 1 }) do
		part(f, "Side", Vector3.new(D, H, 0.3), Vector3.new(xc, FLOOR_Y + H / 2, Z + s * (W / 2 - 0.15)), RED)
	end
	part(f, "Base", Vector3.new(D, 0.9, W), Vector3.new(xc, FLOOR_Y + 0.45, Z), BLACK)
	part(f, "Top", Vector3.new(D, 0.3, W), Vector3.new(xc, FLOOR_Y + H - 0.15, Z), RED)
	-- lit header sign
	local header = deco(f, "HeaderSign", Vector3.new(0.2, 1.3, W), Vector3.new(xFront + 0.1, FLOOR_Y + H - 0.95, Z), RED)
	local g = surface(header, Enum.NormalId.Right, 50)
	label(g, { Size = UDim2.fromScale(1, 1), Text = "❄  ICE COLD DRINKS  ❄", Font = Enum.Font.GothamBlack, TextSize = 44, TextColor3 = WHITE })
	-- inside: light back panel, shelves, bottles and cans
	local inner = deco(f, "LightPanel", Vector3.new(0.1, H - 2.6, W - 0.7), Vector3.new(X0 + 0.25, FLOOR_Y + 0.9 + (H - 2.6) / 2 + 0.05, Z), Color3.fromRGB(225, 238, 248), Enum.Material.SmoothPlastic)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Right
	light.Color = Color3.fromRGB(210, 235, 255)
	light.Brightness = 1.5
	light.Range = 8
	light.Parent = inner
	local shelfYs = { 1.0, 2.75, 4.5, 6.25 }
	for si, sy in ipairs(shelfYs) do
		local y = FLOOR_Y + sy
		deco(f, "Shelf", Vector3.new(D - 0.6, 0.08, W - 0.7), Vector3.new(xc - 0.15, y, Z), Color3.fromRGB(150, 155, 165), Enum.Material.Metal)
		deco(f, "ShelfEdge", Vector3.new(0.06, 0.3, W - 0.7), Vector3.new(xFront - 0.45, y + 0.05, Z), Color3.fromRGB(200, 30, 40))
		local count = 10
		for k = 1, count do
			local zz = Z - (W - 1.4) / 2 + (k - 0.5) * ((W - 1.4) / count)
			local color = DRINK_COLORS[(k + si) % #DRINK_COLORS + 1]
			if si % 2 == 1 then
				-- bottles: body + cap
				cyl(f, "Bottle", 1.0, 0.5, CFrame.new(xc + 0.3, y + 0.54, zz), color, Enum.Material.SmoothPlastic, { Reflectance = 0.15 })
				cyl(f, "BottleLabel", 0.35, 0.53, CFrame.new(xc + 0.3, y + 0.5, zz), WHITE)
				cyl(f, "Neck", 0.3, 0.25, CFrame.new(xc + 0.3, y + 1.18, zz), color, Enum.Material.SmoothPlastic)
				cyl(f, "Cap", 0.12, 0.28, CFrame.new(xc + 0.3, y + 1.38, zz), WHITE)
			else
				-- cans
				cyl(f, "Can", 0.8, 0.55, CFrame.new(xc + 0.3, y + 0.44, zz), color, Enum.Material.Metal, { Reflectance = 0.2 })
			end
		end
	end
	-- two glass doors with black frames and long handles
	for _, s in ipairs({ -1, 1 }) do
		local dz = Z + s * (W / 4 - 0.07)
		local dw = W / 2 - 0.3
		local y0, y1 = FLOOR_Y + 0.9, FLOOR_Y + H - 1.6
		local dh = y1 - y0
		local glass = part(f, "DoorGlass", Vector3.new(0.1, dh, dw), Vector3.new(xFront - 0.05, y0 + dh / 2, dz), Color3.fromRGB(210, 235, 250), Enum.Material.Glass, { Transparency = 0.75 })
		glass.CastShadow = false
		for _, e in ipairs({ { 0.18, dh, 0.2, 0, -dw / 2 }, { 0.18, dh, 0.2, 0, dw / 2 }, { 0.18, 0.2, dw, -dh / 2, 0 }, { 0.18, 0.2, dw, dh / 2, 0 } }) do
			deco(f, "DoorFrame", Vector3.new(e[1], e[2], e[3]), Vector3.new(xFront, y0 + dh / 2 + e[4], dz + e[5]), BLACK, Enum.Material.Metal)
		end
		deco(f, "Handle", Vector3.new(0.15, 3.2, 0.15), Vector3.new(xFront + 0.2, y0 + dh / 2, Z + s * 0.45), Color3.fromRGB(210, 212, 218), Enum.Material.Metal, { Reflectance = 0.4 })
	end
	f.Parent = root
end

------------------------------------------------------------------------
-- Lights, posters, clock, bins
------------------------------------------------------------------------
local TABLES = { { -46, -27 }, { -46, -9 }, { -46, 9 }, { -46, 27 }, { -27, -27 }, { -27, -9 }, { -27, 9 }, { -27, 27 } }

local function buildLights(root, caf)
	local f = Instance.new("Folder"); f.Name = "Lights"; f.Parent = root
	for _, t in ipairs(TABLES) do
		for _, dx in ipairs({ -2.5, 2.5 }) do
			local x, z = t[1] + dx, t[2]
			local y = 10.6
			deco(f, "Cord", Vector3.new(0.06, CEIL_Y - y - 0.6, 0.06), Vector3.new(x, (CEIL_Y + y + 0.6) / 2, z), BLACK)
			cyl(f, "Shade", 0.8, 1.6, CFrame.new(x, y + 0.2, z), Color3.fromRGB(35, 35, 40), Enum.Material.Metal)
			local bulb = deco(f, "Bulb", Vector3.new(1.1, 0.25, 1.1), Vector3.new(x, y - 0.25, z), Color3.fromRGB(255, 220, 160), Enum.Material.Neon)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 215, 160)
			light.Brightness = 0.9
			light.Range = 12
			light.Shadows = false
			light.Parent = bulb
		end
	end
	-- give the existing ceiling lamps real light
	for _, lamp in ipairs(caf:GetChildren()) do
		if lamp.Name == "CeilingLamp" and not lamp:FindFirstChild("RedesignLight") then
			local l = Instance.new("SurfaceLight")
			l.Name = "RedesignLight"
			l.Face = Enum.NormalId.Bottom
			l.Brightness = 1.2
			l.Range = 16
			l.Angle = 120
			l.Color = Color3.fromRGB(255, 245, 225)
			l.Parent = lamp
		end
	end
end

local POSTERS = {
	-- { x, z, faceSouthWall?, title, line, color }
	{ -58, -39.38, false, "KAIN TAYO!", "Share a table, share a story", Color3.fromRGB(230, 90, 60) },
	{ -34, -39.38, false, "CLEAN AS YOU GO", "Bring your tray back, batchmate!", TEAL },
	{ -58, 39.38, true, "DRINK WATER 💧", "8 glasses a day keeps the teacher away", Color3.fromRGB(60, 130, 220) },
	{ -34, 39.38, true, "PINGGANG PINOY", "Half veggies & fruit, quarter rice, quarter ulam", Color3.fromRGB(70, 160, 80) },
	{ -22, -39.38, false, "BATCH REUNION", "Welcome home, Legends!", MAROON },
	{ -22, 39.38, true, "NO LINE CUTTING", "Pila lang po, ha! 😄", Color3.fromRGB(200, 150, 30) },
}

local function buildPosters(root)
	local f = Instance.new("Folder"); f.Name = "Posters"; f.Parent = root
	for _, p in ipairs(POSTERS) do
		local onNorth = p[3]
		-- north posters are turned around so the picture side (Back) faces into the room
		local cf = CFrame.new(p[1], 7.6, p[2]) * (onNorth and CFrame.Angles(0, math.pi, 0) or CFrame.new())
		local board = deco(f, "Poster", Vector3.new(4.2, 4.6, 0.1), cf, WHITE)
		local g = surface(board, Enum.NormalId.Back, 50)
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = p[6]
		bg.BorderSizePixel = 0
		bg.Parent = g
		local inner = Instance.new("Frame")
		inner.Position = UDim2.fromOffset(10, 10)
		inner.Size = UDim2.new(1, -20, 1, -20)
		inner.BackgroundColor3 = WHITE
		inner.BackgroundTransparency = 0.88
		inner.BorderSizePixel = 0
		inner.Parent = bg
		label(bg, { Position = UDim2.fromOffset(16, 28), Size = UDim2.new(1, -32, 0, 90), Text = p[4],
			Font = Enum.Font.GothamBlack, TextSize = 34, TextWrapped = true })
		label(bg, { Position = UDim2.fromOffset(16, 130), Size = UDim2.new(1, -32, 0, 80), Text = p[5],
			Font = Enum.Font.GothamMedium, TextSize = 20, TextWrapped = true, TextColor3 = Color3.fromRGB(255, 245, 230) })
	end
end

local function buildClockAndBins(root)
	local f = Instance.new("Folder"); f.Name = "Extras"; f.Parent = root
	-- wall clock on the north wall
	local face = deco(f, "ClockFace", Vector3.new(0.15, 2.4, 2.4), CFrame.new(-46, 11.6, 39.35) * CFrame.Angles(0, math.rad(90), 0), WHITE)
	face.Shape = Enum.PartType.Cylinder
	local rim = deco(f, "ClockRim", Vector3.new(0.12, 2.7, 2.7), CFrame.new(-46, 11.6, 39.42) * CFrame.Angles(0, math.rad(90), 0), BLACK, Enum.Material.Metal)
	rim.Shape = Enum.PartType.Cylinder
	deco(f, "HourHand", Vector3.new(0.12, 0.7, 0.05), CFrame.new(-46, 11.85, 39.25) * CFrame.Angles(0, 0, math.rad(-60)), BLACK)
	deco(f, "MinuteHand", Vector3.new(0.08, 1.0, 0.05), CFrame.new(-46, 11.95, 39.24) * CFrame.Angles(0, 0, math.rad(20)), BLACK)
	-- trash + recycling bins near the hallway doors
	local bins = { { -13, -20, Color3.fromRGB(60, 60, 65), "TRASH" }, { -13, -17.5, Color3.fromRGB(40, 120, 200), "RECYCLE" }, { -13, -15, Color3.fromRGB(60, 160, 70), "FOOD WASTE" } }
	for _, b in ipairs(bins) do
		local bin = part(f, "Bin", Vector3.new(1.8, 3, 2), Vector3.new(b[1], FLOOR_Y + 1.5, b[2]), b[3], Enum.Material.SmoothPlastic)
		deco(f, "BinLid", Vector3.new(2, 0.25, 2.2), Vector3.new(b[1], FLOOR_Y + 3.1, b[2]), b[3])
		local g = surface(bin, Enum.NormalId.Left, 40)
		label(g, { Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.3), Text = b[4], TextSize = 18, Font = Enum.Font.GothamBlack })
	end
end

------------------------------------------------------------------------
function M.run()
	local caf = workspace:WaitForChild("School"):WaitForChild("Cafeteria")
	if caf:FindFirstChild("Redesign") then
		warn("[CanteenRedesign] already built. Run undo() first to rebuild.")
		return
	end
	local kitchen = caf:WaitForChild("Kitchen")

	-- backup of everything we change or remove
	local backupRoot = game.ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	backupRoot.Name = "MapBackup"
	backupRoot.Parent = game.ServerStorage
	local backup = Instance.new("Folder")
	backup.Name = "Canteen_Original"
	kitchen:Clone().Parent = backup
	local removed = Instance.new("Folder"); removed.Name = "RemovedFromTables"; removed.Parent = backup
	for _, t in ipairs(caf.Tables:GetChildren()) do
		for _, d in ipairs(t:GetChildren()) do
			if d.Name == "Cup" or d.Name == "Tray" then
				d:SetAttribute("TablePos", t:GetPivot().Position)
				d.Parent = removed
			end
		end
	end
	local floor = caf:FindFirstChild("CafFloor")
	if floor then
		backup:SetAttribute("FloorColor", floor.Color)
		backup:SetAttribute("FloorMaterial", floor.Material.Name)
		floor.Color = Color3.fromRGB(238, 234, 226)
		floor.Material = Enum.Material.SmoothPlastic
		floor.Reflectance = 0.05
	end
	backup.Parent = backupRoot

	-- old grey fridges go away (the new drinks fridge takes their place),
	-- and the old "MENU: PIZZA..." banner is replaced by the menu boards
	for _, d in ipairs(kitchen:GetChildren()) do
		if d.Name == "Fridge" then d:Destroy() end
		if d.Name == "Sign" then
			for _, g in ipairs(d:GetChildren()) do
				if g:IsA("SurfaceGui") then g.Enabled = false end
			end
		end
	end

	local root = Instance.new("Folder")
	root.Name = "Redesign"
	buildFloor(root); task.wait()
	buildWalls(root)
	buildServingLine(root, kitchen); task.wait()
	buildMenuBoards(root)
	buildFridge(root); task.wait()
	buildLights(root, caf)
	buildPosters(root)
	buildClockAndBins(root)
	root.Parent = caf
	print("[CanteenRedesign] built")
end

function M.undo()
	local caf = workspace:WaitForChild("School"):WaitForChild("Cafeteria")
	local root = caf:FindFirstChild("Redesign")
	if root then root:Destroy() end
	for _, lamp in ipairs(caf:GetChildren()) do
		local l = lamp:FindFirstChild("RedesignLight")
		if l then l:Destroy() end
	end
	local backup = game.ServerStorage:FindFirstChild("MapBackup") and game.ServerStorage.MapBackup:FindFirstChild("Canteen_Original")
	if not backup then
		warn("[CanteenRedesign] no backup found")
		return
	end
	local oldKitchen = backup:FindFirstChild("Kitchen")
	if oldKitchen then
		local k = caf:FindFirstChild("Kitchen")
		if k then k:Destroy() end
		oldKitchen:Clone().Parent = caf
	end
	local removed = backup:FindFirstChild("RemovedFromTables")
	if removed then
		for _, d in ipairs(removed:GetChildren()) do
			local pos = d:GetAttribute("TablePos")
			local target, best = nil, math.huge
			for _, t in ipairs(caf.Tables:GetChildren()) do
				local dist = pos and (t:GetPivot().Position - pos).Magnitude or 0
				if dist < best then target, best = t, dist end
			end
			d:SetAttribute("TablePos", nil)
			d.Parent = target or caf.Tables:GetChildren()[1]
		end
	end
	local floor = caf:FindFirstChild("CafFloor")
	if floor and backup:GetAttribute("FloorColor") then
		floor.Color = backup:GetAttribute("FloorColor")
		floor.Material = Enum.Material[backup:GetAttribute("FloorMaterial")]
		floor.Reflectance = 0
	end
	backup:Destroy()
	print("[CanteenRedesign] removed")
end

return M
