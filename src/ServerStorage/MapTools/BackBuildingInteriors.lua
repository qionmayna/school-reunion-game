--[[
  BackBuildingInteriors  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  Turns the yellow back building into a real school building you can walk into:

   - The solid inside block ("Body") is replaced by hollow walls with real
     window holes, floors, a floor between the two storeys and ceilings.
   - 10 classrooms (Rooms 101-105 downstairs, 201-205 upstairs). Each has a
     chalkboard, a teacher's desk, rows of arm chairs you can sit on, ceiling
     lamps, ceiling fans, a clock and a bulletin board.
   - The classroom doors open by themselves when you walk up to them
     (the script ServerScriptService > ClassroomDoors does that).
   - Steel window grills close the open ends of both corridors (both sides,
     both floors), on top of a low yellow wall.

  The middle part (behind the white entrance tower) stays solid.

  Run once from the command bar:   require(game.ServerStorage.MapTools.BackBuildingInteriors).run()
  Undo everything:                 require(game.ServerStorage.MapTools.BackBuildingInteriors).undo()
  Old pieces are kept in ServerStorage > MapBackup > BackBuilding_Interiors.
]]

local CollectionService = game:GetService("CollectionService")

local M = {}

-- Building size (studs) ---------------------------------------------------------
local X0, X1 = -60, 100          -- west / east outside faces
local ZB, ZF = -205, -188        -- back / front (corridor side) outside faces
local WALL = 1                   -- wall thickness
local SKIN = 0.3                 -- yellow outside layer; the rest is the cream inside layer
local MID0, MID1 = -12.5, 13.5   -- solid middle block behind the entrance tower
local FLOORS = {
	{ level = 1, floorY = 1.8, ceilY = 13.0 },
	{ level = 2, floorY = 14.3, ceilY = 26.0 },
}
local ROOF_TOP = 27
-- the rooms on each floor: inside x range and where the door is
local ROOMS = {
	{ n = 1, xa = -59, xb = -32, door = -45 },
	{ n = 2, xa = -31, xb = MID0 - 0.2, door = -18 },
	{ n = 3, xa = MID1 + 0.2, xb = 40, door = 27 },
	{ n = 4, xa = 41, xb = 67, door = 54 },
	{ n = 5, xa = 68, xb = 99, door = 81 },
}
local PARTITIONS = { -31.5, 40.5, 67.5 }
local IN_Z0, IN_Z1 = ZB + WALL, ZF - WALL   -- inside z range (-204 .. -189)

-- Colors -----------------------------------------------------------------------
local YELLOW = Color3.fromRGB(233, 190, 72)
local CREAM = Color3.fromRGB(240, 232, 205)
local MAROON = Color3.fromRGB(120, 25, 30)
local WHITE = Color3.fromRGB(245, 245, 240)
local BLACK = Color3.fromRGB(25, 25, 28)
local WOOD = Color3.fromRGB(150, 100, 60)
local DARKWOOD = Color3.fromRGB(105, 68, 40)
local BOARD = Color3.fromRGB(35, 75, 55)
local FLOORTILE = Color3.fromRGB(210, 200, 180)

