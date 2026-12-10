--[[
  LibraryDecor  (ModuleScript in ServerStorage > MapTools)
  Adds detail to the library (Workspace.School.Library):
    - book spines: little gold / cream / dark stripes and labels on the shelf books
      (they are children of each Book part, named "SpineBand"/"SpineLabel")
    - category plaques on top of every bookshelf (Filipiniana, History, ...)
    - folder "Decor": circulation desk (with bell, stamp, books, Philippine flag),
      card catalog, green reading lamps, globe, posters, wall clock,
      bulletin board, book stacks on the shelves and the coffee table
  Run once from the command bar:
    require(game.ServerStorage.MapTools.LibraryDecor).build()
  Remove again with .undo()
]]

local D = {}

local FLOOR = 0.5
local WOOD = Color3.fromRGB(120, 80, 50)
local DARKWOOD = Color3.fromRGB(85, 55, 35)
local BRASS = Color3.fromRGB(200, 160, 70)

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end

local NOCOLLIDE = { CanCollide = false, CanQuery = false, CanTouch = false }
local function small(parent, name, size, cf, color, material, extra)
	local props = { CanCollide = false, CanQuery = false, CanTouch = false }
	for k, v in pairs(extra or {}) do props[k] = v end
	return part(parent, name, size, cf, color, material, props)
end

local function label(p, face, text, color, bg, font, maxSize)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Text = text
	t.TextColor3 = color
	t.Font = font or Enum.Font.FredokaOne
	t.TextScaled = true
	t.RichText = true
	t.Parent = g
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.06, 0); pad.PaddingBottom = UDim.new(0.06, 0)
	pad.Parent = t
	if maxSize then
		local c = Instance.new("UITextSizeConstraint"); c.MaxTextSize = maxSize; c.Parent = t
	end
	return t
end

-- which way a shelf faces (into the room)
local function outDir(pos)
	if pos.X > 55 then return Vector3.new(-1, 0, 0) end
	return Vector3.new(0, 0, 1)
end

------------------------------------------------------------------------
-- Book spines
------------------------------------------------------------------------
local BAND_COLORS = { Color3.fromRGB(225, 190, 90), Color3.fromRGB(245, 235, 210), Color3.fromRGB(40, 35, 35) }

