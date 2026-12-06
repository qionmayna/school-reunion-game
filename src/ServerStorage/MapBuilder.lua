--[[
  MapBuilder  (a ModuleScript)  -  our own building toolbox
  ---------------------------------------------------------------
  Every building, sign, tree and table in the school is made by the
  functions in this file. No Toolbox / free models are used.

  Luau basics you will see here:
  * A Part is a block. It has a Size (width, height, depth), a Position
    (x, y, z), a Color and a Material (Wood, Grass, Glass ...).
  * x = left/right, y = up/down, z = front/back.
    The front gate is on the +z side, the court is far on the -z side.
  * Anchored = true means the part stays put (gravity can't drop it).
  * A CFrame is a position AND a rotation together.
    CFrame.Angles(x, y, z) turns something; math.rad(90) means 90 degrees.
  * A function is a recipe: give it ingredients (arguments), it does a job.
  * A table { ... } is a list or a bag of named settings.

  A ModuleScript only runs when another script asks for it with
  require(). At the bottom it returns the table "Builder" with all our recipes.
]]

local Builder = {}

-- Our school colors, saved once so every part uses the same shades.
Builder.Colors = {
	Cream      = Color3.fromRGB(240, 225, 190),
	Purple     = Color3.fromRGB(110, 55, 160),
	DarkPurple = Color3.fromRGB(70, 35, 110),
	Red        = Color3.fromRGB(200, 45, 50),
	Green      = Color3.fromRGB(40, 140, 80),
	Blue       = Color3.fromRGB(45, 95, 185),
	Orange     = Color3.fromRGB(235, 110, 35),
	Yellow     = Color3.fromRGB(250, 200, 50),
	Wood       = Color3.fromRGB(175, 120, 70),
	DarkWood   = Color3.fromRGB(105, 65, 40),
	FloorTile  = Color3.fromRGB(235, 225, 210),
	Grass      = Color3.fromRGB(95, 160, 70),
	Leaf       = Color3.fromRGB(50, 130, 55),
	Path       = Color3.fromRGB(205, 195, 180),
	Iron       = Color3.fromRGB(45, 45, 50),
	Glass      = Color3.fromRGB(150, 195, 225),
	White      = Color3.fromRGB(255, 255, 255),
}
local C = Builder.Colors

Builder.FLOOR_TOP = 0.5    -- floors are 0.5 studs thick, sitting on the grass
Builder.WALL_HEIGHT = 14   -- how tall the walls are
Builder.DOOR_HEIGHT = 9    -- how tall door openings are

------------------------------------------------------------------
-- BASIC PIECES
------------------------------------------------------------------

-- part{...}: make one anchored block. We pass a table of settings.
function Builder.part(settings)
	local p = Instance.new(settings.Class or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = settings.Name or "Part"
	if settings.Shape then p.Shape = settings.Shape end
	p.Size = settings.Size
	if settings.CFrame then
		p.CFrame = settings.CFrame
	else
		p.Position = settings.Position
	end
	p.Color = settings.Color or C.Cream
	p.Material = settings.Material or Enum.Material.SmoothPlastic
	p.Transparency = settings.Transparency or 0
	if settings.CanCollide ~= nil then p.CanCollide = settings.CanCollide end
	p.Parent = settings.Parent
	return p
end

-- folder(name, parent): a Folder is just a box to keep things tidy.
function Builder.folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- model(name, parent): a Model groups parts that belong together (one table, one tree).
function Builder.model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- floor(...): a flat floor from corner (x1, z1) to corner (x2, z2).
function Builder.floor(parent, x1, z1, x2, z2, color, material, name)
	return Builder.part{
		Name = name or "Floor",
		Size = Vector3.new(math.abs(x2 - x1), 0.5, math.abs(z2 - z1)),
		Position = Vector3.new((x1 + x2) / 2, 0.25, (z1 + z2) / 2),
		Color = color or C.FloorTile,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	}
end

------------------------------------------------------------------
-- WALLS, WINDOWS, PILLARS, ROOFS
------------------------------------------------------------------

-- window(): a glass pane in a dark frame, with a cream sill underneath.
-- It pokes out a little on BOTH sides of the wall, so it shows inside and outside.
function Builder.window(parent, cf, width, height)
	Builder.part{ Name = "WindowFrame", Size = Vector3.new(width + 0.6, height + 0.6, 1.3),
		CFrame = cf, Color = C.Iron, Parent = parent }
	Builder.part{ Name = "WindowGlass", Size = Vector3.new(width, height, 1.4),
		CFrame = cf, Color = C.Glass, Material = Enum.Material.Glass, Parent = parent }
	Builder.part{ Name = "WindowBar", Size = Vector3.new(0.3, height, 1.5),
		CFrame = cf, Color = C.Iron, Parent = parent }
	Builder.part{ Name = "WindowSill", Size = Vector3.new(width + 1.2, 0.4, 1.9),
		CFrame = cf * CFrame.new(0, -height / 2 - 0.4, 0), Color = C.White, Parent = parent }
end

--[[
  wall(parent, axis, fixed, from, to, gaps, withWindows)
  Builds a cream wall with a purple baseboard and a purple stripe on top.
  * axis "X": the wall runs left-right, at z = fixed, from x = from to x = to
  * axis "Z": the wall runs front-back, at x = fixed, from z = from to z = to
  * gaps: door openings, like { {-5, 5} } = a doorway from -5 to 5
  * withWindows: true = add windows every 12 studs (but not over doors)
]]
function Builder.wall(parent, axis, fixed, from, to, gaps, withWindows)
	gaps = gaps or {}
	local base = Builder.FLOOR_TOP
	local top = base + Builder.WALL_HEIGHT

	-- toCF(): turns "distance along the wall" + height into a real CFrame
	local function toCF(along, y)
		if axis == "X" then
			return CFrame.new(along, y, fixed)
		end
		return CFrame.new(fixed, y, along) * CFrame.Angles(0, math.rad(90), 0)
	end

	-- piece(): one straight slice of wall between s and e, from height y0 to y1
	local function piece(s, e, y0, y1, name, color, thick)
		if e - s <= 0.01 then return end
		Builder.part{ Name = name, Size = Vector3.new(e - s, y1 - y0, thick),
			CFrame = toCF((s + e) / 2, (y0 + y1) / 2), Color = color, Parent = parent }
	end

	local function solid(s, e)
		piece(s, e, base, top, "Wall", C.Cream, 1)
		piece(s, e, base, base + 1.2, "Baseboard", C.Purple, 1.3)
	end

	table.sort(gaps, function(a, b) return a[1] < b[1] end)
	local cursor = from
	for _, gap in ipairs(gaps) do
		solid(cursor, gap[1])
		piece(gap[1], gap[2], base + Builder.DOOR_HEIGHT, top, "AboveDoor", C.Cream, 1)
		-- purple door frame: two posts and a beam
		piece(gap[1] - 0.6, gap[1], base, base + Builder.DOOR_HEIGHT, "DoorFrame", C.Purple, 1.4)
		piece(gap[2], gap[2] + 0.6, base, base + Builder.DOOR_HEIGHT, "DoorFrame", C.Purple, 1.4)
		piece(gap[1] - 0.6, gap[2] + 0.6, base + Builder.DOOR_HEIGHT, base + Builder.DOOR_HEIGHT + 0.6, "DoorFrame", C.Purple, 1.4)
		cursor = gap[2]
	end
	solid(cursor, to)
	piece(from, to, top - 1.2, top, "Trim", C.Purple, 1.4)

	if withWindows then
		local count = math.floor((to - from) / 12)
		for i = 1, count do
			local along = from + (to - from) * (i - 0.5) / count
			local blocked = false
			for _, gap in ipairs(gaps) do
				if along > gap[1] - 5 and along < gap[2] + 5 then blocked = true end
			end
			if not blocked then
				Builder.window(parent, toCF(along, base + 7), 6, 5)
			end
		end
	end
end

-- pillar(): a square cream pillar with a purple foot and cap (building corners, gate).
function Builder.pillar(parent, x, z, height, width)
	height = height or Builder.WALL_HEIGHT + 0.5
	width = width or 2.4
	Builder.part{ Name = "Pillar", Size = Vector3.new(width, height, width),
		Position = Vector3.new(x, height / 2, z), Color = C.Cream, Parent = parent }
	Builder.part{ Name = "PillarFoot", Size = Vector3.new(width + 0.5, 2, width + 0.5),
		Position = Vector3.new(x, 1, z), Color = C.Purple, Parent = parent }
	Builder.part{ Name = "PillarCap", Size = Vector3.new(width + 0.5, 0.8, width + 0.5),
		Position = Vector3.new(x, height + 0.4, z), Color = C.Purple, Parent = parent }
end

--[[
  gableRoof(): a pitched roof (like a tent) over a room from (x1,z1) to (x2,z2).
  Two sloped slabs meet at the top line (the "ridge"). Triangles close the ends.
  math.tan and math.cos are used to work out how high and how long the slopes are.
]]
function Builder.gableRoof(parent, x1, z1, x2, z2, color, overhang, pitchDegrees, baseHeight)
	overhang = overhang or 2
	local pitch = math.rad(pitchDegrees or 20)
	local minX, maxX = math.min(x1, x2), math.max(x1, x2)
	local minZ, maxZ = math.min(z1, z2), math.max(z1, z2)
	local width, depth = maxX - minX, maxZ - minZ
	local yBase = baseHeight or (Builder.FLOOR_TOP + Builder.WALL_HEIGHT)

	-- the ridge runs along the LONGER side of the room
	local ridgeAlongZ = depth >= width
	local span = ridgeAlongZ and width or depth
	local length = ridgeAlongZ and depth or width
	local half = span / 2 + overhang
	local rise = (span / 2) * math.tan(pitch)

	local center = CFrame.new((minX + maxX) / 2, yBase, (minZ + maxZ) / 2)
	if not ridgeAlongZ then center = center * CFrame.Angles(0, math.rad(90), 0) end

	local roof = Builder.model("Roof", parent)
	for _, side in ipairs({ -1, 1 }) do
		Builder.part{ Name = "RoofSlope", Size = Vector3.new(half / math.cos(pitch), 1, length + overhang * 2),
			CFrame = center * CFrame.new(side * half / 2, rise - half * math.tan(pitch) / 2 + 0.5, 0)
				* CFrame.Angles(0, 0, -side * pitch),
			Color = color, Material = Enum.Material.DiamondPlate, Parent = roof }
		-- the triangle ends (gables), made from two WedgeParts each
		for _, endSide in ipairs({ -1, 1 }) do
			Builder.part{ Class = "WedgePart", Name = "Gable", Size = Vector3.new(1, rise, span / 2),
				CFrame = center * CFrame.new(side * span / 4, rise / 2, endSide * (length / 2))
					* CFrame.Angles(0, -side * math.rad(90), 0),
				Color = C.Cream, Parent = roof }
		end
	end
	Builder.part{ Name = "Ridge", Size = Vector3.new(1.6, 0.8, length + overhang * 2),
		CFrame = center * CFrame.new(0, rise + 0.9, 0), Color = C.White, Parent = roof }
	return roof
end

------------------------------------------------------------------
-- SIGNS AND LIGHTS
------------------------------------------------------------------

--[[
  sign(parent, text, position, facing, size, background, textColor)
  A rounded purple sign with a white outline, like in the concept art.
  "facing" = the direction the words point, e.g. Vector3.new(0, 0, 1) faces the gate.
  The look comes from a SurfaceGui with a Frame, UICorner (round corners)
  and UIStroke (outline). Returns the part AND the TextLabel, so a script
  can change the words later (for example the tag timer).
]]
function Builder.sign(parent, text, position, facing, size, background, textColor)
	size = size or Vector2.new(12, 3)
	local board = Builder.part{
		Name = "Sign",
		Size = Vector3.new(size.X, size.Y, 0.2),
		CFrame = CFrame.lookAt(position, position + facing),
		Transparency = 1, CanCollide = false, Parent = parent,
	}
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0          -- signs stay bright, even in the dark
	gui.Parent = board

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -8, 1, -8)
	frame.Position = UDim2.fromOffset(4, 4)
	frame.BackgroundColor3 = background or C.Purple
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.White
	stroke.Thickness = 4
	stroke.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(0.9, 0.78)
	label.Position = UDim2.fromScale(0.05, 0.11)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = textColor or C.White
	label.Parent = frame
	return board, label
end

-- lamp(): a glowing ceiling light so rooms aren't dark under the roof.
function Builder.lamp(parent, position, range)
	local p = Builder.part{ Name = "CeilingLamp", Size = Vector3.new(5, 0.3, 2),
		Position = position, Color = Color3.fromRGB(255, 245, 225),
		Material = Enum.Material.Neon, CanCollide = false, Parent = parent }
	local light = Instance.new("PointLight")
	light.Range = range or 28
	light.Brightness = 1
	light.Color = Color3.fromRGB(255, 235, 200)
	light.Parent = p
	return p
end

-- lampPost(): an outdoor street light.
function Builder.lampPost(parent, x, z)
	local m = Builder.model("LampPost", parent)
	Builder.part{ Name = "Post", Size = Vector3.new(0.6, 11, 0.6), Position = Vector3.new(x, 5.5, z), Color = C.Iron, Parent = m }
	Builder.part{ Name = "Base", Size = Vector3.new(1.4, 1, 1.4), Position = Vector3.new(x, 0.5, z), Color = C.Iron, Parent = m }
	local bulb = Builder.part{ Name = "Bulb", Size = Vector3.new(1.4, 1.6, 1.4), Position = Vector3.new(x, 11.6, z),
		Color = Color3.fromRGB(255, 225, 160), Material = Enum.Material.Neon, Parent = m }
	Builder.part{ Name = "Hat", Size = Vector3.new(2, 0.4, 2), Position = Vector3.new(x, 12.6, z), Color = C.Iron, Parent = m }
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Color = Color3.fromRGB(255, 220, 160)
	light.Parent = bulb
	return m
end

------------------------------------------------------------------
-- OUTSIDE: FENCES, PLANTS, TREES
------------------------------------------------------------------

-- fence(): a low cream wall with iron railings and purple posts.
function Builder.fence(parent, axis, fixed, from, to)
	local m = Builder.model("Fence", parent)
	local function at(along, y)
		if axis == "X" then return Vector3.new(along, y, fixed) end
		return Vector3.new(fixed, y, along)
	end
	local len = to - from
	local size = (axis == "X") and Vector3.new(len, 2.5, 1.2) or Vector3.new(1.2, 2.5, len)
	Builder.part{ Name = "LowWall", Size = size, Position = at((from + to) / 2, 1.25), Color = C.Cream, Parent = m }
	local railSize = (axis == "X") and Vector3.new(len, 0.3, 0.3) or Vector3.new(0.3, 0.3, len)
	Builder.part{ Name = "Rail", Size = railSize, Position = at((from + to) / 2, 5), Color = C.Iron, Parent = m }
	for a = from + 1, to - 1, 1.2 do
		Builder.part{ Name = "Bar", Size = Vector3.new(0.2, 2.6, 0.2), Position = at(a, 3.8), Color = C.Iron, Parent = m }
	end
	local posts = math.max(1, math.floor(len / 14))
	for i = 0, posts do
		local a = from + len * i / posts
		Builder.part{ Name = "Post", Size = Vector3.new(2, 6, 2), Position = at(a, 3), Color = C.Purple, Parent = m }
		Builder.part{ Name = "PostCap", Size = Vector3.new(2.4, 0.5, 2.4), Position = at(a, 6.25), Color = C.Cream, Parent = m }
	end
	return m
end

-- bush(): a round green bush with a few red flowers on it.
function Builder.bush(parent, x, z, size, flowerColor)
	size = size or 4
	local m = Builder.model("Bush", parent)
	local offsets = { Vector3.new(0, 0, 0), Vector3.new(size * 0.4, -0.3, 0.2), Vector3.new(-size * 0.35, -0.4, -0.2) }
	for i, o in ipairs(offsets) do
		local s = size * (i == 1 and 1 or 0.75)
		Builder.part{ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s),
			Position = Vector3.new(x, size * 0.4, z) + o, Color = C.Leaf, Material = Enum.Material.Grass, Parent = m }
	end
	if flowerColor then
		for i = 1, 5 do
			local angle = i * 1.3
			Builder.part{ Name = "Blossom", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8),
				Position = Vector3.new(x + math.cos(angle) * size * 0.45, size * 0.55 + (i % 2) * 0.6, z + math.sin(angle) * size * 0.45),
				Color = flowerColor, CanCollide = false, Parent = m }
		end
	end
	return m
