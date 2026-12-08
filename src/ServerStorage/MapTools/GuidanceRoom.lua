--[[
  GuidanceRoom  (ModuleScript in ServerStorage > MapTools)
  Turns the "Locked Classrooms" building (x 10..50, z -60..0) into the
  Guidance Office:
   - Room A (north half) = GUIDANCE OFFICE: Ma'am Grace's desk (the counselor
     NPC stands behind it, made by ServerScriptService > GuidanceServer),
     2 visitor chairs, a sofa with a coffee table, posters, certificates,
     a filing cabinet, a bookshelf, plants and the "Top Memory Keepers" board
   - Room B (south half) = SLAM BOOK CORNER: a table with slam books you can
     write in, chairs, bean bags, 2 big "Slam Book Wall" boards, fairy lights
   - a doorway between the two rooms
   - the padlocked doors become doors that open by themselves
     (tag "ClassroomDoor", moved by ServerScriptService > ClassroomDoors)
   - the outside sign says GUIDANCE OFFICE, the hallway signs too
  The old desks, chalkboards, decorations and locked doors are kept in
  ServerStorage > MapBackup > Guidance_Original.

  Run in the Command Bar:
    require(game.ServerStorage.MapTools.GuidanceRoom).run()
  Undo:
    require(game.ServerStorage.MapTools.GuidanceRoom).undo()
]]

local CollectionService = game:GetService("CollectionService")

local M = {}

local FY = 0.45      -- floor top
local CEIL = 14.45

local WOOD = Color3.fromRGB(150, 100, 60)
local DARK_WOOD = Color3.fromRGB(95, 62, 40)
local TEAL = Color3.fromRGB(60, 140, 140)
local SAGE = Color3.fromRGB(150, 190, 160)
local CREAM = Color3.fromRGB(246, 240, 226)
local WHITE = Color3.fromRGB(250, 250, 250)
local BLACK = Color3.fromRGB(28, 28, 32)
local GREY = Color3.fromRGB(150, 155, 162)
local MAROON = Color3.fromRGB(128, 28, 40)
local GOLD = Color3.fromRGB(245, 190, 60)
local PINK = Color3.fromRGB(240, 130, 170)
local PURPLE = Color3.fromRGB(120, 80, 170)
local SKY = Color3.fromRGB(110, 170, 230)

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

local function seat(parent, name, size, cf, color, material)
	local s = Instance.new("Seat")
	s.Name = name
	s.Anchored = true
	s.Size = size
	s.CFrame = cf
	s.Color = color
	s.Material = material or Enum.Material.Fabric
	s.TopSurface = Enum.SurfaceType.Smooth
	s.Parent = parent
	return s
end

local function gui(p, face, ppS)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppS or 40
	g.LightInfluence = 0
	g.Parent = p
	return g
end

local function frame(parent, color, props)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	for k, v in pairs(props or {}) do f[k] = v end
	f.Parent = parent
	return f
end

