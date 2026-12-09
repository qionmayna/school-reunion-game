--[[
  CourtRedesign  (ModuleScript in ServerStorage > MapTools)
  Turns the basketball court into a pro-looking Filipino "covered court":
   - refinished maple floor with full basketball markings: maroon painted
     keys, free-throw circles, 3-point arcs, restricted arcs, center circle
     with the school logo, sidelines, baselines and the half-court line
   - 2 pro hoops: padded stanchion base, steel post and arms, glass
     backboard with white frame and shooter square, orange rim, white net,
     padding under the board and a shot clock on top
   - a big arched roof (blue corrugated metal, silver underside, 2 skylight
     strips) on 14 blue steel columns with padded bases, white steel trusses
   - 15 hanging LED court lights
   - a center-hung 4-sided scoreboard
   - 2 blocks of concrete bleachers with wooden seats you can sit on
   - team benches, an official's table, a ball rack and water jugs
   - championship banners on both sides, a "COVERED COURT" sign at the
     entrance and a "WELCOME BACK, BATCHMATES!" banner at the far end
  Patintero Dash (Court > PatinteroField), CourtFloor and CourtPath are kept.
  The floor height does not change, so Patintero keeps working.

  Run in the Command Bar:
    require(game.ServerStorage.MapTools.CourtRedesign).run()
  Undo (puts the old court back):
    require(game.ServerStorage.MapTools.CourtRedesign).undo()
]]

local M = {}

local FY = 0.45          -- top of the court floor (PatinteroConfig FLOOR_Y)
local CZ = -120          -- center of the court (z)
local HL, HW = 39, 25    -- half length (x) and half width (z) of the court lines
local RIM_X = 34.6       -- rim center distance from the center line
local RIM_Y = 10.5
local COL_X = 53         -- roof columns
local COL_Z = { -90, -102, -114, -126, -138, -150, -162 }
local ROOF_N, ROOF_S = -88.5, -164
local EAVE_X = 56
local ARCH_R, ARCH_CY = 119, -85.5   -- roof arch: peak y 33.5, eaves y 19.5

local MAROON = Color3.fromRGB(128, 28, 40)
local GOLD = Color3.fromRGB(245, 190, 60)
local WHITE = Color3.fromRGB(248, 248, 248)
local CREAM = Color3.fromRGB(236, 228, 210)
local BLUE = Color3.fromRGB(30, 82, 150)
local ROOF_BLUE = Color3.fromRGB(36, 96, 168)
local SILVER = Color3.fromRGB(196, 200, 206)
local STEEL = Color3.fromRGB(70, 74, 82)
local BLACK = Color3.fromRGB(22, 22, 26)
local ORANGE = Color3.fromRGB(235, 100, 30)
local TEAL = Color3.fromRGB(32, 96, 100)
local WOOD = Color3.fromRGB(176, 120, 70)
local FLOOR_COLOR = Color3.fromRGB(214, 160, 102)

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

-- a bar between two points (3D)
local function beam(parent, name, a, b, thick, color, material, solid)
	local len = (b - a).Magnitude
	local p = deco(parent, name, Vector3.new(thick, thick, len), CFrame.lookAt((a + b) / 2, b), color, material or Enum.Material.Metal)
	if solid then p.CanCollide = true; p.CanQuery = true end
	return p
end

-- a painted strip on the floor between two (x, z) points
local LINE_Y = FY + 0.045
local function strip(parent, x1, z1, x2, z2, width, color, y, thick)
	local dx, dz = x2 - x1, z2 - z1
	local len = math.sqrt(dx * dx + dz * dz)
	local cf = CFrame.new((x1 + x2) / 2, y or LINE_Y, (z1 + z2) / 2) * CFrame.Angles(0, math.atan2(-dz, dx), 0)
	return deco(parent, "Line", Vector3.new(len, thick or 0.04, width), cf, color or WHITE)
end

-- an arc of floor line around (cx, cz); angles in degrees, 0 = +x, 90 = +z
local function arc(parent, cx, cz, r, a0, a1, steps, width, dashed)
	for i = 0, steps - 1 do
		if not dashed or i % 2 == 0 then
			local t0 = math.rad(a0 + (a1 - a0) * i / steps)
			local t1 = math.rad(a0 + (a1 - a0) * (i + 1) / steps)
			-- a little longer than the chord so the pieces join without gaps
			local x1, z1 = cx + r * math.cos(t0), cz + r * math.sin(t0)
			local x2, z2 = cx + r * math.cos(t1), cz + r * math.sin(t1)
			local mx, mz = (x1 + x2) / 2, (z1 + z2) / 2
			local dx, dz = x2 - x1, z2 - z1
			local len = math.sqrt(dx * dx + dz * dz) + width * 0.6
			local cf = CFrame.new(mx, LINE_Y, mz) * CFrame.Angles(0, math.atan2(-dz, dx), 0)
			deco(parent, "Line", Vector3.new(len, 0.04, width), cf, WHITE)
		end
	end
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