-- Helpers ----------------------------------------------------------------------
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
local function box(parent, name, a, b, color, material, props)
	local lo = Vector3.new(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
	local hi = Vector3.new(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
	local size = hi - lo
	if size.X < 0.01 or size.Y < 0.01 or size.Z < 0.01 then return nil end
	return part(parent, name, size, (lo + hi) / 2, color, material, props)
end

local function deco(parent, name, size, cf, color, material)
	return part(parent, name, size, cf, color, material, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
end

--[[ A wall with rectangular holes (windows, doors).
  along = "x" (wall runs along x, thin in z) or "z" (runs along z, thin in x)
  a0..a1 = start/end along the wall, t0..t1 = thickness range, y0..y1 = height
  holes = { {a0, a1, y0, y1}, ... }
  The wall is cut into horizontal bands at every hole edge, and each band is
  filled everywhere except where a hole is.
]]
local function wallWithHoles(parent, name, along, a0, a1, t0, t1, y0, y1, holes, color, material)
	local ys = { y0, y1 }
	for _, h in ipairs(holes) do
		table.insert(ys, math.clamp(h[3], y0, y1))
		table.insert(ys, math.clamp(h[4], y0, y1))
	end
	table.sort(ys)
	for i = 1, #ys - 1 do
		local lo, hi = ys[i], ys[i + 1]
		if hi - lo > 0.01 then
			local cuts = {}
			for _, h in ipairs(holes) do
				if h[3] <= lo + 0.001 and h[4] >= hi - 0.001 and h[2] > a0 and h[1] < a1 then
					table.insert(cuts, { math.max(h[1], a0), math.min(h[2], a1) })
				end
			end
			table.sort(cuts, function(p, q) return p[1] < q[1] end)
			local cursor = a0
			local function fill(from, to)
				if to - from > 0.01 then
					if along == "x" then
						box(parent, name, Vector3.new(from, lo, t0), Vector3.new(to, hi, t1), color, material)
					else
						box(parent, name, Vector3.new(t0, lo, from), Vector3.new(t1, hi, to), color, material)
					end
				end
			end
			for _, c in ipairs(cuts) do
				fill(cursor, c[1])
				cursor = math.max(cursor, c[2])
			end
			fill(cursor, a1)
		end
	end
end

-- two layers: yellow outside skin + cream inside
local function outerWall(parent, along, a0, a1, outT, inT, holes)
	local dir = inT > outT and 1 or -1
	local skinEnd = outT + dir * SKIN
	wallWithHoles(parent, "WallOutside", along, a0, a1, math.min(outT, skinEnd), math.max(outT, skinEnd), 1.6, ROOF_TOP, holes, YELLOW, Enum.Material.Plaster)
	wallWithHoles(parent, "WallInside", along, a0, a1, math.min(skinEnd, inT), math.max(skinEnd, inT), 1.6, ROOF_TOP, holes, CREAM, Enum.Material.Plaster)
end

-- Furniture --------------------------------------------------------------------
-- arm chair facing -X (towards the chalkboard); the seat is a real Seat
local function armChair(parent, x, z, y)
	local m = Instance.new("Model")
	m.Name = "ArmChair"
	local face = CFrame.lookAt(Vector3.zero, Vector3.new(-1, 0, 0)) -- seat looks toward -X
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.Size = Vector3.new(1.7, 0.25, 1.6)
	seat.CFrame = CFrame.new(x, y + 1.6, z) * face
	seat.Color = WOOD
	seat.Material = Enum.Material.Wood
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.Parent = m
	-- backrest (behind the student, +X side)
	part(m, "Back", Vector3.new(0.2, 1.7, 1.6), CFrame.new(x + 0.85, y + 2.55, z), WOOD, Enum.Material.Wood)
	-- writing arm on the right side, reaching forward
	part(m, "WritingArm", Vector3.new(1.5, 0.12, 0.7), CFrame.new(x - 0.25, y + 2.45, z - 0.8), WOOD, Enum.Material.Wood)
	part(m, "ArmPost", Vector3.new(0.12, 0.85, 0.12), CFrame.new(x + 0.3, y + 2.0, z - 0.95), BLACK, Enum.Material.Metal, { CanCollide = false })
	-- metal leg frames on both sides
	for _, dz in ipairs({ -0.7, 0.7 }) do
		part(m, "Legs", Vector3.new(1.5, 1.45, 0.12), CFrame.new(x, y + 0.75, z + dz), BLACK, Enum.Material.Metal, { CanCollide = false })
	end
	m.Parent = parent
	return m
end

local function teacherDesk(parent, x, z, y)
	local m = Instance.new("Model")
	m.Name = "TeacherDesk"
	part(m, "DeskTop", Vector3.new(2.2, 0.2, 4.2), CFrame.new(x, y + 2.9, z), DARKWOOD, Enum.Material.Wood)
	part(m, "DeskFront", Vector3.new(0.2, 2.7, 4.0), CFrame.new(x + 1.0, y + 1.45, z), WOOD, Enum.Material.Wood)
	for _, dz in ipairs({ -1.9, 1.9 }) do
		part(m, "DeskSide", Vector3.new(2.0, 2.7, 0.2), CFrame.new(x, y + 1.45, z + dz), WOOD, Enum.Material.Wood)
	end
	-- a few things on the desk
	deco(m, "Books", Vector3.new(0.8, 0.35, 1.1), CFrame.new(x - 0.2, y + 3.18, z - 1.2), Color3.fromRGB(180, 60, 50))
	deco(m, "ClassRecord", Vector3.new(0.9, 0.06, 1.2), CFrame.new(x - 0.1, y + 3.03, z + 0.6), Color3.fromRGB(60, 110, 180))
	local mug = deco(m, "Mug", Vector3.new(0.45, 0.35, 0.35), CFrame.new(x - 0.4, y + 3.2, z + 1.6) * CFrame.Angles(0, 0, math.rad(90)), WHITE)
	mug.Shape = Enum.PartType.Cylinder
	-- teacher's chair behind the desk, facing the class (+X)
	local seat = Instance.new("Seat")
	seat.Name = "Seat"
	seat.Anchored = true
	seat.Size = Vector3.new(1.6, 0.25, 1.6)
	seat.CFrame = CFrame.lookAt(Vector3.new(x - 1.8, y + 1.6, z), Vector3.new(x + 10, y + 1.6, z))
	seat.Color = DARKWOOD
	seat.Material = Enum.Material.Wood
	seat.Parent = m
	part(m, "ChairBack", Vector3.new(0.2, 1.8, 1.6), CFrame.new(x - 2.65, y + 2.6, z), DARKWOOD, Enum.Material.Wood)
	part(m, "ChairLegs", Vector3.new(1.4, 1.45, 1.4), CFrame.new(x - 1.8, y + 0.75, z), BLACK, Enum.Material.Metal, { Transparency = 0 })
	m.Parent = parent
	return m
end

local function chalkboard(parent, room, xa, y0, roomName)
	local zc = (IN_Z0 + IN_Z1) / 2
	local width = math.min(11, (IN_Z1 - IN_Z0) - 3)
	local yc = y0 + 5.2
	part(parent, "BoardFrame", Vector3.new(0.2, 4.9, width + 0.5), CFrame.new(xa + 0.1, yc, zc), DARKWOOD, Enum.Material.Wood)
	local board = part(parent, "Chalkboard", Vector3.new(0.2, 4.4, width), CFrame.new(xa + 0.25, yc, zc), BOARD, Enum.Material.Slate)
	part(parent, "ChalkLedge", Vector3.new(0.5, 0.15, width), CFrame.new(xa + 0.45, yc - 2.25, zc), DARKWOOD, Enum.Material.Wood)
	for i = 1, 3 do
		deco(parent, "Chalk", Vector3.new(0.08, 0.08, 0.4), CFrame.new(xa + 0.45, yc - 2.13, zc - 3 + i * 0.6), WHITE)
	end
	deco(parent, "Eraser", Vector3.new(0.25, 0.2, 0.7), CFrame.new(xa + 0.45, yc - 2.07, zc + 2), Color3.fromRGB(120, 90, 60))

	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Right
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.6
	g.Parent = board
	local function line(text, y, h, size)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.new(0, 20, 0, y)
		l.Size = UDim2.new(1, -40, 0, h)
		l.Text = text
		l.TextSize = size
		l.Font = Enum.Font.IndieFlower
		l.TextColor3 = Color3.fromRGB(240, 240, 230)
		l.TextTransparency = 0.08
		l.Parent = g
		return l
	end
	line("Welcome back, Batchmates!", 14, 56, 46)
	line(roomName .. "  •  Reunion Day", 74, 36, 28)
	local left = line("Kumusta na kayo? :)\nPlease sign the attendance sheet.", 112, 60, 22)
	left.TextXAlignment = Enum.TextXAlignment.Left
end

local function ceilingStuff(parent, xa, xb, ceilY)
	local zc = (IN_Z0 + IN_Z1) / 2
	local w = xb - xa
	local count = w > 24 and 3 or 2
	for i = 1, count do
		local x = xa + w * i / (count + 1)
		-- long fluorescent lamp
		local lamp = deco(parent, "CeilingLamp", Vector3.new(4, 0.2, 0.7), CFrame.new(x, ceilY - 0.12, zc), Color3.fromRGB(255, 252, 235), Enum.Material.Neon)
		local pl = Instance.new("PointLight")
		pl.Brightness = 0.3
		pl.Range = 16
		pl.Color = Color3.fromRGB(255, 245, 225)
		pl.Parent = lamp
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Brightness = 0.4
		sl.Range = 14
		sl.Angle = 120
		sl.Color = Color3.fromRGB(255, 245, 225)
		sl.Parent = lamp
		deco(parent, "LampHousing", Vector3.new(4.3, 0.1, 1.0), CFrame.new(x, ceilY - 0.03, zc), WHITE, Enum.Material.Metal)
	end
	-- ceiling fans between the lamps
	for i = 1, count - 1 do
		local x = xa + w * (i + 0.5) / (count + 1)
		for _, z in ipairs({ zc - 3.5, zc + 3.5 }) do
			deco(parent, "FanRod", Vector3.new(0.12, 0.9, 0.12), CFrame.new(x, ceilY - 0.45, z), WHITE, Enum.Material.Metal)
			local hub = deco(parent, "FanHub", Vector3.new(0.35, 0.7, 0.7), CFrame.new(x, ceilY - 0.95, z) * CFrame.Angles(0, 0, math.rad(90)), WHITE, Enum.Material.Metal)
			hub.Shape = Enum.PartType.Cylinder
			for b = 0, 2 do
				local a = b * math.pi * 2 / 3
				deco(parent, "FanBlade", Vector3.new(1.9, 0.06, 0.45), CFrame.new(x, ceilY - 0.98, z) * CFrame.Angles(0, a, 0) * CFrame.new(1.2, 0, 0) * CFrame.Angles(math.rad(8), 0, 0), WHITE, Enum.Material.SmoothPlastic)
			end
		end
	end
end

local function backWallDecor(parent, xa, xb, y0, roomName)
	-- bulletin board on the back (east) wall, with colorful papers
	local zc = (IN_Z0 + IN_Z1) / 2
	part(parent, "BulletinFrame", Vector3.new(0.15, 3.6, 7.4), CFrame.new(xb - 0.08, y0 + 5.4, zc), DARKWOOD, Enum.Material.Wood)
	part(parent, "BulletinBoard", Vector3.new(0.15, 3.2, 7.0), CFrame.new(xb - 0.15, y0 + 5.4, zc), Color3.fromRGB(190, 140, 90), Enum.Material.Fabric)
	local colors = { Color3.fromRGB(250, 240, 120), Color3.fromRGB(140, 200, 250), Color3.fromRGB(250, 170, 190), Color3.fromRGB(170, 230, 160), WHITE }
	local r = Random.new(math.floor(xa * 13 + y0))
	for i = 1, 7 do
		deco(parent, "Paper", Vector3.new(0.04, r:NextNumber(0.8, 1.2), r:NextNumber(0.8, 1.4)),
			CFrame.new(xb - 0.25, y0 + 5.4 + r:NextNumber(-0.9, 0.9), zc - 3 + (i - 1) * 1) * CFrame.Angles(r:NextNumber(-0.12, 0.12), 0, 0), colors[(i - 1) % #colors + 1])
	end
	-- wall clock above the chalkboard side is on the west wall; this one says the room name
	local sign = part(parent, "RoomName", Vector3.new(0.12, 1.0, 4.0), CFrame.new(xb - 0.1, y0 + 8.4, zc), MAROON)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Left
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.Parent = sign
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = string.upper(roomName)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.TextColor3 = Color3.fromRGB(255, 225, 120)
	l.Parent = g
end

local function clock(parent, xa, y0)
	local zc = (IN_Z0 + IN_Z1) / 2
	local face = deco(parent, "ClockFace", Vector3.new(0.12, 1.5, 1.5), CFrame.new(xa + 0.1, y0 + 9.0, zc), WHITE)
	face.Shape = Enum.PartType.Cylinder
	local rim = deco(parent, "ClockRim", Vector3.new(0.1, 1.7, 1.7), CFrame.new(xa + 0.05, y0 + 9.0, zc), BLACK, Enum.Material.Metal)
	rim.Shape = Enum.PartType.Cylinder
	deco(parent, "ClockHand", Vector3.new(0.05, 0.5, 0.07), CFrame.new(xa + 0.18, y0 + 9.15, zc) * CFrame.Angles(math.rad(-30), 0, 0), BLACK)
	deco(parent, "ClockHand", Vector3.new(0.05, 0.65, 0.05), CFrame.new(xa + 0.19, y0 + 9.2, zc + 0.1) * CFrame.Angles(math.rad(60), 0, 0), BLACK)
end

-- Grills at the open corridor ends --------------------------------------------
local function grill(parent, x, z0, z1, y0, y1)
	local m = Instance.new("Model")
	m.Name = "EndGrill"
	-- low yellow wall with a maroon cap, like the balcony wall
	local wallTop = y0 + 3
	box(m, "GrillWall", Vector3.new(x - 0.3, y0, z0), Vector3.new(x + 0.3, wallTop, z1), YELLOW, Enum.Material.Plaster)
	box(m, "GrillWallCap", Vector3.new(x - 0.45, wallTop, z0), Vector3.new(x + 0.45, wallTop + 0.35, z1), MAROON, Enum.Material.Plaster)
	local gy0, gy1 = wallTop + 0.35, y1
	local h = gy1 - gy0
	-- outer frame
	box(m, "GrillFrame", Vector3.new(x - 0.1, gy1 - 0.2, z0), Vector3.new(x + 0.1, gy1, z1), BLACK, Enum.Material.Metal)
	box(m, "GrillFrame", Vector3.new(x - 0.1, gy0, z0), Vector3.new(x + 0.1, gy0 + 0.2, z1), BLACK, Enum.Material.Metal)
	box(m, "GrillFrame", Vector3.new(x - 0.1, gy0, z0), Vector3.new(x + 0.1, gy1, z0 + 0.2), BLACK, Enum.Material.Metal)
	box(m, "GrillFrame", Vector3.new(x - 0.1, gy0, z1 - 0.2), Vector3.new(x + 0.1, gy1, z1), BLACK, Enum.Material.Metal)
	-- vertical bars
	local span = z1 - z0
	local bars = math.floor(span / 0.6)
	local step = span / bars
	for i = 1, bars - 1 do
		local z = z0 + i * step
		part(m, "GrillBar", Vector3.new(0.1, h, 0.1), CFrame.new(x, gy0 + h / 2, z), BLACK, Enum.Material.Metal)
	end
	-- two cross rails and a diamond band in the middle
	local bandLo, bandHi = gy0 + h * 0.42, gy0 + h * 0.58
	for _, y in ipairs({ bandLo, bandHi }) do
		part(m, "GrillRail", Vector3.new(0.14, 0.14, span), CFrame.new(x, y, (z0 + z1) / 2), BLACK, Enum.Material.Metal)
	end
	local bh = bandHi - bandLo
	for i = 0, bars - 2, 2 do
		local za, zb = z0 + i * step, z0 + (i + 2) * step
		local zc = (za + zb) / 2
		local len = math.sqrt((zb - za) ^ 2 / 4 + bh ^ 2)
		local ang = math.atan2(zb - za, 2 * bh)
		-- a diamond: four short bars
		for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local cz = zc + s[1] * (zb - za) / 4
			local cy = (bandLo + bandHi) / 2 + s[2] * bh / 4
			part(m, "GrillDiamond", Vector3.new(0.08, len / 2 + 0.05, 0.08), CFrame.new(x, cy, cz) * CFrame.Angles(s[1] * s[2] * ang, 0, 0), BLACK, Enum.Material.Metal, { CanCollide = false })
		end
	end
	-- an invisible wall so nobody squeezes through the grill
	box(m, "GrillBlocker", Vector3.new(x - 0.2, gy0, z0), Vector3.new(x + 0.2, gy1, z1), BLACK, nil, { Transparency = 1, CanQuery = false })
	m.Parent = parent
	return m
end

-- Build -----------------------------------------------------------------------
local function backupFolder()
	local mb = game.ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	mb.Name = "MapBackup"
	mb.Parent = game.ServerStorage
	local f = mb:FindFirstChild("BackBuilding_Interiors") or Instance.new("Folder")
	f.Name = "BackBuilding_Interiors"
	f.Parent = mb
	return f
end

function M.run()
	local bb = workspace.School.Campus.BackBuilding
	if bb:FindFirstChild("Interiors") then return "already built (run undo() first)" end
	local backup = backupFolder()
	local root = Instance.new("Folder")
	root.Name = "Interiors"

	-- 1) take out the solid block
	local body = bb:FindFirstChild("Body")
	if body then body.Parent = backup end

	-- the side windows right next to the corridor grills are removed (user asked);
	-- they are kept in the backup folder
	for _, p in ipairs(bb:GetChildren()) do
		if p:IsA("BasePart") and p.Name:match("^Window") and (math.abs(p.Position.X - X1) < 1.5 or math.abs(p.Position.X - X0) < 1.5)
			and math.abs(p.Position.Z - (ZF - 2)) < 0.6 then
			p:SetAttribute("BBI_RemovedWindow", true)
			p.Parent = backup
		end
	end

	-- window holes, read from the windows that are still on the building
	local front, back, east, west = {}, {}, {}, {}
	for _, p in ipairs(bb:GetChildren()) do
		if p:IsA("BasePart") and p.Name == "WindowGlass" then
			local pos, s = p.Position, p.Size
			if math.abs(pos.Z - ZB) < 0.6 then
				table.insert(back, { pos.X - 2.5, pos.X + 2.5, pos.Y - 2.5, pos.Y + 2.5 })
			elseif math.abs(pos.Z - ZF) < 0.6 then
				table.insert(front, { pos.X - 2.5, pos.X + 2.5, pos.Y - 2.5, pos.Y + 2.5 })
			elseif math.abs(pos.X - X1) < 0.6 then
				table.insert(east, { pos.Z - 2.5, pos.Z + 2.5, pos.Y - 2.5, pos.Y + 2.5 })
			elseif math.abs(pos.X - X0) < 0.6 then
				table.insert(west, { pos.Z - 2.5, pos.Z + 2.5, pos.Y - 2.5, pos.Y + 2.5 })
			end
		end
	end
	-- door holes + door setup
	for _, fl in ipairs(FLOORS) do
		for _, r in ipairs(ROOMS) do
			local name = "Room " .. (fl.level * 100 + r.n)
			table.insert(front, { r.door - 2.1, r.door + 2.1, fl.floorY, fl.floorY + 7.2 })
			local model = bb:FindFirstChild(name)
			if model then
				local frame = model:FindFirstChild("DoorFrame")
				if frame then
					-- the old frame was a solid block; swap it for 3 trim pieces
					local fcf, fs = frame.CFrame, frame.Size
					frame:SetAttribute("OriginalParent", model:GetFullName())
					frame.Parent = backup
					local t = Instance.new("Folder")
					t.Name = "DoorTrim"
					t.Parent = model
					local zc, th = fcf.Position.Z, fs.Z
					local top = fl.floorY + 7.2
					box(t, "Trim", Vector3.new(r.door - 2.6, fl.floorY, zc - th / 2), Vector3.new(r.door - 2.1, top + 0.6, zc + th / 2), frame.Color, frame.Material)
					box(t, "Trim", Vector3.new(r.door + 2.1, fl.floorY, zc - th / 2), Vector3.new(r.door + 2.6, top + 0.6, zc + th / 2), frame.Color, frame.Material)
					box(t, "Trim", Vector3.new(r.door - 2.1, top, zc - th / 2), Vector3.new(r.door + 2.1, top + 0.6, zc + th / 2), frame.Color, frame.Material)
				end
				local door = model:FindFirstChild("Door")
				if door then
					for _, n in ipairs({ "DoorWindow", "Knob" }) do
						local p = model:FindFirstChild(n)
						if p then
							p.Anchored = false
							p.CanCollide = false
							local w = Instance.new("WeldConstraint")
							w.Name = "DoorWeld"
							w.Part0 = door
							w.Part1 = p
							w.Parent = p
						end
					end
					door:SetAttribute("ClosedCFrame", door.CFrame)
					CollectionService:AddTag(door, "ClassroomDoor")
				end
			end
		end
	end

	-- 2) outside walls with holes (yellow outside, cream inside)
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = root
	for _, span in ipairs({ { X0 + WALL, MID0 }, { MID1, X1 - WALL } }) do
		outerWall(walls, "x", span[1], span[2], ZB, ZB + WALL, back)
		outerWall(walls, "x", span[1], span[2], ZF, ZF - WALL, front)
	end
	outerWall(walls, "z", ZB, ZF, X1, X1 - WALL, east)
	outerWall(walls, "z", ZB, ZF, X0, X0 + WALL, west)
	-- the solid middle block behind the tower
	box(walls, "MiddleBlock", Vector3.new(MID0, 1.6, ZB), Vector3.new(MID1, ROOF_TOP, ZF), YELLOW, Enum.Material.Plaster)
	-- cream paint on its two sides that face the classrooms
	box(walls, "WallInside", Vector3.new(MID0 - 0.2, 1.6, IN_Z0), Vector3.new(MID0, ROOF_TOP, IN_Z1), CREAM, Enum.Material.Plaster)
	box(walls, "WallInside", Vector3.new(MID1, 1.6, IN_Z0), Vector3.new(MID1 + 0.2, ROOF_TOP, IN_Z1), CREAM, Enum.Material.Plaster)
	-- walls between classrooms
	for _, x in ipairs(PARTITIONS) do
		box(walls, "RoomDivider", Vector3.new(x - 0.5, 1.6, IN_Z0), Vector3.new(x + 0.5, ROOF_TOP, IN_Z1), CREAM, Enum.Material.Plaster)
	end
	-- floors, the slab between floors, and the roof slab (white ceiling underneath)
	for _, span in ipairs({ { X0 + WALL, MID0 }, { MID1, X1 - WALL } }) do
		box(walls, "Floor1", Vector3.new(span[1], 1.6, IN_Z0), Vector3.new(span[2], 1.8, IN_Z1), FLOORTILE, Enum.Material.CeramicTiles)
		box(walls, "Slab", Vector3.new(span[1], 13.0, IN_Z0), Vector3.new(span[2], 14.1, IN_Z1), WHITE, Enum.Material.Plaster)
		box(walls, "Floor2", Vector3.new(span[1], 14.1, IN_Z0), Vector3.new(span[2], 14.3, IN_Z1), FLOORTILE, Enum.Material.CeramicTiles)
		box(walls, "RoofSlab", Vector3.new(span[1], 26.0, IN_Z0), Vector3.new(span[2], ROOF_TOP, IN_Z1), WHITE, Enum.Material.Plaster)
	end

	-- 3) furnish every classroom
	local rooms = Instance.new("Folder")
	rooms.Name = "Classrooms"
	rooms.Parent = root
	for _, fl in ipairs(FLOORS) do
		for _, r in ipairs(ROOMS) do
			local name = "Room " .. (fl.level * 100 + r.n)
			local f = Instance.new("Model")
			f.Name = name
			local y = fl.floorY
			chalkboard(f, r, r.xa, y, name)
			clock(f, r.xa, y)
			teacherDesk(f, r.xa + 4.2, (IN_Z0 + IN_Z1) / 2 - 3, y)
			local chairs = Instance.new("Folder")
			chairs.Name = "Chairs"
			chairs.Parent = f
			local x = r.xa + 8
			while x <= r.xb - 2 do
				for _, z in ipairs({ -202.4, -200.0, -197.6, -195.2, -192.8 }) do
					armChair(chairs, x, z, y)
				end
				x += 3.6
			end
			ceilingStuff(f, r.xa, r.xb, fl.ceilY)
			backWallDecor(f, r.xa, r.xb, y, name)
			f.Parent = rooms
		end
	end

	-- 4) grills at both open ends of the corridor, on both floors
	local grills = Instance.new("Folder")
	grills.Name = "CorridorEndGrills"
	grills.Parent = root
	for _, x in ipairs({ -59.2, 99.2 }) do
		grill(grills, x, ZF, -181.4, 1.8, 13.0)
		grill(grills, x, ZF, -181.4, 14.3, 26.6)
	end

	root.Parent = bb
	return "ok"
end

function M.undo()
	local bb = workspace.School.Campus.BackBuilding
	local f = bb:FindFirstChild("Interiors")
	if f then f:Destroy() end
	local backup = game.ServerStorage:FindFirstChild("MapBackup") and game.ServerStorage.MapBackup:FindFirstChild("BackBuilding_Interiors")
	if backup then
		local body = backup:FindFirstChild("Body")
		if body then body.Parent = bb end
	end
	for _, model in ipairs(bb:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Room %d+$") then
			local trim = model:FindFirstChild("DoorTrim")
			if trim then trim:Destroy() end
			local door = model:FindFirstChild("Door")
			if door then
				local closed = door:GetAttribute("ClosedCFrame")
				if closed then door.CFrame = closed end
				CollectionService:RemoveTag(door, "ClassroomDoor")
				door.CanCollide = true
			end
			for _, n in ipairs({ "DoorWindow", "Knob" }) do
				local p = model:FindFirstChild(n)
				if p then
					local w = p:FindFirstChild("DoorWeld")
					if w then w:Destroy() end
					p.Anchored = true
				end
			end
		end
	end
	if backup then
		for _, frame in ipairs(backup:GetChildren()) do
			if frame:GetAttribute("BBI_RemovedWindow") then
				frame:SetAttribute("BBI_RemovedWindow", nil)
				frame.Parent = bb
			elseif frame.Name == "DoorFrame" then
				local path = frame:GetAttribute("OriginalParent")
				local model = path and bb:FindFirstChild(path:match("Room %d+$") or "")
				if model then frame.Parent = model end
			end
		end
	end
	return "undone"
end

return M