local function spines(lib, rng)
	local n = 0
	for _, book in ipairs(lib.Bookshelves:GetDescendants()) do
		if book:IsA("BasePart") and book.Name == "Book" then
			local out = outDir(book.Position)
			local lo = book.CFrame:VectorToObjectSpace(out)
			local depth, thick, axis
			if math.abs(lo.X) > 0.7 then
				axis = "X"; depth = book.Size.X; thick = book.Size.Z
			else
				axis = "Z"; depth = book.Size.Z; thick = book.Size.X
			end
			local face = Vector3.new(axis == "X" and math.sign(lo.X) or 0, 0, axis == "Z" and math.sign(lo.Z) or 0)
			local function addBand(name, y, h, color)
				local size = axis == "X" and Vector3.new(0.04, h, thick * 0.94) or Vector3.new(thick * 0.94, h, 0.04)
				local local_ = face * (depth / 2 + 0.02) + Vector3.new(0, y, 0)
				small(book, name, size, book.CFrame * CFrame.new(local_), color, Enum.Material.SmoothPlastic, { CastShadow = false })
				n += 1
			end
			local h = book.Size.Y
			local roll = rng:NextNumber()
			local bandColor = BAND_COLORS[rng:NextInteger(1, #BAND_COLORS)]
			if roll < 0.35 then
				addBand("SpineBand", h * 0.32, 0.09, bandColor)
				addBand("SpineBand", -h * 0.32, 0.09, bandColor)
			elseif roll < 0.7 then
				addBand("SpineBand", h * 0.3, 0.12, bandColor)
				addBand("SpineLabel", -h * 0.05, h * 0.28, Color3.fromRGB(245, 238, 220))
			elseif roll < 0.85 then
				addBand("SpineLabel", h * 0.15, h * 0.22, Color3.fromRGB(245, 238, 220))
			end
		end
	end
	return n
end

------------------------------------------------------------------------
-- Shelf plaques + books lying on top of the shelves
------------------------------------------------------------------------
local CATEGORIES = {
	-- east wall shelves (by z), then south wall shelves (by x)
	{ match = function(p) return p.X > 55 and p.Z < 12 end, text = "FILIPINIANA", color = Color3.fromRGB(190, 50, 50) },
	{ match = function(p) return p.X > 55 and p.Z > 12 and p.Z < 30 end, text = "HISTORY", color = Color3.fromRGB(150, 90, 40) },
	{ match = function(p) return p.X > 55 and p.Z > 30 and p.Z < 46 end, text = "SCIENCE", color = Color3.fromRGB(40, 120, 90) },
	{ match = function(p) return p.X > 55 and p.Z > 46 end, text = "FICTION", color = Color3.fromRGB(110, 60, 150) },
	{ match = function(p) return p.X < 25 and p.Z < 5 end, text = "REFERENCE", color = Color3.fromRGB(40, 80, 150) },
	{ match = function(p) return p.X > 25 and p.X < 36 and p.Z < 5 end, text = "MATHEMATICS", color = Color3.fromRGB(200, 120, 30) },
	{ match = function(p) return p.X > 36 and p.Z < 5 end, text = "ENCYCLOPEDIA", color = Color3.fromRGB(30, 110, 130) },
}

local function shelfTops(lib, decor, rng)
	for _, shelf in ipairs(lib.Bookshelves:GetChildren()) do
		local cf, size = shelf:GetBoundingBox()
		local pos = cf.Position
		local out = outDir(pos)
		local cat
		for _, c in ipairs(CATEGORIES) do if c.match(pos) then cat = c break end end
		local top = shelf:FindFirstChild("TopShelf")
		local topY = top and (top.Position.Y + top.Size.Y / 2) or (pos.Y + size.Y / 2)
		if cat then
			local front = pos + out * 1.07
			local plaqueCF = CFrame.lookAt(Vector3.new(front.X, topY + 0.45, front.Z), Vector3.new(front.X, topY + 0.45, front.Z) + out)
			local plaque = part(decor, "ShelfPlaque", Vector3.new(4.2, 0.9, 0.12), plaqueCF, cat.color, Enum.Material.SmoothPlastic, NOCOLLIDE)
			label(plaque, Enum.NormalId.Front, cat.text, Color3.fromRGB(255, 248, 230), nil, Enum.Font.FredokaOne)
		end
		-- a couple of book stacks lying on the top shelf, behind the plaque
		local along = Vector3.new(0, 1, 0):Cross(out)  -- direction along the shelf
		for _, k in ipairs({ -3.2, 3.2 }) do
			local base = pos + along * k - out * 0.2
			local y = topY
			for i = 1, rng:NextInteger(2, 4) do
				local h = rng:NextNumber(0.22, 0.34)
				local c = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.4, 0.7), rng:NextNumber(0.45, 0.8))
				local bcf = CFrame.lookAt(Vector3.new(base.X, y + h / 2, base.Z), Vector3.new(base.X, y + h / 2, base.Z) + out)
					* CFrame.Angles(0, math.rad(rng:NextNumber(-12, 12)), 0)
				small(decor, "TopBook", Vector3.new(rng:NextNumber(1.3, 1.7), h, rng:NextNumber(1.0, 1.3)), bcf, c)
				y += h
			end
		end
	end
end