local function text(parent, str, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.GothamBlack
	l.TextColor3 = WHITE
	l.TextScaled = true
	l.Text = str
	for k, v in pairs(props or {}) do l[k] = v end
	l.Parent = parent
	return l
end

local function roofY(x)
	return ARCH_CY + math.sqrt(ARCH_R * ARCH_R - x * x)
end

------------------------------------------------------------------------
-- Floor and markings
------------------------------------------------------------------------
local function buildFloor(F)
	-- sport-surface apron around the wooden floor (also under the bleachers)
	part(F, "Apron", Vector3.new(112, 0.3, 76), Vector3.new(0, 0.1, (ROOF_N + ROOF_S) / 2), TEAL, Enum.Material.SmoothPlastic)
	-- maroon border band just outside the court lines
	local band = 0.04
	local BY = FY + 0.015
	for _, z in ipairs({ CZ - HW - 0.5, CZ + HW + 0.5 }) do
		deco(F, "Border", Vector3.new(80, band, 1), CFrame.new(0, BY, z), MAROON)
	end
	for _, x in ipairs({ -HL - 0.5, HL + 0.5 }) do
		deco(F, "Border", Vector3.new(1, band, 52), CFrame.new(x, BY, CZ), MAROON)
	end

	-- painted keys (maroon) with the free-throw line
	local PAINT_Y = FY + 0.02
	local keyLen = 15.8
	for _, s in ipairs({ -1, 1 }) do
		local ftX = s * (HL - keyLen)
		deco(F, "Key", Vector3.new(keyLen, 0.04, 13), CFrame.new(s * (HL - keyLen / 2), PAINT_Y, CZ), MAROON)
		-- key outline
		strip(F, s * HL, CZ - 6.5, ftX, CZ - 6.5, 0.35)
		strip(F, s * HL, CZ + 6.5, ftX, CZ + 6.5, 0.35)
		strip(F, ftX, CZ - 6.5, ftX, CZ + 6.5, 0.35)
		-- lane hash marks
		for _, d in ipairs({ 6, 8.5, 11 }) do
			for _, zs in ipairs({ -1, 1 }) do
				strip(F, s * (HL - d), CZ + zs * 6.5, s * (HL - d), CZ + zs * 7.3, 0.3)
			end
		end
		-- free-throw circle: solid toward half court, dashed inside the key
		local toCenter = s > 0 and 180 or 0
		arc(F, ftX, CZ, 5, toCenter - 90, toCenter + 90, 18, 0.3, false)
		arc(F, ftX, CZ, 5, toCenter + 90, toCenter + 270, 18, 0.3, true)
		-- restricted-area arc under the rim
		local rx = s * RIM_X
		arc(F, rx, CZ, 3.3, toCenter - 90, toCenter + 90, 12, 0.3, false)
		strip(F, rx, CZ - 3.3, rx + s * 1, CZ - 3.3, 0.3)
		strip(F, rx, CZ + 3.3, rx + s * 1, CZ + 3.3, 0.3)
		-- 3-point line: straight corners, then the arc
		local R3, corner = 19.7, 18.3
		local cornerLen = math.sqrt(R3 * R3 - corner * corner)
		strip(F, s * HL, CZ - corner, rx - s * cornerLen, CZ - corner, 0.35)
		strip(F, s * HL, CZ + corner, rx - s * cornerLen, CZ + corner, 0.35)
		local half = math.deg(math.asin(corner / R3))
		arc(F, rx, CZ, R3, toCenter - half, toCenter + half, 32, 0.35, false)
		-- coaching box marks on the sideline
		strip(F, s * 11, CZ + HW, s * 11, CZ + HW + 1.2, 0.3)
	end

	-- boundary lines and half-court line
	strip(F, -HL, CZ - HW, HL, CZ - HW, 0.4)
	strip(F, -HL, CZ + HW, HL, CZ + HW, 0.4)
	strip(F, -HL, CZ - HW, -HL, CZ + HW, 0.4)
	strip(F, HL, CZ - HW, HL, CZ + HW, 0.4)
	strip(F, 0, CZ - HW, 0, CZ + HW, 0.4)

	-- center circle with the school logo
	local circle = deco(F, "CenterPaint", Vector3.new(0.04, 10, 10), CFrame.new(0, PAINT_Y, CZ) * CFrame.Angles(0, 0, math.rad(90)), MAROON)
	circle.Shape = Enum.PartType.Cylinder
	arc(F, 0, CZ, 5, 0, 360, 36, 0.35, false)
	local logo = deco(F, "CenterLogo", Vector3.new(9, 0.05, 9), CFrame.new(0, FY + 0.07, CZ) * CFrame.Angles(0, math.rad(-90), 0), WHITE, nil, { Transparency = 1 })
	local g = gui(logo, Enum.NormalId.Top, 50)
	text(g, "HL", { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.06), TextColor3 = GOLD })
	text(g, "HALLWAY LEGENDS", { Size = UDim2.fromScale(0.9, 0.16), Position = UDim2.fromScale(0.05, 0.7), TextColor3 = WHITE })

	-- refinish the wooden floor (the old color is kept for undo)
	local floor = workspace.School.Court:FindFirstChild("CourtFloor")
	if floor then
		if floor:GetAttribute("OrigColor") == nil then floor:SetAttribute("OrigColor", floor.Color) end
		floor.Color = FLOOR_COLOR
		floor.Reflectance = 0.04
	end
