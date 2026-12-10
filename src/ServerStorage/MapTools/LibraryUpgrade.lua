--[[
  LibraryUpgrade  (ModuleScript in ServerStorage > MapTools)
  Makes the library look more realistic and detailed:
    - Story Corner: round rug with a border and medallion, 4 real bean bags
      (soft body, back rest, seat dip, carry handle), a round wooden coffee
      table with legs and a lower shelf. The books, magazine, mug and the
      little "Story Corner" card now REST on the table (they used to float).
    - Reading tables: walnut tops with edge trim, apron and 4 legs; chairs
      with real legs, slatted backs and green seat cushions.
    - Plants: terracotta pots with rim, saucer and soil; a tall fiddle-leaf
      fig, a leafy monstera and a snake plant instead of 5 flat blocks.
  The seats you can sit on are kept. Old simple pieces are moved (not deleted)
  to ServerStorage > Backups > LibraryOld.
  Run once from the command bar:
    require(game.ServerStorage.MapTools.LibraryUpgrade:Clone()).build()
  Put the old look back with .undo()
]]

local ServerStorage = game:GetService("ServerStorage")

local U = {}

local FLOOR = 0.5
local WALNUT = Color3.fromRGB(110, 70, 42)
local WALNUT_DARK = Color3.fromRGB(78, 48, 30)
local OAK = Color3.fromRGB(176, 128, 82)
local BRASS = Color3.fromRGB(200, 160, 70)
local PAGES = Color3.fromRGB(246, 240, 222)
local TERRACOTTA = Color3.fromRGB(184, 98, 62)
local SOIL = Color3.fromRGB(58, 40, 28)
local LEAF = { Color3.fromRGB(46, 110, 50), Color3.fromRGB(64, 132, 60), Color3.fromRGB(36, 92, 44) }

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end

-- small decoration: can't be bumped into or clicked, no shadow
local function deco(parent, name, size, cf, color, material, props)
	local all = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	for k, v in pairs(props or {}) do all[k] = v end
	return part(parent, name, size, cf, color, material, all)
end

-- an upright disc / cylinder (Roblox cylinders lie along X, so turn it up)
local UP = CFrame.Angles(0, 0, math.rad(90))
local function disc(parent, name, dia, h, pos, color, material, solid)
	local f = solid and part or deco
	return f(parent, name, Vector3.new(h, dia, dia), CFrame.new(pos) * UP, color, material, { Shape = Enum.PartType.Cylinder })
end

-- a squashed ball (oval): soft shapes like cushions, leaves and bean bags
local function oval(parent, name, size, cf, color, material, solid)
	local f = solid and part or deco
	local p = f(parent, name, size, cf, color, material or Enum.Material.Fabric)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- a thin rod between two points
local function rod(parent, name, a, b, thick, color, material)
	local len = (b - a).Magnitude
	return deco(parent, name, Vector3.new(thick, thick, len), CFrame.lookAt((a + b) / 2, b), color, material)
end

-- a book lying flat: a cover with cream pages showing on 3 sides
local function book(parent, cf, w, h, d, color)
	local m = Instance.new("Model")
	m.Name = "Book"
	deco(m, "Cover", Vector3.new(w, h, d), cf, color, Enum.Material.SmoothPlastic)
	deco(m, "Pages", Vector3.new(w - 0.1, h * 0.7, d - 0.06), cf * CFrame.new(0.06, 0, 0), PAGES, Enum.Material.SmoothPlastic)
	m.Parent = parent
	return m
end

------------------------------------------------------------------------
-- keep the old simple pieces in ServerStorage (so undo can bring them back)
------------------------------------------------------------------------
local function backupFolder()
	local backups = ServerStorage:FindFirstChild("Backups") or Instance.new("Folder")
	backups.Name = "Backups"
	backups.Parent = ServerStorage
	local f = backups:FindFirstChild("LibraryOld") or Instance.new("Folder")
	f.Name = "LibraryOld"
	f.Parent = backups
	return f