------------------------------------------------------------------------
-- Circulation desk (west wall, north of the door)
------------------------------------------------------------------------
local function desk(decor)
	local m = Instance.new("Model")
	m.Name = "CirculationDesk"
	local cx, cz = 14.4, 41.5
	part(m, "DeskBody", Vector3.new(2.6, 3.1, 8), CFrame.new(cx, FLOOR + 1.55, cz), WOOD, Enum.Material.Wood)
	part(m, "DeskTop", Vector3.new(3.1, 0.25, 8.5), CFrame.new(cx, FLOOR + 3.225, cz), DARKWOOD, Enum.Material.Wood)
	local front = small(m, "DeskFront", Vector3.new(0.1, 1.2, 6.2), CFrame.new(cx + 1.33, FLOOR + 2.2, cz), Color3.fromRGB(40, 70, 55))
	label(front, Enum.NormalId.Right, "CIRCULATION DESK", Color3.fromRGB(255, 230, 140))
	local topY = FLOOR + 3.35
	-- desk bell
	small(m, "BellBase", Vector3.new(0.12, 0.6, 0.6), CFrame.new(cx + 0.7, topY + 0.06, cz - 3.2) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 60, 60), Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
	small(m, "Bell", Vector3.new(0.5, 0.5, 0.5), CFrame.new(cx + 0.7, topY + 0.2, cz - 3.2), BRASS, Enum.Material.Metal, { Shape = Enum.PartType.Ball })
	-- rubber stamp + ink pad
	small(m, "InkPad", Vector3.new(0.5, 0.08, 0.7), CFrame.new(cx + 0.6, topY + 0.04, cz - 2.2), Color3.fromRGB(30, 30, 80))
	small(m, "StampBase", Vector3.new(0.35, 0.15, 0.35), CFrame.new(cx + 0.6, topY + 0.16, cz - 1.5), Color3.fromRGB(70, 40, 30))
	small(m, "StampHandle", Vector3.new(0.4, 0.16, 0.16), CFrame.new(cx + 0.6, topY + 0.43, cz - 1.5) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 40, 40), nil, { Shape = Enum.PartType.Cylinder })
	-- computer
	small(m, "Monitor", Vector3.new(0.15, 1.1, 1.6), CFrame.new(cx - 0.4, topY + 0.85, cz + 0.2), Color3.fromRGB(35, 35, 40))
	small(m, "Screen", Vector3.new(0.02, 0.9, 1.4), CFrame.new(cx - 0.31, topY + 0.88, cz + 0.2), Color3.fromRGB(120, 180, 230), Enum.Material.Neon)
	small(m, "MonitorStand", Vector3.new(0.4, 0.3, 0.5), CFrame.new(cx - 0.45, topY + 0.15, cz + 0.2), Color3.fromRGB(35, 35, 40))
	small(m, "Keyboard", Vector3.new(0.5, 0.06, 1.3), CFrame.new(cx + 0.45, topY + 0.03, cz + 0.2), Color3.fromRGB(50, 50, 55))
	-- stack of books to return
	local colors = { Color3.fromRGB(170, 50, 50), Color3.fromRGB(50, 90, 160), Color3.fromRGB(60, 130, 70), Color3.fromRGB(210, 170, 60) }
	local y = topY
	for i = 1, 4 do
		small(m, "DeskBook", Vector3.new(1.1, 0.25, 1.5), CFrame.new(cx + 0.1, y + 0.125, cz + 2.4) * CFrame.Angles(0, math.rad(i * 9 - 18), 0), colors[i])
		y += 0.25
	end
	-- name plate
	local plate = small(m, "NamePlate", Vector3.new(0.1, 0.4, 1.8), CFrame.new(cx + 1.2, topY + 0.2, cz + 0.2) * CFrame.Angles(0, 0, math.rad(-12)), DARKWOOD)
	label(plate, Enum.NormalId.Right, "Mrs. Dela Cruz  •  Librarian", BRASS)
	-- small Philippine flag
	local fx, fz = cx + 0.6, cz + 3.6
	small(m, "FlagBase", Vector3.new(0.3, 0.1, 0.3), CFrame.new(fx, topY + 0.05, fz), Color3.fromRGB(60, 60, 60))
	small(m, "FlagPole", Vector3.new(0.05, 1.4, 0.05), CFrame.new(fx, topY + 0.75, fz), BRASS, Enum.Material.Metal)
	local fcf = CFrame.new(fx, topY + 1.15, fz + 0.48) -- flag hangs toward +Z, seen from the room (+X side)
	small(m, "FlagBlue", Vector3.new(0.03, 0.3, 0.9), fcf * CFrame.new(0, 0.15, 0), Color3.fromRGB(0, 56, 168))
	small(m, "FlagRed", Vector3.new(0.03, 0.3, 0.9), fcf * CFrame.new(0, -0.15, 0), Color3.fromRGB(206, 17, 38))
	local tri = Instance.new("WedgePart")
	tri.Name = "FlagWhite"
	tri.Size = Vector3.new(0.04, 0.6, 0.5)
	tri.CFrame = CFrame.new(fx + 0.0, topY + 1.15, fz + 0.28) * CFrame.Angles(0, math.rad(0), 0)
	tri.Color = Color3.new(1, 1, 1)
	tri.Anchored = true; tri.CanCollide = false; tri.CanQuery = false; tri.CanTouch = false
	tri.Parent = m
	-- make the wedge a triangle pointing away from the pole: two wedges back to back
	tri.Size = Vector3.new(0.04, 0.3, 0.5)
	tri.CFrame = CFrame.new(fx, topY + 1.15 + 0.15, fz + 0.3) * CFrame.Angles(math.rad(180), 0, 0)
	local tri2 = tri:Clone()
	tri2.CFrame = CFrame.new(fx, topY + 1.15 - 0.15, fz + 0.3)
	tri2.Parent = m
	small(m, "FlagSun", Vector3.new(0.12, 0.12, 0.12), CFrame.new(fx + 0.03, topY + 1.15, fz + 0.18), Color3.fromRGB(252, 209, 22), Enum.Material.Neon, { Shape = Enum.PartType.Ball })
	-- librarian's chair behind the desk
	part(m, "ChairSeat", Vector3.new(1.6, 0.3, 1.6), CFrame.new(cx - 2.2, FLOOR + 1.9, cz - 1.5), Color3.fromRGB(110, 60, 90), Enum.Material.Fabric)
	part(m, "ChairBack", Vector3.new(0.3, 1.8, 1.6), CFrame.new(cx - 2.9, FLOOR + 2.9, cz - 1.5), Color3.fromRGB(110, 60, 90), Enum.Material.Fabric)
	part(m, "ChairPost", Vector3.new(0.3, 1.6, 0.3), CFrame.new(cx - 2.2, FLOOR + 0.9, cz - 1.5), Color3.fromRGB(50, 50, 50), Enum.Material.Metal)
	m.Parent = decor