end

------------------------------------------------------------------------
-- Hoops
------------------------------------------------------------------------
local function buildHoop(F, s)
	local H = Instance.new("Model")
	H.Name = s < 0 and "HoopWest" or "HoopEast"
	local rx = s * RIM_X
	local boardX = s * 35.95
	local boardBottom = RIM_Y - 0.75
	local boardY = boardBottom + 1.8
	local towardCourt = s > 0 and Enum.NormalId.Left or Enum.NormalId.Right

	-- padded stanchion base behind the baseline
	local base = part(H, "Base", Vector3.new(4.5, 2.6, 5.5), Vector3.new(s * 45, 1.55, CZ), MAROON, Enum.Material.Fabric)
	local g = gui(base, towardCourt, 40)
	text(g, "LEGENDS", { Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.05, 0.25), TextColor3 = GOLD })
	deco(H, "BaseTrim", Vector3.new(4.6, 0.3, 5.6), CFrame.new(s * 45, 2.75, CZ), GOLD)
	-- steel post with padding
	part(H, "Post", Vector3.new(1, 12, 1), Vector3.new(s * 45.2, 8.8, CZ), STEEL, Enum.Material.Metal)
	deco(H, "PostPad", Vector3.new(1.5, 5, 1.5), CFrame.new(s * 45.2, 5.4, CZ), MAROON, Enum.Material.Fabric)
	-- arms to the backboard
	for _, dz in ipairs({ -1, 1 }) do
		beam(H, "Arm", Vector3.new(s * 45.2, 14.2, CZ), Vector3.new(s * 36.35, 12.9, CZ + dz * 1.4), 0.4, STEEL)
		beam(H, "Brace", Vector3.new(s * 45.2, 9.4, CZ), Vector3.new(s * 36.35, 10.6, CZ + dz * 1.4), 0.35, STEEL)
	end
	deco(H, "BoardFrame", Vector3.new(0.25, 3, 3.4), CFrame.new(s * 36.2, boardY, CZ), STEEL, Enum.Material.Metal)

	-- glass backboard with white frame and shooter square
	part(H, "Backboard", Vector3.new(0.2, 3.6, 6), Vector3.new(boardX, boardY, CZ), Color3.fromRGB(215, 235, 245), Enum.Material.Glass, { Transparency = 0.45 })
	local fx = boardX - s * 0.13
	deco(H, "Frame", Vector3.new(0.06, 0.22, 6), CFrame.new(fx, boardY + 1.69, CZ), WHITE)
	deco(H, "Frame", Vector3.new(0.06, 0.22, 6), CFrame.new(fx, boardY - 1.69, CZ), WHITE)
	deco(H, "Frame", Vector3.new(0.06, 3.6, 0.22), CFrame.new(fx, boardY, CZ - 2.89), WHITE)
	deco(H, "Frame", Vector3.new(0.06, 3.6, 0.22), CFrame.new(fx, boardY, CZ + 2.89), WHITE)
	local sqB, sqT = RIM_Y + 0.1, RIM_Y + 1.6
	deco(H, "Square", Vector3.new(0.06, 0.15, 2), CFrame.new(fx, sqT, CZ), WHITE)
	deco(H, "Square", Vector3.new(0.06, 0.15, 2), CFrame.new(fx, sqB, CZ), WHITE)
	deco(H, "Square", Vector3.new(0.06, sqT - sqB, 0.15), CFrame.new(fx, (sqT + sqB) / 2, CZ - 0.93), WHITE)
	deco(H, "Square", Vector3.new(0.06, sqT - sqB, 0.15), CFrame.new(fx, (sqT + sqB) / 2, CZ + 0.93), WHITE)
	deco(H, "BoardPad", Vector3.new(0.5, 0.35, 6.2), CFrame.new(boardX, boardBottom - 0.1, CZ), MAROON, Enum.Material.Fabric)

	-- shot clock on top of the board
	local clock = deco(H, "ShotClock", Vector3.new(0.6, 1.1, 2.4), CFrame.new(s * 36.05, boardY + 2.45, CZ), BLACK)
	local cg = gui(clock, towardCourt, 50)
	text(cg, "24", { TextColor3 = Color3.fromRGB(255, 60, 50), Font = Enum.Font.Arcade })

	-- orange rim
	local center = Vector3.new(rx, RIM_Y, CZ)
	local N = 16
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * 0.9, 0, math.sin(a) * 0.9)
		local cf = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		deco(H, "Rim", Vector3.new(0.12, 0.12, 0.4), cf, ORANGE, Enum.Material.Metal)
	end
	deco(H, "RimBracket", Vector3.new(0.4, 0.3, 0.6), CFrame.new(s * 35.65, RIM_Y - 0.05, CZ), ORANGE, Enum.Material.Metal)

	-- white net (diamond pattern)
	local tops, bots = {}, {}
	local NN = 12
	for i = 0, NN - 1 do
		local a = i / NN * math.pi * 2
		tops[i] = center + Vector3.new(math.cos(a) * 0.85, -0.05, math.sin(a) * 0.85)
		bots[i] = center + Vector3.new(math.cos(a + math.pi / NN) * 0.5, -1.5, math.sin(a + math.pi / NN) * 0.5)
	end
	local NET = Color3.fromRGB(245, 245, 245)
	for i = 0, NN - 1 do
		beam(H, "Net", tops[i], bots[i], 0.05, NET, Enum.Material.Fabric)
		beam(H, "Net", tops[(i + 1) % NN], bots[i], 0.05, NET, Enum.Material.Fabric)
		beam(H, "Net", bots[i], bots[(i + 1) % NN], 0.05, NET, Enum.Material.Fabric)
	end
	H.Parent = F
