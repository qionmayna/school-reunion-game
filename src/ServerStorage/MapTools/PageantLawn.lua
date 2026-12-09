--[[
  PageantLawn  (ModuleScript in ServerStorage.MapTools)
  Builds the "Muse & Escort of the Week" lawn between the covered court,
  the yellow school building and the white east building.
  v55: the "pro" redesign.

   - Grand stage: glossy floor with a round apron, marble pillars, velvet
     curtains, a gold crown on top, a big Top 3 screen with marquee bulbs,
     and a lighting truss with colored moving-head lights
   - Catwalk: white marble with gold LED edges, uplights, two flower arches,
     a round end platform, and gold audience chairs on both sides
   - Throne Gazebo (front left): marble columns, a tiered dome, sheer drapes,
     fairy lights and two velvet thrones for last week's winners
   - Ballot Booth (front right): navy booth with a striped awning, pennants,
     a marquee sign and a glass ballot box
   - Hall of Fame (left) and Candidate Wall (right): framed boards with
     marquee bulbs, set along the sides so they don't block the runway
   - A balloon arch at the entrance, a red carpet with velvet ropes,
     string lights over the carpet, and topiaries
  The screens and boards are filled in by ServerScriptService.PageantServer
  while the game runs (in Edit mode they show a placeholder).

  Run once from the command bar:
      require(game.ServerStorage.MapTools.PageantLawn).run()
  Undo:
      require(game.ServerStorage.MapTools.PageantLawn).undo()
]]

local M = {}

local NAME = "PageantLawn"
local CX = 88

local GAZEBO = Vector3.new(72, 0, -96)
local BOOTH = Vector3.new(104, 0, -96)
local ARCH_Z = -76

local PALMS = {
	{ Near = Vector3.new(100, 0, -160), To = Vector3.new(108, 0, -175) },
}

local GOLD = Color3.fromRGB(222, 178, 70)
local PLUM_DARK = Color3.fromRGB(34, 22, 40)
local STAGE_FLOOR = Color3.fromRGB(26, 20, 30)
local MAROON = Color3.fromRGB(130, 22, 44)
local MAROON_DARK = Color3.fromRGB(104, 16, 34)
local VELVET = Color3.fromRGB(150, 24, 48)
local PINK = Color3.fromRGB(240, 150, 190)
local BLUSH = Color3.fromRGB(248, 205, 218)
local WHITE = Color3.fromRGB(250, 246, 238)
local IVORY = Color3.fromRGB(240, 234, 222)
local NAVY = Color3.fromRGB(28, 38, 84)
local LEAF = Color3.fromRGB(64, 120, 58)
local DARK_WOOD = Color3.fromRGB(86, 58, 38)
local BULB = Color3.fromRGB(255, 214, 150)
local TRUSS = Color3.fromRGB(176, 178, 186)
local BLACK = Color3.fromRGB(24, 24, 28)
local NEON_PINK = Color3.fromRGB(255, 90, 170)
local NEON_BLUE = Color3.fromRGB(90, 150, 255)

