--[[
  LobbyRedesign  (a ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  Builds the NEW lobby from the reference picture as one Model called
  "LobbyRedesign". It does NOT run during play. It has 3 functions:

    build()    makes the new lobby 250 studs to the side of the campus,
               so you can look at it without touching the old lobby.
    swap()     puts the new lobby in place of the old one. The old lobby
               is NOT deleted: it is moved to ServerStorage > OldLobby_Backup.
    restore()  undoes swap(): old lobby back, new lobby back to the side.

  How to run one (Studio > View > Command Bar, paste, press Enter):
    require(game.ServerStorage.MapTools.LobbyRedesign:Clone()).swap()

  Layout (studs). The building sits where the old lobby is, but starts
  6 studs further forward so a short sloped passage can join the hallway:
    building     x -30..30, z 66..116, floor raised to y 2.1
    porch        x -16..19, z 116..121, under the entrance canopy
    steps        x -13..13, z 121..126 (3 low steps)
    ramp         x 14.5..18.5, z 121..138 (gentle slope, handrails)
    passage      x -10..10, z 60..66 (slopes down to the hallway floor)
  Doors: entrance 24 wide x 10 tall, rear passage 20 wide x 11 tall.
  Walls 16 tall inside, so third-person cameras have room.
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local M = {}
M.REVIEW_OFFSET = Vector3.new(250, 0, 0)   -- where the review copy is built
local HOME = CFrame.new(0, 0, 90)          -- the model's pivot when it is in place

-- PALETTE: cream, plum, terracotta and natural wood (from the reference)
local COL = {
	Cream      = Color3.fromRGB(242, 230, 205),
	CreamLight = Color3.fromRGB(250, 244, 230),
	Plum       = Color3.fromRGB(92, 38, 76),
	Terracotta = Color3.fromRGB(176, 72, 58),
	TerraDark  = Color3.fromRGB(148, 56, 45),
	Wood       = Color3.fromRGB(196, 140, 88),
	WoodDark   = Color3.fromRGB(110, 70, 45),
	Charcoal   = Color3.fromRGB(48, 48, 52),
	Stone      = Color3.fromRGB(205, 195, 182),
	StoneDark  = Color3.fromRGB(150, 132, 126),
	Floor      = Color3.fromRGB(236, 230, 220),
	Glass      = Color3.fromRGB(170, 200, 215),
	WarmLight  = Color3.fromRGB(255, 226, 170),
	Gold       = Color3.fromRGB(214, 172, 72),
	Leaf       = Color3.fromRGB(56, 130, 62),
	Cyan       = Color3.fromRGB(80, 220, 235),
	Steel      = Color3.fromRGB(200, 202, 208),
}

-- pick a material by name, with a safe fallback for older Studio versions
local function mat(name, fallback)
	local ok, m = pcall(function() return Enum.Material[name] end)
	return ok and m or fallback
end
local PLASTER = mat("Plaster", Enum.Material.SmoothPlastic)
local TILES = mat("CeramicTiles", Enum.Material.Marble)
local okFont = pcall(function() return Enum.Font.Merriweather end)
local SERIF = okFont and Enum.Font.Merriweather or Enum.Font.Garamond

local FT = 2.1     -- floor top inside the lobby
local TOP = 18     -- top of the walls

-- The little script that makes the spawn ring pulse. It is put inside
-- the SpawnGlow model and runs by itself when the game starts.
local PULSE_SOURCE = [[
-- SpawnPulse (Script): makes the lobby spawn ring gently "breathe".
-- It slowly fades the outer halo and the cyan light up and down, forever.
local TweenService = game:GetService("TweenService")
local glow = script.Parent
local halo = glow:WaitForChild("SpawnHalo")
local light = glow:WaitForChild("GlowLight"):WaitForChild("PointLight")

-- 1.6 seconds each way, smooth, repeat forever (-1), and reverse each time (true)
local info = TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
TweenService:Create(halo, info, { Transparency = 0.9 }):Play()
TweenService:Create(light, info, { Brightness = 1 }):Play()
]]

-- Builds the glowing spawn marker: a bright neon ring, a soft halo around it,
-- a diamond in the middle, a cyan light, and the pulse script.
local function buildSpawnGlow(parent, center)
	local glow = Instance.new("Model")
	glow.Name = "SpawnGlow"
	local function flat(name, size, cf, color, transparency, shape)
		local p = Instance.new("Part")
		p.Name = name
		if shape then p.Shape = shape end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = (name == "SpawnInner") and Enum.Material.Slate or Enum.Material.Neon
		p.Transparency = transparency
		p.Parent = glow
		return p
	end
	local function disc(name, diameter, y, color, transparency)
		return flat(name, Vector3.new(0.04, diameter, diameter), CFrame.new(center.X, y, center.Z) * CFrame.Angles(0, 0, math.rad(90)), color, transparency, Enum.PartType.Cylinder)
	end
	local bright = Color3.fromRGB(0, 210, 255)
	disc("SpawnHalo", 11, FT + 0.025, Color3.fromRGB(0, 190, 255), 0.45)       -- soft outer glow (pulses)
	disc("SpawnRing", 9.4, FT + 0.035, bright, 0)                               -- bright ring
	disc("SpawnInner", 7.8, FT + 0.045, Color3.fromRGB(224, 218, 208), 0)      -- floor inside the ring
	disc("InnerGlow", 7.8, FT + 0.05, bright, 0.8)                              -- faint cyan wash inside
	-- a few soft sparkles floating up from the ring (built-in Roblox sparkle, no Toolbox)
	local emitterPart = flat("Sparkles", Vector3.new(8, 0.05, 8), CFrame.new(center.X, FT + 0.1, center.Z), bright, 1)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(Color3.fromRGB(150, 245, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.5, 2.5)
	pe.Rate = 8                       -- small number: phone friendly
	pe.Speed = NumberRange.new(1, 2)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = emitterPart
	flat("SpawnIcon", Vector3.new(1.4, 0.06, 1.4), CFrame.new(center.X, FT + 0.06, center.Z) * CFrame.Angles(0, math.rad(45), 0), bright, 0)
	-- one soft cyan light just above the floor (only one: kind to phones)
	local holder = flat("GlowLight", Vector3.new(0.2, 0.2, 0.2), CFrame.new(center.X, FT + 1.5, center.Z), bright, 1)
	local light = Instance.new("PointLight")
	light.Color = COL.Cyan
	light.Range = 12
	light.Brightness = 3
	light.Shadows = false
	light.Parent = holder
	-- the pulse script (setting Source works when run from Studio, which is the only place build runs)
	local s = Instance.new("Script")
	s.Name = "SpawnPulse"
	local ok = pcall(function() s.Source = PULSE_SOURCE end)
	if ok then s.Parent = glow else s:Destroy() end
	glow.Parent = parent
	return glow
end

function M.build()
	local old = workspace:FindFirstChild("LobbyRedesign")
	if old then old:Destroy() end

	local model = Instance.new("Model")
	model.Name = "LobbyRedesign"
	local function folder(name, parent)
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent or model
		return f
	end
	local F = {
		Building = folder("Building"), Roof = folder("Roof"), Entrance = folder("Entrance"),
		Interior = folder("Interior"), Uniforms = folder("UniformDisplay"), Yearbook = folder("YearbookDisplay"),
		Reward = folder("DailyRewardKiosk"), Guardian = folder("GuardianPost"), Lights = folder("Lights"),
		Outside = folder("Landscaping"), Passage = folder("RearPassage"), Interactions = folder("Interactions"),
	}

	-- part{...}: one anchored block (the same idea as MapBuilder.part)
	local function part(s)
		local p = Instance.new(s.Class or "Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Name = s.Name or "Part"
		if s.Shape then p.Shape = s.Shape end
		p.Size = s.Size
		p.CFrame = s.CFrame or CFrame.new(s.Position)
		p.Color = s.Color or COL.Cream
		p.Material = s.Material or Enum.Material.SmoothPlastic
		p.Transparency = s.Transparency or 0
		if s.CanCollide ~= nil then p.CanCollide = s.CanCollide end
		if s.CanCollide == false then p.CanQuery = false end
		p.Parent = s.Parent
		return p
	end
	local function deco(s) s.CanCollide = false; return part(s) end   -- looks only, can't bump into it

	-- a plum plaque with cream letters (small, elegant signs)
	local function plaque(parent, text, pos, facing, w, h, font)
		local p = deco{ Name = "Plaque", Size = Vector3.new(w, h, 0.15), CFrame = CFrame.lookAt(pos, pos + facing), Color = COL.Plum, Parent = parent }
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 60
		gui.LightInfluence = 0.2
		gui.Parent = p
		local t = Instance.new("TextLabel")
		t.Name = "Label"
		t.Size = UDim2.fromScale(0.92, 0.8)
		t.Position = UDim2.fromScale(0.04, 0.1)
		t.BackgroundTransparency = 1
		t.Text = text
		t.TextScaled = true
		t.Font = font or SERIF
		t.TextColor3 = Color3.fromRGB(246, 236, 214)
		t.Parent = gui
		return p, t
	end

	-- an invisible box that marks a spot for a future system
	local function marker(name, size, pos, parent, attrs)
		local p = part{ Name = name, Size = size, Position = pos, Transparency = 1, CanCollide = false, Parent = parent or F.Interactions }
		p.CanTouch = false
		p.CastShadow = false
		p:SetAttribute("FromRedesign", true)
		for k, v in pairs(attrs or {}) do p:SetAttribute(k, v) end
		return p
	end
	local function sleepingPrompt(parent, action, object)
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = action
		pr.ObjectText = object
		pr.MaxActivationDistance = 8
		pr.Enabled = false        -- switched on in a later step
		pr.Parent = parent
	end
	local function light(parent, pos, range, brightness)
		local p = part{ Name = "LightSource", Size = Vector3.new(0.2, 0.2, 0.2), Position = pos, Transparency = 1, CanCollide = false, Parent = parent }
		local l = Instance.new("PointLight")
		l.Range = range
		l.Brightness = brightness
		l.Color = COL.WarmLight
		l.Shadows = false
		l.Parent = p
	end

	------------------------------------------------------------------
	-- WALLS with window and door openings
	--  axis "X": wall along x at z = fixed;  axis "Z": along z at x = fixed
	--  out = +1 or -1: which side is OUTSIDE (for the plum trims)
	--  openings: { {from, to, bottom, top, "window" or "door"} }
	------------------------------------------------------------------
	local function wall(axis, fixed, from, to, out, openings)
		local function cf(along, y)
			if axis == "X" then return CFrame.new(along, y, fixed) end
			return CFrame.new(fixed, y, along) * CFrame.Angles(0, math.rad(90), 0)
		end
		-- after the turn, the wall's own "z" points outward on +x for axis Z walls
		local sideSign = out
		local function box(s, e, a, b, name, color, thick, offset, material, transparency)
			if e - s < 0.01 or b - a < 0.01 then return end
			return part{ Name = name, Size = Vector3.new(e - s, b - a, thick), CFrame = cf((s + e) / 2, (a + b) / 2) * CFrame.new(0, 0, offset or 0),
				Color = color, Material = material or Enum.Material.SmoothPlastic, Transparency = transparency, Parent = F.Building }
		end
		local function solidBelow(s, e, top)
			box(s, e, FT, top, "Wall", COL.Cream, 1, 0, PLASTER)
			box(s, e, FT, FT + 2, "Wainscot", COL.Plum, 0.25, sideSign * 0.62)      -- outside plum band
			box(s, e, FT, FT + 0.7, "Baseboard", COL.Plum, 0.25, -sideSign * 0.62)  -- inside skirting
		end
		table.sort(openings, function(a, b) return a[1] < b[1] end)
		local cursor = from
		for _, o in ipairs(openings) do
			local a, b, bottom, top, kind = o[1], o[2], o[3], o[4], o[5]
			solidBelow(cursor, a, TOP)
			box(a, b, top, TOP, "WallAbove", COL.Cream, 1, 0, PLASTER)
			if kind == "window" then
				solidBelow(a, b, bottom)
				local w, h = b - a, top - bottom
				box(a, b, top - 0.5, top, "WindowFrame", COL.Charcoal, 1.4)
				box(a, b, bottom, bottom + 0.5, "WindowFrame", COL.Charcoal, 1.4)
				box(a, a + 0.5, bottom, top, "WindowFrame", COL.Charcoal, 1.4)
				box(b - 0.5, b, bottom, top, "WindowFrame", COL.Charcoal, 1.4)
				for k = 1, 2 do
					local x = a + w * k / 3
					box(x - 0.15, x + 0.15, bottom, top, "Mullion", COL.Charcoal, 0.9)
				end
				local ty = bottom + h * 0.62
				box(a, b, ty - 0.15, ty + 0.15, "Mullion", COL.Charcoal, 0.9)
				local glass = box(a, b, bottom, top, "Glass", COL.Glass, 0.25, 0, Enum.Material.Glass, 0.45)
				glass.CastShadow = false
				box(a - 0.3, b + 0.3, bottom - 0.35, bottom, "Sill", COL.CreamLight, 1.8)
			else
				-- door opening: a plum frame around it
				box(a - 0.5, a, FT, top + 0.5, "DoorFrame", COL.Plum, 1.3)
				box(b, b + 0.5, FT, top + 0.5, "DoorFrame", COL.Plum, 1.3)
				box(a, b, top, top + 0.5, "DoorFrame", COL.Plum, 1.3)
			end
			cursor = b
		end
		solidBelow(cursor, to, TOP)
		box(from, to, TOP - 1.1, TOP, "EaveTrim", COL.Plum, 0.3, sideSign * 0.62)
	end

	-- pilaster: a column built into the wall, with a plum base and a light cap
	local function pilaster(x, z, sx, sz)
		local h = TOP - FT
		part{ Name = "Pilaster", Size = Vector3.new(sx, h, sz), Position = Vector3.new(x, FT + h / 2, z), Color = COL.Cream, Material = PLASTER, Parent = F.Building }
		part{ Name = "PilasterBase", Size = Vector3.new(sx + 0.4, 2.4, sz + 0.4), Position = Vector3.new(x, FT + 1.2, z), Color = COL.Plum, Parent = F.Building }
		part{ Name = "PilasterCap", Size = Vector3.new(sx + 0.4, 0.6, sz + 0.4), Position = Vector3.new(x, TOP - 1.6, z), Color = COL.CreamLight, Parent = F.Building }
	end

	------------------------------------------------------------------
	-- PITCHED ROOF with corrugated ribs, plum fascia and wood soffit
	------------------------------------------------------------------
	local function gableRoof(cx, cz, span, length, baseY, pitchDeg, overhang, alongZ, ends)
		local pitch = math.rad(pitchDeg)
		local half = span / 2 + overhang
		local rise = (span / 2) * math.tan(pitch)
		local L = length + overhang * 2
		local slabLen = half / math.cos(pitch)
		local center = CFrame.new(cx, baseY, cz)
		if not alongZ then center = center * CFrame.Angles(0, math.rad(90), 0) end
		local roof = Instance.new("Model")
		roof.Name = "RoofSection"
		roof.Parent = F.Roof
		for _, side in ipairs({ -1, 1 }) do
			local slope = center * CFrame.new(side * half / 2, rise - half * math.tan(pitch) / 2 + 0.5, 0) * CFrame.Angles(0, 0, -side * pitch)
			part{ Name = "RoofSlope", Size = Vector3.new(slabLen, 0.8, L), CFrame = slope, Color = COL.Terracotta, Material = Enum.Material.Metal, Parent = roof }
			for zz = -L / 2 + 0.8, L / 2 - 0.8, 1.6 do
				deco{ Name = "Rib", Size = Vector3.new(slabLen, 0.22, 0.3), CFrame = slope * CFrame.new(0, 0.45, zz), Color = COL.TerraDark, Material = Enum.Material.Metal, Parent = roof }
			end
			deco{ Name = "Fascia", Size = Vector3.new(0.35, 1.3, L), CFrame = slope * CFrame.new(side * slabLen / 2, -0.3, 0) * CFrame.Angles(0, 0, side * pitch), Color = COL.Plum, Parent = roof }
			deco{ Name = "Soffit", Size = Vector3.new(slabLen, 0.15, L), CFrame = slope * CFrame.new(0, -0.5, 0), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = roof }
			for _, e in ipairs(ends) do
				part{ Class = "WedgePart", Name = "Gable", Size = Vector3.new(1, rise, span / 2),
					CFrame = center * CFrame.new(side * span / 4, rise / 2, e * length / 2) * CFrame.Angles(0, -side * math.rad(90), 0),
					Color = COL.Cream, Material = PLASTER, Parent = roof }
			end
		end
		deco{ Name = "RidgeCap", Size = Vector3.new(1.4, 0.6, L), CFrame = center * CFrame.new(0, rise + 0.85, 0), Color = COL.TerraDark, Material = Enum.Material.Metal, Parent = roof }
		return rise
	end

	-- school crest: plum shield with a gold border, sun, open book and laurels
	local function crest(parent, cx, cy, cz, s, facing)
		local base = CFrame.lookAt(Vector3.new(cx, cy, cz), Vector3.new(cx, cy, cz) + facing)
		local function at(x, y, z) return base * CFrame.new(x * s, y * s, -z) end
		deco{ Name = "CrestGold", Size = Vector3.new(3 * s, 2.4 * s, 0.15), CFrame = at(0, 0.3, 0), Color = COL.Gold, Material = Enum.Material.Metal, Parent = parent }
		deco{ Name = "CrestGold", Size = Vector3.new(2.12 * s, 2.12 * s, 0.15), CFrame = at(0, -0.9, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = COL.Gold, Material = Enum.Material.Metal, Parent = parent }
		deco{ Name = "CrestShield", Size = Vector3.new(2.6 * s, 2.0 * s, 0.15), CFrame = at(0, 0.35, 0.08), Color = COL.Plum, Parent = parent }
		deco{ Name = "CrestShield", Size = Vector3.new(1.84 * s, 1.84 * s, 0.15), CFrame = at(0, -0.75, 0.08) * CFrame.Angles(0, 0, math.rad(45)), Color = COL.Plum, Parent = parent }
		deco{ Name = "CrestSun", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1.4 * s, 1.4 * s), CFrame = at(0, 0.5, 0.18) * CFrame.Angles(0, math.rad(90), 0), Color = COL.Gold, Parent = parent }
		for _, side in ipairs({ -1, 1 }) do
			deco{ Name = "CrestBook", Size = Vector3.new(0.9 * s, 0.7 * s, 0.1), CFrame = at(side * 0.48, -0.05, 0.25) * CFrame.Angles(0, 0, math.rad(side * 12)), Color = COL.CreamLight, Parent = parent }
			for k = 0, 4 do
				local a = math.rad((side == -1) and (165 + k * 20) or (15 - k * 20))
				deco{ Name = "Laurel", Size = Vector3.new(0.25 * s, 0.6 * s, 0.1), CFrame = at(math.cos(a) * 1.9, -0.1 + math.sin(a) * 1.9, -0.05) * CFrame.Angles(0, 0, a + math.pi / 2),
					Color = Color3.fromRGB(150, 120, 60), Parent = parent }
			end
		end
	end

	------------------------------------------------------------------
	-- 1. BUILDING SHELL
	------------------------------------------------------------------
	-- raised stone plinth (the building floor sits 2 studs above the ground)
	part{ Name = "Plinth", Size = Vector3.new(61.2, 2, 50.6), Position = Vector3.new(0, 1, 90.8), Color = COL.StoneDark, Material = Enum.Material.Slate, Parent = F.Building }
	part{ Name = "Floor", Size = Vector3.new(59, 0.1, 50.5), Position = Vector3.new(0, 2.05, 90.75), Color = COL.Floor, Material = TILES, Parent = F.Building }

	wall("X", 116, -30, 30, 1, { { -27.5, -18.5, 4.6, 13.4, "window" }, { -12, 12, FT, 12.4, "door" }, { 18.5, 27.5, 4.6, 13.4, "window" } })
	wall("X", 66, -30, 30, -1, { { -26, -17, 4.6, 13.4, "window" }, { -10, 10, FT, 13, "door" }, { 17, 26, 4.6, 13.4, "window" } })
	wall("Z", -30, 66, 116, -1, { { 68.5, 77.5, 4.6, 13.4, "window" }, { 100.5, 109.5, 4.6, 13.4, "window" } })
	wall("Z", 30, 66, 116, 1, { { 68.5, 77.5, 4.6, 13.4, "window" }, { 100.5, 109.5, 4.6, 13.4, "window" } })
	for _, x in ipairs({ -30, 30 }) do
		for _, z in ipairs({ 66, 116 }) do pilaster(x, z, 2.4, 2.4) end
		pilaster(x + (x > 0 and 0.3 or -0.3), 91, 1.6, 2.4)
	end
	for _, x in ipairs({ -16, 16 }) do pilaster(x, 116.3, 2.4, 1.6) end

	-- ceiling with a wood panel in the middle
	part{ Name = "Ceiling", Size = Vector3.new(59, 0.4, 50), Position = Vector3.new(0, 17.8, 91), Color = COL.CreamLight, Parent = F.Interior }
	deco{ Name = "WoodCeilingPanel", Size = Vector3.new(26, 0.12, 26), Position = Vector3.new(0, 17.54, 92), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = F.Interior }
	for _, x in ipairs({ -13.2, 13.2 }) do
		deco{ Name = "PanelTrim", Size = Vector3.new(0.4, 0.3, 26.8), Position = Vector3.new(x, 17.45, 92), Color = COL.Plum, Parent = F.Interior }
	end

	------------------------------------------------------------------
	-- 2. ROOF: main terracotta roof + the central entrance gable
	------------------------------------------------------------------
	gableRoof(0, 91, 50, 60, TOP, 22, 2.5, false, { -1, 1 })
	-- the entrance "bay" under the front gable, with the LOBBY band
	part{ Name = "BayFront", Size = Vector3.new(32, 4.6, 1), Position = Vector3.new(0, 15.7, 119), Color = COL.Cream, Material = PLASTER, Parent = F.Entrance }
	for _, x in ipairs({ -15.5, 15.5 }) do
		part{ Name = "BaySide", Size = Vector3.new(1, 4.6, 3), Position = Vector3.new(x, 15.7, 117.5), Color = COL.Cream, Material = PLASTER, Parent = F.Entrance }
	end
	local band, bandLabel = plaque(F.Entrance, "—   LOBBY   —", Vector3.new(0, 15.6, 119.6), Vector3.new(0, 0, 1), 24, 2.6)
	band.Name = "LobbyBand"
	bandLabel.TextColor3 = Color3.fromRGB(246, 236, 214)
	gableRoof(0, 107.5, 32, 23, TOP, 27, 2, true, { 1 })
	crest(F.Entrance, 0, 21.4, 119.7, 1.25, Vector3.new(0, 0, 1))

	------------------------------------------------------------------
	-- 3. ENTRANCE: canopy, columns, porch, steps, ramp
	------------------------------------------------------------------
	part{ Name = "Canopy", Size = Vector3.new(32, 1, 5.5), Position = Vector3.new(0, 12.9, 118.75), Color = COL.CreamLight, Parent = F.Entrance }
	deco{ Name = "CanopyFascia", Size = Vector3.new(32.6, 1.5, 0.4), Position = Vector3.new(0, 12.85, 121.7), Color = COL.Plum, Parent = F.Entrance }
	for _, x in ipairs({ -16.2, 16.2 }) do
		deco{ Name = "CanopyFascia", Size = Vector3.new(0.4, 1.5, 5.9), Position = Vector3.new(x, 12.85, 118.75), Color = COL.Plum, Parent = F.Entrance }
	end
	deco{ Name = "CanopyCeiling", Size = Vector3.new(31.6, 0.15, 5.3), Position = Vector3.new(0, 12.33, 118.75), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = F.Entrance }
	for _, x in ipairs({ -10, 0, 10 }) do
		for _, z in ipairs({ 117.6, 120.2 }) do
			deco{ Name = "Downlight", Size = Vector3.new(0.7, 0.08, 0.7), Position = Vector3.new(x, 12.24, z), Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Entrance }
		end
	end
	light(F.Lights, Vector3.new(-7, 11.6, 119), 14, 0.7)
	light(F.Lights, Vector3.new(7, 11.6, 119), 14, 0.7)
	-- columns stand inside the doorway line (x = +-10.5), so the walk from the ramp
	-- to the door along the porch stays wide and clear
	for _, x in ipairs({ -10.5, 10.5 }) do
		part{ Name = "Column", Size = Vector3.new(1.6, 10.3, 1.6), Position = Vector3.new(x, FT + 5.15, 120.2), Color = COL.Cream, Material = PLASTER, Parent = F.Entrance }
		part{ Name = "ColumnBase", Size = Vector3.new(2.2, 1.8, 2.2), Position = Vector3.new(x, FT + 0.9, 120.2), Color = COL.Plum, Parent = F.Entrance }
		part{ Name = "ColumnCap", Size = Vector3.new(2.0, 0.5, 2.0), Position = Vector3.new(x, 12.15, 120.2), Color = COL.CreamLight, Parent = F.Entrance }
	end
	-- wall lights beside the entrance and at the corners
	for _, x in ipairs({ -16, 16, -30, 30 }) do
		local z = (math.abs(x) == 16) and 117.3 or 117.5
		deco{ Name = "Sconce", Size = Vector3.new(0.7, 1.4, 0.4), Position = Vector3.new(x, 9.5, z), Color = COL.Charcoal, Parent = F.Entrance }
		deco{ Name = "SconceGlow", Size = Vector3.new(0.5, 1.0, 0.1), Position = Vector3.new(x, 9.5, z + 0.22), Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Entrance }
	end
	-- porch (same height as the lobby floor)
	part{ Name = "PorchBase", Size = Vector3.new(35, 2, 5), Position = Vector3.new(1.5, 1, 118.5), Color = COL.StoneDark, Material = Enum.Material.Slate, Parent = F.Entrance }
	part{ Name = "PorchFloor", Size = Vector3.new(35, 0.1, 5), Position = Vector3.new(1.5, 2.05, 118.5), Color = Color3.fromRGB(228, 220, 208), Material = TILES, Parent = F.Entrance }
	-- low parapet on the porch's left edge (stops falls beside the Guardian)
	part{ Name = "Parapet", Size = Vector3.new(0.6, 1.1, 5), Position = Vector3.new(-15.7, FT + 0.55, 118.5), Color = COL.Cream, Material = PLASTER, Parent = F.Entrance }
	part{ Name = "Parapet", Size = Vector3.new(2.7, 1.1, 0.6), Position = Vector3.new(-14.35, FT + 0.55, 120.7), Color = COL.Cream, Material = PLASTER, Parent = F.Entrance }
	-- three wide, low steps (each about half a stud high)
	local stepColor = COL.Stone
	part{ Name = "Step1", Size = Vector3.new(26, 1.0, 1.6), Position = Vector3.new(0, 0.5, 125.0), Color = stepColor, Material = Enum.Material.Concrete, Parent = F.Entrance }
	part{ Name = "Step2", Size = Vector3.new(26, 1.55, 1.6), Position = Vector3.new(0, 0.775, 123.4), Color = stepColor, Material = Enum.Material.Concrete, Parent = F.Entrance }
	part{ Name = "Step3", Size = Vector3.new(26, 2.1, 1.6), Position = Vector3.new(0, 1.05, 121.8), Color = stepColor, Material = Enum.Material.Concrete, Parent = F.Entrance }
	for _, s in ipairs({ { 125.82, 0.6 }, { 124.22, 1.25 }, { 122.62, 1.8 } }) do
		for _, x in ipairs({ -9, 0, 9 }) do
			deco{ Name = "StepLight", Size = Vector3.new(1.4, 0.15, 0.06), Position = Vector3.new(x, s[2], s[1]), Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Entrance }
		end
	end
	part{ Name = "StepCheek", Size = Vector3.new(1, 2.7, 4.8), Position = Vector3.new(-13.5, 1.35, 123.4), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Entrance }
	part{ Name = "StepCheek", Size = Vector3.new(1.5, 2.7, 4.8), Position = Vector3.new(13.75, 1.35, 123.4), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Entrance }
	part{ Name = "RampCurb", Size = Vector3.new(1.5, 0.9, 12.2), Position = Vector3.new(13.75, 0.45, 131.9), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Entrance }
	-- accessible ramp: 1.6 studs up over 17 studs (a gentle 5 degree slope)
	local ramp = part{ Class = "WedgePart", Name = "Ramp", Size = Vector3.new(4, 1.6, 17), CFrame = CFrame.new(16.5, 1.3, 129.5) * CFrame.Angles(0, math.rad(180), 0),
		Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Entrance }
	deco{ Name = "TactileStrip", Size = Vector3.new(4, 0.04, 0.8), Position = Vector3.new(16.5, 0.52, 138.6), Color = Color3.fromRGB(220, 190, 80), Parent = F.Entrance }
	local function rampY(z) return 2.1 - (z - 121) * (1.6 / 17) end
	for _, x in ipairs({ 14.6, 18.4 }) do
		for _, z in ipairs({ 121.4, 129.5, 137.6 }) do
			part{ Name = "RailPost", Size = Vector3.new(0.22, 3, 0.22), Position = Vector3.new(x, rampY(z) + 1.5, z), Color = COL.Steel, Material = Enum.Material.Metal, Parent = F.Entrance }
		end
		for _, hgt in ipairs({ 3, 1.6 }) do
			local a = Vector3.new(x, rampY(121.4) + hgt, 121.4)
			local b = Vector3.new(x, rampY(137.6) + hgt, 137.6)
			part{ Name = "Handrail", Size = Vector3.new(0.2, 0.2, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = COL.Steel, Material = Enum.Material.Metal, Parent = F.Entrance }
		end
	end
	-- railing on the porch's right edge
	for _, z in ipairs({ 116.4, 120.8 }) do
		part{ Name = "RailPost", Size = Vector3.new(0.22, 3, 0.22), Position = Vector3.new(18.8, FT + 1.5, z), Color = COL.Steel, Material = Enum.Material.Metal, Parent = F.Entrance }
	end
	part{ Name = "Handrail", Size = Vector3.new(0.2, 0.2, 4.4), Position = Vector3.new(18.8, FT + 3, 118.6), Color = COL.Steel, Material = Enum.Material.Metal, Parent = F.Entrance }
	part{ Name = "Handrail", Size = Vector3.new(0.2, 0.2, 4.4), Position = Vector3.new(18.8, FT + 1.6, 118.6), Color = COL.Steel, Material = Enum.Material.Metal, Parent = F.Entrance }

	------------------------------------------------------------------
	-- 4. INTERIOR
	------------------------------------------------------------------
	-- entrance runner and the cyan spawn marker set into the floor
	deco{ Name = "Runner", Size = Vector3.new(12, 0.02, 32), Position = Vector3.new(0, 2.11, 100), Color = Color3.fromRGB(224, 218, 208), Material = Enum.Material.Slate, Parent = F.Interior }
	for _, x in ipairs({ -6.1, 6.1 }) do
		deco{ Name = "RunnerEdge", Size = Vector3.new(0.25, 0.03, 32), Position = Vector3.new(x, 2.115, 100), Color = COL.Plum, Parent = F.Interior }
	end
	buildSpawnGlow(F.Interior, Vector3.new(0, 0, 100))
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.new(0, 2.15, 100)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Enabled = false          -- OFF while it is a review copy; swap() turns it on
	spawn.Parent = F.Interior

	-- reception desk: a wood front with two angled wings and a crest
	local desk = Instance.new("Model")
	desk.Name = "ReceptionDesk"
	desk.Parent = F.Interior
	part{ Name = "DeskFront", Size = Vector3.new(10, 3.4, 2.4), Position = Vector3.new(0, FT + 1.7, 77.6), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = desk }
	part{ Name = "DeskTop", Size = Vector3.new(10.6, 0.3, 3), Position = Vector3.new(0, FT + 3.55, 77.6), Color = COL.CreamLight, Parent = desk }
	for _, side in ipairs({ -1, 1 }) do
		local cf = CFrame.new(side * 7.27, FT + 1.7, 76.54) * CFrame.Angles(0, side * math.rad(25), 0)
		part{ Name = "DeskWing", Size = Vector3.new(5, 3.4, 2.4), CFrame = cf, Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = desk }
		part{ Name = "DeskTop", Size = Vector3.new(5.4, 0.3, 3), CFrame = cf * CFrame.new(0, 1.85, 0), Color = COL.CreamLight, Parent = desk }
		part{ Name = "Monitor", Size = Vector3.new(2, 1.3, 0.2), Position = Vector3.new(side * 2.5, FT + 4.45, 77.0), Color = COL.Charcoal, Parent = desk }
		deco{ Name = "Screen", Size = Vector3.new(1.8, 1.1, 0.05), Position = Vector3.new(side * 2.5, FT + 4.45, 76.88), Color = Color3.fromRGB(130, 170, 210), Parent = desk }
	end
	deco{ Name = "UnderTopGlow", Size = Vector3.new(10, 0.12, 0.1), Position = Vector3.new(0, FT + 3.25, 78.85), Color = COL.WarmLight, Material = Enum.Material.Neon, Transparency = 0.2, Parent = desk }
	crest(desk, 0, FT + 1.9, 78.85, 0.55, Vector3.new(0, 0, 1))
	part{ Name = "OrchidPot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(-4.2, FT + 4.1, 77.8) * CFrame.Angles(0, 0, math.rad(90)), Color = COL.CreamLight, Parent = desk }
	for k = 1, 5 do
		deco{ Name = "Orchid", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Position = Vector3.new(-4.2 + math.cos(k) * 0.4, FT + 4.9 + k * 0.15, 77.8 + math.sin(k) * 0.3),
			Color = (k % 2 == 0) and Color3.fromRGB(240, 170, 210) or Color3.fromRGB(250, 245, 250), Parent = desk }
	end
	-- wood slat wall behind the desk (it also hides the rear passage)
	part{ Name = "SlatWallBacking", Size = Vector3.new(18.4, 11.9, 0.4), Position = Vector3.new(0, FT + 5.95, 71), Color = COL.WoodDark, Material = Enum.Material.Wood, Parent = F.Interior }
	for x = -8.55, 8.56, 0.9 do
		deco{ Name = "Slat", Size = Vector3.new(0.45, 11.6, 0.35), Position = Vector3.new(x, FT + 5.95, 71.38), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = F.Interior }
	end
	crest(F.Interior, 0, FT + 8.6, 71.65, 0.9, Vector3.new(0, 0, 1))
	plaque(F.Interior, "Welcome Back, Alumni!", Vector3.new(0, FT + 5.4, 71.65), Vector3.new(0, 0, 1), 7, 1.0)

	-- purple upholstered waiting benches (each has 2 real seats)
	local function lobbyBench(cx, cz, facing)
		local b = Instance.new("Model")
		b.Name = "WaitingBench"
		b.Parent = F.Interior
		for _, dz in ipairs({ -2.6, 2.6 }) do
			part{ Name = "Leg", Size = Vector3.new(1.8, 1.4, 0.4), Position = Vector3.new(cx, FT + 0.7, cz + dz), Color = COL.Wood, Material = Enum.Material.Wood, Parent = b }
			part{ Name = "Armrest", Size = Vector3.new(2.0, 0.3, 0.4), Position = Vector3.new(cx, FT + 2.35, cz + dz * 1.19), Color = COL.Wood, Material = Enum.Material.Wood, Parent = b }
			part{ Name = "ArmPost", Size = Vector3.new(0.3, 0.9, 0.3), Position = Vector3.new(cx + facing * 0.7, FT + 1.85, cz + dz * 1.19), Color = COL.Wood, Parent = b }
		end
		part{ Name = "Cushion", Size = Vector3.new(1.9, 0.6, 6), Position = Vector3.new(cx, FT + 1.7, cz), Color = COL.Plum, Material = Enum.Material.Fabric, Parent = b }
		part{ Name = "BackCushion", Size = Vector3.new(0.5, 2.0, 6), Position = Vector3.new(cx - facing * 0.75, FT + 2.95, cz), Color = COL.Plum, Material = Enum.Material.Fabric, Parent = b }
		part{ Name = "BackFrame", Size = Vector3.new(0.3, 2.3, 6.2), Position = Vector3.new(cx - facing * 1.05, FT + 2.9, cz), Color = COL.Wood, Material = Enum.Material.Wood, Parent = b }
		for _, dz in ipairs({ -1.4, 1.4 }) do
			local pos = Vector3.new(cx + facing * 0.1, FT + 2.1, cz + dz)
			local seat = Instance.new("Seat")
			seat.Name = "LobbySeat"
			seat.Anchored = true
			seat.Size = Vector3.new(2.4, 0.2, 1.6)
			seat.CFrame = CFrame.lookAt(pos, pos + Vector3.new(facing, 0, 0))
			seat.Transparency = 1
			seat.CastShadow = false
			seat.Parent = b
			CollectionService:AddTag(seat, "LobbySeat")
		end
	end
	lobbyBench(-12.5, 87, 1); lobbyBench(-12.5, 97, 1)
	lobbyBench(12.5, 87, -1); lobbyBench(12.5, 97, -1)

	-- potted plants (white pot, leafy top)
	local function plant(x, z, y)
		local m = Instance.new("Model")
		m.Name = "PottedPlant"
		m.Parent = F.Interior
		part{ Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 1.8, 1.8), CFrame = CFrame.new(x, y + 0.9, z) * CFrame.Angles(0, 0, math.rad(90)), Color = COL.CreamLight, Parent = m }
		for k = 1, 6 do
			deco{ Name = "Leaf", Size = Vector3.new(0.7, 0.15, 2.6), CFrame = CFrame.new(x, y + 2.2, z) * CFrame.Angles(0, math.rad(k * 60), 0) * CFrame.new(0, 0.5, -1) * CFrame.Angles(math.rad(40), 0, 0), Color = COL.Leaf, Parent = m }
		end
		deco{ Name = "Center", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.6, 1.3), Position = Vector3.new(x, y + 2.3, z), Color = COL.Leaf, Parent = m }
	end
	for _, p in ipairs({ { -21, 113.5 }, { 21, 113.5 }, { -12.5, 102.5 }, { 12.5, 102.5 }, { -22, 68.5 }, { 22, 68.5 }, { -8.5, 108 }, { 8.5, 108 } }) do
		plant(p[1], p[2], FT)
	end

	-- ceiling: two hanging ring lights and small downlights
	for _, rz in ipairs({ 86, 98 }) do
		local r = 3.2
		for k = 0, 11 do
			local a = k * math.pi / 6
			deco{ Name = "RingLight", Size = Vector3.new(1.76, 0.25, 0.25), CFrame = CFrame.new(r * math.cos(a), 15.6, rz + r * math.sin(a)) * CFrame.Angles(0, -(a + math.pi / 2), 0),
				Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Lights }
		end
		for _, a in ipairs({ 0, math.pi }) do
			deco{ Name = "Rod", Size = Vector3.new(0.08, 1.9, 0.08), Position = Vector3.new(r * math.cos(a), 16.6, rz), Color = COL.Charcoal, Parent = F.Lights }
		end
		light(F.Lights, Vector3.new(0, 15.3, rz), 28, 1)
	end
	for _, x in ipairs({ -21, 21 }) do
		for _, z in ipairs({ 72, 84, 96, 108 }) do
			deco{ Name = "Downlight", Size = Vector3.new(0.8, 0.08, 0.8), Position = Vector3.new(x, 17.56, z), Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Lights }
		end
	end
	light(F.Lights, Vector3.new(-24, 14, 89), 18, 0.8)
	light(F.Lights, Vector3.new(24, 14, 88), 18, 0.8)

	------------------------------------------------------------------
	-- 5. UNIFORM DISPLAY (left): 4 Filipino uniform styles
	------------------------------------------------------------------
	part{ Name = "DisplayPlatform", Size = Vector3.new(3.6, 0.4, 20), Position = Vector3.new(-25.8, FT + 0.2, 89), Color = COL.CreamLight, Parent = F.Uniforms }
	part{ Name = "SlatBacking", Size = Vector3.new(0.3, 11.5, 21), Position = Vector3.new(-29.3, FT + 5.95, 89), Color = COL.WoodDark, Material = Enum.Material.Wood, Parent = F.Uniforms }
	for z = 78.9, 99.2, 0.9 do
		deco{ Name = "Slat", Size = Vector3.new(0.35, 11.2, 0.45), Position = Vector3.new(-29.0, FT + 5.95, z), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = F.Uniforms }
	end
	plaque(F.Uniforms, "UNIFORMS", Vector3.new(-28.75, FT + 12.9, 89), Vector3.new(1, 0, 0), 7, 1.3)
	local styles = {
		{ id = "ClassicPolo",  label = "Classic Polo",   top = Color3.fromRGB(250, 250, 250), bottom = Color3.fromRGB(30, 40, 80),  legs = Color3.fromRGB(30, 40, 80),  tie = Color3.fromRGB(30, 40, 80) },
		{ id = "BlouseSkirt",  label = "Blouse + Skirt", top = Color3.fromRGB(250, 250, 250), bottom = Color3.fromRGB(110, 50, 95),  legs = Color3.fromRGB(240, 240, 240), tie = COL.Plum, skirt = true },
		{ id = "AlumniBarong", label = "Alumni Barong",  top = Color3.fromRGB(245, 238, 215), bottom = Color3.fromRGB(25, 25, 30),  legs = Color3.fromRGB(25, 25, 30),  barong = true },
		{ id = "PEUniform",    label = "P.E. Uniform",   top = Color3.fromRGB(250, 250, 250), bottom = Color3.fromRGB(40, 45, 95),  legs = Color3.fromRGB(40, 45, 95),  trim = COL.Plum },
	}
	local stations = folder("UniformStations", F.Interactions)
	for i, st in ipairs(styles) do
		local x, z, y = -25.8, 81.5 + (i - 1) * 5, FT + 0.4
		local m = Instance.new("Model")
		m.Name = "Mannequin_" .. st.id
		m:SetAttribute("OutfitId", st.id)
		m.Parent = F.Uniforms
		part{ Name = "Stand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 3, 3), CFrame = CFrame.new(x, y + 0.15, z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(235, 232, 225), Parent = m }
		for _, dz in ipairs({ -0.45, 0.45 }) do
			part{ Name = "Leg", Size = Vector3.new(0.9, 2.2, 0.85), Position = Vector3.new(x, y + 1.4, z + dz), Color = st.legs, Parent = m }
		end
		if st.skirt then
			part{ Name = "Skirt", Size = Vector3.new(1.5, 1.4, 2.3), Position = Vector3.new(x, y + 2.8, z), Color = st.bottom, Material = Enum.Material.Fabric, Parent = m }
		else
			part{ Name = "Bottom", Size = Vector3.new(1.1, 1.0, 2.0), Position = Vector3.new(x, y + 3.0, z), Color = st.bottom, Material = Enum.Material.Fabric, Parent = m }
		end
		local shirt = part{ Name = "Top", Size = Vector3.new(1.0, 2.0, 2.0), Position = Vector3.new(x, y + 4.5, z), Color = st.top, Material = Enum.Material.Fabric, Parent = m }
		for _, dz in ipairs({ -1.45, 1.45 }) do
			part{ Name = "Arm", Size = Vector3.new(0.9, 2.0, 0.85), Position = Vector3.new(x, y + 4.5, z + dz), Color = st.top, Material = Enum.Material.Fabric, Parent = m }
		end
		if st.barong then
			shirt.Transparency = 0.12
			deco{ Name = "Embroidery", Size = Vector3.new(0.05, 1.6, 0.8), Position = Vector3.new(x + 0.52, y + 4.6, z), Color = Color3.fromRGB(225, 210, 175), Parent = m }
		end
		if st.tie then
			deco{ Name = "Tie", Size = Vector3.new(0.08, 1.4, 0.35), Position = Vector3.new(x + 0.52, y + 4.6, z), Color = st.tie, Parent = m }
		end
		if st.trim then
			deco{ Name = "ShoulderTrim", Size = Vector3.new(1.02, 0.3, 2.02), Position = Vector3.new(x, y + 5.35, z), Color = st.trim, Parent = m }
		end
		part{ Name = "Head", Size = Vector3.new(1.1, 1.1, 1.1), Position = Vector3.new(x, y + 6.1, z), Color = Color3.fromRGB(235, 235, 235), Parent = m }
		part{ Name = "PlateStand", Size = Vector3.new(0.15, 0.9, 0.15), Position = Vector3.new(-23.4, FT + 0.45, z), Color = COL.Charcoal, Parent = m }
		plaque(m, st.label, Vector3.new(-23.4, FT + 1.15, z), Vector3.new(1, 0, 0), 2.8, 0.6, Enum.Font.SourceSansSemibold)
		local spot = marker("UniformStation_" .. st.id, Vector3.new(3, 5, 3.5), Vector3.new(-21.6, FT + 2.5, z), stations, { OutfitId = st.id })
		sleepingPrompt(spot, "Wear uniform", st.label)
	end

	------------------------------------------------------------------
	-- 6. YEARBOOK DISPLAY (right)
	------------------------------------------------------------------
	part{ Name = "CabinetBack", Size = Vector3.new(0.4, 9, 16), Position = Vector3.new(29.3, FT + 4.5, 88), Color = COL.WoodDark, Material = Enum.Material.Wood, Parent = F.Yearbook }
	for _, z in ipairs({ 80.2, 95.8 }) do
		part{ Name = "CabinetSide", Size = Vector3.new(1.6, 9, 0.4), Position = Vector3.new(28.5, FT + 4.5, z), Color = COL.Wood, Material = Enum.Material.Wood, Parent = F.Yearbook }
	end
	local bookColors = { COL.Plum, Color3.fromRGB(35, 45, 90), Color3.fromRGB(130, 35, 40), Color3.fromRGB(40, 90, 60), COL.Gold }
	for row, sy in ipairs({ 0.9, 3.5, 6.1, 8.7 }) do
		part{ Name = "Shelf", Size = Vector3.new(1.6, 0.25, 15.6), Position = Vector3.new(28.5, FT + sy, 88), Color = COL.Wood, Material = Enum.Material.Wood, Parent = F.Yearbook }
		if row < 4 then
			for k = 0, 4 do
				deco{ Name = "Yearbook", Size = Vector3.new(0.25, 1.8, 1.4), CFrame = CFrame.new(28.3, FT + sy + 1.0, 81.8 + k * 3.1) * CFrame.Angles(0, 0, math.rad(-8)),
					Color = bookColors[(k + row) % #bookColors + 1], Parent = F.Yearbook }
			end
		end
	end
	for _, z in ipairs({ 82.5, 88, 93.5 }) do
		deco{ Name = "PhotoFrame", Size = Vector3.new(0.2, 2.2, 3), Position = Vector3.new(29.35, FT + 10.6, z), Color = COL.Charcoal, Parent = F.Yearbook }
		deco{ Name = "Photo", Size = Vector3.new(0.1, 1.8, 2.6), Position = Vector3.new(29.2, FT + 10.6, z), Color = Color3.fromRGB(235, 228, 215), Parent = F.Yearbook }
	end
	plaque(F.Yearbook, "YEARBOOK", Vector3.new(28.75, FT + 13.2, 88), Vector3.new(-1, 0, 0), 7, 1.3)
	part{ Name = "Podium", Size = Vector3.new(1.6, 3.2, 2.2), Position = Vector3.new(24.8, FT + 1.6, 88), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = F.Yearbook }
	local topCF = CFrame.new(24.8, FT + 3.4, 88) * CFrame.Angles(0, 0, math.rad(15))
	part{ Name = "PodiumTop", Size = Vector3.new(2.2, 0.25, 2.8), CFrame = topCF, Color = COL.WoodDark, Parent = F.Yearbook }
	deco{ Name = "YearbookCover", Size = Vector3.new(1.8, 0.06, 2.5), CFrame = topCF * CFrame.new(0, 0.15, 0), Color = COL.Plum, Parent = F.Yearbook }
	deco{ Name = "YearbookPages", Size = Vector3.new(1.6, 0.12, 2.2), CFrame = topCF * CFrame.new(0, 0.24, 0), Color = COL.CreamLight, Parent = F.Yearbook }
	local yb = marker("YearbookStation", Vector3.new(3, 5, 6), Vector3.new(22.6, FT + 2.5, 88), F.Interactions, { Purpose = "Yearbook pages (Step 3)" })
	sleepingPrompt(yb, "View yearbook", "Yearbook")

	------------------------------------------------------------------
	-- 7. DAILY REWARD KIOSK (right, near the entrance)
	------------------------------------------------------------------
	part{ Name = "KioskBody", Size = Vector3.new(2.2, 5.6, 3), Position = Vector3.new(27.4, FT + 2.8, 105), Color = COL.Plum, Parent = F.Reward }
	part{ Name = "KioskCap", Size = Vector3.new(2.6, 0.3, 3.4), Position = Vector3.new(27.4, FT + 5.75, 105), Color = COL.CreamLight, Parent = F.Reward }
	local screen = part{ Name = "KioskScreen", Size = Vector3.new(0.12, 2.2, 2.4), Position = Vector3.new(26.25, FT + 4.0, 105), Color = Color3.fromRGB(30, 30, 40), Parent = F.Reward }
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	sg.LightInfluence = 0
	sg.Parent = screen
	local st = Instance.new("TextLabel")
	st.Name = "ScreenLabel"
	st.Size = UDim2.fromScale(0.9, 0.7)
	st.Position = UDim2.fromScale(0.05, 0.15)
	st.BackgroundTransparency = 1
	st.Text = "DAILY\nREWARD"
	st.TextScaled = true
	st.Font = Enum.Font.FredokaOne
	st.TextColor3 = COL.Gold
	st.Parent = sg
	local dr = marker("DailyRewardStation", Vector3.new(3, 5, 4), Vector3.new(24.8, FT + 2.5, 105), F.Interactions, { Purpose = "Daily reward (Step 3)" })
	sleepingPrompt(dr, "Claim reward", "Daily Reward")

	------------------------------------------------------------------
	-- 8. GUARDIAN beside the entrance (a statue for now: behavior is Step 2)
	------------------------------------------------------------------
	local gx, gz, gy = -14.4, 118.2, FT
	part{ Name = "GuardianMat", Size = Vector3.new(2.6, 0.08, 2.6), Position = Vector3.new(gx, gy + 0.04, gz), Color = Color3.fromRGB(70, 110, 180), Parent = F.Guardian }
	local npc = Instance.new("Model")
	npc.Name = "Guardian"
	npc.Parent = F.Guardian
	local blue, navy, skin = Color3.fromRGB(235, 238, 245), Color3.fromRGB(25, 35, 70), Color3.fromRGB(205, 150, 110)
	for _, dx in ipairs({ -0.5, 0.5 }) do
		part{ Name = "Leg", Size = Vector3.new(1, 2, 1), Position = Vector3.new(gx + dx, gy + 1.08, gz), Color = navy, Parent = npc }
	end
	local torso = part{ Name = "Torso", Size = Vector3.new(2, 2, 1), Position = Vector3.new(gx, gy + 3.08, gz), Color = blue, Parent = npc }
	part{ Name = "Belt", Size = Vector3.new(2.05, 0.3, 1.05), Position = Vector3.new(gx, gy + 2.2, gz), Color = COL.Charcoal, Parent = npc }
	deco{ Name = "Badge", Size = Vector3.new(0.4, 0.5, 0.1), Position = Vector3.new(gx - 0.5, gy + 3.5, gz + 0.52), Color = COL.Gold, Material = Enum.Material.Metal, Parent = npc }
	deco{ Name = "Lanyard", Size = Vector3.new(0.12, 1.2, 0.08), Position = Vector3.new(gx + 0.3, gy + 3.3, gz + 0.52), Color = COL.Plum, Parent = npc }
	part{ Name = "Arm", Size = Vector3.new(1, 2, 1), Position = Vector3.new(gx - 1.5, gy + 3.08, gz), Color = blue, Parent = npc }
	part{ Name = "Arm", Size = Vector3.new(1, 2, 1), CFrame = CFrame.new(gx + 1.7, gy + 4.2, gz) * CFrame.Angles(0, 0, math.rad(-150)) * CFrame.new(0, 0.6, 0), Color = blue, Parent = npc }
	part{ Name = "Head", Size = Vector3.new(1.2, 1.2, 1.2), Position = Vector3.new(gx, gy + 4.68, gz), Color = skin, Parent = npc }
	part{ Name = "Cap", Size = Vector3.new(1.3, 0.4, 1.3), Position = Vector3.new(gx, gy + 5.43, gz), Color = navy, Parent = npc }
	part{ Name = "CapBrim", Size = Vector3.new(1.3, 0.15, 0.6), Position = Vector3.new(gx, gy + 5.28, gz + 0.9), Color = navy, Parent = npc }
	deco{ Name = "CapBadge", Size = Vector3.new(0.35, 0.3, 0.05), Position = Vector3.new(gx, gy + 5.45, gz + 0.66), Color = COL.Gold, Parent = npc }
	npc.PrimaryPart = torso
	local hum = Instance.new("Humanoid")
	hum.DisplayName = "School Guardian"
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.Parent = npc
	npc:SetAttribute("Role", "Guardian")
	npc:SetAttribute("IsPlaceholder", true)
	marker("GuardianZone", Vector3.new(36, 10, 18), Vector3.new(0, FT + 5, 114), F.Interactions, { Purpose = "Guardian watches the entrance and hallway junction" })
	marker("SpawnArea", Vector3.new(10, 6, 10), Vector3.new(0, FT + 3, 100), F.Interactions)
	marker("LobbyGatherArea", Vector3.new(24, 8, 26), Vector3.new(0, FT + 4, 95), F.Interactions, { Purpose = "Room for players to meet" })

	------------------------------------------------------------------
	-- 9. REAR PASSAGE to the hallway (slopes down 1.6 studs)
	------------------------------------------------------------------
	part{ Name = "PassageFill", Size = Vector3.new(20, 0.5, 6), Position = Vector3.new(0, 0.25, 63), Color = COL.StoneDark, Parent = F.Passage }
	part{ Class = "WedgePart", Name = "PassageRamp", Size = Vector3.new(20, 1.6, 6), Position = Vector3.new(0, 1.3, 63), Color = COL.Floor, Material = TILES, Parent = F.Passage }
	for _, x in ipairs({ -10, 10 }) do
		part{ Name = "PassageWall", Size = Vector3.new(1, 16.5, 5.5), Position = Vector3.new(x, 8.75, 62.75), Color = COL.Cream, Material = PLASTER, Parent = F.Passage }
		part{ Name = "Wainscot", Size = Vector3.new(0.25, 2, 5.5), Position = Vector3.new(x + (x > 0 and 0.62 or -0.62), 1.5, 62.75), Color = COL.Plum, Parent = F.Passage }
	end
	part{ Name = "PassageRoof", Size = Vector3.new(21.2, 0.6, 6.4), Position = Vector3.new(0, 17.3, 62.9), Color = COL.Terracotta, Material = Enum.Material.Metal, Parent = F.Passage }
	part{ Name = "PassageCeiling", Size = Vector3.new(20, 0.2, 6), Position = Vector3.new(0, 16.9, 63), Color = COL.CreamLight, Parent = F.Passage }
	plaque(F.Interior, "TO HALLWAY TAG & COURT", Vector3.new(0, 14.6, 66.62), Vector3.new(0, 0, 1), 9, 1.2)
	-- closes the gap in the library wall that the OLD lobby used to fill
	local patch = folder("LibraryWallPatch", F.Passage)
	part{ Name = "Wall", Size = Vector3.new(20, 14, 1), Position = Vector3.new(20, 7.5, 60), Color = Color3.fromRGB(240, 225, 190), Parent = patch }
	part{ Name = "Trim", Size = Vector3.new(20, 1.2, 1.4), Position = Vector3.new(20, 13.9, 60), Color = Color3.fromRGB(110, 55, 160), Parent = patch }
	part{ Name = "Baseboard", Size = Vector3.new(20, 1.2, 1.3), Position = Vector3.new(20, 1.1, 60), Color = Color3.fromRGB(110, 55, 160), Parent = patch }

	------------------------------------------------------------------
	-- 10. LANDSCAPING: paving, planting beds, palms, benches, bollards
	------------------------------------------------------------------
	part{ Name = "Paving", Size = Vector3.new(40, 0.1, 14.7), Position = Vector3.new(0, 0.45, 133.15), Color = Color3.fromRGB(225, 215, 200), Material = Enum.Material.Slate, Parent = F.Outside }
	for _, x in ipairs({ -14, 14 }) do
		deco{ Name = "PavingBand", Size = Vector3.new(0.6, 0.02, 14.7), Position = Vector3.new(x, 0.51, 133.15), Color = COL.StoneDark, Parent = F.Outside }
	end
	deco{ Name = "PavingBand", Size = Vector3.new(28, 0.02, 0.6), Position = Vector3.new(0, 0.51, 129), Color = COL.StoneDark, Parent = F.Outside }

	local function bed(x1, z1, x2, z2)
		local w, d = x2 - x1, z2 - z1
		local cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
		part{ Name = "Soil", Size = Vector3.new(w, 0.7, d), Position = Vector3.new(cx, 0.35, cz), Color = Color3.fromRGB(95, 65, 45), Material = mat("Ground", Enum.Material.Sand), Parent = F.Outside }
		part{ Name = "Curb", Size = Vector3.new(w, 0.9, 0.5), Position = Vector3.new(cx, 0.45, z1), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Outside }
		part{ Name = "Curb", Size = Vector3.new(w, 0.9, 0.5), Position = Vector3.new(cx, 0.45, z2), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Outside }
		part{ Name = "Curb", Size = Vector3.new(0.5, 0.9, d), Position = Vector3.new(x1, 0.45, cz), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Outside }
		part{ Name = "Curb", Size = Vector3.new(0.5, 0.9, d), Position = Vector3.new(x2, 0.45, cz), Color = COL.Stone, Material = Enum.Material.Concrete, Parent = F.Outside }
	end
	local function cordyline(x, z)
		for k = 1, 7 do
			deco{ Name = "RedLeaf", Size = Vector3.new(0.35, 2.4, 0.08), CFrame = CFrame.new(x, 0.7, z) * CFrame.Angles(0, math.rad(k * 51), 0) * CFrame.Angles(math.rad(25), 0, 0) * CFrame.new(0, 1.2, 0),
				Color = (k % 2 == 0) and Color3.fromRGB(150, 30, 50) or Color3.fromRGB(200, 55, 85), Parent = F.Outside }
		end
	end
	local function flowers(x, z, color)
		deco{ Name = "FlowerBush", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.3, 1.8), Position = Vector3.new(x, 1.0, z), Color = COL.Leaf, Material = Enum.Material.Grass, Parent = F.Outside }
		for k = 1, 5 do
			deco{ Name = "Flower", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Position = Vector3.new(x + math.cos(k * 1.25) * 0.6, 1.55, z + math.sin(k * 1.25) * 0.6), Color = color, Parent = F.Outside }
		end
	end
	local function palm(x, z, height)
		local m = Instance.new("Model")
		m.Name = "PalmTree"
		m.Parent = F.Outside
		local y, lean = 0.7, 0
		for i = 1, height do
			lean = lean + i * 0.05
			part{ Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.1, 1.6 - i * 0.04, 1.6 - i * 0.04), CFrame = CFrame.new(x + lean, y + 1.5, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = (i % 2 == 0) and Color3.fromRGB(150, 115, 80) or Color3.fromRGB(120, 90, 60), Material = Enum.Material.Wood, Parent = m }
			y = y + 3
		end
		local top = Vector3.new(x + lean, y + 0.3, z)
		for i = 1, 8 do
			local turn = math.rad(i * 45)
			deco{ Name = "Frond", Size = Vector3.new(1.8, 0.25, 6), CFrame = CFrame.new(top) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0.2, -3) * CFrame.Angles(math.rad(-15), 0, 0), Color = COL.Leaf, Material = Enum.Material.Grass, Parent = m }
			deco{ Name = "FrondTip", Size = Vector3.new(1.2, 0.25, 4.5), CFrame = CFrame.new(top) * CFrame.Angles(0, turn, 0) * CFrame.new(0, -1.2, -7.4) * CFrame.Angles(math.rad(-40), 0, 0), Color = COL.Leaf, Material = Enum.Material.Grass, Parent = m }
		end
	end
	bed(-30, 116.8, -17, 125.6)
	palm(-27, 121.2, 7); cordyline(-20.5, 118.8); cordyline(-24, 124.2)
	flowers(-28.6, 118.4, Color3.fromRGB(240, 110, 160)); flowers(-23, 118.6, Color3.fromRGB(250, 245, 240)); flowers(-19.5, 123.8, Color3.fromRGB(240, 110, 160)); flowers(-28.4, 124.4, Color3.fromRGB(250, 200, 70))
	bed(20, 116.8, 30, 125.6)
	palm(27, 121.2, 8); cordyline(22.6, 118.8); cordyline(23, 124)
	flowers(28.6, 118.4, Color3.fromRGB(240, 110, 160)); flowers(25, 124.6, Color3.fromRGB(250, 245, 240)); flowers(28.7, 124.4, Color3.fromRGB(240, 110, 160))
	palm(-36, 112, 8); palm(36.5, 112, 7)
	for _, p in ipairs({ { -32, 80 }, { -32, 100 }, { 32, 80 }, { 32, 100 } }) do flowers(p[1], p[2], Color3.fromRGB(240, 110, 160)) end
	-- outdoor benches (each has a real seat)
	local function parkBench(cx, cz, facing)
		local b = Instance.new("Model")
		b.Name = "ParkBench"
		b.Parent = F.Outside
		part{ Name = "Seat", Size = Vector3.new(1.6, 0.3, 5), Position = Vector3.new(cx, 1.95, cz), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = b }
		part{ Name = "Back", Size = Vector3.new(0.3, 1.5, 5), Position = Vector3.new(cx - facing * 0.75, 2.95, cz), Color = COL.Wood, Material = Enum.Material.WoodPlanks, Parent = b }
		for _, dz in ipairs({ -2.1, 2.1 }) do
			part{ Name = "Leg", Size = Vector3.new(1.4, 1.5, 0.3), Position = Vector3.new(cx, 1.15, cz + dz), Color = COL.Charcoal, Parent = b }
		end
		local pos = Vector3.new(cx, 2.2, cz)
		local seat = Instance.new("Seat")
		seat.Name = "BenchSeat"
		seat.Anchored = true
		seat.Size = Vector3.new(4, 0.2, 1.4)
		seat.CFrame = CFrame.lookAt(pos, pos + Vector3.new(facing, 0, 0))
		seat.Transparency = 1
		seat.Parent = b
	end
	parkBench(-17.5, 133, 1)
	parkBench(23.5, 133, -1)
	-- low bollard lights along the path (glow only, no real light: phone friendly)
	for _, p in ipairs({ { -15, 128.5 }, { -15, 137 }, { 19.6, 128.5 }, { 19.6, 137 } }) do
		part{ Name = "Bollard", Size = Vector3.new(0.6, 1.8, 0.6), Position = Vector3.new(p[1], 1.4, p[2]), Color = COL.Charcoal, Parent = F.Outside }
		deco{ Name = "BollardGlow", Size = Vector3.new(0.62, 0.3, 0.62), Position = Vector3.new(p[1], 2.05, p[2]), Color = COL.WarmLight, Material = Enum.Material.Neon, Parent = F.Outside }
	end

	------------------------------------------------------------------
	-- FINISH: phone-friendly shadows, then place the review copy
	------------------------------------------------------------------
	local count = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			count += 1
			if d.Size.X * d.Size.Y * d.Size.Z < 6 then d.CastShadow = false end
		end
	end
	model.WorldPivot = HOME
	model:PivotTo(HOME + M.REVIEW_OFFSET)
	model:SetAttribute("Placed", false)
	model.Parent = workspace
	return count .. " parts built (review copy at x = +" .. M.REVIEW_OFFSET.X .. ")"
end

-- Upgrades the spawn marker of a lobby that is already built (old flat ring -> glowing one)
function M.upgradeSpawnGlow()
	local lobby = workspace.School:FindFirstChild("Lobby")
	if not (lobby and lobby:GetAttribute("Placed")) then lobby = workspace:FindFirstChild("LobbyRedesign") end
	if not lobby then return "No new lobby found." end
	local interior = lobby.Interior
	local spawn = interior.SpawnLocation
	for _, n in ipairs({ "SpawnRing", "SpawnInner", "SpawnIcon", "SpawnGlow" }) do
		local old = interior:FindFirstChild(n)
		if old then old:Destroy() end
	end
	buildSpawnGlow(interior, spawn.Position)
	return "Spawn ring now glows at " .. tostring(spawn.Position)
end

-- names of the lobby markers inside GameplayMarkers
local LOBBY_MARKERS = { "SpawnArea", "LobbyGatherArea", "UniformStations", "YearbookStation", "DailyRewardStation", "GuardianZone" }

function M.swap()
	local new = workspace:FindFirstChild("LobbyRedesign")
	if not new then return "No LobbyRedesign found. Run build() first." end
	local school = workspace.School
	local markers = workspace:FindFirstChild("GameplayMarkers")
	local backup = ServerStorage:FindFirstChild("OldLobby_Backup") or Instance.new("Folder")
	backup.Name = "OldLobby_Backup"
	backup.Parent = ServerStorage
	local function sub(name)
		local f = backup:FindFirstChild(name) or Instance.new("Folder")
		f.Name = name
		f.Parent = backup
		return f
	end
	-- 1. old lobby -> backup (kept, not deleted)
	local oldLobby = school:FindFirstChild("Lobby")
	if oldLobby then oldLobby.Parent = backup end
	-- 2. old lobby markers -> backup
	if markers then
		local mb = sub("Markers")
		for _, n in ipairs(LOBBY_MARKERS) do
			local m = markers:FindFirstChild(n)
			if m and not m:GetAttribute("FromRedesign") then m.Parent = mb end
		end
	end
	-- 3. small front-yard pieces in the way of the new steps, ramp and gardens -> backup
	local yb = sub("FrontYardPieces")
	for _, child in ipairs(school.FrontYard:GetChildren()) do
		local pos, size
		if child:IsA("BasePart") then
			pos, size = child.Position, child.Size
		elseif child:IsA("Model") then
			local cf, s = child:GetBoundingBox()
			pos, size = cf.Position, s
		end
		if pos and size.X * size.Y * size.Z < 400 and pos.X > -35 and pos.X < 37 and pos.Z > 111 and pos.Z < 139.5 then
			child:SetAttribute("OriginalParent", "FrontYard")
			child.Parent = yb
		end
	end
	-- 4. the open gate doors swing INTO the yard and block the way to the ramp,
	--    so turn each door around its hinge to open OUT toward the street instead
	local gate = school.FrontYard:FindFirstChild("FrontGate")
	if gate then
		for _, door in ipairs(gate:GetChildren()) do
			if door.Name == "GateDoor" and door:IsA("Model") and door:GetAttribute("OriginalPivot") == nil then
				local cf, size = door:GetBoundingBox()
				local endA = (cf * CFrame.new(size.X / 2, 0, 0)).Position
				local endB = (cf * CFrame.new(-size.X / 2, 0, 0)).Position
				local hinge = (math.abs(endA.X) > math.abs(endB.X)) and endA or endB  -- the end next to the pillar
				local best, bestZ = nil, -math.huge
				for _, a in ipairs({ 140, -140 }) do
					local turn = CFrame.new(hinge) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(-hinge)
					local z = (turn * cf).Position.Z
					if z > bestZ then best, bestZ = turn, z end   -- pick the turn that ends up furthest toward the street
				end
				door:SetAttribute("OriginalPivot", door:GetPivot())
				door:PivotTo(best * door:GetPivot())
			end
		end
	end
	-- 5. move the new lobby into place and connect it
	new:PivotTo(HOME)
	new.Name = "Lobby"
	new.Parent = school
	if markers and new:FindFirstChild("Interactions") then
		for _, c in ipairs(new.Interactions:GetChildren()) do c.Parent = markers end
	end
	local spawn = new:FindFirstChild("SpawnLocation", true)
	if spawn then spawn.Enabled = true end
	new:SetAttribute("Placed", true)
	return "Swapped: new lobby is in place. Old lobby saved in ServerStorage > OldLobby_Backup."
end

function M.restore()
	local backup = ServerStorage:FindFirstChild("OldLobby_Backup")
	local school = workspace.School
	local new = school:FindFirstChild("Lobby")
	if not (backup and new and new:GetAttribute("Placed")) then return "Nothing to restore." end
	local markers = workspace:FindFirstChild("GameplayMarkers")
	local inter = new:FindFirstChild("Interactions") or Instance.new("Folder", new)
	inter.Name = "Interactions"
	if markers then
		for _, n in ipairs(LOBBY_MARKERS) do
			local m = markers:FindFirstChild(n)
			if m and m:GetAttribute("FromRedesign") then m.Parent = inter end
			if m and m:IsA("Folder") then
				local first = m:GetChildren()[1]
				if first and first:GetAttribute("FromRedesign") then m.Parent = inter end
			end
		end
	end
	local spawn = new:FindFirstChild("SpawnLocation", true)
	if spawn then spawn.Enabled = false end
	new:PivotTo(HOME + M.REVIEW_OFFSET)
	new.Name = "LobbyRedesign"
	new.Parent = workspace
	new:SetAttribute("Placed", false)
	local oldLobby = backup:FindFirstChild("Lobby")
	if oldLobby then oldLobby.Parent = school end
	local mb = backup:FindFirstChild("Markers")
	if mb and markers then for _, c in ipairs(mb:GetChildren()) do c.Parent = markers end end
	local yb = backup:FindFirstChild("FrontYardPieces")
	if yb then for _, c in ipairs(yb:GetChildren()) do c.Parent = school.FrontYard end end
	-- swing the gate doors back the way they were
	local gate = school.FrontYard:FindFirstChild("FrontGate")
	if gate then
		for _, door in ipairs(gate:GetChildren()) do
			local orig = door:GetAttribute("OriginalPivot")
			if orig then door:PivotTo(orig); door:SetAttribute("OriginalPivot", nil) end
		end
	end
	backup:Destroy()
	return "Restored: old lobby is back, new lobby is back at the review spot."
end

return M