end

------------------------------------------------------------------------
-- Card catalog (west wall, back corner)
------------------------------------------------------------------------
local function cardCatalog(decor)
	local m = Instance.new("Model")
	m.Name = "CardCatalog"
	local cx, cz = 11.6, 51.5
	part(m, "Cabinet", Vector3.new(1.9, 4.2, 4.2), CFrame.new(cx, FLOOR + 2.1, cz), WOOD, Enum.Material.Wood)
	part(m, "CabinetTop", Vector3.new(2.1, 0.2, 4.4), CFrame.new(cx, FLOOR + 4.3, cz), DARKWOOD, Enum.Material.Wood)
	local fx = cx + 0.95 + 0.03
	for row = 0, 4 do
		for col = 0, 3 do
			local y = FLOOR + 0.55 + row * 0.75
			local z = cz - 1.5 + col * 1.0
			small(m, "Drawer", Vector3.new(0.06, 0.62, 0.88), CFrame.new(fx, y, z), Color3.fromRGB(140, 95, 60), Enum.Material.Wood)
			small(m, "Knob", Vector3.new(0.12, 0.12, 0.12), CFrame.new(fx + 0.07, y - 0.12, z), BRASS, Enum.Material.Metal, { Shape = Enum.PartType.Ball })
			small(m, "CardSlot", Vector3.new(0.02, 0.14, 0.34), CFrame.new(fx + 0.04, y + 0.14, z), Color3.fromRGB(245, 238, 220))
		end
	end
	local sign = small(m, "CatalogSign", Vector3.new(0.1, 0.6, 3.6), CFrame.new(cx, FLOOR + 4.75, cz) , Color3.fromRGB(40, 70, 55))
	label(sign, Enum.NormalId.Right, "CARD CATALOG", Color3.fromRGB(255, 230, 140))
	m.Parent = decor