end

local function stash(obj, store)
	local back = Instance.new("ObjectValue")
	back.Name = "OriginalParent"
	back.Value = obj.Parent
	back.Parent = obj
	obj.Parent = store
end

------------------------------------------------------------------------
-- Story Corner
------------------------------------------------------------------------
local BAG_COLORS = { Color3.fromRGB(214, 160, 60), Color3.fromRGB(40, 120, 130), Color3.fromRGB(190, 95, 70), Color3.fromRGB(110, 70, 125) }

local function rug(parent, c)
	local y = FLOOR + 0.05
	disc(parent, "RugBase", 20, 0.1, Vector3.new(c.X, y, c.Z), Color3.fromRGB(92, 52, 96), Enum.Material.Fabric, true)
	disc(parent, "RugBorder", 19.2, 0.11, Vector3.new(c.X, y + 0.005, c.Z), Color3.fromRGB(236, 222, 196), Enum.Material.Fabric)
	disc(parent, "RugField", 18.2, 0.12, Vector3.new(c.X, y + 0.01, c.Z), Color3.fromRGB(120, 72, 120), Enum.Material.Fabric)
	disc(parent, "RugRing", 12.4, 0.13, Vector3.new(c.X, y + 0.015, c.Z), Color3.fromRGB(214, 172, 96), Enum.Material.Fabric)
	disc(parent, "RugInner", 11.8, 0.14, Vector3.new(c.X, y + 0.02, c.Z), Color3.fromRGB(104, 60, 108), Enum.Material.Fabric)
	disc(parent, "RugMedallion", 5, 0.15, Vector3.new(c.X, y + 0.025, c.Z), Color3.fromRGB(236, 222, 196), Enum.Material.Fabric)
	-- a ring of small diamonds between the border and the gold ring
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = Vector3.new(c.X + math.cos(a) * 7.6, y + 0.02, c.Z + math.sin(a) * 7.6)
		deco(parent, "RugDiamond", Vector3.new(0.6, 0.14, 0.6), CFrame.new(p) * CFrame.Angles(0, a + math.rad(45), 0), Color3.fromRGB(236, 222, 196), Enum.Material.Fabric)
	end
end

