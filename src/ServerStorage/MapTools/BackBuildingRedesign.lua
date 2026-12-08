--[[
  BackBuildingRedesign  (ModuleScript in ServerStorage.MapTools)
  ---------------------------------------------------------------
  Turns the long 2-storey classroom building at the back of the campus
  (Workspace.School.Campus.BackBuilding) into a Filipino public school
  building, like the photo the player sent:
   - yellow walls with maroon trim
   - an open corridor on each floor facing the campus, with columns,
     a yellow balcony wall and a black railing upstairs
   - classroom doors with room numbers along the corridor
   - a white entrance tower in the middle with a tall arched glass window,
     a school seal, red steps and a planter box with the school name.
     You can walk in through the front door and take the stairs up to the
     2nd floor corridor (place v35).
   - Vision, Mission and Working Principle boards on the west end wall
   - a flagpole with the Philippine flag in front of the tower

  The building keeps the same footprint (x -60..100, z -205..-180).
  The corridor fits inside it: the classroom wall moved back 8 studs.

  How to use (Command Bar or MCP):
    require(game.ServerStorage.MapTools.BackBuildingRedesign).run()   -- build
    require(game.ServerStorage.MapTools.BackBuildingRedesign).undo()  -- put the old building back
  run() first copies the old building to ServerStorage.MapBackup.BackBuilding_Original.
]]

local ServerStorage = game:GetService("ServerStorage")

local M = {}

-- colors
local YELLOW = Color3.fromRGB(233, 190, 72)
local YELLOW_DARK = Color3.fromRGB(214, 168, 52)
local MAROON = Color3.fromRGB(122, 30, 38)
local BRICK = Color3.fromRGB(128, 38, 44)
local CREAM = Color3.fromRGB(246, 238, 216)
local TILE = Color3.fromRGB(205, 200, 190)
local WOOD = Color3.fromRGB(104, 64, 38)
local DARK = Color3.fromRGB(35, 35, 40)
local GLASS = Color3.fromRGB(70, 120, 160)

-- building outline
local X0, X1 = -60, 100
local ZBACK, ZFRONT = -205, -180
local ZWALL = -188          -- the classroom wall facing the corridor
local EAVE = 27
local SLAB_TOP = 14.2       -- 2nd floor corridor floor

-- the white entrance tower in the middle: a stair hall up to the 2nd floor
local TOWER_W = 6           -- tower is x -6..6
local TOWER_FRONT = -171    -- front wall (sticks out 9 studs from the corridor)
local STAIR_W = 2.5         -- stairs are x -2.5..2.5
local STAIR_STEPS = 14
local STAIR_Z0 = -172.5     -- front edge of the first step
local STAIR_TOP_Z = STAIR_Z0 - STAIR_STEPS   -- -186.5: where the stairs reach the 2nd floor
local WHITE = Color3.fromRGB(246, 245, 240)

local DOOR_SLOTS = { [-45] = 1, [-18] = 2, [27] = 3, [54] = 4, [81] = 5 }  -- window x -> room number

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

-- a box from two corners
local function box(parent, name, x0, y0, z0, x1, y1, z1, color, material, props)
	return part(parent, name, Vector3.new(x1 - x0, y1 - y0, z1 - z0),
		Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material, props)
end

local function sign(p, face, build)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.LightInfluence = 0.6
	g.Parent = p
	build(g)
	return g
end

