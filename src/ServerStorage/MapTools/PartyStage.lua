--[[
  PartyStage  (ModuleScript in ServerStorage.MapTools)
  The batchmates' party lawn: the open grass between the west fence and the
  cafeteria, in front of the west building (moved here in place v50, and made
  bigger). The east classroom building stays next to the east fence.
   - a wide stage with a "WELCOME HOME, BATCHMATES!" tarp, two LED screens,
     a DJ table, center stairs and tall speaker stacks
   - a lighting truss with 12 colored party lights, two mirror balls and a banner
   - a big light-up dance floor (the colors are animated by StarterPlayerScripts.PartyStageClient)
   - banderitas (party flags) on strings over the dance floor
   - party tables with chairs north of the dance floor
  Party music plays there (LobbyMusicClient, "Party" zone) and a Dance button shows
  up on the dance floor (PartyStageClient).

  Run once from the command bar:
      require(game.ServerStorage.MapTools.PartyStage).run()
  Undo everything (also puts the east building back where it was):
      require(game.ServerStorage.MapTools.PartyStage).undo()
]]

local CollectionService = game:GetService("CollectionService")

local M = {}

-- where everything goes (studs)
local STAGE_X0, STAGE_X1 = -156, -84    -- stage left / right edge
local STAGE_BACK, STAGE_FRONT = -44, -28 -- the back is near the west building, the stage faces south
local STAGE_H = 3                       -- stage floor height
local FLOOR_X0, FLOOR_X1 = -152, -88    -- dance floor (16 x 9 tiles)
local FLOOR_Z0, FLOOR_Z1 = -24, 12
local TILE = 4
local TRUSS_TOP = 17
local POLE_Z = 14                       -- banderitas poles at the south end of the dance floor
local POLE_TOP = 11
local TARP_W = 34                       -- the tarp in the middle of the backdrop
local TABLE_XS = { -148, -134, -106, -92 } -- party tables south of the dance floor (aisle in the middle)
local TABLE_ZS = { 25, 38, 51 }
local LIGHT_COUNT = 16

-- the east classroom building is moved this far east (next to the fence at x 166)
local EAST_BUILDING_SHIFT = Vector3.new(34, 0, 0)

local PLUM = Color3.fromRGB(104, 70, 100)
local PLUM_DARK = Color3.fromRGB(78, 52, 76)
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 246, 236)
local BLACK = Color3.fromRGB(28, 28, 32)
local METAL = Color3.fromRGB(150, 155, 162)
local WOOD = Color3.fromRGB(122, 86, 60)
local MAROON = Color3.fromRGB(172, 36, 64)

local FLAG_COLORS = {
	Color3.fromRGB(230, 60, 70), Color3.fromRGB(255, 200, 40), Color3.fromRGB(60, 130, 230),
	Color3.fromRGB(70, 190, 100), Color3.fromRGB(240, 120, 200), Color3.fromRGB(255, 140, 40),
}

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape and shape ~= "Wedge" then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function solid(p) p.CanCollide = true; return p end

local function label(p, text, color, font, pos, size, face, stroke)
	local gui = p:FindFirstChild("Gui_" .. face.Name)
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Gui_" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 1
		gui.Parent = p
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Text = text
	l.TextScaled = true
	l.Font = font
	l.TextColor3 = color
	if stroke then
		l.TextStrokeColor3 = stroke
		l.TextStrokeTransparency = 0.2
	end
	l.Parent = gui
	return l
end

-- a thin rod from a to b
local function rod(parent, name, a, b, thick, color, material)
	local len = (b - a).Magnitude
	return part(parent, name, Vector3.new(thick, thick, len), CFrame.lookAt((a + b) / 2, b), color, material)
end