local function beanBag(parent, seat, color, center)
	local m = Instance.new("Model")
	m.Name = "BeanBag"
	local p = Vector3.new(seat.Position.X, FLOOR, seat.Position.Z)
	-- it leans back away from the coffee table
	local away = Vector3.new(p.X - center.X, 0, p.Z - center.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
	local face = CFrame.lookAt(p, p - away)   -- looks toward the table
	local shade = Color3.new(color.R * 0.8, color.G * 0.8, color.B * 0.8)
	oval(m, "Body", Vector3.new(4.6, 2.3, 4.4), face * CFrame.new(0, 1.1, 0), color, Enum.Material.Fabric, true)
	oval(m, "Bottom", Vector3.new(4.4, 0.9, 4.2), face * CFrame.new(0, 0.42, 0), shade, Enum.Material.Fabric)
	oval(m, "BackRest", Vector3.new(4.0, 3.2, 2.2), face * CFrame.new(0, 2.0, 1.3) * CFrame.Angles(math.rad(-18), 0, 0), color, Enum.Material.Fabric)
	oval(m, "SeatDip", Vector3.new(2.8, 0.7, 2.6), face * CFrame.new(0, 2.05, -0.35), shade, Enum.Material.Fabric)
	-- carry handle on the back
	deco(m, "Handle", Vector3.new(0.9, 0.18, 0.25), face * CFrame.new(0, 3.35, 2.15) * CFrame.Angles(math.rad(-18), 0, 0), shade, Enum.Material.Fabric)
	-- seam line around the middle
	oval(m, "Seam", Vector3.new(4.66, 0.12, 4.46), face * CFrame.new(0, 1.25, 0), shade, Enum.Material.Fabric)
	-- the real seat sits in the dip
	seat.CFrame = face * CFrame.new(0, 2.3, -0.3)
	seat.Size = Vector3.new(2.4, 0.3, 2.4)
	m.Parent = parent
end

local function coffeeTable(parent, c)
	local m = Instance.new("Model")
	m.Name = "CoffeeTable"
	local topY = FLOOR + 1.75
	disc(m, "TableTop", 4.6, 0.22, Vector3.new(c.X, topY - 0.11, c.Z), WALNUT, Enum.Material.Wood, true)
	disc(m, "TopEdge", 4.7, 0.1, Vector3.new(c.X, topY - 0.24, c.Z), WALNUT_DARK, Enum.Material.Wood)
	disc(m, "LowerShelf", 3.6, 0.14, Vector3.new(c.X, FLOOR + 0.55, c.Z), WALNUT, Enum.Material.Wood, true)
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local top = Vector3.new(c.X, topY - 0.3, c.Z) + dir * 1.55
		local foot = Vector3.new(c.X, FLOOR + 0.06, c.Z) + dir * 1.85
		rod(m, "Leg", top, foot, 0.24, WALNUT_DARK, Enum.Material.Wood)
		disc(m, "FootCap", 0.3, 0.12, foot, BRASS, Enum.Material.Metal)
	end
	-- things resting ON the table top (bottoms exactly at topY)
	local colors = { Color3.fromRGB(60, 110, 170), Color3.fromRGB(196, 84, 60), Color3.fromRGB(226, 190, 80) }
	local y = topY
	for i, col in ipairs(colors) do
		local h = 0.2
		book(m, CFrame.new(c.X - 0.9, y + h / 2, c.Z + 0.6) * CFrame.Angles(0, math.rad(10 + i * 12), 0), 1.4, h, 1.0, col)
		y += h
	end
	-- an open book
	local ob = CFrame.new(c.X + 0.7, topY + 0.05, c.Z - 0.7) * CFrame.Angles(0, math.rad(-25), 0)
	deco(m, "OpenBookCover", Vector3.new(1.9, 0.04, 1.3), ob * CFrame.new(0, -0.02, 0), Color3.fromRGB(150, 50, 60))
	deco(m, "PageLeft", Vector3.new(0.88, 0.06, 1.2), ob * CFrame.new(-0.46, 0.02, 0) * CFrame.Angles(0, 0, math.rad(4)), PAGES)
	deco(m, "PageRight", Vector3.new(0.88, 0.06, 1.2), ob * CFrame.new(0.46, 0.02, 0) * CFrame.Angles(0, 0, math.rad(-4)), PAGES)
	-- a mug of tea
	disc(m, "Mug", 0.42, 0.5, Vector3.new(c.X + 1.1, topY + 0.25, c.Z + 0.9), Color3.fromRGB(240, 240, 235), Enum.Material.SmoothPlastic)
	disc(m, "Tea", 0.36, 0.02, Vector3.new(c.X + 1.1, topY + 0.49, c.Z + 0.9), Color3.fromRGB(120, 70, 40))
	deco(m, "MugHandle", Vector3.new(0.08, 0.3, 0.2), CFrame.new(c.X + 1.36, topY + 0.25, c.Z + 0.9), Color3.fromRGB(240, 240, 235))
	-- the little "Story Corner" tent card
	local card = CFrame.new(c.X - 0.2, topY + 0.3, c.Z - 1.4)
	for _, s in ipairs({ -1, 1 }) do
		local side = deco(m, "StoryCard", Vector3.new(1.6, 0.62, 0.03), card * CFrame.new(0, 0, s * 0.1) * CFrame.Angles(math.rad(s * 18), 0, 0), Color3.fromRGB(255, 244, 220))
		local g = Instance.new("SurfaceGui")
		g.Face = s < 0 and Enum.NormalId.Front or Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 80
		g.LightInfluence = 0.3
		g.Parent = side
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "Story Corner"
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.TextColor3 = Color3.fromRGB(150, 60, 110)
		t.Parent = g
	end
	-- magazines on the lower shelf
	local my = FLOOR + 0.62
	for i, col in ipairs({ Color3.fromRGB(240, 120, 160), Color3.fromRGB(120, 190, 220), Color3.fromRGB(250, 220, 120) }) do
		deco(m, "Magazine", Vector3.new(1.3, 0.05, 1.7), CFrame.new(c.X + 0.3, my + 0.025 + (i - 1) * 0.05, c.Z) * CFrame.Angles(0, math.rad(i * 15 - 30), 0), col)
	end
	m.Parent = parent
end

------------------------------------------------------------------------
-- Reading tables and chairs
------------------------------------------------------------------------
local function readingTable(tableModel, store)
	local top = tableModel:FindFirstChild("Top")
	if not top then return end
	-- the slab under the table and the block chairs are replaced
	for _, p in ipairs(tableModel:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "Leg" or p.Name == "ChairBack" or p.Name == "ChairLeg") then stash(p, store) end
	end
	if top:GetAttribute("OldColor") == nil then top:SetAttribute("OldColor", top.Color) end
	top.Color = WALNUT
	top.Material = Enum.Material.Wood
	local m = Instance.new("Model")
	m.Name = "Details"
	local c, s = top.Position, top.Size
	local topBottom = c.Y - s.Y / 2
	-- edge trim and apron
	deco(m, "EdgeTrim", Vector3.new(s.X + 0.12, 0.12, s.Z + 0.12), CFrame.new(c.X, topBottom + 0.06, c.Z), WALNUT_DARK, Enum.Material.Wood)
	for _, sz in ipairs({ -1, 1 }) do
		deco(m, "Apron", Vector3.new(s.X - 1, 0.45, 0.12), CFrame.new(c.X, topBottom - 0.22, c.Z + sz * (s.Z / 2 - 0.45)), WALNUT_DARK, Enum.Material.Wood)
	end
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, "Apron", Vector3.new(0.12, 0.45, s.Z - 1), CFrame.new(c.X + sx * (s.X / 2 - 0.45), topBottom - 0.22, c.Z), WALNUT_DARK, Enum.Material.Wood)
		for _, sz in ipairs({ -1, 1 }) do
			local lx, lz = c.X + sx * (s.X / 2 - 0.45), c.Z + sz * (s.Z / 2 - 0.45)
			local h = topBottom - FLOOR
			part(m, "TableLeg", Vector3.new(0.35, h, 0.35), CFrame.new(lx, FLOOR + h / 2, lz), WALNUT_DARK, Enum.Material.Wood)
			disc(m, "LegCap", 0.4, 0.06, Vector3.new(lx, FLOOR + 0.03, lz), BRASS, Enum.Material.Metal)
		end
	end
	-- a stretcher bar between the legs, low down
	deco(m, "Stretcher", Vector3.new(s.X - 1, 0.2, 0.2), CFrame.new(c.X, FLOOR + 0.6, c.Z), WALNUT_DARK, Enum.Material.Wood)

	-- chairs: the seats stay (you can sit), the rest is new
	for _, seat in ipairs(tableModel:GetChildren()) do
		if seat:IsA("Seat") then
			local sp = seat.Position
			local back = (sp.Z > c.Z) and 1 or -1     -- the back is on the side away from the table
			if seat:GetAttribute("OldColor") == nil then seat:SetAttribute("OldColor", seat.Color) end
			seat.Color = OAK
			seat.Material = Enum.Material.Wood
			local seatBottom = sp.Y - seat.Size.Y / 2
			local seatTop = sp.Y + seat.Size.Y / 2
			-- legs
			for _, lx in ipairs({ -0.75, 0.75 }) do
				for _, lz in ipairs({ -0.75, 0.75 }) do
					local h = seatBottom - FLOOR
					deco(m, "ChairLeg", Vector3.new(0.18, h, 0.18), CFrame.new(sp.X + lx, FLOOR + h / 2, sp.Z + lz), WALNUT_DARK, Enum.Material.Wood)
				end
			end
			deco(m, "LegRail", Vector3.new(1.5, 0.12, 0.12), CFrame.new(sp.X, FLOOR + 0.5, sp.Z + back * 0.75), WALNUT_DARK, Enum.Material.Wood)
			deco(m, "LegRail", Vector3.new(1.5, 0.12, 0.12), CFrame.new(sp.X, FLOOR + 0.5, sp.Z - back * 0.75), WALNUT_DARK, Enum.Material.Wood)
			-- cushion
			oval(m, "Cushion", Vector3.new(1.6, 0.22, 1.6), CFrame.new(sp.X, seatTop + 0.06, sp.Z), Color3.fromRGB(40, 100, 70), Enum.Material.Fabric)
			-- slatted back: two posts, a curved top rail and three slats
			local bz = sp.Z + back * 0.82
			for _, px in ipairs({ -0.78, 0.78 }) do
				deco(m, "BackPost", Vector3.new(0.18, 2.1, 0.18), CFrame.new(sp.X + px, seatTop + 1.0, bz) * CFrame.Angles(math.rad(back * 6), 0, 0), WALNUT_DARK, Enum.Material.Wood)
			end
			deco(m, "TopRail", Vector3.new(1.75, 0.32, 0.16), CFrame.new(sp.X, seatTop + 1.95, bz + back * 0.1) * CFrame.Angles(math.rad(back * 6), 0, 0), OAK, Enum.Material.Wood)
			for k = -1, 1 do
				deco(m, "Slat", Vector3.new(0.22, 1.4, 0.08), CFrame.new(sp.X + k * 0.42, seatTop + 1.05, bz + back * 0.05) * CFrame.Angles(math.rad(back * 6), 0, 0), OAK, Enum.Material.Wood)
			end
		end
	end
	m.Parent = tableModel