------------------------------------------------------------------ helpers
local function P(parent, name, size, cf, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- a part you can't bump into (decoration)
local function D(parent, name, size, cf, color, material, class)
	local p = P(parent, name, size, cf, color, material, class)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if math.max(size.X, size.Y, size.Z) < 3 then p.CastShadow = false end
	return p
end

local function ball(parent, pos, d, color, material, name)
	local p = D(parent, name or "Ball", Vector3.new(d, d, d), pos, color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function bulb(parent, pos, d)
	return ball(parent, pos, d or 0.4, BULB, Enum.Material.Neon, "Bulb")
end

-- an upright cylinder
local function cyl(parent, name, height, dia, pos, color, material, solid)
	local f = solid and P or D
	local p = f(parent, name, Vector3.new(height, dia, dia), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- a thin bar from a to b
local function rod(parent, name, a, b, t, color, material, solid)
	local len = (b - a).Magnitude
	if len < 0.01 then return nil end
	local dir = (b - a).Unit
	local up = math.abs(dir.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
	local f = solid and P or D
	return f(parent, name, Vector3.new(t, t, len), CFrame.lookAt((a + b) / 2, b, up), color, material)
end

local function facing(pos, dir)
	return CFrame.lookAt(pos, pos + dir)
end

local function textGui(part, text, fg, ppsd, font)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppsd or 40
	g.LightInfluence = 0.2
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBlack
	t.TextColor3 = fg or GOLD
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.14, 0)
	pad.PaddingBottom = UDim.new(0.14, 0)
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = part
	return g
end

local function sign(parent, name, size, cf, bg, text, fg)
	local p = D(parent, name, size, cf, bg, Enum.Material.SmoothPlastic)
	textGui(p, text, fg)
	return p
end

-- what a screen shows in Edit mode (PageantServer replaces it while the game runs)
local function placeholder(part, title, sub, titleColor, subColor, statusName)
	local g = Instance.new("SurfaceGui")
	g.Name = "PageantGui"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = statusName or "Title"
	t.BackgroundTransparency = 1
	t.Size = sub and UDim2.fromScale(0.9, 0.3) or UDim2.fromScale(0.94, 0.8)
	t.Position = sub and UDim2.fromScale(0.05, 0.25) or UDim2.fromScale(0.03, 0.1)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = titleColor
	t.Text = title
	t.Parent = g
	if sub then
		local s = Instance.new("TextLabel")
		s.BackgroundTransparency = 1
		s.Size = UDim2.fromScale(0.9, 0.14)
		s.Position = UDim2.fromScale(0.05, 0.6)
		s.Font = Enum.Font.GothamBold
		s.TextScaled = true
		s.TextColor3 = subColor
		s.Text = sub
		s.Parent = g
	end
	g.Parent = part
end

-- bulbs around a rectangle (cf = the middle of the rectangle, facing out)
local function marquee(parent, cf, w, h, spacing, d)
	local nx = math.max(1, math.floor(w / spacing))
	local ny = math.max(1, math.floor(h / spacing))
	for i = 0, nx do
		local x = -w / 2 + i * w / nx
		bulb(parent, (cf * CFrame.new(x, h / 2, 0)).Position, d)
		bulb(parent, (cf * CFrame.new(x, -h / 2, 0)).Position, d)
	end
	for j = 1, ny - 1 do
		local y = -h / 2 + j * h / ny
		bulb(parent, (cf * CFrame.new(-w / 2, y, 0)).Position, d)
		bulb(parent, (cf * CFrame.new(w / 2, y, 0)).Position, d)
	end
end

-- a string of lights that sags in the middle
local function festoon(parent, a, b, sag, spacing)
	local n = math.max(2, math.floor((b - a).Magnitude / spacing))
	local prev
	for i = 0, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		if prev then rod(parent, "Wire", prev, p, 0.08, BLACK) end
		if i > 0 and i < n then bulb(parent, p - Vector3.new(0, 0.28, 0), 0.42) end
		prev = p
	end
end

-- a metal lighting truss (a square box of 4 bars with zigzag braces)
local function truss(parent, a, b, w)
	local dir = (b - a).Unit
	local len = (b - a).Magnitude
	local u = math.abs(dir.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	local v = dir:Cross(u).Unit
	u = v:Cross(dir).Unit
	local h = w / 2
	local corners = { u * h + v * h, u * h - v * h, -u * h - v * h, -u * h + v * h }
	for _, c in ipairs(corners) do rod(parent, "Chord", a + c, b + c, 0.24, TRUSS, Enum.Material.Metal) end
	local n = math.max(1, math.floor(len / w))
	local step = len / n
	for i = 0, n - 1 do
		local p0 = a + dir * (i * step)
		local p1 = a + dir * ((i + 1) * step)
		for k = 1, 4 do
			local c1, c2 = corners[k], corners[k % 4 + 1]
			if i % 2 == 0 then
				rod(parent, "Brace", p0 + c1, p1 + c2, 0.14, TRUSS, Enum.Material.Metal)
			else
				rod(parent, "Brace", p0 + c2, p1 + c1, 0.14, TRUSS, Enum.Material.Metal)
			end
		end
	end
end

local function topiary(parent, pos)
	local T = Instance.new("Model")
	T.Name = "Topiary"
	cyl(T, "Pot", 1.6, 1.8, pos + Vector3.new(0, 0.8, 0), WHITE, Enum.Material.Marble, true)
	cyl(T, "PotBand", 0.25, 1.95, pos + Vector3.new(0, 1.35, 0), GOLD, Enum.Material.Metal)
	cyl(T, "Trunk", 1.4, 0.25, pos + Vector3.new(0, 2.2, 0), DARK_WOOD, Enum.Material.Wood)
	ball(T, pos + Vector3.new(0, 3.4, 0), 1.9, LEAF, Enum.Material.Grass, "Leaves")
	ball(T, pos + Vector3.new(0, 4.75, 0), 1.35, LEAF, Enum.Material.Grass, "Leaves")
	ball(T, pos + Vector3.new(0, 5.75, 0), 0.85, LEAF, Enum.Material.Grass, "Leaves")
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		ball(T, pos + Vector3.new(math.cos(a) * 0.85, 3.7, math.sin(a) * 0.85), 0.4, (k % 2 == 0) and PINK or WHITE, nil, "Flower")
	end
	T.Parent = parent
end

------------------------------------------------------------------ stage
local function buildStage(m)
	local R = Instance.new("Model")
	R.Name = "Stage"
	-- floor and the round apron in front
	local floor = P(R, "StageFloor", Vector3.new(34, 3, 16), Vector3.new(CX, 1.5, -164), STAGE_FLOOR)
	floor.Reflectance = 0.15
	local apron = cyl(R, "Apron", 3, 14, Vector3.new(CX, 1.5, -156), STAGE_FLOOR, Enum.Material.SmoothPlastic, true)
	apron.Reflectance = 0.15
	cyl(R, "ApronTrim", 0.3, 14.3, Vector3.new(CX, 2.8, -156), GOLD, Enum.Material.Metal)
	cyl(R, "MedallionRing", 0.06, 6.4, Vector3.new(CX, 3.0, -155), GOLD, Enum.Material.Metal)
	cyl(R, "Medallion", 0.08, 5.6, Vector3.new(CX, 3.0, -155), MAROON, Enum.Material.Fabric)
	D(R, "StageSkirt", Vector3.new(34, 2.6, 0.2), Vector3.new(CX, 1.3, -155.9), MAROON, Enum.Material.Fabric)
	D(R, "SkirtTrim", Vector3.new(34.2, 0.3, 0.3), Vector3.new(CX, 2.8, -155.9), GOLD, Enum.Material.Metal)
	-- the glowing gold edge: straight on both sides, then around the front of the round apron
	-- (it follows the gold trim instead of cutting straight across the half-circle)
	local APRON_R = 7.05
	for _, sx in ipairs({ -1, 1 }) do
		local x0, x1 = CX + sx * APRON_R, CX + sx * 17
		local led = D(R, "StageLED", Vector3.new(math.abs(x1 - x0), 0.14, 0.14), Vector3.new((x0 + x1) / 2, 3.02, -155.85), GOLD, Enum.Material.Neon)
		led:SetAttribute("PageantGlow", true)
	end
	local n = 40
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi      -- 0..180 degrees = the front half (toward +Z)
		local pos = Vector3.new(CX + math.cos(a) * APRON_R, 3.02, -156 + math.sin(a) * APRON_R)
		-- an opening where the catwalk starts, so the catwalk's edge lines flow into it
		if math.abs(pos.X - CX) > 2.85 then
			local seg = D(R, "StageLED", Vector3.new(0.14, 0.14, 2 * APRON_R * math.sin(math.pi / (2 * n)) + 0.03), pos, GOLD, Enum.Material.Neon)
			seg.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
			seg:SetAttribute("PageantGlow", true)
		end
	end
	-- stairs at both front corners, with gold rails
	for _, sx in ipairs({ -1, 1 }) do
		local x = CX + sx * 13
		for i = 1, 3 do
			local h = 3 - i * 0.75
			P(R, "Step", Vector3.new(4, h, 1), Vector3.new(x, h / 2, -155.5 + (i - 1)), STAGE_FLOOR)
			D(R, "StepEdge", Vector3.new(4, 0.08, 0.1), Vector3.new(x, h + 0.01, -155.05 + (i - 1)), GOLD, Enum.Material.Metal)
		end
		for _, ex in ipairs({ -2.1, 2.1 }) do
			local a = Vector3.new(x + ex, 3, -156)
			local b = Vector3.new(x + ex, 0.75, -153)
			rod(R, "RailPost", a, a + Vector3.new(0, 1.8, 0), 0.18, GOLD, Enum.Material.Metal)
			rod(R, "RailPost", b, b + Vector3.new(0, 1.8, 0), 0.18, GOLD, Enum.Material.Metal)
			rod(R, "Rail", a + Vector3.new(0, 1.8, 0), b + Vector3.new(0, 1.8, 0), 0.16, GOLD, Enum.Material.Metal)
		end
	end

	-- back wall and the Top 3 screen
	P(R, "BackWall", Vector3.new(38, 24, 0.5), Vector3.new(CX, 12, -172.75), PLUM_DARK, Enum.Material.Fabric)
	local screen = D(R, "TopScreen", Vector3.new(24, 12, 0.3), facing(Vector3.new(CX, 11, -172.3), Vector3.new(0, 0, 1)), Color3.fromRGB(16, 12, 22))
	screen:SetAttribute("PageantScreen", "Top3")
	placeholder(screen, "👑 TOP 3 THIS WEEK", "Muse and Escort rankings show here while the game runs", GOLD, Color3.fromRGB(230, 215, 230))
	D(R, "ScreenFrame", Vector3.new(25.2, 13.2, 0.2), facing(Vector3.new(CX, 11, -172.45), Vector3.new(0, 0, 1)), GOLD, Enum.Material.Metal)
	marquee(R, facing(Vector3.new(CX, 11, -172.2), Vector3.new(0, 0, 1)), 26, 14, 1.25, 0.42)

	-- marble pillars with gold bands and a pink light strip
	for _, sx in ipairs({ -1, 1 }) do
		local x = CX + sx * 18.5
		P(R, "Plinth", Vector3.new(3.8, 1.5, 3.8), Vector3.new(x, 0.75, -171.5), IVORY, Enum.Material.Marble)
		P(R, "Pillar", Vector3.new(3, 24, 3), Vector3.new(x, 13.5, -171.5), IVORY, Enum.Material.Marble)
		for _, y in ipairs({ 2, 7, 13, 19 }) do
			D(R, "PillarBand", Vector3.new(3.2, 0.4, 3.2), Vector3.new(x, y, -171.5), GOLD, Enum.Material.Metal)
		end
		D(R, "Capital", Vector3.new(3.9, 1, 3.9), Vector3.new(x, 26, -171.5), GOLD, Enum.Material.Metal)
		D(R, "PillarLight", Vector3.new(0.4, 15, 0.1), Vector3.new(x, 11, -169.97), NEON_PINK, Enum.Material.Neon)
	end

	-- header with the title and a gold crown on top
	P(R, "Header", Vector3.new(40, 3, 2.4), Vector3.new(CX, 23.5, -171.6), MAROON, Enum.Material.Fabric)
	D(R, "HeaderTrim", Vector3.new(40.2, 0.3, 2.6), Vector3.new(CX, 22.05, -171.6), GOLD, Enum.Material.Metal)
	D(R, "HeaderTrim", Vector3.new(40.2, 0.3, 2.6), Vector3.new(CX, 24.95, -171.6), GOLD, Enum.Material.Metal)
	sign(R, "StageSign", Vector3.new(30, 2.3, 0.2), facing(Vector3.new(CX, 23.5, -170.35), Vector3.new(0, 0, 1)), MAROON, "MUSE & ESCORT OF THE WEEK", GOLD)
	local base = Vector3.new(CX, 25.1, -171.6)
	D(R, "CrownBand", Vector3.new(7, 1.4, 1.8), base + Vector3.new(0, 0.7, 0), GOLD, Enum.Material.Metal)
	for k = -2, 2 do
		local h = 2.8 - math.abs(k) * 0.45
		local cf = CFrame.new(base + Vector3.new(k * 1.4, 1.4 + h / 2 - 0.2, 0)) * CFrame.Angles(0, 0, math.rad(-k * 12))
		D(R, "CrownPoint", Vector3.new(0.8, h, 0.8), cf, GOLD, Enum.Material.Metal)
		ball(R, (cf * CFrame.new(0, h / 2 + 0.25, 0)).Position, 0.7, (k % 2 == 0) and NEON_PINK or NEON_BLUE, Enum.Material.Neon, "Gem")
	end
	ball(R, base + Vector3.new(0, 0.7, -0.95), 0.9, NEON_PINK, Enum.Material.Neon, "Gem")

	-- velvet curtains on both sides of the screen, with a swag valance
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 4 do
			local x = CX + sx * (12.5 + i)
			D(R, "Curtain", Vector3.new(1.1, 18.6, 0.3), Vector3.new(x, 12.3, -171.9 + (i % 2) * 0.3), (i % 2 == 0) and VELVET or MAROON_DARK, Enum.Material.Fabric)
		end
		rod(R, "TieBack", Vector3.new(CX + sx * 12.3, 8, -171.2), Vector3.new(CX + sx * 17, 8.6, -171.2), 0.25, GOLD, Enum.Material.Metal)
	end
	for i = 0, 24 do
		ball(R, Vector3.new(CX - 16.8 + i * 1.4, 21.6, -171.1), 1.5, (i % 2 == 0) and VELVET or MAROON_DARK, Enum.Material.Fabric, "Swag")
	end
	D(R, "Fringe", Vector3.new(34, 0.35, 0.1), Vector3.new(CX, 20.85, -170.4), GOLD, Enum.Material.Metal)

	-- lighting truss on two towers, with moving-head lights aimed at the catwalk
	local ty, tz = 25, -157.5
	truss(R, Vector3.new(CX - 20.5, ty, tz), Vector3.new(CX + 20.5, ty, tz), 1.6)
	for _, sx in ipairs({ -1, 1 }) do
		local x = CX + sx * 20.5
		truss(R, Vector3.new(x, 0.3, tz), Vector3.new(x, ty - 0.8, tz), 1.6)
		P(R, "TrussPlate", Vector3.new(2.6, 0.3, 2.6), Vector3.new(x, 0.15, tz), BLACK, Enum.Material.Metal)
		local col = P(R, "TrussCollider", Vector3.new(1.8, 24, 1.8), Vector3.new(x, 12, tz), BLACK)
		col.Transparency = 1
	end
	local heads = {
		{ -15, -150, NEON_PINK }, { -9, -140, WHITE }, { -3, -128, NEON_BLUE },
		{ 3, -128, NEON_BLUE }, { 9, -140, WHITE }, { 15, -150, NEON_PINK },
	}
	for _, h in ipairs(heads) do
		local pos = Vector3.new(CX + h[1], ty - 1.6, tz)
		D(R, "Yoke", Vector3.new(1.6, 0.3, 0.6), Vector3.new(CX + h[1], ty - 0.95, tz), BLACK, Enum.Material.Metal)
		local cf = CFrame.lookAt(pos, Vector3.new(CX, 3, h[2]))
		D(R, "MovingHead", Vector3.new(1.1, 1.1, 1.6), cf, BLACK, Enum.Material.Metal)
		local lens = D(R, "Lens", Vector3.new(0.9, 0.9, 0.1), cf * CFrame.new(0, 0, -0.82), h[3], Enum.Material.Neon)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 28
		light.Range = 45
		light.Brightness = 4
		light.Color = h[3]
		-- off until someone walks the runway (PageantServer turns it on and aims it at them),
		-- so it doesn't leave a colored glow spot on the stage
		light.Enabled = false
		light.Parent = lens
	end

	-- confetti comes from here at the coronation
	local c = D(R, "ConfettiPoint", Vector3.new(30, 1, 30), Vector3.new(CX, 20, -138), WHITE)
	c.Transparency = 1
	topiary(R, Vector3.new(CX - 16, 0, -153))
	topiary(R, Vector3.new(CX + 16, 0, -153))
	R.Parent = m
end

------------------------------------------------------------------ catwalk
local function chair(parent, pos, dir)
	local C = Instance.new("Model")
	C.Name = "AudienceChair"
	local right = dir:Cross(Vector3.yAxis)
	local seat = P(C, "Seat", Vector3.new(1.5, 0.35, 1.5), facing(pos + Vector3.new(0, 1.75, 0), dir), VELVET, Enum.Material.Fabric, "Seat")
	seat.Anchored = true
	D(C, "Back", Vector3.new(1.5, 2, 0.2), facing(pos - dir * 0.7 + Vector3.new(0, 2.9, 0), dir), GOLD, Enum.Material.Metal)
	for _, s in ipairs({ -1, 1 }) do
		D(C, "Frame", Vector3.new(0.15, 1.6, 1.4), facing(pos + right * (s * 0.68) + Vector3.new(0, 0.8, 0), dir), GOLD, Enum.Material.Metal)
	end
	C.Parent = parent
end

local function flowerArch(parent, z)
	local A = Instance.new("Model")
	A.Name = "FlowerArch"
	local r, top = 4.6, 9
	local colors = { PINK, WHITE, BLUSH }
	for _, sx in ipairs({ -1, 1 }) do
		local x = CX + sx * r
		rod(A, "Frame", Vector3.new(x, 0, z), Vector3.new(x, top, z), 0.3, GOLD, Enum.Material.Metal, true)
		for i = 0, 9 do
			local y = 0.6 + i * 0.9
			local off = (i % 2 == 0) and 0.35 or -0.35
			ball(A, Vector3.new(x + off, y, z + 0.3), 0.9, colors[i % 3 + 1], nil, "Flower")
			ball(A, Vector3.new(x - off, y + 0.45, z - 0.3), 0.6, LEAF, Enum.Material.Grass, "Leaf")
		end
	end
	local n = 16
	local prev
	for i = 0, n do
		local a = i / n * math.pi
		local p = Vector3.new(CX + math.cos(a) * r, top + math.sin(a) * r, z)
		if prev then rod(A, "Frame", prev, p, 0.3, GOLD, Enum.Material.Metal) end
		prev = p
		ball(A, p + Vector3.new(0, 0, 0.3), 1.0, colors[i % 3 + 1], nil, "Flower")
		ball(A, p + Vector3.new(0, 0.2, -0.3), 0.7, (i % 2 == 0) and LEAF or WHITE, (i % 2 == 0) and Enum.Material.Grass or nil, "Flower")
	end
	-- a small chandelier that lights the catwalk
	rod(A, "Chain", Vector3.new(CX, top + r, z), Vector3.new(CX, top + r - 1.6, z), 0.08, GOLD, Enum.Material.Metal)
	local crystal = ball(A, Vector3.new(CX, top + r - 2, z), 0.8, Color3.fromRGB(255, 240, 220), Enum.Material.Neon, "Crystal")
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 80
	light.Range = 16
	light.Brightness = 1.5
	light.Color = Color3.fromRGB(255, 225, 200)
	light.Parent = crystal
	A.Parent = parent
end

local function buildCatwalk(m)
	local R = Instance.new("Model")
	R.Name = "Catwalk"
	local z0, z1 = -149, -122
	local len, zc = math.abs(z0 - z1), (z0 + z1) / 2
	local walk = P(R, "Catwalk", Vector3.new(6, 3, len), Vector3.new(CX, 1.5, zc), WHITE, Enum.Material.Marble)
	walk.Reflectance = 0.08
	local endp = cyl(R, "EndPlatform", 3, 12, Vector3.new(CX, 1.5, z1), WHITE, Enum.Material.Marble, true)
	endp.Reflectance = 0.08
	cyl(R, "EndTrim", 0.3, 12.3, Vector3.new(CX, 2.8, z1), GOLD, Enum.Material.Metal)
	cyl(R, "EndRing", 0.06, 8.6, Vector3.new(CX, 3.0, z1), GOLD, Enum.Material.Metal)
	cyl(R, "EndCarpet", 0.08, 8, Vector3.new(CX, 3.0, z1), MAROON, Enum.Material.Fabric)
	D(R, "Carpet", Vector3.new(3, 0.08, len), Vector3.new(CX, 3.0, zc), MAROON, Enum.Material.Fabric)
	-- glowing gold lines: along both edges of the catwalk, then around the round
	-- end platform (outer rim + the inner gold ring) instead of across it
	local OUTER, INNER = 5.85, 4.3
	local ledEnd = z1 - math.sqrt(OUTER ^ 2 - 2.85 ^ 2)
	local ledLen, ledZ = math.abs(z0 - ledEnd), (z0 + ledEnd) / 2
	local function glowRing(radius, y, gap)
		local n = 56
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * math.pi * 2
			local pos = Vector3.new(CX + math.cos(a) * radius, y, z1 + math.sin(a) * radius)
			-- leave an opening where the catwalk joins, so the edge lines flow into the ring
			if not (gap and pos.Z < z1 and math.abs(pos.X - CX) < gap) then
				local seg = D(R, "RingLED", Vector3.new(0.14, 0.12, 2 * radius * math.sin(math.pi / n) + 0.03), pos, GOLD, Enum.Material.Neon)
				seg.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
				seg:SetAttribute("PageantGlow", true)
			end
		end
	end
	glowRing(OUTER, 3.03, 2.85)
	glowRing(INNER, 3.07)
	for _, sx in ipairs({ -1, 1 }) do
		D(R, "SideTrim", Vector3.new(0.1, 0.3, len), Vector3.new(CX + sx * 3.05, 2.8, zc), GOLD, Enum.Material.Metal)
		local led = D(R, "EdgeLED", Vector3.new(0.14, 0.12, ledLen), Vector3.new(CX + sx * 2.85, 3.03, ledZ), GOLD, Enum.Material.Neon)
		led:SetAttribute("PageantGlow", true)
		local k = 0
		for z = -147, -125, 3 do
			k += 1
			D(R, "Uplight", Vector3.new(0.1, 0.5, 1.2), Vector3.new(CX + sx * 3.06, 1.5, z), (k % 2 == 0) and NEON_PINK or NEON_BLUE, Enum.Material.Neon)
		end
	end
	-- steps down from the end platform
	P(R, "Step", Vector3.new(5, 2.25, 1.6), Vector3.new(CX, 1.125, -115.8), WHITE, Enum.Material.Marble)
	P(R, "Step", Vector3.new(5, 1.5, 1), Vector3.new(CX, 0.75, -114.5), WHITE, Enum.Material.Marble)
	P(R, "Step", Vector3.new(5, 0.75, 1), Vector3.new(CX, 0.375, -113.5), WHITE, Enum.Material.Marble)

	flowerArch(R, -143)
	flowerArch(R, -131)

	-- gold chairs on both sides, facing the catwalk
	-- (none within 9 studs of the round platform's center, so it has room around it)
	for _, sx in ipairs({ -1, 1 }) do
		for _, off in ipairs({ 5.5, 7.5 }) do
			for z = -147, -123, 2 do
				local nearPlatform = (Vector3.new(off, 0, z - z1)).Magnitude < 9
				if z ~= -143 and z ~= -131 and not nearPlatform then
					chair(R, Vector3.new(CX + sx * off, 0, z), Vector3.new(-sx, 0, 0))
				end
			end
		end
	end
	topiary(R, Vector3.new(CX - 4.5, 0, -112.5))
	topiary(R, Vector3.new(CX + 4.5, 0, -112.5))
	R.Parent = m
end

------------------------------------------------------------------ throne gazebo
local function buildGazebo(m)
	local G = Instance.new("Model")
	G.Name = "ThroneGazebo"
	local c = GAZEBO
	cyl(G, "Step", 0.5, 16, c + Vector3.new(0, 0.25, 0), WHITE, Enum.Material.Marble, true)
	cyl(G, "Floor", 1, 14, c + Vector3.new(0, 1, 0), WHITE, Enum.Material.Marble, true)
	cyl(G, "FloorTrim", 0.2, 14.2, c + Vector3.new(0, 1.4, 0), GOLD, Enum.Material.Metal)
	cyl(G, "Carpet", 0.06, 7, c + Vector3.new(0, 1.5, 0), MAROON, Enum.Material.Fabric)

	local R = 6
	local tops = {}
	for k = 0, 7 do
		local a = math.rad(22.5 + k * 45)
		local pos = c + Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		P(G, "ColumnBase", Vector3.new(1.4, 0.6, 1.4), pos + Vector3.new(0, 1.8, 0), WHITE, Enum.Material.Marble)
		cyl(G, "Column", 7.6, 0.9, pos + Vector3.new(0, 5.9, 0), WHITE, Enum.Material.Marble, true)
		cyl(G, "ColumnBand", 0.25, 1.02, pos + Vector3.new(0, 4, 0), GOLD, Enum.Material.Metal)
		cyl(G, "ColumnBand", 0.25, 1.02, pos + Vector3.new(0, 8, 0), GOLD, Enum.Material.Metal)
		D(G, "Capital", Vector3.new(1.5, 0.6, 1.5), pos + Vector3.new(0, 10, 0), GOLD, Enum.Material.Metal)
		tops[k] = pos
		-- sheer drapes tied to each column
		local cf = CFrame.lookAt(pos + Vector3.new(0, 5.9, 0), c + Vector3.new(0, 5.9, 0)) * CFrame.new(1, 0, 0)
		local drape = D(G, "Drape", Vector3.new(1.4, 8, 0.08), cf, WHITE, Enum.Material.Fabric)
		drape.Transparency = 0.35
		D(G, "DrapeTie", Vector3.new(1.5, 0.2, 0.2), cf * CFrame.new(0, -1.2, 0), GOLD, Enum.Material.Metal)
	end
	for k = 0, 7 do
		local a, b = tops[k], tops[(k + 1) % 8]
		rod(G, "Beam", a + Vector3.new(0, 10.7, 0), b + Vector3.new(0, 10.7, 0), 0.8, WHITE, Enum.Material.Marble)
		local oa = c + (a - c) * 1.06
		local ob = c + (b - c) * 1.06
		rod(G, "BeamTrim", oa + Vector3.new(0, 10.25, 0), ob + Vector3.new(0, 10.25, 0), 0.25, GOLD, Enum.Material.Metal)
		festoon(G, c + (a - c) * 1.1 + Vector3.new(0, 10, 0), c + (b - c) * 1.1 + Vector3.new(0, 10, 0), 0.8, 1.2)
	end
	-- tiered dome
	local layers = { 14.6, 13, 11.2, 9, 6.6, 4 }
	for i, d in ipairs(layers) do
		local y = 11.5 + (i - 1) * 0.85
		cyl(G, "Roof", 0.9, d, c + Vector3.new(0, y, 0), (i % 2 == 1) and WHITE or IVORY, Enum.Material.SmoothPlastic)
		cyl(G, "RoofTrim", 0.2, d + 0.2, c + Vector3.new(0, y - 0.4, 0), GOLD, Enum.Material.Metal)
	end
	ball(G, c + Vector3.new(0, 17.2, 0), 1.4, GOLD, Enum.Material.Metal, "Finial")
	D(G, "FinialSpike", Vector3.new(0.3, 1.6, 0.3), c + Vector3.new(0, 18.4, 0), GOLD, Enum.Material.Metal)
	ball(G, c + Vector3.new(0, 19.3, 0), 0.5, NEON_PINK, Enum.Material.Neon, "Gem")

	-- two velvet thrones facing the entrance
	for i, cat in ipairs({ "Muse", "Escort" }) do
		local x = c.X + (i == 1 and -2.1 or 2.1)
		local z = c.Z - 1.5
		local gem = (i == 1) and NEON_PINK or NEON_BLUE
		P(G, "ThroneBase", Vector3.new(3, 1, 2.8), Vector3.new(x, 2, z), GOLD, Enum.Material.Metal)
		local seat = P(G, cat .. "Throne", Vector3.new(2.4, 0.5, 2.2), facing(Vector3.new(x, 2.75, z), Vector3.new(0, 0, 1)), VELVET, Enum.Material.Fabric, "Seat")
		seat.Anchored = true
		P(G, "ThroneBack", Vector3.new(3, 5.6, 0.5), Vector3.new(x, 5.3, z - 1.35), GOLD, Enum.Material.Metal)
		D(G, "ThroneCushion", Vector3.new(2.3, 4.2, 0.12), facing(Vector3.new(x, 5.2, z - 1.06), Vector3.new(0, 0, 1)), VELVET, Enum.Material.Fabric)
		local arch = D(G, "ThroneArch", Vector3.new(0.5, 3, 3), CFrame.new(x, 8.1, z - 1.35) * CFrame.Angles(0, math.pi / 2, 0), GOLD, Enum.Material.Metal)
		arch.Shape = Enum.PartType.Cylinder
		ball(G, Vector3.new(x, 9.85, z - 1.35), 0.8, GOLD, Enum.Material.Metal, "Knob")
		ball(G, Vector3.new(x, 8.2, z - 1.0), 0.6, gem, Enum.Material.Neon, "Gem")
		for _, s in ipairs({ -1, 1 }) do
			D(G, "ThroneArm", Vector3.new(0.4, 1.3, 2.4), Vector3.new(x + s * 1.35, 3.4, z), GOLD, Enum.Material.Metal)
			ball(G, Vector3.new(x + s * 1.35, 4.15, z + 1.1), 0.5, GOLD, Enum.Material.Metal, "Knob")
		end
	end
	-- the banner with this week's winners (filled in by PageantServer)
	D(G, "BannerFrame", Vector3.new(8.6, 2.8, 0.15), facing(Vector3.new(c.X, 12.3, c.Z + 7.4), Vector3.new(0, 0, 1)), GOLD, Enum.Material.Metal)
	local banner = D(G, "ChampionBanner", Vector3.new(8.2, 2.4, 0.2), facing(Vector3.new(c.X, 12.3, c.Z + 7.55), Vector3.new(0, 0, 1)), MAROON, Enum.Material.Fabric)
	banner:SetAttribute("PageantScreen", "Champions")
	placeholder(banner, "👑 THRONES OF THE MUSE & ESCORT", nil, GOLD)
	local glow = Instance.new("PointLight")
	glow.Range = 14
	glow.Brightness = 1
	glow.Color = Color3.fromRGB(255, 220, 190)
	glow.Parent = D(G, "Glow", Vector3.new(0.4, 0.4, 0.4), c + Vector3.new(0, 9.5, 0), WHITE, Enum.Material.Neon)
	G.Parent = m
end

------------------------------------------------------------------ ballot booth
local function buildBooth(m)
	local B = Instance.new("Model")
	B.Name = "BallotBooth"
	local f = CFrame.lookAt(BOOTH, BOOTH + Vector3.new(-1, 0, 0))   -- faces the red carpet
	local function L(x, y, z) return f * CFrame.new(x, y, z) end
	P(B, "Platform", Vector3.new(8, 0.6, 7), L(0, 0.3, 0), DARK_WOOD, Enum.Material.WoodPlanks)
	P(B, "Step", Vector3.new(6, 0.3, 1), L(0, 0.15, -4), DARK_WOOD, Enum.Material.WoodPlanks)
	P(B, "BackWall", Vector3.new(8, 8, 0.4), L(0, 4.6, 3.3), NAVY, Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -1, 1 }) do
		P(B, "SideWall", Vector3.new(0.4, 8, 7), L(sx * 3.8, 4.6, 0), NAVY, Enum.Material.SmoothPlastic)
		D(B, "Trim", Vector3.new(0.5, 8, 0.2), L(sx * 3.8, 4.6, -3.55), GOLD, Enum.Material.Metal)
		D(B, "Curtain", Vector3.new(1.4, 6.6, 0.12), L(sx * 2.9, 4.9, -3.3), VELVET, Enum.Material.Fabric)
		topiary(B, L(sx * 3.4, 0.6, -4.9).Position)
	end
	D(B, "Trim", Vector3.new(8.2, 0.3, 0.5), L(0, 8.45, 3.3), GOLD, Enum.Material.Metal)
	P(B, "Roof", Vector3.new(9, 0.5, 8), L(0, 8.85, 0), MAROON, Enum.Material.WoodPlanks)
	-- striped awning and pennants
	for i = 0, 8 do
		local x = -4 + i
		D(B, "Awning", Vector3.new(1, 0.15, 2.6), L(x, 8.05, -5.18) * CFrame.Angles(math.rad(-25), 0, 0), (i % 2 == 0) and MAROON or WHITE, Enum.Material.Fabric)
	end
	local pennant = { PINK, GOLD, NEON_BLUE, WHITE }
	for i = 0, 7 do
		D(B, "Pennant", Vector3.new(0.6, 0.6, 0.05), L(-3.5 + i, 7.15, -6.3) * CFrame.Angles(0, 0, math.pi / 4), pennant[i % 4 + 1], Enum.Material.Fabric)
	end
	sign(B, "BoothSign", Vector3.new(7, 1.5, 0.3), L(0, 9.95, -3.7), MAROON, "BALLOT BOOTH", GOLD)
	marquee(B, L(0, 9.95, -3.9), 7.4, 1.9, 0.9, 0.32)
	-- table and the glass ballot box
	P(B, "TableTop", Vector3.new(4.4, 0.25, 2), L(0, 3.0, 0.6), DARK_WOOD, Enum.Material.Wood)
	D(B, "TableCloth", Vector3.new(4.5, 2.4, 2.1), L(0, 1.8, 0.6), MAROON, Enum.Material.Fabric)
	D(B, "ClothTrim", Vector3.new(4.55, 0.2, 2.15), L(0, 2.75, 0.6), GOLD, Enum.Material.Metal)
	local box = P(B, "BallotBox", Vector3.new(2, 1.8, 1.4), L(0, 4.05, 0.6), Color3.fromRGB(200, 225, 255), Enum.Material.Glass)
	box.Transparency = 0.45
	box:SetAttribute("PageantPrompt", "Vote")
	D(B, "Lid", Vector3.new(2.1, 0.15, 1.5), L(0, 5.0, 0.6), WHITE)
	D(B, "Slot", Vector3.new(1.1, 0.05, 0.2), L(0, 5.08, 0.6), BLACK)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			D(B, "BoxEdge", Vector3.new(0.12, 1.8, 0.12), L(sx * 1, 4.05, 0.6 + sz * 0.7), GOLD, Enum.Material.Metal)
		end
	end
	local r = Random.new(5)
	for i = 1, 6 do
		D(B, "Ballot", Vector3.new(0.5, 0.03, 0.7), L(r:NextNumber(-0.6, 0.6), 3.2 + i * 0.06, 0.6 + r:NextNumber(-0.3, 0.3)) * CFrame.Angles(0, r:NextNumber(0, 3), 0), WHITE)
	end
	local status = D(B, "StatusBoard", Vector3.new(5, 1.4, 0.2), L(0, 6.4, 3.05), PLUM_DARK)
	status:SetAttribute("PageantScreen", "BoothStatus")
	placeholder(status, "Votes reset every Saturday", nil, GOLD, nil, "Status")
	local light = Instance.new("PointLight")
	light.Range = 10
	light.Brightness = 1
	light.Color = Color3.fromRGB(255, 225, 190)
	light.Parent = D(B, "Lamp", Vector3.new(0.6, 0.3, 0.6), L(0, 8.45, 0), BULB, Enum.Material.Neon)
	B.Parent = m
end

------------------------------------------------------------------ boards along the sides
local function board(m, name, f, width, title, kind, sub)
	local W = Instance.new("Model")
	W.Name = name
	local function L(x, y, z) return f * CFrame.new(x, y, z) end
	for _, sx in ipairs({ -1, 1 }) do
		P(W, "Post", Vector3.new(0.8, 12, 0.8), L(sx * (width / 2 + 0.7), 6, 0.4), PLUM_DARK, Enum.Material.SmoothPlastic)
		ball(W, L(sx * (width / 2 + 0.7), 12.4, 0.4).Position, 0.9, GOLD, Enum.Material.Metal, "PostCap")
	end
	P(W, "Backing", Vector3.new(width + 0.6, 8.8, 0.6), L(0, 6.6, 0.4), PLUM_DARK, Enum.Material.SmoothPlastic)
	D(W, "Frame", Vector3.new(width + 0.8, 0.35, 0.3), L(0, 10.95, 0), GOLD, Enum.Material.Metal)
	D(W, "Frame", Vector3.new(width + 0.8, 0.35, 0.3), L(0, 2.25, 0), GOLD, Enum.Material.Metal)
	D(W, "Frame", Vector3.new(0.35, 8.8, 0.3), L(-width / 2 - 0.2, 6.6, 0), GOLD, Enum.Material.Metal)
	D(W, "Frame", Vector3.new(0.35, 8.8, 0.3), L(width / 2 + 0.2, 6.6, 0), GOLD, Enum.Material.Metal)
	local face = D(W, "Face", Vector3.new(width - 0.2, 8.2, 0.1), L(0, 6.6, -0.05), Color3.fromRGB(250, 240, 232), Enum.Material.SmoothPlastic)
	face:SetAttribute("PageantScreen", kind)
	placeholder(face, title, sub, MAROON, Color3.fromRGB(110, 80, 80))
	marquee(W, L(0, 6.6, -0.25), width + 1.4, 9.6, 1.2, 0.38)
	-- header with a small crown
	D(W, "HeaderBack", Vector3.new(width + 1.6, 2.4, 0.4), L(0, 12.6, 0.3), GOLD, Enum.Material.Metal)
	sign(W, "Header", Vector3.new(width + 1.2, 2.0, 0.3), L(0, 12.6, 0.05), MAROON, title, GOLD)
	for k = -1, 1 do
		D(W, "CrownPoint", Vector3.new(0.5, 1.2 - math.abs(k) * 0.3, 0.5), L(k * 0.7, 14.2 - math.abs(k) * 0.15, 0.3) * CFrame.Angles(0, 0, math.rad(-k * 14)), GOLD, Enum.Material.Metal)
	end
	D(W, "CrownBand", Vector3.new(2.4, 0.5, 0.6), L(0, 13.75, 0.3), GOLD, Enum.Material.Metal)
	-- planter with flowers along the bottom
	P(W, "Planter", Vector3.new(width + 2, 1.2, 1.6), L(0, 0.6, 0.2), WHITE, Enum.Material.Marble)
	D(W, "PlanterTrim", Vector3.new(width + 2.1, 0.2, 1.7), L(0, 1.15, 0.2), GOLD, Enum.Material.Metal)
	local n = math.floor(width + 1)
	for i = 0, n do
		local x = -width / 2 - 0.5 + i
		ball(W, L(x, 1.45, 0.2 + ((i % 2 == 0) and -0.3 or 0.3)).Position, 0.7, (i % 3 == 0) and PINK or ((i % 3 == 1) and WHITE or LEAF),
			(i % 3 == 2) and Enum.Material.Grass or nil, "Flower")
	end
	W.Parent = m
	return face
end

------------------------------------------------------------------ entrance, carpet and lights
local function buildEntrance(m)
	local A = Instance.new("Model")
	A.Name = "Entrance"
	-- balloon arch
	local r, base = 10, 8
	local colors = { PINK, WHITE, GOLD, BLUSH }
	local k = 0
	local function balloon(pos, d)
		k += 1
		local col = colors[k % 4 + 1]
		ball(A, pos, d, col, (col == GOLD) and Enum.Material.Metal or Enum.Material.SmoothPlastic, "Balloon")
	end
	for _, sx in ipairs({ -1, 1 }) do
		local x = CX + sx * r
		P(A, "ArchBase", Vector3.new(2.2, 1, 2.2), Vector3.new(x, 0.5, ARCH_Z), WHITE, Enum.Material.Marble)
		for i = 0, 6 do
			local y = 1.6 + i * 1.05
			local a = i * 0.8
			for j = 0, 3 do
				local b = a + j * math.pi / 2
				balloon(Vector3.new(x + math.cos(b) * 0.6, y, ARCH_Z + math.sin(b) * 0.6), (j % 2 == 0) and 1.4 or 1.1)
			end
		end
	end
	local n = 26
	for i = 0, n do
		local a = i / n * math.pi
		local radial = Vector3.new(math.cos(a), math.sin(a), 0)
		local p = Vector3.new(CX, base, ARCH_Z) + radial * r
		balloon(p, 1.6)
		balloon(p + radial * 0.8 + Vector3.new(0, 0, 0.6), 1.2)
		balloon(p - radial * 0.6 + Vector3.new(0, 0, -0.6), 1.0)
	end
	-- hanging sign under the top of the arch (front and back)
	for _, sx in ipairs({ -1, 1 }) do
		rod(A, "Chain", Vector3.new(CX + sx * 5, base + r - 0.6, ARCH_Z), Vector3.new(CX + sx * 5, 15.4, ARCH_Z), 0.1, GOLD, Enum.Material.Metal)
	end
	D(A, "SignFrame", Vector3.new(14.6, 3.2, 0.3), Vector3.new(CX, 14, ARCH_Z), GOLD, Enum.Material.Metal)
	sign(A, "ArchSign", Vector3.new(14, 2.6, 0.1), facing(Vector3.new(CX, 14, ARCH_Z + 0.2), Vector3.new(0, 0, 1)), MAROON, "MUSE & ESCORT OF THE WEEK", GOLD)
	sign(A, "ArchSignBack", Vector3.new(14, 2.6, 0.1), facing(Vector3.new(CX, 14, ARCH_Z - 0.2), Vector3.new(0, 0, -1)), MAROON, "VOTE DAILY • CROWNED EVERY SATURDAY", GOLD)
	marquee(A, facing(Vector3.new(CX, 14, ARCH_Z + 0.3), Vector3.new(0, 0, 1)), 14.8, 3.4, 1.1, 0.34)
	topiary(A, Vector3.new(CX - 13, 0, ARCH_Z + 1))
	topiary(A, Vector3.new(CX + 13, 0, ARCH_Z + 1))

	-- red carpet with velvet ropes
	D(A, "RedCarpet", Vector3.new(4, 0.1, 40), Vector3.new(CX, 0.05, -94), MAROON, Enum.Material.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		D(A, "CarpetEdge", Vector3.new(0.2, 0.12, 40), Vector3.new(CX + sx * 2.1, 0.06, -94), GOLD, Enum.Material.Metal)
		local prevTop
		for z = -112, -80, 4 do
			local p = Vector3.new(CX + sx * 3.2, 0, z)
			cyl(A, "StanchionBase", 0.2, 1, p + Vector3.new(0, 0.1, 0), GOLD, Enum.Material.Metal)
			cyl(A, "Stanchion", 2.6, 0.25, p + Vector3.new(0, 1.4, 0), GOLD, Enum.Material.Metal)
			ball(A, p + Vector3.new(0, 2.85, 0), 0.45, GOLD, Enum.Material.Metal, "StanchionTop")
			local top = p + Vector3.new(0, 2.55, 0)
			if prevTop then
				local mid = (prevTop + top) / 2 - Vector3.new(0, 0.6, 0)
				rod(A, "Rope", prevTop, mid, 0.22, VELVET, Enum.Material.Fabric)
				rod(A, "Rope", mid, top, 0.22, VELVET, Enum.Material.Fabric)
			end
			prevTop = top
		end
	end

	-- string lights over the carpet
	local xa, xb, h = CX - 7.5, CX + 7.5, 13
	for _, x in ipairs({ xa, xb }) do
		for _, z in ipairs({ -110, -80 }) do
			cyl(A, "LightPole", h + 0.5, 0.4, Vector3.new(x, (h + 0.5) / 2, z), Color3.fromRGB(60, 60, 66), Enum.Material.Metal, true)
			ball(A, Vector3.new(x, h + 0.6, z), 0.6, GOLD, Enum.Material.Metal, "PoleCap")
		end
		festoon(A, Vector3.new(x, h, -110), Vector3.new(x, h, -80), 1.2, 1.5)
	end
	for _, z in ipairs({ -110, -95, -80 }) do
		festoon(A, Vector3.new(xa, h, z), Vector3.new(xb, h, z), 1.4, 1.5)
	end
	festoon(A, Vector3.new(xa, h, -110), Vector3.new(xb, h, -95), 1.4, 1.5)
	festoon(A, Vector3.new(xb, h, -95), Vector3.new(xa, h, -80), 1.4, 1.5)
	A.Parent = m
end

------------------------------------------------------------------ trees
local function trees()
	local g = workspace.School:FindFirstChild("Gardens")
	return g and g:FindFirstChild("CampusTrees")
end

local function movePalms()
	local t = trees()
	if not t then return end
	for _, tree in ipairs(t:GetChildren()) do
		if tree:IsA("Model") and tree:GetAttribute("PL_OldPivot") == nil then
			local p = tree:GetPivot().Position
			for _, move in ipairs(PALMS) do
				if (Vector3.new(p.X, 0, p.Z) - move.Near).Magnitude < 4 then
					tree:SetAttribute("PL_OldPivot", tree:GetPivot())
					tree:PivotTo(tree:GetPivot() + Vector3.new(move.To.X - p.X, 0, move.To.Z - p.Z))
					break
				end
			end
		end
	end
end

function M.run()
	M.undo()
	local m = Instance.new("Model")
	m.Name = NAME
	m.Parent = workspace.School
	-- built one piece at a time so Studio doesn't freeze
	local steps = {
		buildStage,
		buildCatwalk,
		buildGazebo,
		buildBooth,
		function(mm)
			board(mm, "HallOfFame", CFrame.lookAt(Vector3.new(66, 0, -130), Vector3.new(67, 0, -130)), 14, "HALL OF FAME", "HallOfFame", "Past Muse & Escort winners")
		end,
		function(mm)
			board(mm, "CandidateWall", CFrame.lookAt(Vector3.new(108, 0, -130), Vector3.new(107, 0, -130)), 14, "CANDIDATES", "Candidates", "Press E to run for Muse or Escort!")
		end,
		buildEntrance,
	}
	for _, step in ipairs(steps) do
		local holder = Instance.new("Model")
		step(holder)
		for _, child in ipairs(holder:GetChildren()) do child.Parent = m end
		holder:Destroy()
		task.wait()
	end
	movePalms()
	local n = 0
	for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
	return "Pageant lawn built (" .. n .. " parts)"
end

function M.undo()
	local old = workspace.School:FindFirstChild(NAME)
	if old then old:Destroy() end
	local t = trees()
	if t then
		for _, tree in ipairs(t:GetChildren()) do
			local cf = tree:GetAttribute("PL_OldPivot")
			if cf then
				tree:PivotTo(cf)
				tree:SetAttribute("PL_OldPivot", nil)
			end
		end
	end
	return "Pageant lawn removed"
end

return M