end

------------------------------------------------------------------------
-- Roof, columns, trusses, lights
------------------------------------------------------------------------
local function trussPoints(x)
	local top = roofY(x) - 0.7
	local depth = 0.8 + 3 * math.sqrt(math.max(0, 1 - (x / COL_X) ^ 2))
	return top, top - depth
end

local function buildRoof(F)
	local len = ROOF_N - ROOF_S
	local zc = (ROOF_N + ROOF_S) / 2
	local N = 16
	for i = 0, N - 1 do
		local x0 = -EAVE_X + i * (2 * EAVE_X / N)
		local x1 = x0 + 2 * EAVE_X / N
		local y0, y1 = roofY(x0), roofY(x1)
		local cf = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, zc) * CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
		local w = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.3
		if i == 4 or i == 11 then
			-- clear polycarbonate skylight strips
			part(F, "Skylight", Vector3.new(w, 0.3, len), cf, Color3.fromRGB(205, 228, 238), Enum.Material.Glass, { Transparency = 0.5, CastShadow = false })
		else
			part(F, "RoofPanel", Vector3.new(w, 0.35, len), cf, ROOF_BLUE, Enum.Material.Metal)
			deco(F, "RoofUnderside", Vector3.new(w, 0.12, len - 0.3), cf * CFrame.new(0, -0.25, 0), SILVER, Enum.Material.Metal)
		end
		-- white fascia along the arch at both ends
		for _, z in ipairs({ ROOF_N - 0.05, ROOF_S + 0.05 }) do
			deco(F, "Fascia", Vector3.new(w, 1.6, 0.3), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, z) * CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0)) * CFrame.new(0, -0.6, 0), WHITE)
		end
	end
	deco(F, "Ridge", Vector3.new(1.2, 0.3, len + 0.4), CFrame.new(0, roofY(0) + 0.25, zc), SILVER, Enum.Material.Metal)
	for _, s in ipairs({ -1, 1 }) do
		deco(F, "Gutter", Vector3.new(0.9, 0.7, len + 0.4), CFrame.new(s * (EAVE_X + 0.2), roofY(EAVE_X) - 0.2, zc), SILVER, Enum.Material.Metal)
	end
	-- purlins under the roof
	for i = -4, 4 do
		local x = i * 12
		beam(F, "Purlin", Vector3.new(x, roofY(x) - 0.55, ROOF_N), Vector3.new(x, roofY(x) - 0.55, ROOF_S), 0.35, STEEL)
	end
end