end

------------------------------------------------------------------------
-- Plants
------------------------------------------------------------------------
local function pot(m, p, dia, h)
	disc(m, "Saucer", dia + 0.5, 0.15, p + Vector3.new(0, 0.075, 0), Color3.fromRGB(160, 84, 54), Enum.Material.Slate, true)
	-- a slightly tapered pot: a narrow bottom and a wider top part
	disc(m, "PotBottom", dia * 0.85, h * 0.5, p + Vector3.new(0, 0.15 + h * 0.25, 0), TERRACOTTA, Enum.Material.Slate, true)
	disc(m, "Pot", dia, h * 0.55, p + Vector3.new(0, 0.15 + h * 0.72, 0), TERRACOTTA, Enum.Material.Slate, true)
	disc(m, "Rim", dia + 0.25, 0.3, p + Vector3.new(0, 0.15 + h - 0.05, 0), Color3.fromRGB(196, 110, 72), Enum.Material.Slate)
	disc(m, "Soil", dia - 0.15, 0.06, p + Vector3.new(0, 0.15 + h - 0.12, 0), SOIL, Enum.Material.Ground)
	return p.Y + 0.15 + h - 0.1   -- soil height
end

local function leaf(m, base, dir, tilt, len, wide, color)
	-- an oval leaf that starts at "base" and points along "dir", tipped down by "tilt" degrees
	local cf = CFrame.lookAt(base, base + dir) * CFrame.Angles(math.rad(-tilt), 0, 0) * CFrame.new(0, 0, -len / 2)
	oval(m, "Leaf", Vector3.new(wide, 0.06, len), cf, color, Enum.Material.SmoothPlastic)
	-- the middle vein
	deco(m, "Vein", Vector3.new(0.05, 0.07, len * 0.85), cf, Color3.new(color.R * 1.3, color.G * 1.25, color.B * 1.2), Enum.Material.SmoothPlastic)