end

-- pottedPlant(): a white pot with a leafy plant (for inside the rooms).
function Builder.pottedPlant(parent, x, z, y)
	y = y or Builder.FLOOR_TOP
	local m = Builder.model("PottedPlant", parent)
	Builder.part{ Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new(x, y + 1, z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.White, Parent = m }
	for i = 1, 5 do
		local turn = math.rad(i * 72)
		Builder.part{ Name = "Leaf", Size = Vector3.new(0.6, 0.2, 3),
			CFrame = CFrame.new(x, y + 2.6, z) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0.4, -1.1) * CFrame.Angles(math.rad(35), 0, 0),
			Color = C.Leaf, CanCollide = false, Parent = m }
	end
	Builder.part{ Name = "Center", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4),
		Position = Vector3.new(x, y + 2.5, z), Color = C.Leaf, CanCollide = false, Parent = m }
	return m
end

-- palm(): a palm tree with a curved trunk and 8 drooping leaves.
function Builder.palm(parent, x, z, height)
	height = height or 7
	local m = Builder.model("PalmTree", parent)
	local y = 0
	local lean = 0
	for i = 1, height do
		lean = lean + i * 0.06   -- each piece leans a little more, so the trunk curves
		Builder.part{ Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.1, 1.8 - i * 0.05, 1.8 - i * 0.05),
			CFrame = CFrame.new(x + lean, y + 1.5, z) * CFrame.Angles(0, 0, math.rad(90)),
			Color = (i % 2 == 0) and C.Wood or C.DarkWood, Material = Enum.Material.Wood, Parent = m }
		y = y + 3
	end
	local top = Vector3.new(x + lean, y + 0.3, z)
	for i = 1, 8 do
		local turn = math.rad(i * 45)
		Builder.part{ Name = "Leaf", Size = Vector3.new(2, 0.3, 6),
			CFrame = CFrame.new(top) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0.2, -3) * CFrame.Angles(math.rad(-15), 0, 0),
			Color = C.Leaf, Material = Enum.Material.Grass, CanCollide = false, Parent = m }
		Builder.part{ Name = "LeafTip", Size = Vector3.new(1.4, 0.3, 5),
			CFrame = CFrame.new(top) * CFrame.Angles(0, turn, 0) * CFrame.new(0, -1.3, -7.6) * CFrame.Angles(math.rad(-40), 0, 0),
			Color = C.Leaf, Material = Enum.Material.Grass, CanCollide = false, Parent = m }
	end
	for i = 1, 3 do
		Builder.part{ Name = "Coconut", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1),
			Position = top + Vector3.new(math.cos(i * 2.1) * 0.9, -0.9, math.sin(i * 2.1) * 0.9), Color = C.DarkWood, Parent = m }
	end
	return m