local function buildColumns(F)
	for _, s in ipairs({ -1, 1 }) do
		local x = s * COL_X
		local _, bottomEnd = trussPoints(x)
		for _, z in ipairs(COL_Z) do
			part(F, "ColumnFoot", Vector3.new(2.6, 2.4, 2.6), Vector3.new(x, 1.45, z), CREAM, Enum.Material.Concrete)
			local h = bottomEnd + 0.6 - 2.6
			part(F, "Column", Vector3.new(1.4, h, 1.4), Vector3.new(x, 2.6 + h / 2, z), BLUE, Enum.Material.Metal)
			deco(F, "ColumnPad", Vector3.new(1.9, 4.5, 1.9), CFrame.new(x, 5.1, z), MAROON, Enum.Material.Fabric)
			deco(F, "ColumnPadTrim", Vector3.new(2, 0.3, 2), CFrame.new(x, 7.4, z), GOLD)
			-- knee brace into the truss
			local top, bottom = trussPoints(s * 46)
			beam(F, "KneeBrace", Vector3.new(x, bottomEnd - 3.5, z), Vector3.new(s * 46, bottom, z), 0.35, BLUE)
		end
		-- tie beam along each side (the banners hang from it)
		beam(F, "TieBeam", Vector3.new(x, 18.6, COL_Z[1]), Vector3.new(x, 18.6, COL_Z[#COL_Z]), 0.6, BLUE)
	end
end

local function buildTrusses(F)
	local N = 16
	local WHITE_STEEL = Color3.fromRGB(232, 234, 236)
	for _, z in ipairs(COL_Z) do
		local T = Instance.new("Folder")
		T.Name = "Truss"
		local tops, bots = {}, {}
		for i = 0, N do
			local x = -COL_X + i * (2 * COL_X / N)
			local t, b = trussPoints(x)
			tops[i] = Vector3.new(x, t, z)
			bots[i] = Vector3.new(x, b, z)
		end
		for i = 0, N - 1 do
			beam(T, "TopChord", tops[i], tops[i + 1], 0.5, WHITE_STEEL)
			beam(T, "BottomChord", bots[i], bots[i + 1], 0.42, WHITE_STEEL)
			if i % 2 == 0 then
				beam(T, "Web", tops[i], bots[i + 1], 0.22, WHITE_STEEL)
			else
				beam(T, "Web", bots[i], tops[i + 1], 0.22, WHITE_STEEL)
			end
		end
		T.Parent = F
	end
end

local function buildLights(F)
	for idx = 2, #COL_Z - 1 do
		local z = COL_Z[idx]
		for _, x in ipairs({ -24, 0, 24 }) do
			local _, bottom = trussPoints(x)
			local y = bottom - 2.6
			beam(F, "LightRod", Vector3.new(x, bottom, z), Vector3.new(x, y + 0.4, z), 0.1, STEEL)
			local housing = deco(F, "LightHousing", Vector3.new(0.8, 2.4, 2.4), CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90)), STEEL, Enum.Material.Metal)
			housing.Shape = Enum.PartType.Cylinder
			local lamp = deco(F, "LightLED", Vector3.new(0.1, 2.1, 2.1), CFrame.new(x, y - 0.42, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 250, 235), Enum.Material.Neon)
			lamp.Shape = Enum.PartType.Cylinder
			local sl = Instance.new("SurfaceLight")
			sl.Face = Enum.NormalId.Left   -- points down (the cylinder is turned on its side)
			sl.Brightness = 1.6
			sl.Range = 40
			sl.Angle = 120
			sl.Color = Color3.fromRGB(255, 248, 232)
			sl.Shadows = false
			sl.Parent = lamp
		end
	end
end

------------------------------------------------------------------------
-- Center-hung scoreboard
------------------------------------------------------------------------
local function scoreFace(p, face)
	local g = gui(p, face, 30)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
	bg.BorderSizePixel = 0
	bg.Parent = g
	text(bg, "REUNION CUP", { Size = UDim2.fromScale(1, 0.2), Position = UDim2.fromScale(0, 0.03), TextColor3 = GOLD })
	text(bg, "HOME", { Size = UDim2.fromScale(0.3, 0.13), Position = UDim2.fromScale(0.03, 0.27), TextColor3 = WHITE, Font = Enum.Font.GothamBold })
	text(bg, "GUEST", { Size = UDim2.fromScale(0.3, 0.13), Position = UDim2.fromScale(0.67, 0.27), TextColor3 = WHITE, Font = Enum.Font.GothamBold })
	text(bg, "72", { Size = UDim2.fromScale(0.3, 0.38), Position = UDim2.fromScale(0.03, 0.42), TextColor3 = Color3.fromRGB(255, 70, 60), Font = Enum.Font.Arcade })
	text(bg, "68", { Size = UDim2.fromScale(0.3, 0.38), Position = UDim2.fromScale(0.67, 0.42), TextColor3 = Color3.fromRGB(255, 70, 60), Font = Enum.Font.Arcade })
	text(bg, "04:12", { Size = UDim2.fromScale(0.32, 0.24), Position = UDim2.fromScale(0.34, 0.3), TextColor3 = Color3.fromRGB(255, 200, 60), Font = Enum.Font.Arcade })
	text(bg, "Q4", { Size = UDim2.fromScale(0.2, 0.18), Position = UDim2.fromScale(0.4, 0.6), TextColor3 = Color3.fromRGB(80, 220, 120), Font = Enum.Font.Arcade })
	text(bg, "HALLWAY LEGENDS", { Size = UDim2.fromScale(0.9, 0.1), Position = UDim2.fromScale(0.05, 0.86), TextColor3 = Color3.fromRGB(170, 175, 190), Font = Enum.Font.GothamBold })
end

local function buildScoreboard(F)
	local S = Instance.new("Model")
	S.Name = "CenterScoreboard"
	local y = 23.4
	local box = deco(S, "Box", Vector3.new(9, 4.6, 9), CFrame.new(0, y, CZ), BLACK, Enum.Material.Metal)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
		scoreFace(box, face)
	end
	deco(S, "GlowTop", Vector3.new(9.2, 0.18, 9.2), CFrame.new(0, y + 2.4, CZ), Color3.fromRGB(150, 105, 25), Enum.Material.Neon)
	deco(S, "GlowBottom", Vector3.new(9.2, 0.18, 9.2), CFrame.new(0, y - 2.4, CZ), Color3.fromRGB(150, 105, 25), Enum.Material.Neon)
	deco(S, "Bottom", Vector3.new(6, 0.8, 6), CFrame.new(0, y - 2.9, CZ), BLACK, Enum.Material.Metal)
	-- hanging frame between the two middle trusses
	local _, bottom = trussPoints(3)
	for _, x in ipairs({ -3, 3 }) do
		beam(S, "HangBeam", Vector3.new(x, bottom, CZ + 6), Vector3.new(x, bottom, CZ - 6), 0.4, STEEL)
	end
	for _, c in ipairs({ { -3, -3 }, { -3, 3 }, { 3, -3 }, { 3, 3 } }) do
		beam(S, "Cable", Vector3.new(c[1], bottom, CZ + c[2]), Vector3.new(c[1] * 1.3, y + 2.6, CZ + c[2] * 1.3), 0.1, STEEL)
	end
	S.Parent = F
end

------------------------------------------------------------------------
-- Bleachers, benches, table, extras
------------------------------------------------------------------------
local function buildBleachers(F)
	local B = Instance.new("Model")
	B.Name = "Bleachers"
	local front, depth, rise, tiers = -148.6, 2.6, 1.3, 4
	local back = front - depth * tiers
	for _, block in ipairs({ { -46, -12 }, { 12, 46 } }) do
		local xa, xb = block[1], block[2]
		local w, xc = xb - xa, (xa + xb) / 2
		for i = 1, tiers do
			local zf = front - (i - 1) * depth
			local top = 0.25 + i * rise
			part(B, "Tier", Vector3.new(w, top - 0.25, zf - back), Vector3.new(xc, (top + 0.25) / 2, (zf + back) / 2), CREAM, Enum.Material.Concrete)
			deco(B, "Riser", Vector3.new(w, rise - 0.1, 0.08), CFrame.new(xc, top - rise / 2, zf + 0.04), i % 2 == 1 and MAROON or GOLD)
			-- wooden seats, facing the court
			local n = math.floor(w / 3.4)
			for k = 0, n - 1 do
				local sx = xa + (w - n * 3.4) / 2 + 1.7 + k * 3.4
				local seat = Instance.new("Seat")
				seat.Name = "BleacherSeat"
				seat.Anchored = true
				seat.Size = Vector3.new(3.2, 0.35, 1.3)
				seat.CFrame = CFrame.new(sx, top + 0.18, zf - 0.85) * CFrame.Angles(0, math.pi, 0)
				seat.Color = WOOD
				seat.Material = Enum.Material.Wood
				seat.TopSurface = Enum.SurfaceType.Smooth
				seat.Parent = B
			end
		end
		-- steel railing at the back and both ends
		local topY = 0.25 + tiers * rise
		beam(B, "Rail", Vector3.new(xa, topY + 3, back + 0.3), Vector3.new(xb, topY + 3, back + 0.3), 0.25, SILVER, Enum.Material.Metal, true)
		for x = xa, xb, (xb - xa) / 6 do
			beam(B, "RailPost", Vector3.new(x, topY, back + 0.3), Vector3.new(x, topY + 3, back + 0.3), 0.2, SILVER)
		end
	end
	B.Parent = F
end

local function bench(F, x0, x1, z)
	local M2 = Instance.new("Model")
	M2.Name = "TeamBench"
	local w = x1 - x0
	local xc = (x0 + x1) / 2
	deco(M2, "Back", Vector3.new(w, 2, 0.3), CFrame.new(xc, 3.3, z + 0.95), BLUE, Enum.Material.SmoothPlastic)
	-- 4 legs, evenly spaced, the outer two under the ends of the seat
	-- (counted with a whole number, so the last leg is never skipped)
	for i = 0, 3 do
		local x = x0 + 0.8 + i * (w - 1.6) / 3
		part(M2, "Leg", Vector3.new(0.4, 1.7, 1.3), Vector3.new(x, 1.1, z + 0.1), STEEL, Enum.Material.Metal)
	end
	local n = math.floor(w / 2.6)
	for k = 0, n - 1 do
		local seat = Instance.new("Seat")
		seat.Name = "BenchSeat"
		seat.Anchored = true
		seat.Size = Vector3.new(2.4, 0.35, 1.5)
		seat.CFrame = CFrame.new(x0 + (w - n * 2.6) / 2 + 1.3 + k * 2.6, 2.1, z + 0.1)
		seat.Color = BLUE
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.Parent = M2
	end
	M2.Parent = F
end

local function buildSideline(F)
	bench(F, -28, -14, -91.6)
	bench(F, 14, 28, -91.6)

	-- official's table between the bleachers, facing the court
	local T = Instance.new("Model")
	T.Name = "OfficialsTable"
	local top = part(T, "Top", Vector3.new(10, 0.3, 2.2), Vector3.new(0, 3.1, -147.6), WOOD, Enum.Material.Wood)
	local front = part(T, "Front", Vector3.new(10, 2.6, 0.2), Vector3.new(0, 1.65, -146.6), MAROON, Enum.Material.SmoothPlastic)
	local g = gui(front, Enum.NormalId.Back, 40)
	text(g, "OFFICIAL TABLE", { Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.05, 0.25), TextColor3 = GOLD })
	for _, x in ipairs({ -4.8, 4.8 }) do
		part(T, "Leg", Vector3.new(0.3, 2.6, 2), Vector3.new(x, 1.65, -147.6), STEEL, Enum.Material.Metal)
	end
	for _, x in ipairs({ -3, 0, 3 }) do
		local seat = Instance.new("Seat")
		seat.Name = "TableSeat"
		seat.Anchored = true
		seat.Size = Vector3.new(1.6, 0.3, 1.6)
		seat.CFrame = CFrame.new(x, 2.0, -149.2) * CFrame.Angles(0, math.pi, 0)
		seat.Color = BLACK
		seat.Parent = T
		part(T, "ChairLeg", Vector3.new(1.2, 1.6, 1.2), Vector3.new(x, 1.05, -149.2), STEEL, Enum.Material.Metal)
	end
	-- a laptop and a buzzer on the table
	deco(T, "Laptop", Vector3.new(1.4, 0.08, 1), CFrame.new(-2, 3.3, -147.8), STEEL, Enum.Material.Metal)
	deco(T, "LaptopScreen", Vector3.new(1.4, 0.95, 0.06), CFrame.new(-2, 3.75, -148.3) * CFrame.Angles(math.rad(-12), 0, 0), BLACK)
	deco(T, "Buzzer", Vector3.new(0.6, 0.3, 0.6), CFrame.new(2, 3.4, -147.6), Color3.fromRGB(220, 40, 40))
	T.Parent = F

	-- ball rack with basketballs
	local R = Instance.new("Model")
	R.Name = "BallRack"
	part(R, "Frame", Vector3.new(4, 0.3, 1.4), Vector3.new(-36, 1.5, -91.4), STEEL, Enum.Material.Metal)
	part(R, "Frame", Vector3.new(4, 0.3, 1.4), Vector3.new(-36, 3.1, -91.4), STEEL, Enum.Material.Metal)
	for _, x in ipairs({ -37.8, -34.2 }) do
		part(R, "Leg", Vector3.new(0.25, 3.2, 1.4), Vector3.new(x, 1.85, -91.4), STEEL, Enum.Material.Metal)
	end
	for row = 0, 1 do
		for k = 0, 2 do
			local b = deco(R, "Basketball", Vector3.new(1.2, 1.2, 1.2), CFrame.new(-37.2 + k * 1.2, 2.25 + row * 1.6, -91.4), ORANGE, Enum.Material.Fabric)
			b.Shape = Enum.PartType.Ball
		end
	end
	R.Parent = F

	-- water jugs on a small table
	local W = Instance.new("Model")
	W.Name = "WaterStation"
	part(W, "Table", Vector3.new(3, 2.2, 1.6), Vector3.new(36, 1.35, -91.4), SILVER, Enum.Material.Metal)
	for _, x in ipairs({ 35.2, 36.8 }) do
		local jug = deco(W, "Jug", Vector3.new(1.4, 1.1, 1.1), CFrame.new(x, 3.15, -91.4) * CFrame.Angles(0, 0, math.rad(90)), ORANGE)
		jug.Shape = Enum.PartType.Cylinder
		deco(W, "Lid", Vector3.new(1.15, 0.2, 1.15), CFrame.new(x, 3.95, -91.4), WHITE)
	end
	W.Parent = F