local function label(parent, text, pos, size, color, font, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = size
	t.Text = text
	t.TextColor3 = color
	t.Font = font or Enum.Font.GothamBold
	t.TextScaled = true
	t.TextWrapped = true
	if props then for k, v in pairs(props) do t[k] = v end end
	t.Parent = parent
	return t
end

------------------------------------------------------------------ pieces

local function corridor(model)
	local f = Instance.new("Model"); f.Name = "Corridor"; f.Parent = model
	-- ground floor tiles and the step down to the grass
	box(f, "CorridorFloor", X0, 1.6, ZWALL, X1, 1.8, ZFRONT - 0.2, TILE, Enum.Material.CeramicTiles)
	box(f, "Step", X0 - 0.2, 0, ZFRONT + 0.3, X1 + 0.2, 0.9, ZFRONT + 1.5, Color3.fromRGB(170, 165, 160), Enum.Material.Concrete)
	-- 2nd floor slab and its tiles, with a hole for the stairs in the tower (x -2.5..2.5)
	for _, seg in ipairs({ { X0, -STAIR_W }, { STAIR_W, X1 } }) do
		box(f, "Slab", seg[1], 13, ZWALL, seg[2], SLAB_TOP, ZFRONT, CREAM, Enum.Material.Plaster)
		box(f, "SlabFloor", seg[1], SLAB_TOP, ZWALL, seg[2], SLAB_TOP + 0.15, ZFRONT - 0.6, TILE, Enum.Material.CeramicTiles)
	end
	box(f, "Slab", -STAIR_W, 13, ZWALL, STAIR_W, SLAB_TOP, STAIR_TOP_Z, CREAM, Enum.Material.Plaster)
	box(f, "SlabFloor", -STAIR_W, SLAB_TOP, ZWALL, STAIR_W, SLAB_TOP + 0.15, STAIR_TOP_Z, TILE, Enum.Material.CeramicTiles)
	-- maroon edge, balcony wall, cap and railing upstairs (they stop at the tower, which is open inside)
	for _, seg in ipairs({ { X0, -TOWER_W }, { TOWER_W, X1 } }) do
		local a, b = seg[1], seg[2]
		box(f, "SlabTrim", a - (a == X0 and 0.2 or 0), 12.8, ZFRONT - 0.4, b + (b == X1 and 0.2 or 0), 14.4, ZFRONT + 0.2, MAROON, Enum.Material.Plaster)
		box(f, "BalconyWall", a, 14.4, ZFRONT - 0.6, b, 17.4, ZFRONT - 0.05, YELLOW, Enum.Material.Plaster)
		box(f, "BalconyCap", a - (a == X0 and 0.1 or 0), 17.4, ZFRONT - 0.75, b + (b == X1 and 0.1 or 0), 17.8, ZFRONT + 0.1, MAROON, Enum.Material.Plaster)
		box(f, "RailTop", a, 19.7, ZFRONT - 0.45, b, 19.95, ZFRONT - 0.2, DARK, Enum.Material.Metal)
		for x = a + 1, b - 1, 2.5 do
			box(f, "RailPost", x - 0.08, 17.8, ZFRONT - 0.4, x + 0.08, 19.7, ZFRONT - 0.25, DARK, Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- ceiling under the roof + maroon beam along the top
	box(f, "Ceiling", X0, 26.6, ZWALL, X1, 27, ZFRONT - 1.2, CREAM, Enum.Material.Plaster)
	box(f, "EaveBeam", X0 - 0.2, 25.4, ZFRONT - 1.3, X1 + 0.2, 26.95, ZFRONT + 0.25, MAROON, Enum.Material.Plaster)
	-- columns (none inside the entrance tower)
	local xs = { X0 + 0.8 }
	for k = 0, 16 do table.insert(xs, -49.5 + 9 * k) end
	table.insert(xs, X1 - 0.8)
	for _, x in ipairs(xs) do
		if math.abs(x) > 6.5 then
			box(f, "Column", x - 0.8, 0, ZFRONT - 1.4, x + 0.8, 25.4, ZFRONT + 0.2, YELLOW, Enum.Material.Plaster)
			box(f, "ColumnBase", x - 1, 0.9, ZFRONT - 1.6, x + 1, 3.2, ZFRONT + 0.4, MAROON, Enum.Material.Plaster)
		end
	end
	-- a few ceiling lamps so the corridor isn't dark
	for x = X0 + 10, X1 - 10, 20 do
		for _, y in ipairs({ 12.95, 26.55 }) do
			local lamp = box(f, "CorridorLamp", x - 1.2, y - 0.25, -185, x + 1.2, y, -183.4, Color3.fromRGB(255, 244, 214), Enum.Material.Neon, { CanCollide = false })
			local l = Instance.new("PointLight"); l.Range = 14; l.Brightness = 0.7; l.Color = Color3.fromRGB(255, 236, 200); l.Parent = lamp
		end
	end
end

local function door(model, x, floorY, room)
	local d = Instance.new("Model"); d.Name = "Room " .. room; d.Parent = model
	box(d, "DoorFrame", x - 2.6, floorY, ZWALL - 0.1, x + 2.6, floorY + 7.8, ZWALL + 0.5, MAROON, Enum.Material.Wood)
	box(d, "Door", x - 2.1, floorY, ZWALL + 0.45, x + 2.1, floorY + 7.2, ZWALL + 0.75, WOOD, Enum.Material.Wood)
	box(d, "DoorWindow", x - 0.9, floorY + 4, ZWALL + 0.7, x + 0.9, floorY + 6.4, ZWALL + 0.8, GLASS, Enum.Material.Glass, { CanCollide = false, Transparency = 0.2 })
	box(d, "Knob", x + 1.4, floorY + 3.3, ZWALL + 0.75, x + 1.7, floorY + 3.6, ZWALL + 0.95, Color3.fromRGB(200, 170, 90), Enum.Material.Metal, { CanCollide = false })
	local plate = box(d, "RoomSign", x - 1.8, floorY + 8.1, ZWALL + 0.05, x + 1.8, floorY + 9.1, ZWALL + 0.25, CREAM, Enum.Material.SmoothPlastic, { CanCollide = false })
	sign(plate, Enum.NormalId.Back, function(g)
		label(g, "ROOM " .. room, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), MAROON, Enum.Font.GothamBlack)
	end)
end

-- a simple railing (posts + top bar) from (x0,z0) to (x1,z1) standing on floor height y
local function railing(parent, x0, z0, x1, z1, y)
	local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
	local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	part(parent, "RailTop", alongX and Vector3.new(len, 0.25, 0.25) or Vector3.new(0.25, 0.25, len),
		Vector3.new(cx, y + 3.2, cz), DARK, Enum.Material.Metal)
	part(parent, "RailGlass", alongX and Vector3.new(len, 3, 0.1) or Vector3.new(0.1, 3, len),
		Vector3.new(cx, y + 1.6, cz), Color3.fromRGB(200, 225, 235), Enum.Material.Glass, { Transparency = 0.6 })
	local n = math.max(1, math.floor(len / 2.5))
	for i = 0, n do
		local f = i / n
		part(parent, "RailPost", Vector3.new(0.18, 3.2, 0.18),
			Vector3.new(x0 + (x1 - x0) * f, y + 1.6, z0 + (z1 - z0) * f), DARK, Enum.Material.Metal, { CanCollide = false })
	end
end

local function tower(model)
	local t = Instance.new("Model"); t.Name = "EntranceTower"; t.Parent = model
	local TZ = TOWER_FRONT
	local W, IN = TOWER_W, TOWER_W - 0.6
	local TOP = 34

	-- white walls: front (with the door opening), two sides, and the part above the roof
	box(t, "TowerWall", -W, 0, TZ - 0.6, -2.9, TOP, TZ, WHITE, Enum.Material.Plaster)
	box(t, "TowerWall", 2.9, 0, TZ - 0.6, W, TOP, TZ, WHITE, Enum.Material.Plaster)
	box(t, "TowerWall", -2.9, 7.6, TZ - 0.6, 2.9, TOP, TZ, WHITE, Enum.Material.Plaster)
	box(t, "TowerWall", -W, 0, ZFRONT - 1, -IN, TOP, TZ - 0.6, WHITE, Enum.Material.Plaster)
	box(t, "TowerWall", IN, 0, ZFRONT - 1, W, TOP, TZ - 0.6, WHITE, Enum.Material.Plaster)
	box(t, "TowerTop", -W, 26, -190, W, TOP, ZFRONT - 1, WHITE, Enum.Material.Plaster)
	box(t, "TowerRoof", -IN, 33, ZFRONT - 1, IN, TOP, TZ - 0.6, WHITE, Enum.Material.Plaster)
	-- maroon trim: base, floor line and the top
	box(t, "TowerBase", -W - 0.3, 0, ZFRONT - 1.2, W + 0.3, 1.6, TZ + 0.3, MAROON, Enum.Material.Concrete)
	box(t, "TowerBand", -W - 0.15, 12.4, ZFRONT - 1.1, -2.9, 13.2, TZ + 0.15, MAROON, Enum.Material.Plaster)
	box(t, "TowerBand", 2.9, 12.4, ZFRONT - 1.1, W + 0.15, 13.2, TZ + 0.15, MAROON, Enum.Material.Plaster)
	box(t, "Cornice", -W - 0.4, 33.6, -190.3, W + 0.4, 34.3, TZ + 0.4, MAROON, Enum.Material.Plaster)
	-- pointed top
	local depth = (TZ + 0.4) - (-190.3)
	for _, s in ipairs({ -1, 1 }) do
		local w = Instance.new("WedgePart")
		w.Name = "TowerGable"
		w.Anchored = true
		w.Size = Vector3.new(depth, 3.2, 6.2)
		w.CFrame = CFrame.new(s * 3.1, 34.3 + 1.6, -190.3 + depth / 2) * CFrame.Angles(0, math.rad(s < 0 and 90 or -90), 0)
		w.Color = WHITE
		w.Material = Enum.Material.Plaster
		w.Parent = t
	end
	local emblem = box(t, "GableEmblem", -1, 34.6, TZ + 0.3, 1, 36.2, TZ + 0.45, MAROON, Enum.Material.SmoothPlastic, { CanCollide = false })
	sign(emblem, Enum.NormalId.Back, function(g)
		label(g, "▲", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(255, 230, 150), Enum.Font.GothamBlack)
	end)

	-- tall arched window above the door: maroon trim, glass, dark bars
	box(t, "WindowTrim", -4.1, 8.2, TZ - 0.05, 4.1, 25, TZ + 0.25, MAROON, Enum.Material.Plaster)
	local trimArch = part(t, "WindowTrimArch", Vector3.new(0.3, 8.2, 8.2), CFrame.new(0, 25, TZ + 0.1) * CFrame.Angles(0, math.rad(90), 0), MAROON, Enum.Material.Plaster)
	trimArch.Shape = Enum.PartType.Cylinder
	box(t, "WindowGlass", -3.5, 8.7, TZ, 3.5, 25, TZ + 0.32, GLASS, Enum.Material.Glass, { Reflectance = 0.25, Transparency = 0.1 })
	local arch = part(t, "WindowArch", Vector3.new(0.3, 7, 7), CFrame.new(0, 25, TZ + 0.16) * CFrame.Angles(0, math.rad(90), 0), GLASS, Enum.Material.Glass, { Reflectance = 0.25, Transparency = 0.1 })
	arch.Shape = Enum.PartType.Cylinder
	for _, x in ipairs({ -1.2, 1.2 }) do
		box(t, "WindowBar", x - 0.1, 8.7, TZ + 0.3, x + 0.1, 28.2, TZ + 0.45, DARK, Enum.Material.Metal, { CanCollide = false })
	end
	for y = 11.5, 24, 3.2 do
		box(t, "WindowBar", -3.5, y - 0.1, TZ + 0.3, 3.5, y + 0.1, TZ + 0.45, DARK, Enum.Material.Metal, { CanCollide = false })
	end

	-- school seal over the arch
	local seal = box(t, "SchoolSeal", -2.3, 23.5, TZ + 0.5, 2.3, 28.1, TZ + 0.6, CREAM, Enum.Material.SmoothPlastic, { CanCollide = false, Transparency = 1 })
	sign(seal, Enum.NormalId.Back, function(g)
		local ring = Instance.new("Frame")
		ring.Size = UDim2.fromScale(1, 1)
		ring.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
		ring.Parent = g
		Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
		local st = Instance.new("UIStroke"); st.Color = MAROON; st.Thickness = 10; st.Parent = ring
		local inner = Instance.new("Frame")
		inner.AnchorPoint = Vector2.new(0.5, 0.5)
		inner.Position = UDim2.fromScale(0.5, 0.5)
		inner.Size = UDim2.fromScale(0.62, 0.62)
		inner.BackgroundColor3 = Color3.fromRGB(200, 40, 45)
		inner.Parent = ring
		Instance.new("UICorner", inner).CornerRadius = UDim.new(0.5, 0)
		local st2 = Instance.new("UIStroke"); st2.Color = Color3.fromRGB(230, 185, 60); st2.Thickness = 6; st2.Parent = inner
		label(inner, "★\nHL", UDim2.fromScale(0.15, 0.12), UDim2.fromScale(0.7, 0.76), Color3.fromRGB(255, 230, 120), Enum.Font.GothamBlack, { LineHeight = 0.85 })
		label(ring, "HALLWAY LEGENDS", UDim2.fromScale(0.12, 0.02), UDim2.fromScale(0.76, 0.17), MAROON, Enum.Font.GothamBlack)
		label(ring, "EST. 1998", UDim2.fromScale(0.25, 0.81), UDim2.fromScale(0.5, 0.15), MAROON, Enum.Font.GothamBlack)
	end)

	-- open front door with a maroon frame
	box(t, "DoorFrame", -3.3, 1.4, TZ - 0.7, -2.9, 8, TZ + 0.3, MAROON, Enum.Material.Wood)
	box(t, "DoorFrame", 2.9, 1.4, TZ - 0.7, 3.3, 8, TZ + 0.3, MAROON, Enum.Material.Wood)
	box(t, "DoorFrame", -3.3, 7.6, TZ - 0.7, 3.3, 8.2, TZ + 0.3, MAROON, Enum.Material.Wood)
	local over = box(t, "EntranceSign", -2.6, 6.75, TZ + 0.3, 2.6, 7.55, TZ + 0.4, CREAM, Enum.Material.SmoothPlastic, { CanCollide = false })
	sign(over, Enum.NormalId.Back, function(g)
		label(g, "MAIN ENTRANCE", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), MAROON, Enum.Font.GothamBlack)
	end)

	-- inside: tiled floor, lamp
	box(t, "TowerFloor", -IN, 1.6, ZFRONT - 1, IN, 1.8, TZ - 0.6, TILE, Enum.Material.CeramicTiles)
	local lamp = box(t, "TowerLamp", -1.2, 32.6, -177.5, 1.2, 33, -175, Color3.fromRGB(255, 244, 214), Enum.Material.Neon, { CanCollide = false })
	local pl = Instance.new("PointLight"); pl.Range = 24; pl.Brightness = 1; pl.Color = Color3.fromRGB(255, 236, 200); pl.Parent = lamp

	-- stairs up to the 2nd floor (14 steps). A thin hidden ramp makes walking up smooth;
	-- the steps are just for looks. Under the top half you can still walk along the ground corridor.
	local stairs = Instance.new("Model"); stairs.Name = "Stairs"; stairs.Parent = t
	local rise = (SLAB_TOP + 0.15 - 1.8) / STAIR_STEPS
	for k = 1, STAIR_STEPS do
		local top = 1.8 + rise * k
		local z1 = STAIR_Z0 - (k - 1)
		local bottom = (k <= 7) and 1.8 or (top - 1.2)
		box(stairs, "Step", -STAIR_W, bottom, z1 - 1, STAIR_W, top, z1, k % 2 == 0 and TILE or Color3.fromRGB(190, 185, 176), Enum.Material.CeramicTiles, { CanCollide = false })
		box(stairs, "StepNose", -STAIR_W, top - 0.12, z1 - 0.15, STAIR_W, top + 0.02, z1 + 0.05, MAROON, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	local run = STAIR_STEPS
	local h = SLAB_TOP + 0.15 - 1.8
	local len = math.sqrt(run * run + h * h)
	local ang = math.atan2(h, run)
	local mid = CFrame.new(0, 1.8 + h / 2, STAIR_Z0 - run / 2) * CFrame.Angles(ang, 0, 0)
	-- ramp surface runs through the middle of each step
	part(stairs, "StairRamp", Vector3.new(STAIR_W * 2, 0.4, len), (mid + Vector3.new(0, rise / 2, 0)) * CFrame.new(0, -0.2, 0), WHITE, Enum.Material.SmoothPlastic, { Transparency = 1 })
	-- hidden block under the lower half so nobody walks through the solid steps
	local lowH = rise * 7
	local block = Instance.new("WedgePart")
	block.Name = "StairBlock"
	block.Anchored = true
	block.Transparency = 1
	block.Size = Vector3.new(STAIR_W * 2, lowH, 7)
	block.CFrame = CFrame.new(0, 1.8 + lowH / 2, STAIR_Z0 - 3.5) * CFrame.Angles(0, math.pi, 0)
	block.Parent = stairs
	for _, x in ipairs({ -STAIR_W - 0.1, STAIR_W + 0.1 }) do
		part(stairs, "Handrail", Vector3.new(0.2, 0.2, len), mid * CFrame.new(x, 3, 0), DARK, Enum.Material.Metal, { CanCollide = false })
		part(stairs, "Stringer", Vector3.new(0.2, 1.2, len), mid * CFrame.new(x, -0.4, 0), WHITE, Enum.Material.Plaster, { CanCollide = false })
		for k = 1, STAIR_STEPS, 3 do
			local z = STAIR_Z0 - k + 0.5
			local top = 1.8 + rise * k
			box(stairs, "HandrailPost", x - 0.08, top, z - 0.08, x + 0.08, top + 3.1, z + 0.08, DARK, Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- railings around the stair hole and the front edge upstairs
	local fy = SLAB_TOP + 0.15
	railing(stairs, -STAIR_W - 0.15, STAIR_TOP_Z + 2, -STAIR_W - 0.15, ZFRONT, fy)
	railing(stairs, STAIR_W + 0.15, STAIR_TOP_Z + 2, STAIR_W + 0.15, ZFRONT, fy)
	railing(stairs, -IN, ZFRONT - 0.2, -STAIR_W - 0.15, ZFRONT - 0.2, fy)
	railing(stairs, STAIR_W + 0.15, ZFRONT - 0.2, IN, ZFRONT - 0.2, fy)
	local up = box(stairs, "UpSign", -1.5, 9.4, TZ - 0.65, 1.5, 10.4, TZ - 0.6, CREAM, Enum.Material.SmoothPlastic, { CanCollide = false })
	sign(up, Enum.NormalId.Front, function(g)
		label(g, "▲ 2ND FLOOR", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), MAROON, Enum.Font.GothamBlack)
	end)

	-- red steps in front of the door
	box(t, "StepTop", -5, 0, TZ, 5, 1.4, TZ + 2, Color3.fromRGB(165, 45, 45), Enum.Material.CeramicTiles)
	box(t, "StepLow", -5, 0, TZ + 2, 5, 0.7, TZ + 4, Color3.fromRGB(165, 45, 45), Enum.Material.CeramicTiles)
	for _, x in ipairs({ -5.1, 5.1 }) do
		box(t, "StepRail", x - 0.1, 3.3, TZ + 0.2, x + 0.1, 3.5, TZ + 3.8, CREAM, Enum.Material.Metal, { CanCollide = false })
		for _, z in ipairs({ TZ + 0.3, TZ + 2, TZ + 3.7 }) do
			box(t, "StepRailPost", x - 0.1, 0, z - 0.1, x + 0.1, 3.4, z + 0.1, CREAM, Enum.Material.Metal, { CanCollide = false })
		end
	end

	-- yellow planter box with the school name, at the 2nd floor
	local planter = box(t, "Planter", -7.5, 12.6, TZ - 0.1, 7.5, 15.4, TZ + 3.4, YELLOW, Enum.Material.Plaster)
	box(t, "PlanterTrim", -7.6, 12.4, TZ - 0.1, 7.6, 12.8, TZ + 3.5, MAROON, Enum.Material.Plaster)
	box(t, "PlanterSoil", -7.2, 15.4, TZ + 0.2, 7.2, 15.5, TZ + 3.1, Color3.fromRGB(80, 55, 40), Enum.Material.Ground, { CanCollide = false })
	sign(planter, Enum.NormalId.Back, function(g)
		label(g, "HALLWAY LEGENDS NATIONAL HIGH SCHOOL", UDim2.fromScale(0.04, 0.3), UDim2.fromScale(0.92, 0.42), MAROON, Enum.Font.GothamBlack)
	end)
	local rng = Random.new(7)
	for i = 1, 16 do
		local x = -6.8 + (i - 1) * 0.9 + rng:NextNumber(-0.2, 0.2)
		local z = TZ + rng:NextNumber(0.8, 2.6)
		local r = rng:NextNumber(1.1, 1.7)
		local bush = part(t, "PlanterPlant", Vector3.new(r, r * 0.8, r), CFrame.new(x, 15.6 + r * 0.3, z), Color3.fromRGB(70, 130 + rng:NextInteger(0, 30), 60), Enum.Material.Grass, { CanCollide = false })
		bush.Shape = Enum.PartType.Ball
		if i % 3 == 0 then
			local fl = part(t, "PlanterFlower", Vector3.new(0.45, 0.45, 0.45), CFrame.new(x + 0.2, 15.6 + r * 0.7, z - 0.3), Color3.fromRGB(235, 90, 150), Enum.Material.SmoothPlastic, { CanCollide = false })
			fl.Shape = Enum.PartType.Ball
		end
	end
end

local function boards(model)
	local b = Instance.new("Model"); b.Name = "VisionMissionBoards"; b.Parent = model
	local zc = (ZBACK + ZWALL) / 2
	local items = {
		{ "VISION", "A school where every batchmate learns, grows and always finds the way back home.", 19.6, 25.6 },
		{ "MISSION", "To raise kind, brave and curious learners who lift up their families, their community and the Philippines.", 12.2, 18.4 },
		{ "WORKING PRINCIPLE", "Respect • Excellence • Bayanihan\nMaka-Diyos • Maka-tao • Makakalikasan • Makabansa", 4.4, 10.6 },
	}
	for _, it in ipairs(items) do
		local p = box(b, "Board_" .. it[1]:gsub(" ", ""), X0 - 0.35, it[3], zc - 7, X0 - 0.05, it[4], zc + 7, Color3.fromRGB(250, 236, 200), Enum.Material.SmoothPlastic)
		box(b, "BoardFrame", X0 - 0.3, it[3] - 0.2, zc - 7.2, X0 - 0.1, it[4] + 0.2, zc + 7.2, MAROON, Enum.Material.Wood)
		sign(p, Enum.NormalId.Left, function(g)
			label(g, it[1], UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.26), Color3.fromRGB(190, 30, 40), Enum.Font.GothamBlack)
			label(g, it[2], UDim2.fromScale(0.07, 0.36), UDim2.fromScale(0.86, 0.58), Color3.fromRGB(60, 40, 35), Enum.Font.GothamMedium)
		end)
	end