local function text(parent, str, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = WHITE
	l.TextScaled = true
	l.Text = str
	for k, v in pairs(props or {}) do l[k] = v end
	l.Parent = parent
	return l
end

-- a flat poster: color background, big title, small line under it
local function poster(parent, name, size, cf, face, bg, title, sub, fg)
	local p = deco(parent, name, size, cf, bg)
	local g = gui(p, face, 40)
	local f = frame(g, bg)
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = 8
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = f
	text(f, title, { Size = UDim2.fromScale(0.9, sub and 0.55 or 0.8), Position = UDim2.fromScale(0.05, 0.08), TextColor3 = fg or WHITE })
	if sub then
		text(f, sub, { Size = UDim2.fromScale(0.86, 0.25), Position = UDim2.fromScale(0.07, 0.66), TextColor3 = fg or WHITE, Font = Enum.Font.GothamMedium })
	end
	return p
end

local function plant(parent, x, z, h)
	h = h or 3
	local pot = deco(parent, "PlantPot", Vector3.new(1.4, 1.6, 1.4), CFrame.new(x, FY + 0.8, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 110, 70), Enum.Material.Slate)
	pot.Shape = Enum.PartType.Cylinder
	pot.CanCollide = true
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local leaf = deco(parent, "Leaf", Vector3.new(0.9, h * 0.7, 0.35), CFrame.new(x + math.cos(a) * 0.35, FY + 1.6 + h * 0.3, z + math.sin(a) * 0.35) * CFrame.Angles(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), Color3.fromRGB(60, 140, 70), Enum.Material.Grass)
		leaf.Shape = Enum.PartType.Ball
	end
end

------------------------------------------------------------------------
-- Room A: Guidance Office  (x 10..50, z -30..0)
------------------------------------------------------------------------
local function buildOffice(F)
	-- soft sage paint on the walls (thin panels on the inside faces)
	deco(F, "Paint", Vector3.new(38.8, 13.9, 0.06), CFrame.new(30, FY + 6.95, -0.53), SAGE, Enum.Material.Plaster)
	deco(F, "Paint", Vector3.new(16, 13.9, 0.06), CFrame.new(18, FY + 6.95, -29.47), SAGE, Enum.Material.Plaster)
	deco(F, "Paint", Vector3.new(16, 13.9, 0.06), CFrame.new(42, FY + 6.95, -29.47), SAGE, Enum.Material.Plaster)
	-- rug
	deco(F, "Rug", Vector3.new(18, 0.05, 14), CFrame.new(30, FY + 0.03, -15), Color3.fromRGB(70, 110, 150), Enum.Material.Fabric)
	deco(F, "RugBorder", Vector3.new(18.6, 0.04, 14.6), CFrame.new(30, FY + 0.02, -15), CREAM, Enum.Material.Fabric)

	-- counselor's desk (Ma'am Grace stands behind it at x 46.6, facing the door)
	part(F, "DeskTop", Vector3.new(3.4, 0.3, 7.6), Vector3.new(43, 3.15, -15), WOOD, Enum.Material.Wood)
	local front = part(F, "DeskFront", Vector3.new(0.25, 2.6, 7.4), Vector3.new(41.45, 1.75, -15), DARK_WOOD, Enum.Material.Wood)
	local g = gui(front, Enum.NormalId.Left, 40)
	text(g, "GUIDANCE & COUNSELING", { Size = UDim2.fromScale(0.86, 0.3), Position = UDim2.fromScale(0.07, 0.35), TextColor3 = GOLD })
	for _, z in ipairs({ -18.4, -11.6 }) do
		part(F, "DeskSide", Vector3.new(3.2, 2.6, 0.25), Vector3.new(43, 1.75, z), DARK_WOOD, Enum.Material.Wood)
	end
	-- things on the desk
	deco(F, "Monitor", Vector3.new(0.2, 1.4, 2.3), CFrame.new(44.2, 4.25, -16.6), BLACK)
	local screen = deco(F, "MonitorScreen", Vector3.new(0.05, 1.2, 2.1), CFrame.new(44.08, 4.25, -16.6), Color3.fromRGB(90, 160, 220), Enum.Material.Neon)
	deco(F, "MonitorStand", Vector3.new(0.6, 0.6, 0.4), CFrame.new(44.3, 3.55, -16.6), BLACK)
	deco(F, "Keyboard", Vector3.new(0.8, 0.08, 1.8), CFrame.new(43.2, 3.34, -16.4), Color3.fromRGB(60, 60, 66))
	local plate = deco(F, "NamePlate", Vector3.new(0.2, 0.6, 2.4), CFrame.new(41.75, 3.6, -13.8), DARK_WOOD, Enum.Material.Wood)
	local pg = gui(plate, Enum.NormalId.Left, 60)
	frame(pg, DARK_WOOD)
	text(pg, "Ma'am Grace\nGuidance Counselor", { TextColor3 = GOLD, Size = UDim2.fromScale(0.94, 0.9), Position = UDim2.fromScale(0.03, 0.05) })
	deco(F, "TissueBox", Vector3.new(0.8, 0.6, 1.1), CFrame.new(42.4, 3.6, -11.9), Color3.fromRGB(150, 200, 230))
	deco(F, "Tissue", Vector3.new(0.3, 0.35, 0.4), CFrame.new(42.4, 4.05, -11.9), WHITE)
	local cup = deco(F, "PenCup", Vector3.new(0.6, 0.45, 0.45), CFrame.new(43.6, 3.6, -12.6) * CFrame.Angles(0, 0, math.rad(90)), MAROON)
	cup.Shape = Enum.PartType.Cylinder
	for i, c in ipairs({ SKY, GOLD, PINK }) do
		deco(F, "Folder", Vector3.new(1.4, 0.08, 1.9), CFrame.new(43.3, 3.32 + i * 0.09, -13.9) * CFrame.Angles(0, math.rad(i * 6), 0), c)
	end
	-- visitor chairs facing the desk
	for _, z in ipairs({ -17.2, -12.8 }) do
		seat(F, "VisitorChair", Vector3.new(1.9, 0.35, 1.9), CFrame.new(38.7, 2.0, z) * CFrame.Angles(0, math.rad(-90), 0), TEAL)
		part(F, "ChairBack", Vector3.new(0.3, 2.2, 1.9), Vector3.new(37.7, 3.2, z), TEAL, Enum.Material.Fabric)
		part(F, "ChairLegs", Vector3.new(1.4, 1.55, 1.4), Vector3.new(38.7, 1.05, z), GREY, Enum.Material.Metal)
	end

	-- big sign behind the desk (east wall, above the windows)
	poster(F, "OfficeSign", Vector3.new(0.2, 2.3, 17), CFrame.new(49.35, 12.3, -15), Enum.NormalId.Left, TEAL, "GUIDANCE & COUNSELING OFFICE", nil, WHITE)
	-- framed certificates between the windows
	for _, z in ipairs({ -12, -25 }) do
		deco(F, "CertFrame", Vector3.new(0.15, 2.6, 2.2), CFrame.new(49.4, 7.6, z), DARK_WOOD, Enum.Material.Wood)
		poster(F, "Certificate", Vector3.new(0.12, 2.2, 1.8), CFrame.new(49.3, 7.6, z), Enum.NormalId.Left, CREAM, "CERTIFICATE", "Licensed Guidance Counselor", Color3.fromRGB(120, 90, 40))
	end
	-- hanging "Memory Check" sign above the desk
	local hang = poster(F, "MemoryCheckSign", Vector3.new(0.2, 1.8, 7), CFrame.new(41.2, 10.6, -15), Enum.NormalId.Left, MAROON, "MEMORY CHECK", "Talk to Ma'am Grace!", GOLD)
	for _, z in ipairs({ -18, -12 }) do
		deco(F, "SignWire", Vector3.new(0.06, CEIL - 11.5, 0.06), CFrame.new(41.2, (CEIL + 11.5) / 2, z), BLACK)
	end
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Left
	glow.Brightness = 0.4
	glow.Range = 8
	glow.Color = Color3.fromRGB(255, 220, 170)
	glow.Parent = hang

	-- sofa and coffee table along the north wall
	part(F, "SofaBase", Vector3.new(12, 1.5, 3), Vector3.new(24, 1.2, -2.3), Color3.fromRGB(70, 120, 125), Enum.Material.Fabric)
	part(F, "SofaBack", Vector3.new(12, 2.8, 0.9), Vector3.new(24, 3.0, -1.1), Color3.fromRGB(70, 120, 125), Enum.Material.Fabric)
	for _, x in ipairs({ 17.6, 30.4 }) do
		part(F, "SofaArm", Vector3.new(0.9, 2.4, 3), Vector3.new(x, 1.65, -2.3), Color3.fromRGB(60, 105, 110), Enum.Material.Fabric)
	end
	for i, x in ipairs({ 20.3, 24, 27.7 }) do
		seat(F, "SofaSeat", Vector3.new(3.5, 0.35, 2.2), CFrame.new(x, 2.1, -2.5), Color3.fromRGB(85, 140, 145))
		deco(F, "Pillow", Vector3.new(1.4, 1.2, 0.4), CFrame.new(x, 2.9, -1.75) * CFrame.Angles(math.rad(-12), 0, 0), ({ GOLD, PINK, CREAM })[i], Enum.Material.Fabric)
	end
	part(F, "CoffeeTable", Vector3.new(6, 0.3, 3), Vector3.new(24, 1.9, -6.8), WOOD, Enum.Material.Wood)
	for _, dx in ipairs({ -2.6, 2.6 }) do
		part(F, "TableLeg", Vector3.new(0.3, 1.45, 2.6), Vector3.new(24 + dx, 1.15, -6.8), DARK_WOOD, Enum.Material.Wood)
	end
	local yb = deco(F, "Yearbook", Vector3.new(1.8, 0.35, 1.4), CFrame.new(22.6, 2.25, -6.8) * CFrame.Angles(0, math.rad(8), 0), MAROON, Enum.Material.Fabric)
	local yg = gui(yb, Enum.NormalId.Top, 60)
	text(yg, "YEARBOOK", { TextColor3 = GOLD, Size = UDim2.fromScale(0.9, 0.35), Position = UDim2.fromScale(0.05, 0.32) })
	deco(F, "TissueBox", Vector3.new(0.8, 0.6, 1.1), CFrame.new(25.2, 2.35, -6.8), Color3.fromRGB(240, 200, 220))
	local jar = deco(F, "CandyJar", Vector3.new(0.9, 0.9, 0.9), CFrame.new(26.4, 2.5, -7.2), Color3.fromRGB(220, 240, 255), Enum.Material.Glass, { Transparency = 0.4 })
	jar.Shape = Enum.PartType.Ball
	for i = 1, 5 do
		local c = deco(F, "Candy", Vector3.new(0.22, 0.22, 0.22), CFrame.new(26.4 + math.cos(i) * 0.2, 2.35 + (i % 2) * 0.15, -7.2 + math.sin(i) * 0.2), ({ PINK, GOLD, SKY, Color3.fromRGB(120, 220, 120), MAROON })[i], Enum.Material.SmoothPlastic)
		c.Shape = Enum.PartType.Ball
	end
	-- posters above the sofa
	poster(F, "Poster", Vector3.new(5, 5.5, 0.1), CFrame.new(19.5, 8.4, -0.66), Enum.NormalId.Front, Color3.fromRGB(240, 150, 110), "YOUR STORY MATTERS", "Every batchmate has one.", WHITE)
	poster(F, "Poster", Vector3.new(5, 5.5, 0.1), CFrame.new(28.5, 8.4, -0.66), Enum.NormalId.Front, Color3.fromRGB(100, 150, 210), "IT'S OKAY TO ASK FOR HELP", "Our door is always open.", WHITE)
	poster(F, "Poster", Vector3.new(4, 4.5, 0.1), CFrame.new(38, 8.4, -0.66), Enum.NormalId.Front, Color3.fromRGB(150, 110, 200), "DREAM BIG, BATCHMATES!", nil, WHITE)

	-- filing cabinet, bookshelf, water dispenser, plants
	part(F, "FilingCabinet", Vector3.new(3, 4.6, 1.8), Vector3.new(46, FY + 2.3, -28.5), GREY, Enum.Material.Metal)
	for i = 0, 2 do
		deco(F, "Drawer", Vector3.new(2.6, 1.2, 0.06), CFrame.new(46, FY + 0.9 + i * 1.45, -27.58), Color3.fromRGB(175, 180, 186), Enum.Material.Metal)
		deco(F, "Handle", Vector3.new(0.8, 0.15, 0.1), CFrame.new(46, FY + 1.2 + i * 1.45, -27.52), BLACK)
	end
	part(F, "Bookshelf", Vector3.new(4.4, 7, 1.3), Vector3.new(40.5, FY + 3.5, -28.75), DARK_WOOD, Enum.Material.Wood)
	for row = 0, 3 do
		deco(F, "Shelf", Vector3.new(4, 0.15, 1.2), CFrame.new(40.5, FY + 0.6 + row * 1.7, -28.65), WOOD, Enum.Material.Wood)
		for b = 0, 6 do
			local h = 1.0 + ((b * 7 + row * 3) % 4) * 0.12
			deco(F, "Book", Vector3.new(0.45, h, 0.9), CFrame.new(38.7 + b * 0.55, FY + 0.68 + row * 1.7 + h / 2, -28.6), ({ MAROON, TEAL, GOLD, SKY, PURPLE, PINK, CREAM })[(b + row) % 7 + 1])
		end
	end
	part(F, "WaterDispenser", Vector3.new(1.6, 3.4, 1.6), Vector3.new(11.6, FY + 1.7, -27.8), WHITE)
	local bottle = deco(F, "WaterBottle", Vector3.new(1.6, 1.3, 1.3), CFrame.new(11.6, FY + 4.2, -27.8) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 200, 240), Enum.Material.Glass, { Transparency = 0.35 })
	bottle.Shape = Enum.PartType.Cylinder
	plant(F, 12, -2, 3)
	plant(F, 48, -2, 3)
	plant(F, 34, -27.8, 2.5)

	-- Top Memory Keepers board (west wall, next to the door); GuidanceServer fills it
	local board = part(F, "MemoryBoard", Vector3.new(0.2, 5.2, 7.5), Vector3.new(10.62, 7.4, -5.2), Color3.fromRGB(35, 60, 55), Enum.Material.SmoothPlastic)
	deco(F, "MemoryBoardFrame", Vector3.new(0.15, 5.6, 7.9), CFrame.new(10.55, 7.4, -5.2), WOOD, Enum.Material.Wood)
	local bg = gui(board, Enum.NormalId.Right, 50)
	local bf = frame(bg, Color3.fromRGB(35, 60, 55))
	bf.Name = "Board"
	text(bf, "TOP MEMORY KEEPERS", { Size = UDim2.fromScale(0.9, 0.16), Position = UDim2.fromScale(0.05, 0.04), TextColor3 = GOLD })
	for i = 1, 5 do
		text(bf, i .. ".  ---", { Name = "Row" .. i, Size = UDim2.fromScale(0.86, 0.12), Position = UDim2.fromScale(0.07, 0.22 + (i - 1) * 0.135), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium })
	end
	text(bf, "Correct answers today", { Size = UDim2.fromScale(0.8, 0.07), Position = UDim2.fromScale(0.1, 0.91), TextColor3 = Color3.fromRGB(190, 210, 200), Font = Enum.Font.GothamMedium })

	-- the counselor's spot (invisible); GuidanceServer puts Ma'am Grace here
	local spot = part(F, "CounselorSpot", Vector3.new(1, 1, 1), CFrame.lookAt(Vector3.new(46.6, FY + 0.5, -15), Vector3.new(30, FY + 0.5, -15)), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
end

------------------------------------------------------------------------
-- Room B: Slam Book Corner  (x 10..50, z -60..-30)
------------------------------------------------------------------------
local function slamBoard(F, name, x)
	local b = part(F, name, Vector3.new(12.5, 7, 0.2), Vector3.new(x, 7.6, -30.62), Color3.fromRGB(250, 235, 240), Enum.Material.SmoothPlastic)
	deco(F, name .. "Frame", Vector3.new(13, 7.5, 0.12), CFrame.new(x, 7.6, -30.55), PINK, Enum.Material.Wood)
	local g = gui(b, Enum.NormalId.Front, 40)
	local f = frame(g, Color3.fromRGB(255, 240, 246))
	f.Name = "Board"
	text(f, "SLAM BOOK WALL", { Size = UDim2.fromScale(0.9, 0.13), Position = UDim2.fromScale(0.05, 0.03), TextColor3 = Color3.fromRGB(200, 70, 120) })
	for i = 1, 6 do
		local row = text(f, "", { Name = "Entry" .. i, Size = UDim2.fromScale(0.92, 0.125), Position = UDim2.fromScale(0.04, 0.18 + (i - 1) * 0.135), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(70, 50, 80), Font = Enum.Font.GothamMedium })
		row.TextWrapped = true
	end
	return b
end

local function buildSlamCorner(F)
	deco(F, "Paint", Vector3.new(16, 13.9, 0.06), CFrame.new(18, FY + 6.95, -30.53), Color3.fromRGB(235, 215, 235), Enum.Material.Plaster)
	deco(F, "Paint", Vector3.new(16, 13.9, 0.06), CFrame.new(42, FY + 6.95, -30.53), Color3.fromRGB(235, 215, 235), Enum.Material.Plaster)
	deco(F, "Rug", Vector3.new(16, 0.05, 12), CFrame.new(30, FY + 0.03, -45), Color3.fromRGB(240, 170, 190), Enum.Material.Fabric)

	-- the slam book table
	part(F, "SlamTable", Vector3.new(10, 0.3, 4.5), Vector3.new(30, 3.0, -45), WOOD, Enum.Material.Wood)
	for _, dx in ipairs({ -4.4, 4.4 }) do
		part(F, "TableLeg", Vector3.new(0.4, 2.55, 4), Vector3.new(30 + dx, 1.73, -45), DARK_WOOD, Enum.Material.Wood)
	end
	-- open slam books (two pages + a colorful cover under them)
	for i, x in ipairs({ 26.5, 29, 31.5, 34 }) do
		local c = ({ PINK, SKY, GOLD, PURPLE })[i]
		local rot = CFrame.Angles(0, math.rad((i % 2 == 0) and 8 or -6), 0)
		deco(F, "SlamCover", Vector3.new(2.2, 0.08, 1.6), CFrame.new(x, 3.19, -45) * rot, c, Enum.Material.Fabric)
		deco(F, "SlamPageL", Vector3.new(1, 0.06, 1.45), CFrame.new(x, 3.25, -45) * rot * CFrame.new(-0.52, 0, 0), WHITE)
		deco(F, "SlamPageR", Vector3.new(1, 0.06, 1.45), CFrame.new(x, 3.25, -45) * rot * CFrame.new(0.52, 0, 0), WHITE)
		for l = 0, 3 do
			deco(F, "Writing", Vector3.new(0.7, 0.02, 0.06), CFrame.new(x, 3.29, -45) * rot * CFrame.new(-0.52, 0, -0.45 + l * 0.3), Color3.fromRGB(80, 80, 140))
		end
	end
	local pen = deco(F, "GelPen", Vector3.new(0.9, 0.1, 0.1), CFrame.new(30.2, 3.22, -44.2) * CFrame.Angles(0, math.rad(30), 0), PINK)
	-- the prompt lives on an invisible part over the table
	local spot = part(F, "SlamBookSpot", Vector3.new(9, 1, 4), Vector3.new(30, 3.8, -45), WHITE, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	-- chairs around the table
	for _, x in ipairs({ 26.5, 30, 33.5 }) do
		seat(F, "SlamChair", Vector3.new(1.9, 0.35, 1.9), CFrame.new(x, 2.0, -48.4) * CFrame.Angles(0, math.pi, 0), PINK)
		part(F, "ChairBack", Vector3.new(1.9, 2.2, 0.3), Vector3.new(x, 3.2, -49.4), PINK, Enum.Material.Fabric)
		part(F, "ChairLegs", Vector3.new(1.4, 1.55, 1.4), Vector3.new(x, 1.05, -48.4), GREY, Enum.Material.Metal)
		seat(F, "SlamChair", Vector3.new(1.9, 0.35, 1.9), CFrame.new(x, 2.0, -41.6), SKY)
		part(F, "ChairBack", Vector3.new(1.9, 2.2, 0.3), Vector3.new(x, 3.2, -40.6), SKY, Enum.Material.Fabric)
		part(F, "ChairLegs", Vector3.new(1.4, 1.55, 1.4), Vector3.new(x, 1.05, -41.6), GREY, Enum.Material.Metal)
	end

	-- 2 Slam Book Wall boards on the wall to the Guidance Office (GuidanceServer fills them)
	slamBoard(F, "SlamWall1", 18)
	slamBoard(F, "SlamWall2", 42)
	-- fairy lights along the top of the boards
	for i = 0, 26 do
		local x = 11.5 + i * 1.42
		if x < 25.5 or x > 34.5 then
			local bulb = deco(F, "FairyLight", Vector3.new(0.35, 0.35, 0.35), CFrame.new(x, 11.9 + math.sin(i * 1.3) * 0.15, -30.75), ({ GOLD, PINK, SKY, Color3.fromRGB(150, 240, 150) })[i % 4 + 1], Enum.Material.Neon)
			bulb.Shape = Enum.PartType.Ball
		end
	end

	-- bean bags
	for i, p in ipairs({ { 14, -56.5 }, { 19, -57 }, { 46, -56.5 } }) do
		local c = ({ Color3.fromRGB(240, 170, 60), PURPLE, TEAL })[i]
		local bag = part(F, "BeanBag", Vector3.new(3.4, 2, 3.4), Vector3.new(p[1], FY + 1, p[2]), c, Enum.Material.Fabric)
		bag.Shape = Enum.PartType.Ball
		seat(F, "BeanBagSeat", Vector3.new(2.2, 0.3, 2.2), CFrame.new(p[1], FY + 1.7, p[2]) * CFrame.Angles(0, math.pi, 0), c)
	end
	poster(F, "Poster", Vector3.new(0.1, 4.2, 4.4), CFrame.new(49.45, 7.6, -48), Enum.NormalId.Left, Color3.fromRGB(240, 130, 170), "WRITE YOUR MEMORIES!", "Sign the slam book", WHITE)
	plant(F, 47.5, -32.5, 2.8)
	plant(F, 12.5, -32.5, 2.8)
end

------------------------------------------------------------------------
-- Doors, doorway and signs
------------------------------------------------------------------------
local function autoDoor(F, z, roomName)
	local M2 = Instance.new("Model")
	M2.Name = roomName .. "Door"
	-- the door's X axis runs along the wall, so ClassroomDoors hinges it on one edge
	local cf = CFrame.new(10, FY + 4.5, z) * CFrame.Angles(0, math.rad(90), 0)
	local door = part(M2, "Door", Vector3.new(5.8, 9, 0.4), cf, Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
	local win = part(M2, "DoorWindow", Vector3.new(1.8, 2.6, 0.5), cf * CFrame.new(0.9, 2, 0), Color3.fromRGB(190, 220, 240), Enum.Material.Glass, { Transparency = 0.4 })
	local knob = part(M2, "Knob", Vector3.new(0.35, 0.35, 0.7), cf * CFrame.new(2.2, -0.4, 0), GOLD, Enum.Material.Metal)
	for _, p in ipairs({ win, knob }) do
		p.Anchored = false
		p.CanCollide = false
		local w = Instance.new("WeldConstraint")
		w.Name = "DoorWeld"
		w.Part0 = door
		w.Part1 = p
		w.Parent = p
	end
	door:SetAttribute("ClosedCFrame", door.CFrame)
	CollectionService:AddTag(door, "ClassroomDoor")
	M2.Parent = F
	return door
end

local function hallSign(F, z, str, color)
	local p = deco(F, "HallSign", Vector3.new(6.4, 1.8, 0.2), CFrame.lookAt(Vector3.new(9.25, 11.4, z), Vector3.new(0, 11.4, z)), color)
	local g = gui(p, Enum.NormalId.Front, 50)
	frame(g, color)
	text(g, str, { Size = UDim2.fromScale(0.92, 0.7), Position = UDim2.fromScale(0.04, 0.15) })
end

local function buildDoorway(F, backup)
	local cr = workspace.School.Classrooms
	-- the wall between the two rooms (x 10..50 at z -30): cut an 8-wide doorway at x 26..34
	for _, c in ipairs(cr:GetChildren()) do
		if c:IsA("BasePart") and math.abs(c.Position.Z + 30) < 0.5 and math.abs(c.Position.X - 30) < 0.5 and (c.Name == "Wall" or c.Name == "Baseboard") then
			for _, seg in ipairs({ { 10, 26 }, { 34, 50 } }) do
				local piece = c:Clone()
				piece.Size = Vector3.new(seg[2] - seg[1], c.Size.Y, c.Size.Z)
				piece.CFrame = CFrame.new((seg[1] + seg[2]) / 2, c.Position.Y, c.Position.Z)
				piece.Parent = F
			end
			if c.Name == "Wall" then
				local lintel = c:Clone()
				local top = c.Position.Y + c.Size.Y / 2
				lintel.Size = Vector3.new(8, top - (FY + 9), c.Size.Z)
				lintel.CFrame = CFrame.new(30, (top + FY + 9) / 2, c.Position.Z)
				lintel.Parent = F
			end
			c.Parent = backup
		end
	end
	-- white trim around the doorway
	for _, x in ipairs({ 25.8, 34.2 }) do
		deco(F, "DoorTrim", Vector3.new(0.4, 9, 1.3), CFrame.new(x, FY + 4.5, -30), WHITE, Enum.Material.Wood)
	end
	deco(F, "DoorTrim", Vector3.new(8.8, 0.4, 1.3), CFrame.new(30, FY + 9.2, -30), WHITE, Enum.Material.Wood)
	-- small signs over the doorway, one on each side
	local s1 = deco(F, "DoorwaySign", Vector3.new(6, 1.2, 0.1), CFrame.new(30, 10.6, -29.4), PINK)
	text(gui(s1, Enum.NormalId.Back, 50), "SLAM BOOK CORNER", { TextColor3 = WHITE })
	local s2 = deco(F, "DoorwaySign", Vector3.new(6, 1.2, 0.1), CFrame.new(30, 10.6, -30.6), TEAL)
	text(gui(s2, Enum.NormalId.Front, 50), "GUIDANCE OFFICE", { TextColor3 = WHITE })
end

------------------------------------------------------------------------
-- run / undo
------------------------------------------------------------------------
local KEEP = { RoomFloor = true, CeilingLamp = true }

function M.run()
	local cr = workspace.School.Classrooms
	if cr:FindFirstChild("GuidanceRoom") then return "already built (run undo first)" end
	local root = game.ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	root.Name = "MapBackup"
	root.Parent = game.ServerStorage
	local backup = Instance.new("Folder")
	backup.Name = "Guidance_Original"
	backup.Parent = root

	-- 1) empty both classrooms (desks, chalkboards, decorations, locked doors, signs)
	for _, roomName in ipairs({ "Classroom A", "Classroom B" }) do
		local room = cr:FindFirstChild(roomName)
		if room then
			local keep = Instance.new("Folder")
			keep.Name = roomName
			keep.Parent = backup
			for _, c in ipairs(room:GetChildren()) do
				if not KEEP[c.Name] then c.Parent = keep end
			end
		end
	end

	local F = Instance.new("Folder")
	F.Name = "GuidanceRoom"
	local shell = Instance.new("Folder")
	shell.Name = "Shell"
	buildDoorway(shell, backup)
	autoDoor(shell, -15, "GuidanceOffice")
	autoDoor(shell, -45, "SlamBookCorner")
	hallSign(shell, -15, "GUIDANCE OFFICE", Color3.fromRGB(60, 140, 140))
	hallSign(shell, -45, "SLAM BOOK CORNER", Color3.fromRGB(220, 110, 160))
	shell.Parent = F
	F.Parent = cr
	task.wait()

	local office = Instance.new("Folder")
	office.Name = "Office"
	buildOffice(office)
	office.Parent = F
	task.wait()
	local slam = Instance.new("Folder")
	slam.Name = "SlamCorner"
	buildSlamCorner(slam)
	slam.Parent = F

	-- 2) the outside sign
	local sign = cr:FindFirstChild("Sign")
	local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
	if label then
		sign:SetAttribute("OrigText", label.Text)
		label.Text = "GUIDANCE OFFICE"
		local fr = label.Parent
		if fr:IsA("Frame") then
			sign:SetAttribute("OrigBg", fr.BackgroundColor3)
			fr.BackgroundColor3 = Color3.fromRGB(60, 140, 140)
		end
	end

	-- 3) the campus directory and other signs that still say "Classrooms"
	for _, d in ipairs(workspace.School:GetDescendants()) do
		if d:IsA("TextLabel") and not d:IsDescendantOf(F) and d.Text:find("Classrooms") and d.Text:find("Library") then
			d:SetAttribute("GR_OrigText", d.Text)
			d.Text = d.Text:gsub("Classrooms", "Guidance Office")
		end
	end

	local n = 0
	for _, d in ipairs(F:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return "ok parts=" .. n
end

function M.undo()
	local cr = workspace.School.Classrooms
	local F = cr:FindFirstChild("GuidanceRoom")
	if F then F:Destroy() end
	local root = game.ServerStorage:FindFirstChild("MapBackup")
	local backup = root and root:FindFirstChild("Guidance_Original")
	if backup then
		for _, c in ipairs(backup:GetChildren()) do
			if c:IsA("Folder") and (c.Name == "Classroom A" or c.Name == "Classroom B") then
				for _, x in ipairs(c:GetChildren()) do x.Parent = cr[c.Name] end
			else
				c.Parent = cr
			end
		end
		backup:Destroy()
	end
	local sign = cr:FindFirstChild("Sign")
	local label = sign and sign:FindFirstChildWhichIsA("TextLabel", true)
	if label and sign:GetAttribute("OrigText") then
		label.Text = sign:GetAttribute("OrigText")
		if sign:GetAttribute("OrigBg") and label.Parent:IsA("Frame") then label.Parent.BackgroundColor3 = sign:GetAttribute("OrigBg") end
		sign:SetAttribute("OrigText", nil)
		sign:SetAttribute("OrigBg", nil)
	end
	for _, d in ipairs(workspace.School:GetDescendants()) do
		if d:IsA("TextLabel") and d:GetAttribute("GR_OrigText") then
			d.Text = d:GetAttribute("GR_OrigText")
			d:SetAttribute("GR_OrigText", nil)
		end
	end
	return "undone"
end

return M