end

------------------------------------------------------------------------
-- Signs and banners
------------------------------------------------------------------------
local function hangingSign(F, name, z, face, title, sub, w)
	local _, bottom = trussPoints(w / 2)
	local y = bottom - 3.2
	local p = deco(F, name, Vector3.new(w, 4.6, 0.35), CFrame.new(0, y, z), WHITE)
	local g = gui(p, face, 30)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = BLUE
	bg.BorderSizePixel = 0
	bg.Parent = g
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 10
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bg
	text(bg, title, { Size = UDim2.fromScale(0.94, 0.56), Position = UDim2.fromScale(0.03, 0.08), TextColor3 = WHITE })
	text(bg, sub, { Size = UDim2.fromScale(0.9, 0.24), Position = UDim2.fromScale(0.05, 0.66), TextColor3 = GOLD, Font = Enum.Font.GothamBold })
	for _, x in ipairs({ -w / 2 + 2, w / 2 - 2 }) do
		local _, b = trussPoints(x)
		beam(F, "SignRod", Vector3.new(x, b, z), Vector3.new(x, y + 2.3, z), 0.12, STEEL)
	end
end

local BANNERS = {
	east = { "CHAMPIONS\nINTRAMURALS\n2009", "BATCH\n2010", "HALLWAY\nLEGENDS", "CHAMPIONS\nREUNION CUP\n2018", "BATCH\n2012", "LEGENDS\nNEVER\nGRADUATE" },
	west = { "BATCH\n2008", "CHAMPIONS\nINTRAMURALS\n2011", "WELCOME\nBACK!", "BATCH\n2014", "CHAMPIONS\nREUNION CUP\n2022", "HALLWAY\nLEGENDS" },
}

