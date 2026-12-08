--[[
  PartyStage  (ModuleScript in ServerStorage.MapTools)
  The batchmates' party corner on the grass lot between the covered court and
  the east classroom building:
   - a stage with a "WELCOME HOME, BATCHMATES!" tarp, a DJ table and speakers
   - a lighting truss with colored party lights and a mirror ball
   - a light-up dance floor (the colors are animated by StarterPlayerScripts.PartyStageClient)
   - banderitas (party flags) on strings over the dance floor
  Party music plays there (LobbyMusicClient, "Party" zone) and a Dance button shows
  up on the dance floor (PartyStageClient).

  Run once from the command bar:
      require(game.ServerStorage.MapTools.PartyStage).run()
  Undo everything:
      require(game.ServerStorage.MapTools.PartyStage).undo()
]]

local CollectionService = game:GetService("CollectionService")

local M = {}

-- where everything goes (studs)
local STAGE_X0, STAGE_X1 = 55, 79       -- stage left / right edge
local STAGE_BACK, STAGE_FRONT = -153, -141
local STAGE_H = 3                       -- stage floor height
local FLOOR_X0, FLOOR_X1 = 57, 77       -- dance floor
local FLOOR_Z0, FLOOR_Z1 = -137, -113
local TILE = 4
local TRUSS_TOP = 17
local POLE_Z = -111                     -- banderitas poles at the north end of the dance floor
local POLE_TOP = 11