end

-- shadeTree(): a round leafy tree (the green trees in the concept art).
function Builder.shadeTree(parent, x, z)
	local m = Builder.model("ShadeTree", parent)
	Builder.part{ Name = "Trunk", Size = Vector3.new(1.6, 9, 1.6), Position = Vector3.new(x, 4.5, z), Color = C.DarkWood, Material = Enum.Material.Wood, Parent = m }
	for _, o in ipairs({ Vector3.new(0, 11, 0), Vector3.new(3, 9.5, 1), Vector3.new(-3, 9.5, -1), Vector3.new(1, 9.5, -3), Vector3.new(-1, 10, 3) }) do
		Builder.part{ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7),
			Position = Vector3.new(x, 0, z) + o, Color = C.Leaf, Material = Enum.Material.Grass, Parent = m }
	end
	return m
end

------------------------------------------------------------------
-- FURNITURE
------------------------------------------------------------------

-- tableWithBenches(): a long table with a bench on each side.
function Builder.tableWithBenches(parent, x, z, tableColor, benchColor)
	local m = Builder.model("Table", parent)
	local b = Builder.FLOOR_TOP
	Builder.part{ Name = "TableTop", Size = Vector3.new(10, 0.5, 4), Position = Vector3.new(x, b + 3, z), Color = tableColor, Material = Enum.Material.Wood, Parent = m }
	for _, dx in ipairs({ -4, 4 }) do
		Builder.part{ Name = "TableLeg", Size = Vector3.new(0.5, 2.75, 3), Position = Vector3.new(x + dx, b + 1.375, z), Color = C.Iron, Parent = m }
	end
	for _, dz in ipairs({ -3.5, 3.5 }) do
		Builder.part{ Name = "Bench", Size = Vector3.new(10, 0.5, 1.6), Position = Vector3.new(x, b + 1.75, z + dz), Color = benchColor, Parent = m }
		Builder.part{ Name = "BenchLegs", Size = Vector3.new(8, 1.5, 0.4), Position = Vector3.new(x, b + 0.75, z + dz), Color = C.Iron, Parent = m }
	end
	return m