end

------------------------------------------------------------------------
-- Green reading lamps on the reading tables
------------------------------------------------------------------------
local function lamps(lib, decor)
	for _, t in ipairs(lib.ReadingTables:GetChildren()) do
		local top = t:FindFirstChild("Top")
		if top then
			local y = top.Position.Y + top.Size.Y / 2
			local p = Vector3.new(top.Position.X, y, top.Position.Z - 1.6)
			local m = Instance.new("Model")
			m.Name = "ReadingLamp"
			small(m, "LampBase", Vector3.new(0.15, 0.9, 0.9), CFrame.new(p + Vector3.new(0, 0.075, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, Enum.Material.Metal, { Shape = Enum.PartType.Cylinder })
			small(m, "LampStem", Vector3.new(0.1, 1.2, 0.1), CFrame.new(p + Vector3.new(0, 0.7, 0)), BRASS, Enum.Material.Metal)
			local shade = small(m, "LampShade", Vector3.new(1.8, 0.55, 0.55), CFrame.new(p + Vector3.new(0, 1.35, 0)), Color3.fromRGB(20, 110, 60), Enum.Material.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.15 })
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 220, 160)
			light.Range = 9
			light.Brightness = 1.2
			light.Parent = shade
			m.Parent = decor
		end
	end
end