end

local function flag(model)
	local f = Instance.new("Model"); f.Name = "Flagpole"; f.Parent = model
	local x0, z0 = 14, -168
	box(f, "FlagBase", x0 - 1.6, 0, z0 - 1.6, x0 + 1.6, 0.8, z0 + 1.6, Color3.fromRGB(190, 185, 175), Enum.Material.Concrete)
	local pole = part(f, "Pole", Vector3.new(24, 0.35, 0.35), CFrame.new(x0, 12.8, z0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 235, 235), Enum.Material.Metal)
	pole.Shape = Enum.PartType.Cylinder
	local knob = part(f, "PoleTop", Vector3.new(0.7, 0.7, 0.7), CFrame.new(x0, 25, z0), Color3.fromRGB(220, 185, 80), Enum.Material.Metal)
	knob.Shape = Enum.PartType.Ball
	-- Philippine flag: blue over red, white triangle with the sun at the pole side
	local fx = x0 + 0.2
	local L, H = 6, 3
	local top = 24.2
	box(f, "FlagBlue", fx, top - H / 2, z0 - 0.06, fx + L, top, z0 + 0.06, Color3.fromRGB(0, 56, 168), Enum.Material.Fabric, { CanCollide = false })
	box(f, "FlagRed", fx, top - H, z0 - 0.06, fx + L, top - H / 2, z0 + 0.06, Color3.fromRGB(206, 17, 38), Enum.Material.Fabric, { CanCollide = false })
	local tl = H * 0.87
	for _, s in ipairs({ 1, -1 }) do
		local w = Instance.new("WedgePart")
		w.Name = "FlagWhite"
		w.Anchored = true
		w.CanCollide = false
		w.Size = Vector3.new(0.16, H / 2, tl)
		local cf = CFrame.new(fx + tl / 2, top - H / 2 + s * H / 4, z0) * CFrame.Angles(0, math.rad(-90), 0)
		if s < 0 then cf = cf * CFrame.Angles(0, 0, math.pi) end
		w.CFrame = cf
		w.Color = Color3.fromRGB(250, 250, 250)
		w.Material = Enum.Material.Fabric
		w.Parent = f
	end
	local sun = part(f, "FlagSun", Vector3.new(0.2, 0.7, 0.7), CFrame.new(fx + tl * 0.33, top - H / 2, z0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(250, 205, 40), Enum.Material.SmoothPlastic, { CanCollide = false })
	sun.Shape = Enum.PartType.Cylinder
end

------------------------------------------------------------------ run / undo

function M.run()
	local campus = workspace.School.Campus
	local b = campus:FindFirstChild("BackBuilding")
	assert(b, "BackBuilding not found")
	assert(not b:GetAttribute("BBR_Done"), "already redesigned (call undo() first)")

	-- 1) backup
	local backupFolder = ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	backupFolder.Name = "MapBackup"
	backupFolder.Parent = ServerStorage
	local old = backupFolder:FindFirstChild("BackBuilding_Original")
	if old then old:Destroy() end
	local copy = b:Clone()
	copy.Name = "BackBuilding_Original"
	copy.Parent = backupFolder

	-- 2) remove the old solid body and the old balcony bands
	for _, n in ipairs({ "Body", "FloorBand", "Railing", "RailingInside" }) do
		local p = b:FindFirstChild(n)
		if p then p:Destroy() end
	end

	-- 3) new classroom block (thinner: the corridor is in front of it)
	box(b, "Body", X0, 0, ZBACK, X1, EAVE, ZWALL, YELLOW, Enum.Material.Plaster)
	local base = b:FindFirstChild("Base")
	if base then base.Color = MAROON end
	-- maroon bands around the back and the ends
	box(b, "BackBand", X0 - 0.3, 13, ZBACK - 0.35, X1 + 0.3, 14.2, ZBACK + 0.2, MAROON, Enum.Material.Plaster)
	box(b, "BackFrieze", X0 - 0.3, 25.6, ZBACK - 0.35, X1 + 0.3, 26.9, ZBACK + 0.2, MAROON, Enum.Material.Plaster)
	box(b, "EastBand", X1 - 0.2, 13, ZBACK - 0.3, X1 + 0.35, 14.2, ZWALL, MAROON, Enum.Material.Plaster)
	box(b, "EastFrieze", X1 - 0.2, 25.6, ZBACK - 0.3, X1 + 0.35, 26.9, ZWALL, MAROON, Enum.Material.Plaster)
	box(b, "WestFrieze", X0 - 0.4, 25.6, ZBACK - 0.3, X0 + 0.2, 26.9, ZWALL, MAROON, Enum.Material.Plaster)

	-- 4) windows: front ones move back onto the corridor wall; some become doors; west end ones make room for the boards
	local doorsMade = {}
	for _, p in ipairs(b:GetChildren()) do
		if p:IsA("BasePart") and p.Name:match("^Window") then
			local pos = p.Position
			if math.abs(pos.X - X0) < 1 then
				p:Destroy()                                   -- west end: boards go here
			elseif math.abs(pos.X - X1) < 1 then
				if pos.Z > ZWALL - 0.5 then p:Destroy() end   -- east end window that would sit in the corridor
			elseif pos.Z > -192.5 then
				local floorY = pos.Y > 12 and SLAB_TOP + 0.15 or 1.8
				local slot = math.floor(pos.X + 0.5)
				if DOOR_SLOTS[slot] or math.abs(pos.X) < 6.5 then
					p:Destroy()
					local room = DOOR_SLOTS[slot] and ((floorY > 5 and 200 or 100) + DOOR_SLOTS[slot])
					if room and not doorsMade[room] then
						doorsMade[room] = true
						door(b, slot, floorY, room)
					end
				else
					p.CFrame = p.CFrame - Vector3.new(0, 0, 8)
				end
			end
		end
	end

	-- 5) roof: yellow gable ends
	for _, g in ipairs(b.Roof:GetChildren()) do
		if g.Name == "Gable" then g.Color = YELLOW end
	end

	corridor(b)
	tower(b)
	boards(b)
	flag(b)

	b:SetAttribute("BBR_Done", true)
	return "redesigned"
end

function M.undo()
	local backup = ServerStorage:FindFirstChild("MapBackup") and ServerStorage.MapBackup:FindFirstChild("BackBuilding_Original")
	assert(backup, "no backup found")
	local campus = workspace.School.Campus
	local cur = campus:FindFirstChild("BackBuilding")
	if cur then cur:Destroy() end
	local restored = backup:Clone()
	restored.Name = "BackBuilding"
	restored.Parent = campus
	return "restored"
end

return M