local PLUM = Color3.fromRGB(104, 70, 100)
local PLUM_DARK = Color3.fromRGB(78, 52, 76)
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 246, 236)
local BLACK = Color3.fromRGB(28, 28, 32)
local METAL = Color3.fromRGB(150, 155, 162)
local WOOD = Color3.fromRGB(122, 86, 60)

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
	-- gold-trimmed skirt text
	local skirt = part(m, "StageSkirt", Vector3.new(w - 8, 1.6, 0.1), CFrame.new(cx, 1.3, STAGE_FRONT + 0.06), PLUM)
	label(skirt, "BATCH REUNION PARTY", GOLD, Enum.Font.GothamBlack, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), Enum.NormalId.Back)

	-- steps up on both front corners
	for _, sx in ipairs({ STAGE_X0 + 2.5, STAGE_X1 - 2.5 }) do
		for k = 1, 2 do
			local h = k * STAGE_H / 3
			solid(part(m, "Step", Vector3.new(4, h, 1.4), CFrame.new(sx, h / 2, STAGE_FRONT + 1.4 * (3 - k) - 0.7), WOOD, Enum.Material.WoodPlanks))
		end
	end

	-- backdrop wall with the tarp
	local bh = TRUSS_TOP - STAGE_H
	solid(part(m, "Backdrop", Vector3.new(w, bh, 0.6), CFrame.new(cx, STAGE_H + bh / 2, STAGE_BACK + 0.3), PLUM_DARK))
	part(m, "TarpFrame", Vector3.new(w - 1.2, 8.4, 0.1), CFrame.new(cx, STAGE_H + 7.4, STAGE_BACK + 0.65), GOLD, Enum.Material.Metal)
	local tarp = part(m, "Tarp", Vector3.new(w - 1.8, 7.8, 0.1), CFrame.new(cx, STAGE_H + 7.4, STAGE_BACK + 0.72), CREAM, Enum.Material.Fabric)
	-- Philippine-flag stripes on the tarp edges
	part(m, "TarpBlue", Vector3.new(w - 1.8, 0.45, 0.05), CFrame.new(cx, STAGE_H + 11.0, STAGE_BACK + 0.8), Color3.fromRGB(0, 56, 168))
	part(m, "TarpRed", Vector3.new(w - 1.8, 0.45, 0.05), CFrame.new(cx, STAGE_H + 3.8, STAGE_BACK + 0.8), Color3.fromRGB(206, 17, 38))
	label(tarp, "WELCOME HOME,", PLUM_DARK, Enum.Font.GothamBlack, UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.84, 0.25), Enum.NormalId.Back)
	label(tarp, "BATCHMATES!", Color3.fromRGB(172, 36, 64), Enum.Font.GothamBlack, UDim2.fromScale(0.04, 0.36), UDim2.fromScale(0.92, 0.34), Enum.NormalId.Back, GOLD)
	label(tarp, "★  Hallway Legends Grand Reunion  ★", PLUM, Enum.Font.GothamBold, UDim2.fromScale(0.12, 0.74), UDim2.fromScale(0.76, 0.13), Enum.NormalId.Back)
	-- balloons on the backdrop corners
	local bcol = { Color3.fromRGB(172, 36, 64), GOLD, CREAM, Color3.fromRGB(150, 110, 200) }
	for side = -1, 1, 2 do
		for k = 1, 5 do
			local bx = cx + side * (w / 2 - 1.4) + side * ((k % 2) * 0.9 - 0.4)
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
	local glow = part(m, "LaptopGlow", Vector3.new(1.45, 0.85, 0.02), screen.CFrame * CFrame.new(0, 0, 0.04), Color3.fromRGB(120, 200, 255), Enum.Material.Neon)
	glow.Name = "LaptopGlow"

	-- speakers: a stack on each front corner of the stage
	for _, sx in ipairs({ STAGE_X0 + 2.2, STAGE_X1 - 2.2 }) do
		local base = STAGE_H
		for k, h in ipairs({ 3.6, 2.6 }) do
			local cy = base + h / 2
			solid(part(m, "Speaker", Vector3.new(3.2, h, 2.4), CFrame.new(sx, cy, STAGE_FRONT - 3.2), BLACK))
			local face = CFrame.new(sx, cy, STAGE_FRONT - 1.99)
			local cone = (k == 1) and 2.2 or 1.4
			part(m, "SpeakerCone", Vector3.new(0.1, cone, cone), face * CFrame.new(0, -h * 0.12, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(60, 60, 68), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			part(m, "SpeakerTweeter", Vector3.new(0.12, 0.6, 0.6), face * CFrame.new(0, h * 0.32, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(90, 90, 98), Enum.Material.Metal, Enum.PartType.Cylinder)
			base += h
		end
	end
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
	part(m, "TrussMid", Vector3.new(span + 0.8, 0.5, 0.5), CFrame.new(cx, TRUSS_TOP, (front + back) / 2), METAL, Enum.Material.DiamondPlate)

	-- party lights hanging from the front truss, aimed down at the stage and the dance floor
	local lights = Instance.new("Folder")
	lights.Name = "PartyLights"
	lights.Parent = m
	local n = 6
	for i = 1, n do
		local x = xs[1] + span * (i - 0.5) / n
		local aim = (i % 2 == 0) and Vector3.new(x, 0, FLOOR_Z0 + 6) or Vector3.new(x, STAGE_H, STAGE_FRONT - 4)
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

	-- mirror ball over the front of the stage
	local bx = cx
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
	for _, x in ipairs({ FLOOR_X0 - 1, FLOOR_X1 + 1 }) do
		solid(part(f, "Pole", Vector3.new(0.5, POLE_TOP, 0.5), CFrame.new(x, POLE_TOP / 2, POLE_Z), Color3.fromRGB(200, 200, 205), Enum.Material.Metal))
		part(f, "PoleBase", Vector3.new(1.4, 0.4, 1.4), CFrame.new(x, 0.2, POLE_Z), Color3.fromRGB(120, 120, 128), Enum.Material.Concrete)
		part(f, "PoleCap", Vector3.new(0.8, 0.8, 0.8), CFrame.new(x, POLE_TOP + 0.2, POLE_Z), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
		table.insert(poles, Vector3.new(x, POLE_TOP, POLE_Z))
	end
	local front = STAGE_FRONT - 0.6
	local trussL = Vector3.new(STAGE_X0 + 0.5, TRUSS_TOP - 0.5, front)
	local trussR = Vector3.new(STAGE_X1 - 0.5, TRUSS_TOP - 0.5, front)
	local trussM = Vector3.new((STAGE_X0 + STAGE_X1) / 2, TRUSS_TOP - 0.5, front)
	flagString(f, poles[1], trussL, 1.6, 0)
	flagString(f, poles[2], trussR, 1.6, 2)
	flagString(f, poles[1], trussM, 2.2, 4)
	flagString(f, poles[2], trussM, 2.2, 1)
	flagString(f, poles[1], poles[2], 1.2, 3)
end

------------------------------------------------------------------ the palm behind the stage
-- moved back a little so its leaves don't poke through the tarp
local PALM_NEAR = Vector3.new(59, 0, -162)
local PALM_SHIFT = Vector3.new(0, 0, -6)

local function movePalm()
	local trees = workspace.School:FindFirstChild("Gardens") and workspace.School.Gardens:FindFirstChild("CampusTrees")
	if not trees then return end
	for _, t in ipairs(trees:GetChildren()) do
		if t:IsA("Model") and t:GetAttribute("PS_OldPivot") == nil then
			local p = t:GetPivot().Position
			if (Vector3.new(p.X, 0, p.Z) - PALM_NEAR).Magnitude < 4 then
				t:SetAttribute("PS_OldPivot", t:GetPivot())
				t:PivotTo(t:GetPivot() + PALM_SHIFT)
			end
		end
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
	movePalm()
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
	return "Party stage removed"
end

return M