------------------------------------------------------------------------
-- Globe, posters, clock, bulletin board, coffee table books
------------------------------------------------------------------------
local function globe(decor)
	local m = Instance.new("Model")
	m.Name = "Globe"
	local p = Vector3.new(33, FLOOR, 56.5)
	part(m, "GlobeFoot", Vector3.new(0.25, 1.6, 1.6), CFrame.new(p + Vector3.new(0, 0.125, 0)) * CFrame.Angles(0, 0, math.rad(90)), DARKWOOD, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	part(m, "GlobePole", Vector3.new(0.25, 2.6, 0.25), CFrame.new(p + Vector3.new(0, 1.5, 0)), DARKWOOD, Enum.Material.Wood)
	local c = p + Vector3.new(0, 3.9, 0)
	small(m, "GlobeAxis", Vector3.new(0.08, 2.9, 0.08), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(23)), BRASS, Enum.Material.Metal)
	small(m, "GlobeBall", Vector3.new(2.3, 2.3, 2.3), CFrame.new(c), Color3.fromRGB(60, 130, 200), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
	-- a few "land" patches
	local land = { { 0.5, 0.4, -0.9 }, { -0.7, -0.2, -0.7 }, { 0.1, -0.6, 0.85 }, { 0.9, 0.2, 0.3 } }
	for i, v in ipairs(land) do
		local dir = Vector3.new(v[1], v[2], v[3]).Unit
		small(m, "Land", Vector3.new(0.9, 0.9, 0.9), CFrame.new(c + dir * 0.82), Color3.fromRGB(90, 160, 80), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
	end
	m.Parent = decor
end

local function poster(decor, name, size, pos, facing, text, bg, fg, frame)
	local cf = CFrame.lookAt(pos, pos + facing)
	part(decor, name .. "Frame", Vector3.new(size.X + 0.3, size.Y + 0.3, 0.08), cf * CFrame.new(0, 0, 0.03), frame or DARKWOOD, Enum.Material.Wood, NOCOLLIDE)
	local p = part(decor, name, Vector3.new(size.X, size.Y, 0.08), cf * CFrame.new(0, 0, -0.03), bg, Enum.Material.SmoothPlastic, NOCOLLIDE)
	label(p, Enum.NormalId.Front, text, fg, nil, Enum.Font.FredokaOne)
	return p
end

local function walls(decor)
	local IN_N = Vector3.new(0, 0, -1)  -- north wall faces south into the room
	local IN_S = Vector3.new(0, 0, 1)
	poster(decor, "QuietPoster", Vector2.new(5, 3.4), Vector3.new(17, 7.2, 59.38), IN_N,
		'🤫\nBAWAL MAINGAY!\nPlease keep quiet', Color3.fromRGB(190, 50, 60), Color3.fromRGB(255, 245, 230))
	poster(decor, "ReadPoster", Vector2.new(5, 3.4), Vector3.new(24.5, 7.2, 59.38), IN_N,
		'MAGBASA TAYO!\nLet\'s read, batchmates!\n📚', Color3.fromRGB(40, 110, 170), Color3.fromRGB(255, 250, 220))
	poster(decor, "HeroesPoster", Vector2.new(5.4, 4), Vector3.new(45, 6.8, 59.38), IN_N,
		'<b>MGA BAYANING PILIPINO</b>\nJose Rizal • Andres Bonifacio\nApolinario Mabini • Gabriela Silang\nMelchora Aquino • Emilio Jacinto', Color3.fromRGB(245, 230, 190), Color3.fromRGB(80, 45, 25))

	-- wall clock
	local clockPos = Vector3.new(45, 11.4, 59.4)
	local clock = part(decor, "WallClock", Vector3.new(0.15, 1.8, 1.8), CFrame.new(clockPos) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0), Color3.fromRGB(250, 248, 240), Enum.Material.SmoothPlastic,
		{ Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, CanTouch = false })
	clock.CFrame = CFrame.new(clockPos) * CFrame.Angles(0, math.rad(90), 0)
	small(decor, "ClockRim", Vector3.new(0.1, 2.0, 2.0), CFrame.new(clockPos + Vector3.new(0, 0, 0.04)) * CFrame.Angles(0, math.rad(90), 0), DARKWOOD, Enum.Material.Wood, { Shape = Enum.PartType.Cylinder })
	small(decor, "HourHand", Vector3.new(0.08, 0.5, 0.04), CFrame.new(clockPos + Vector3.new(0, 0, -0.1)) * CFrame.Angles(0, 0, math.rad(-60)) * CFrame.new(0, 0.22, 0), Color3.fromRGB(30, 30, 30))
	small(decor, "MinuteHand", Vector3.new(0.06, 0.75, 0.04), CFrame.new(clockPos + Vector3.new(0, 0, -0.11)) * CFrame.Angles(0, 0, math.rad(0)) * CFrame.new(0, 0.34, 0), Color3.fromRGB(30, 30, 30))

	-- bulletin board on the south wall (right of the shelves)
	local bpos = Vector3.new(53, 6.6, 0.62)
	local bcf = CFrame.lookAt(bpos, bpos + IN_S)
	part(decor, "BoardFrame", Vector3.new(8.3, 4.8, 0.08), bcf * CFrame.new(0, 0, 0.03), DARKWOOD, Enum.Material.Wood, NOCOLLIDE)
	local cork = part(decor, "CorkBoard", Vector3.new(8, 4.5, 0.08), bcf * CFrame.new(0, 0, -0.02), Color3.fromRGB(190, 145, 95), Enum.Material.Fabric, NOCOLLIDE)
	local head = small(decor, "BoardTitle", Vector3.new(4, 0.7, 0.03), bcf * CFrame.new(0, 1.75, -0.08), Color3.fromRGB(40, 70, 55))
	label(head, Enum.NormalId.Front, "ANNOUNCEMENTS", Color3.fromRGB(255, 230, 140))
	local notes = {
		{ -2.8, 0.6, "Reunion\nDance\nSat 7PM", Color3.fromRGB(255, 240, 150) },
		{ -0.9, 0.5, "Book Fair\nnext week!", Color3.fromRGB(180, 230, 255) },
		{ 1.0, 0.7, "Lost:\nblue\numbrella", Color3.fromRGB(255, 200, 210) },
		{ 2.9, 0.45, "Buwan ng\nWika\ncontest", Color3.fromRGB(200, 255, 190) },
		{ -1.9, -1.2, "Return\nbooks on\ntime :)", Color3.fromRGB(255, 255, 255) },
		{ 0.6, -1.15, "Quiet\nPlease!\nchampions", Color3.fromRGB(255, 220, 160) },
		{ 2.6, -1.2, "Batch\nphoto\nat 5PM", Color3.fromRGB(230, 210, 255) },
	}
	for i, n in ipairs(notes) do
		local note = small(decor, "Note", Vector3.new(1.5, 1.4, 0.02), bcf * CFrame.new(n[1], n[2], -0.07) * CFrame.Angles(0, 0, math.rad((i % 3 - 1) * 5)), n[4])
		label(note, Enum.NormalId.Front, n[3], Color3.fromRGB(50, 50, 60), nil, Enum.Font.PatrickHand)
		small(decor, "Pin", Vector3.new(0.14, 0.14, 0.14), bcf * CFrame.new(n[1], n[2] + 0.55, -0.11), Color3.fromRGB(220, 40, 40), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
	end
end

local function coffeeTable(lib, decor)
	local t = lib.CozyCorner:FindFirstChild("CoffeeTable")
	if not t then return end
	-- the table top is a flat cylinder lying on its side: its thin size is its height
	local y = t.Position.Y + math.min(t.Size.X, t.Size.Y, t.Size.Z) / 2
	local colors = { Color3.fromRGB(60, 120, 170), Color3.fromRGB(200, 90, 60), Color3.fromRGB(230, 200, 90) }
	for i, c in ipairs(colors) do
		small(decor, "TableBook", Vector3.new(1.0, 0.18, 1.4), CFrame.new(t.Position.X - 0.6, y + 0.09 + (i - 1) * 0.18, t.Position.Z + 0.4) * CFrame.Angles(0, math.rad(i * 14), 0), c)
	end
	small(decor, "Magazine", Vector3.new(1.2, 0.05, 1.6), CFrame.new(t.Position.X + 0.8, y + 0.03, t.Position.Z - 0.6) * CFrame.Angles(0, math.rad(-20), 0), Color3.fromRGB(240, 120, 160))
	local sign = small(decor, "StoryCornerSign", Vector3.new(2.4, 0.7, 0.1), CFrame.new(t.Position.X, y + 0.9, t.Position.Z + 1.2), Color3.fromRGB(255, 240, 210))
	small(decor, "SignStick", Vector3.new(0.08, 0.6, 0.08), CFrame.new(t.Position.X, y + 0.3, t.Position.Z + 1.2), DARKWOOD)
	label(sign, Enum.NormalId.Front, "Story Corner", Color3.fromRGB(150, 60, 110))
	label(sign, Enum.NormalId.Back, "Story Corner", Color3.fromRGB(150, 60, 110))
end

------------------------------------------------------------------------
function D.build()
	D.undo()
	local lib = workspace.School.Library
	local rng = Random.new(2026)
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	local bands = spines(lib, rng)
	shelfTops(lib, decor, rng)
	desk(decor)
	cardCatalog(decor)
	lamps(lib, decor)
	globe(decor)
	walls(decor)
	coffeeTable(lib, decor)
	decor.Parent = lib
	return ("built: %d spine pieces, %d decor parts"):format(bands, #decor:GetDescendants())
end

function D.undo()
	local lib = workspace.School.Library
	local old = lib:FindFirstChild("Decor")
	if old then old:Destroy() end
	for _, d in ipairs(lib.Bookshelves:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "SpineBand" or d.Name == "SpineLabel") then d:Destroy() end
	end
	return "removed"
end

return D