local function buildBanners(F)
	for side, list in pairs(BANNERS) do
		local s = side == "east" and 1 or -1
		local face = s > 0 and Enum.NormalId.Left or Enum.NormalId.Right
		for i, str in ipairs(list) do
			local z = COL_Z[i] - 6
			local maroon = (i + (s > 0 and 0 or 1)) % 2 == 1
			local p = deco(F, "Banner", Vector3.new(0.1, 6, 4.2), CFrame.new(s * (COL_X - 0.6), 15.2, z), maroon and MAROON or GOLD, Enum.Material.Fabric)
			local g = gui(p, face, 30)
			-- a full-size frame so the banner color stays bright in the roof's shade
			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = maroon and MAROON or GOLD
			bg.BorderSizePixel = 0
			bg.Parent = g
			text(bg, str, { Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.08), TextColor3 = maroon and GOLD or MAROON })
			deco(F, "BannerFringe", Vector3.new(0.12, 0.35, 4.2), CFrame.new(s * (COL_X - 0.6), 12.05, z), maroon and GOLD or MAROON, Enum.Material.Fabric)
			beam(F, "BannerRod", Vector3.new(s * (COL_X - 0.6), 18.3, z - 2.3), Vector3.new(s * (COL_X - 0.6), 18.3, z + 2.3), 0.15, STEEL)
		end
	end
	hangingSign(F, "EntranceSign", ROOF_N - 1.2, Enum.NormalId.Back, "HALLWAY LEGENDS COVERED COURT", "Home of the Reunion Cup", 40)
	hangingSign(F, "WelcomeBanner", COL_Z[#COL_Z] + 0.6, Enum.NormalId.Back, "WELCOME BACK, BATCHMATES!", "Once a Legend, always a Legend", 36)
end

------------------------------------------------------------------------
-- run / undo
------------------------------------------------------------------------
local KEEP = { CourtFloor = true, CourtPath = true, PatinteroField = true, Redesign = true }

function M.run()
	local court = workspace.School.Court
	if court:FindFirstChild("Redesign") then return "already built (run undo first)" end
	local storage = game.ServerStorage
	local backupRoot = storage:FindFirstChild("MapBackup") or Instance.new("Folder")
	backupRoot.Name = "MapBackup"
	backupRoot.Parent = storage
	local backup = backupRoot:FindFirstChild("Court_Original") or Instance.new("Folder")
	backup.Name = "Court_Original"
	backup.Parent = backupRoot
	for _, c in ipairs(court:GetChildren()) do
		if not KEEP[c.Name] then c.Parent = backup end
	end

	local F = Instance.new("Folder")
	F.Name = "Redesign"
	F.Parent = court
	local steps = { buildFloor, function(f) buildHoop(f, -1); buildHoop(f, 1) end, buildRoof, buildColumns, buildTrusses, buildLights, buildScoreboard, buildBleachers, buildSideline, buildBanners }
	for i, fn in ipairs(steps) do
		local sub = Instance.new("Folder")
		sub.Name = ({ "Floor", "Hoops", "Roof", "Columns", "Trusses", "Lights", "Scoreboard", "Bleachers", "Sideline", "Banners" })[i]
		fn(sub)
		sub.Parent = F
		task.wait()
	end
	local n = 0
	for _, d in ipairs(F:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return "ok parts=" .. n
end

function M.undo()
	local court = workspace.School.Court
	local F = court:FindFirstChild("Redesign")
	if F then F:Destroy() end
	local backupRoot = game.ServerStorage:FindFirstChild("MapBackup")
	local backup = backupRoot and backupRoot:FindFirstChild("Court_Original")
	if backup then
		for _, c in ipairs(backup:GetChildren()) do c.Parent = court end
		backup:Destroy()
	end
	local floor = court:FindFirstChild("CourtFloor")
	if floor and floor:GetAttribute("OrigColor") then
		floor.Color = floor:GetAttribute("OrigColor")
		floor.Reflectance = 0
		floor:SetAttribute("OrigColor", nil)
	end
	return "undone"
end

return M