------------------------------------------------------------------ the stage
local function buildStage(m)
	local cx = (STAGE_X0 + STAGE_X1) / 2
	local w = STAGE_X1 - STAGE_X0
	local cz = (STAGE_BACK + STAGE_FRONT) / 2
	local d = STAGE_FRONT - STAGE_BACK

	-- platform: wooden top on a plum skirt
	solid(part(m, "StageBase", Vector3.new(w, STAGE_H - 0.4, d), CFrame.new(cx, (STAGE_H - 0.4) / 2, cz), PLUM_DARK))
	solid(part(m, "StageFloor", Vector3.new(w, 0.4, d), CFrame.new(cx, STAGE_H - 0.2, cz), WOOD, Enum.Material.WoodPlanks))
	part(m, "StageEdge", Vector3.new(w + 0.1, 0.25, 0.3), CFrame.new(cx, STAGE_H - 0.5, STAGE_FRONT + 0.05), GOLD, Enum.Material.Metal)
	-- gold-trimmed skirt text, one panel on each side of the center stairs
	local skirtW = (w / 2) - 6 - 5
	local texts = { "BATCH REUNION", "PARTY NIGHT!" }
	for i, side in ipairs({ -1, 1 }) do
		local sx = cx + side * (6 + skirtW / 2)
		local skirt = part(m, "StageSkirt", Vector3.new(skirtW, 1.6, 0.1), CFrame.new(sx, 1.3, STAGE_FRONT + 0.06), PLUM)
		label(skirt, texts[i], GOLD, Enum.Font.GothamBlack, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), Enum.NormalId.Back)
	end

	-- steps up on both front corners, and wide stairs in the middle
	for _, s in ipairs({ { STAGE_X0 + 2.5, 4 }, { STAGE_X1 - 2.5, 4 }, { cx, 10 } }) do
		for k = 1, 2 do
			local h = k * STAGE_H / 3
			solid(part(m, "Step", Vector3.new(s[2], h, 1.4), CFrame.new(s[1], h / 2, STAGE_FRONT + 1.4 * (3 - k) - 0.7), WOOD, Enum.Material.WoodPlanks))
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		part(m, "StairTrim", Vector3.new(0.3, 0.3, 2.8), CFrame.new(cx + side * 5.05, 0.15, STAGE_FRONT + 1.4), GOLD, Enum.Material.Metal)
	end

	-- backdrop wall with the tarp in the middle
	local bh = TRUSS_TOP - STAGE_H
	solid(part(m, "Backdrop", Vector3.new(w, bh, 0.6), CFrame.new(cx, STAGE_H + bh / 2, STAGE_BACK + 0.3), PLUM_DARK))
	part(m, "TarpFrame", Vector3.new(TARP_W + 0.6, 9.6, 0.1), CFrame.new(cx, STAGE_H + 7.6, STAGE_BACK + 0.65), GOLD, Enum.Material.Metal)
	local tarp = part(m, "Tarp", Vector3.new(TARP_W, 9, 0.1), CFrame.new(cx, STAGE_H + 7.6, STAGE_BACK + 0.72), CREAM, Enum.Material.Fabric)
	-- Philippine-flag stripes on the tarp edges
	part(m, "TarpBlue", Vector3.new(TARP_W, 0.5, 0.05), CFrame.new(cx, STAGE_H + 11.7, STAGE_BACK + 0.8), Color3.fromRGB(0, 56, 168))
	part(m, "TarpRed", Vector3.new(TARP_W, 0.5, 0.05), CFrame.new(cx, STAGE_H + 3.5, STAGE_BACK + 0.8), Color3.fromRGB(206, 17, 38))
	label(tarp, "WELCOME HOME,", PLUM_DARK, Enum.Font.GothamBlack, UDim2.fromScale(0.1, 0.12), UDim2.fromScale(0.8, 0.24), Enum.NormalId.Back)
	label(tarp, "BATCHMATES!", MAROON, Enum.Font.GothamBlack, UDim2.fromScale(0.04, 0.36), UDim2.fromScale(0.92, 0.34), Enum.NormalId.Back, GOLD)
	label(tarp, "★  Hallway Legends Grand Reunion  ★", PLUM, Enum.Font.GothamBold, UDim2.fromScale(0.1, 0.74), UDim2.fromScale(0.8, 0.13), Enum.NormalId.Back)

	-- LED screens on both sides of the tarp (their colors pulse with the party lights)
	local screenText = { "SAYAW NA!", "PARTY TIME!" }
	for i, side in ipairs({ -1, 1 }) do
		local sx = cx + side * (TARP_W / 2 + 5)
		part(m, "ScreenBezel", Vector3.new(7.6, 6.6, 0.3), CFrame.new(sx, STAGE_H + 7.6, STAGE_BACK + 0.75), BLACK, Enum.Material.Metal)
		local screen = part(m, "LEDScreen", Vector3.new(7, 6, 0.1), CFrame.new(sx, STAGE_H + 7.6, STAGE_BACK + 0.95), BLACK)
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Gui_Back"
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Parent = screen
		local bg = Instance.new("Frame")
		bg.Name = "Bg"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BorderSizePixel = 0
		bg.BackgroundColor3 = Color3.fromRGB(60, 20, 70)
		bg.Parent = gui
		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(90, 90, 110))
		grad.Rotation = 90
		grad.Parent = bg
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.08, 0.2)
		t.Size = UDim2.fromScale(0.84, 0.6)
		t.Text = screenText[i]
		t.TextScaled = true
		t.TextWrapped = true
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeColor3 = Color3.fromRGB(40, 10, 50)
		t.TextStrokeTransparency = 0.3
		t.Parent = bg
		CollectionService:AddTag(screen, "PartyScreen")
	end

	-- balloons on the backdrop corners
	local bcol = { MAROON, GOLD, CREAM, Color3.fromRGB(150, 110, 200) }
	for side = -1, 1, 2 do
		for k = 1, 5 do
			local bx = cx + side * (w / 2 - 1.2) + side * ((k % 2) * 0.8 - 0.4)
			local by = STAGE_H + 2.2 + k * 1.45
			local b = part(m, "Balloon", Vector3.new(1.5, 1.5, 1.5), CFrame.new(bx, by, STAGE_BACK + 1.4), bcol[(k % #bcol) + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			b.Reflectance = 0.1
		end
	end

	-- DJ table with a laptop and mixer
	part(m, "DJTable", Vector3.new(7, 0.4, 2.6), CFrame.new(cx, STAGE_H + 3.0, STAGE_BACK + 4), BLACK)
	solid(part(m, "DJFront", Vector3.new(7, 2.8, 0.2), CFrame.new(cx, STAGE_H + 1.4, STAGE_BACK + 5.2), PLUM))
	local djSign = part(m, "DJSign", Vector3.new(5, 1.2, 0.05), CFrame.new(cx, STAGE_H + 1.6, STAGE_BACK + 5.33), PLUM)
	label(djSign, "DJ BATCHMATE", GOLD, Enum.Font.GothamBlack, UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), Enum.NormalId.Back)
	for _, lx in ipairs({ -2.6, 2.6 }) do
		part(m, "DJLeg", Vector3.new(0.3, 2.8, 0.3), CFrame.new(cx + lx, STAGE_H + 1.4, STAGE_BACK + 3), BLACK)
	end
	part(m, "Mixer", Vector3.new(2.2, 0.25, 1.4), CFrame.new(cx, STAGE_H + 3.33, STAGE_BACK + 4), Color3.fromRGB(50, 50, 58))
	for k = -1, 1 do
		part(m, "Knob", Vector3.new(0.2, 0.25, 0.25), CFrame.new(cx + k * 0.6, STAGE_H + 3.5, STAGE_BACK + 4.3) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for _, dx in ipairs({ -2.3, 2.3 }) do
		part(m, "Turntable", Vector3.new(0.12, 1.3, 1.3), CFrame.new(cx + dx, STAGE_H + 3.27, STAGE_BACK + 4) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	part(m, "LaptopBase", Vector3.new(1.6, 0.08, 1.1), CFrame.new(cx - 0.2, STAGE_H + 3.24, STAGE_BACK + 3.3), METAL, Enum.Material.Metal)
	local screen = part(m, "LaptopScreen", Vector3.new(1.6, 1.0, 0.06), CFrame.new(cx - 0.2, STAGE_H + 3.72, STAGE_BACK + 2.78) * CFrame.Angles(math.rad(-12), 0, 0), METAL, Enum.Material.Metal)
	part(m, "LaptopGlow", Vector3.new(1.45, 0.85, 0.02), screen.CFrame * CFrame.new(0, 0, 0.04), Color3.fromRGB(120, 200, 255), Enum.Material.Neon)

	-- speakers: a tall stack on each front corner of the stage, and a smaller one next to the stairs
	local function speakerStack(sx, sizes)
		local base = STAGE_H
		for k, h in ipairs(sizes) do
			local cy = base + h / 2
			solid(part(m, "Speaker", Vector3.new(3.2, h, 2.4), CFrame.new(sx, cy, STAGE_FRONT - 3.2), BLACK))
			local face = CFrame.new(sx, cy, STAGE_FRONT - 1.99)
			local cone = (k == 1) and 2.2 or 1.4
			part(m, "SpeakerCone", Vector3.new(0.1, cone, cone), face * CFrame.new(0, -h * 0.12, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(60, 60, 68), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			part(m, "SpeakerTweeter", Vector3.new(0.12, 0.6, 0.6), face * CFrame.new(0, h * 0.32, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 90, 98), Enum.Material.Metal, Enum.PartType.Cylinder)
			base += h
		end
	end
	speakerStack(STAGE_X0 + 2.2, { 3.6, 2.6, 2.2 })
	speakerStack(STAGE_X1 - 2.2, { 3.6, 2.6, 2.2 })
	speakerStack(cx - 12, { 3.0 })
	speakerStack(cx + 12, { 3.0 })
	speakerStack(cx - 26, { 3.4, 2.4 })
	speakerStack(cx + 26, { 3.4, 2.4 })
end

------------------------------------------------------------------ lighting truss
local function buildTruss(m)
	local front = STAGE_FRONT - 0.6
	local back = STAGE_BACK + 1.2
	local xs = { STAGE_X0 + 0.5, STAGE_X1 - 0.5 }
	for _, x in ipairs(xs) do
		for _, z in ipairs({ front, back }) do
			solid(part(m, "TrussPost", Vector3.new(0.8, TRUSS_TOP - STAGE_H, 0.8), CFrame.new(x, STAGE_H + (TRUSS_TOP - STAGE_H) / 2, z), METAL, Enum.Material.DiamondPlate))
		end
		part(m, "TrussSide", Vector3.new(0.8, 0.8, front - back), CFrame.new(x, TRUSS_TOP, (front + back) / 2), METAL, Enum.Material.DiamondPlate)
	end
	local span = xs[2] - xs[1]
	local cx = (xs[1] + xs[2]) / 2
	part(m, "TrussFront", Vector3.new(span + 0.8, 0.8, 0.8), CFrame.new(cx, TRUSS_TOP, front), METAL, Enum.Material.DiamondPlate)
	part(m, "TrussFrontLow", Vector3.new(span + 0.8, 0.3, 0.3), CFrame.new(cx, TRUSS_TOP - 0.9, front), METAL, Enum.Material.DiamondPlate)
	part(m, "TrussMid", Vector3.new(span + 0.8, 0.5, 0.5), CFrame.new(cx, TRUSS_TOP, (front + back) / 2), METAL, Enum.Material.DiamondPlate)
	part(m, "TrussBack", Vector3.new(span + 0.8, 0.5, 0.5), CFrame.new(cx, TRUSS_TOP, back), METAL, Enum.Material.DiamondPlate)

	-- party lights hanging from the front truss, aimed down at the stage and the dance floor
	local lights = Instance.new("Folder")
	lights.Name = "PartyLights"
	lights.Parent = m
	local n = LIGHT_COUNT
	for i = 1, n do
		local x = xs[1] + span * (i - 0.5) / n
		local aim = (i % 2 == 0) and Vector3.new(x, 0, FLOOR_Z0 + 8) or Vector3.new(x, STAGE_H, STAGE_FRONT - 4)
		local cf = CFrame.lookAt(Vector3.new(x, TRUSS_TOP - 1.1, front), aim)
		part(lights, "Clamp", Vector3.new(0.3, 0.7, 0.3), CFrame.new(x, TRUSS_TOP - 0.6, front), BLACK)
		local can = part(lights, "ParCan", Vector3.new(1.0, 1.0, 1.4), cf, BLACK)
		local lens = part(lights, "Lens", Vector3.new(0.1, 0.85, 0.85), cf * CFrame.new(0, 0, -0.71) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 80, 160), Enum.Material.Neon, Enum.PartType.Cylinder)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 45
		spot.Range = 30
		spot.Brightness = 3
		spot.Color = lens.Color
		spot.Parent = can
		CollectionService:AddTag(lens, "PartyLightLens")
		can:SetAttribute("Index", i)
		lens:SetAttribute("Index", i)
		CollectionService:AddTag(can, "PartyLight")
	end

	-- a banner hanging from the middle of the front truss
	for _, side in ipairs({ -1, 1 }) do
		rod(m, "BannerWire", Vector3.new(cx + side * 7, TRUSS_TOP - 0.4, front), Vector3.new(cx + side * 7, TRUSS_TOP - 1.6, front), 0.08, METAL, Enum.Material.Metal)
	end
	local banner = part(m, "TrussBanner", Vector3.new(16, 2.2, 0.15), CFrame.new(cx, TRUSS_TOP - 2.7, front), PLUM_DARK, Enum.Material.Fabric)
	part(m, "TrussBannerTrim", Vector3.new(16.4, 0.2, 0.2), CFrame.new(cx, TRUSS_TOP - 1.55, front), GOLD, Enum.Material.Metal)
	label(banner, "★ BATCH REUNION PARTY ★", GOLD, Enum.Font.GothamBlack, UDim2.fromScale(0.04, 0.12), UDim2.fromScale(0.92, 0.76), Enum.NormalId.Back)
	label(banner, "★ BATCH REUNION PARTY ★", GOLD, Enum.Font.GothamBlack, UDim2.fromScale(0.04, 0.12), UDim2.fromScale(0.92, 0.76), Enum.NormalId.Front)

	-- four mirror balls over the front of the stage
	for _, bx in ipairs({ cx - 24, cx - 10.5, cx + 10.5, cx + 24 }) do
		local by = TRUSS_TOP - 3.2
		rod(m, "BallChain", Vector3.new(bx, TRUSS_TOP - 0.4, front), Vector3.new(bx, by + 1, front), 0.1, METAL, Enum.Material.Metal)
		local ball = part(m, "MirrorBall", Vector3.new(2, 2, 2), CFrame.new(bx, by, front), Color3.fromRGB(220, 225, 235), Enum.Material.Foil, Enum.PartType.Ball)
		ball.Reflectance = 0.6
		CollectionService:AddTag(ball, "PartyMirrorBall")
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 240, 255)
		pl.Range = 14
		pl.Brightness = 1.2
		pl.Parent = ball
	end
end

------------------------------------------------------------------ dance floor
local function buildFloor(m)
	local floor = Instance.new("Model")
	floor.Name = "DanceFloor"
	floor.Parent = m
	local w = FLOOR_X1 - FLOOR_X0
	local d = FLOOR_Z1 - FLOOR_Z0
	-- dark frame around the tiles
	solid(part(floor, "FloorFrame", Vector3.new(w + 1, 0.3, d + 1), CFrame.new((FLOOR_X0 + FLOOR_X1) / 2, 0.15, (FLOOR_Z0 + FLOOR_Z1) / 2), BLACK))
	local cols = math.floor(w / TILE)
	local rows = math.floor(d / TILE)
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local x = FLOOR_X0 + TILE * (c + 0.5)
			local z = FLOOR_Z0 + TILE * (r + 0.5)
			local t = solid(part(floor, "Tile", Vector3.new(TILE - 0.25, 0.32, TILE - 0.25), CFrame.new(x, 0.17, z), FLAG_COLORS[((c + r) % #FLAG_COLORS) + 1], Enum.Material.Neon))
			t.Transparency = 0.15
			t:SetAttribute("Col", c)
			t:SetAttribute("Row", r)
			CollectionService:AddTag(t, "DanceTile")
		end
	end
	floor:SetAttribute("Cols", cols)
	floor:SetAttribute("Rows", rows)
	floor:SetAttribute("Min", Vector3.new(FLOOR_X0 - 0.5, -2, FLOOR_Z0 - 0.5))
	floor:SetAttribute("Max", Vector3.new(FLOOR_X1 + 0.5, 12, FLOOR_Z1 + 0.5))
end

------------------------------------------------------------------ banderitas
local function sagPoint(a, b, t, sag)
	local p = a:Lerp(b, t)
	return p - Vector3.new(0, sag * 4 * t * (1 - t), 0)
end

local function flagString(m, a, b, sag, startColor)
	local len = (b - a).Magnitude
	local n = math.max(2, math.floor(len / 1.3))
	local prev = a
	for k = 1, n do
		local p = sagPoint(a, b, k / n, sag)
		rod(m, "String", prev, p, 0.08, Color3.fromRGB(240, 240, 240))
		prev = p
	end
	for k = 1, n - 1 do
		local t = k / n
		local p = sagPoint(a, b, t, sag)
		local dir = (b - a) * Vector3.new(1, 0, 1)
		local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.rad(90), 0)
		local flag = part(m, "Flag", Vector3.new(0.9, 1.1, 0.04), cf * CFrame.new(0, -0.6, 0), FLAG_COLORS[((k + startColor) % #FLAG_COLORS) + 1], Enum.Material.Fabric)
		flag.CastShadow = false
	end
end

local function buildBanderitas(m)
	local f = Instance.new("Model")
	f.Name = "Banderitas"
	f.Parent = m
	local poles = {}
	for _, x in ipairs({ FLOOR_X0 - 1, (FLOOR_X0 + FLOOR_X1) / 2, FLOOR_X1 + 1 }) do
		solid(part(f, "Pole", Vector3.new(0.5, POLE_TOP, 0.5), CFrame.new(x, POLE_TOP / 2, POLE_Z), Color3.fromRGB(200, 200, 205), Enum.Material.Metal))
		part(f, "PoleBase", Vector3.new(1.4, 0.4, 1.4), CFrame.new(x, 0.2, POLE_Z), Color3.fromRGB(120, 120, 128), Enum.Material.Concrete)
		part(f, "PoleCap", Vector3.new(0.8, 0.8, 0.8), CFrame.new(x, POLE_TOP + 0.2, POLE_Z), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
		table.insert(poles, Vector3.new(x, POLE_TOP, POLE_Z))
	end
	local front = STAGE_FRONT - 0.6
	local cx = (STAGE_X0 + STAGE_X1) / 2
	local y = TRUSS_TOP - 0.5
	local tL = Vector3.new(STAGE_X0 + 0.5, y, front)
	local tR = Vector3.new(STAGE_X1 - 0.5, y, front)
	local tML = Vector3.new(cx - 10.5, y, front)
	local tMR = Vector3.new(cx + 10.5, y, front)
	flagString(f, poles[1], tL, 1.6, 0)
	flagString(f, poles[3], tR, 1.6, 2)
	flagString(f, poles[1], tML, 2.2, 4)
	flagString(f, poles[3], tMR, 2.2, 1)
	flagString(f, poles[2], tML, 2.2, 5)
	flagString(f, poles[2], tMR, 2.2, 3)
	flagString(f, poles[1], poles[2], 1.2, 3)
	flagString(f, poles[2], poles[3], 1.2, 0)
end

------------------------------------------------------------------ party tables
local function buildTables(m)
	local f = Instance.new("Model")
	f.Name = "PartyTables"
	f.Parent = m
	local clothCols = { MAROON, PLUM, Color3.fromRGB(40, 90, 160) }
	local i = 0
	for _, z in ipairs(TABLE_ZS) do
		for _, x in ipairs(TABLE_XS) do
			i += 1
			local c = Vector3.new(x, 0, z)
			-- round table with a cloth
			part(f, "TableLeg", Vector3.new(2.6, 0.6, 0.6), CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90)), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
			part(f, "TableFoot", Vector3.new(0.2, 2, 2), CFrame.new(x, 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
			solid(part(f, "TableTop", Vector3.new(0.2, 5, 5), CFrame.new(x, 2.7, z) * CFrame.Angles(0, 0, math.rad(90)), CREAM, Enum.Material.Fabric, Enum.PartType.Cylinder))
			part(f, "TableCloth", Vector3.new(1.1, 5.3, 5.3), CFrame.new(x, 2.2, z) * CFrame.Angles(0, 0, math.rad(90)), clothCols[(i % #clothCols) + 1], Enum.Material.Fabric, Enum.PartType.Cylinder)
			-- balloon centerpiece
			rod(f, "BalloonStick", Vector3.new(x, 2.8, z), Vector3.new(x, 5.2, z), 0.08, CREAM)
			for k, off in ipairs({ Vector3.new(-0.5, 5.6, 0), Vector3.new(0.5, 5.8, 0.2), Vector3.new(0, 6.3, -0.3) }) do
				local b = part(f, "Balloon", Vector3.new(1, 1.15, 1), CFrame.new(c + off), FLAG_COLORS[((i + k) % #FLAG_COLORS) + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				b.Reflectance = 0.1
			end
			-- 4 chairs around it
			for a = 0, 3 do
				local ang = math.rad(45 + a * 90)
				local pos = c + Vector3.new(math.cos(ang) * 3.6, 1.6, math.sin(ang) * 3.6)
				local cf = CFrame.lookAt(pos, Vector3.new(x, 1.6, z))
				local seat = Instance.new("Seat")
				seat.Name = "PartySeat"
				seat.Anchored = true
				seat.Size = Vector3.new(2, 0.4, 2)
				seat.CFrame = cf
				seat.Color = GOLD
				seat.Material = Enum.Material.SmoothPlastic
				seat.TopSurface = Enum.SurfaceType.Smooth
				seat.BottomSurface = Enum.SurfaceType.Smooth
				seat.Parent = f
				part(f, "ChairBack", Vector3.new(2, 2.2, 0.25), cf * CFrame.new(0, 1.2, 0.9), GOLD)
				for _, lx in ipairs({ -0.8, 0.8 }) do
					for _, lz in ipairs({ -0.8, 0.8 }) do
						part(f, "ChairLeg", Vector3.new(0.15, 1.4, 0.15), cf * CFrame.new(lx, -0.85, lz), METAL, Enum.Material.Metal)
					end
				end
			end
		end
	end
end

------------------------------------------------------------------ trees on the lawn
-- the trees that stood where the stage, dance floor and tables go are moved
-- to the south part of the lawn (undo() puts them back)
local PALMS = {
	{ Near = Vector3.new(-85, 0, -20), To = Vector3.new(-80, 0, 72) },   -- coconut palm
	{ Near = Vector3.new(-150, 0, 0), To = Vector3.new(-158, 0, 84) },   -- coconut palm
	{ Near = Vector3.new(-115, 0, 20), To = Vector3.new(-108, 0, 70) },  -- mango tree (clear of the west lawn building)
	{ Near = Vector3.new(-85, 0, 30), To = Vector3.new(-82, 0, 112) },   -- coconut palm
}

local function movePalms()
	local trees = workspace.School:FindFirstChild("Gardens") and workspace.School.Gardens:FindFirstChild("CampusTrees")
	if not trees then return end
	for _, t in ipairs(trees:GetChildren()) do
		if t:IsA("Model") and t:GetAttribute("PS_OldPivot") == nil then
			local p = t:GetPivot().Position
			for _, palm in ipairs(PALMS) do
				if (Vector3.new(p.X, 0, p.Z) - palm.Near).Magnitude < 4 then
					t:SetAttribute("PS_OldPivot", t:GetPivot())
					t:PivotTo(t:GetPivot() + Vector3.new(palm.To.X - p.X, 0, palm.To.Z - p.Z))
					break
				end
			end
		end
	end
end

------------------------------------------------------------------ the east building
local function eastBuilding()
	local campus = workspace.School:FindFirstChild("Campus")
	return campus and campus:FindFirstChild("EastBuilding")
end

local function moveEastBuilding()
	local b = eastBuilding()
	if b and b:GetAttribute("PS_OldPivot") == nil then
		b:SetAttribute("PS_OldPivot", b:GetPivot())
		b:PivotTo(b:GetPivot() + EAST_BUILDING_SHIFT)
	end
end

------------------------------------------------------------------
function M.run()
	M.undo()
	local school = workspace.School
	local m = Instance.new("Model")
	m.Name = "PartyStage"
	buildStage(m)
	buildTruss(m)
	buildFloor(m)
	buildBanderitas(m)
	buildTables(m)
	movePalms()
	moveEastBuilding()
	m.Parent = school
	return "Party stage built"
end

function M.undo()
	local old = workspace.School:FindFirstChild("PartyStage")
	if old then old:Destroy() end
	local trees = workspace.School:FindFirstChild("Gardens") and workspace.School.Gardens:FindFirstChild("CampusTrees")
	if trees then
		for _, t in ipairs(trees:GetChildren()) do
			local cf = t:GetAttribute("PS_OldPivot")
			if cf then
				t:PivotTo(cf)
				t:SetAttribute("PS_OldPivot", nil)
			end
		end
	end
	local b = eastBuilding()
	if b and b:GetAttribute("PS_OldPivot") then
		b:PivotTo(b:GetAttribute("PS_OldPivot"))
		b:SetAttribute("PS_OldPivot", nil)
	end
	return "Party stage removed"
end

return M