end

-- bookshelf(): a tall wooden shelf full of colorful books.
-- cf says where the shelf stands and which way the books face.
function Builder.bookshelf(parent, cf, length)
	local m = Builder.model("Bookshelf", parent)
	local colors = { C.Red, C.Blue, C.Green, C.Orange, C.Purple, C.Yellow }
	Builder.part{ Name = "Back", Size = Vector3.new(length, 9, 0.4), CFrame = cf * CFrame.new(0, 4.5, 0.8), Color = C.DarkWood, Material = Enum.Material.Wood, Parent = m }
	for _, sx in ipairs({ -1, 1 }) do
		Builder.part{ Name = "Side", Size = Vector3.new(0.4, 9, 2), CFrame = cf * CFrame.new(sx * (length / 2 - 0.2), 4.5, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = m }
	end
	for row = 0, 3 do
		Builder.part{ Name = "Shelf", Size = Vector3.new(length, 0.3, 2), CFrame = cf * CFrame.new(0, 0.15 + row * 2.2, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = m }
		local x = -length / 2 + 0.6
		local n = row
		while x < length / 2 - 0.9 do
			n = n + 1
			local w = 0.45 + (n % 3) * 0.15
			local h = 1.4 + (n % 2) * 0.35
			Builder.part{ Name = "Book", Size = Vector3.new(w, h, 1.5),
				CFrame = cf * CFrame.new(x + w / 2, 0.3 + row * 2.2 + h / 2, 0.1), Color = colors[n % #colors + 1], Parent = m }
			x = x + w + 0.08
		end
	end
	Builder.part{ Name = "TopShelf", Size = Vector3.new(length, 0.3, 2), CFrame = cf * CFrame.new(0, 9, 0), Color = C.Wood, Material = Enum.Material.Wood, Parent = m }
	return m
end

return Builder