end

local function fiddleLeaf(parent, p, rng)
	local m = Instance.new("Model")
	m.Name = "FiddleLeafFig"
	local soil = pot(m, p, 2.2, 2.0)
	local trunkTop = Vector3.new(p.X, soil + 3.6, p.Z)
	rod(m, "Trunk", Vector3.new(p.X, soil, p.Z), trunkTop, 0.22, Color3.fromRGB(110, 84, 60), Enum.Material.Wood)
	-- big wavy leaves spiralling up the top half of the trunk
	for i = 0, 17 do
		local a = i * 2.4
		local y = soil + 1.6 + i * 0.13
		local base = Vector3.new(p.X, y, p.Z)
		local dir = Vector3.new(math.cos(a), 0.15, math.sin(a))
		leaf(m, base, dir, rng:NextNumber(-25, 20), rng:NextNumber(1.3, 1.8), rng:NextNumber(0.85, 1.1), LEAF[rng:NextInteger(1, #LEAF)])
	end
	for i = 0, 3 do
		local a = i * 1.6
		leaf(m, trunkTop, Vector3.new(math.cos(a) * 0.4, 1, math.sin(a) * 0.4), 0, 1.4, 0.9, LEAF[2])
	end
	m.Parent = parent
end

local function monstera(parent, p, rng)
	local m = Instance.new("Model")
	m.Name = "Monstera"
	local soil = pot(m, p, 2.2, 1.7)
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local reach = rng:NextNumber(1.0, 1.6)
		local tip = Vector3.new(p.X + math.cos(a) * reach, soil + rng:NextNumber(1.6, 2.8), p.Z + math.sin(a) * reach)
		rod(m, "Stem", Vector3.new(p.X, soil, p.Z), tip, 0.1, Color3.fromRGB(70, 120, 60), Enum.Material.SmoothPlastic)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local col = LEAF[rng:NextInteger(1, #LEAF)]
		-- a wide heart-shaped leaf with split edges (two halves with a gap)
		local cf = CFrame.lookAt(tip, tip + dir) * CFrame.Angles(math.rad(-rng:NextNumber(15, 35)), 0, 0)
		for _, s in ipairs({ -1, 1 }) do
			oval(m, "Leaf", Vector3.new(0.95, 0.06, 1.7), cf * CFrame.new(s * 0.42, 0, -0.8) * CFrame.Angles(0, math.rad(s * 8), 0), col, Enum.Material.SmoothPlastic)
			for k = 1, 3 do   -- the cuts in a monstera leaf
				deco(m, "Split", Vector3.new(0.5, 0.08, 0.07), cf * CFrame.new(s * 0.62, 0, -0.35 - k * 0.38), Color3.fromRGB(40, 30, 24), Enum.Material.SmoothPlastic, { Transparency = 0.6 })
			end
		end
	end
	m.Parent = parent
end

local function snakePlant(parent, p, rng)
	local m = Instance.new("Model")
	m.Name = "SnakePlant"
	local soil = pot(m, p, 1.9, 1.8)
	for i = 0, 10 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(0, 0.55)
		local h = rng:NextNumber(2.2, 3.6)
		local base = Vector3.new(p.X + math.cos(a) * r, soil, p.Z + math.sin(a) * r)
		local lean = CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), a, math.rad(rng:NextNumber(-10, 10)))
		local cf = CFrame.new(base) * lean * CFrame.new(0, h / 2, 0)
		local blade = oval(m, "Blade", Vector3.new(0.45, h, 0.08), cf, Color3.fromRGB(46, 96, 52), Enum.Material.SmoothPlastic)
		-- yellow edges
		oval(m, "BladeEdge", Vector3.new(0.52, h * 0.97, 0.06), cf * CFrame.new(0, -0.02, 0), Color3.fromRGB(196, 190, 90), Enum.Material.SmoothPlastic)
		-- darker bands across the blade
		for k = 1, 4 do
			deco(m, "Band", Vector3.new(0.3, 0.06, 0.1), cf * CFrame.new(0, -h / 2 + k * h / 5.5, 0), Color3.fromRGB(30, 70, 40))
		end
	end
	m.Parent = parent
end

------------------------------------------------------------------------
function U.build()
	U.undo()
	local lib = workspace.School.Library
	local store = backupFolder()
	local rng = Random.new(103)
	local new = Instance.new("Folder")
	new.Name = "Upgrade"

	-- Story Corner
	local cozy = lib.CozyCorner
	local center = Vector3.new(44.5, FLOOR, 30.5)
	local oldTable = cozy:FindFirstChild("CoffeeTable")
	if oldTable then center = Vector3.new(oldTable.Position.X, FLOOR, oldTable.Position.Z) end
	local rugCenter = cozy:FindFirstChild("Rug") and cozy.Rug.Position or Vector3.new(44, 0.55, 30)
	for _, p in ipairs(cozy:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "Rug" or p.Name == "BeanBag" or p.Name == "CoffeeTable" or p.Name == "CoffeeTableLeg") then stash(p, store) end
	end
	-- the floating books, magazine and sign from LibraryDecor
	local decor = lib:FindFirstChild("Decor")
	if decor then
		for _, p in ipairs(decor:GetChildren()) do
			if p.Name == "TableBook" or p.Name == "Magazine" or p.Name == "StoryCornerSign" or p.Name == "SignStick" then stash(p, store) end
		end
	end
	rug(new, rugCenter)
	coffeeTable(new, center)
	local k = 0
	for _, seat in ipairs(cozy:GetChildren()) do
		if seat.Name == "BeanBagSeat" then
			k += 1
			seat:SetAttribute("OldCFrame", seat.CFrame)
			seat:SetAttribute("OldSize", seat.Size)
			beanBag(new, seat, BAG_COLORS[(k - 1) % #BAG_COLORS + 1], center)
		end
	end

	-- reading tables
	for _, t in ipairs(lib.ReadingTables:GetChildren()) do readingTable(t, store) end

	-- plants
	local plants = {}
	for _, m in ipairs(lib:GetChildren()) do
		if m:IsA("Model") and m.Name == "PottedPlant" then table.insert(plants, m) end
	end
	for i, m in ipairs(plants) do
		local pot0 = m:FindFirstChild("Pot")
		local base = Vector3.new(pot0 and pot0.Position.X or m:GetPivot().X, FLOOR, pot0 and pot0.Position.Z or m:GetPivot().Z)
		stash(m, store)
		if i == 1 then fiddleLeaf(new, base, rng) elseif i == 2 then monstera(new, base, rng) else snakePlant(new, base, rng) end
	end

	new.Parent = lib
	return ("Library upgraded: %d new parts"):format(#new:GetDescendants())
end

function U.undo()
	local lib = workspace.School.Library
	local up = lib:FindFirstChild("Upgrade")
	if up then up:Destroy() end
	for _, t in ipairs(lib.ReadingTables:GetChildren()) do
		local d = t:FindFirstChild("Details")
		if d then d:Destroy() end
		for _, p in ipairs(t:GetChildren()) do
			if p:IsA("BasePart") and p:GetAttribute("OldColor") then
				p.Color = p:GetAttribute("OldColor")
				p:SetAttribute("OldColor", nil)
			end
		end
	end
	for _, seat in ipairs(lib.CozyCorner:GetChildren()) do
		if seat.Name == "BeanBagSeat" and seat:GetAttribute("OldCFrame") then
			seat.CFrame = seat:GetAttribute("OldCFrame")
			seat.Size = seat:GetAttribute("OldSize")
		end
	end
	local backups = ServerStorage:FindFirstChild("Backups")
	local store = backups and backups:FindFirstChild("LibraryOld")
	if store then
		for _, obj in ipairs(store:GetChildren()) do
			local back = obj:FindFirstChild("OriginalParent")
			if back and back.Value then
				obj.Parent = back.Value
				back:Destroy()
			end
		end
	end
	return "Library back to the old look"
end

return U
