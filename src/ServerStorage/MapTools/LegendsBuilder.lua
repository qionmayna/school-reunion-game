--[[
  LegendsBuilder  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  One-time builder for the "Hallway Legends" features. Already run; you only
  need it again if you want to rebuild.

    Builder.buildLockerPlates()  numbers every hallway locker (attribute LockerNo)
                                 and adds a small name plate on its door.
    Builder.buildPhotobooth()    builds the "Then & Now" Photobooth in the lobby's
                                 front-right corner, plus its invisible zone marker.
    Builder.undo()               removes everything these two made and puts the
                                 moved potted plant back.
]]

local Builder = {}

local SCHOOL = workspace:WaitForChild("School")
local LOCKERS = SCHOOL:WaitForChild("Hallway"):WaitForChild("Lockers")
local LOBBY = SCHOOL:WaitForChild("Lobby")

local GOLD = Color3.fromRGB(222, 178, 70)
local MAROON = Color3.fromRGB(112, 24, 48)
local CREAM = Color3.fromRGB(245, 236, 215)
local CHALK = Color3.fromRGB(38, 70, 52)
local DARK = Color3.fromRGB(35, 30, 45)

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do p[k] = v end
	return p
end

local function label(parent, text, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	for k, v in pairs(props or {}) do t[k] = v end
	t.Parent = parent
	return t
end

local function surface(p, ppsd)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppsd or 60
	g.LightInfluence = 0.6
	g.Parent = p
	return g
end

-- the outward direction of a locker door (from the body toward the vent)
function Builder.lockerFront(locker)
	local body, vent = locker:FindFirstChild("LockerBody"), locker:FindFirstChild("Vent")
	local d = vent.Position - body.Position
	return Vector3.new(d.X > 0 and 1 or -1, 0, 0), body
end

------------------------------------------------------------------------
-- Locker numbers and name plates
------------------------------------------------------------------------
function Builder.buildLockerPlates()
	local list = LOCKERS:GetChildren()
	-- left wall first, then right wall; each from the lobby end toward the exit
	table.sort(list, function(a, b)
		local pa, pb = a:GetPivot().Position, b:GetPivot().Position
		if (pa.X < 0) ~= (pb.X < 0) then return pa.X < 0 end
		return pa.Z > pb.Z
	end)
	for i, locker in ipairs(list) do
		locker:SetAttribute("LockerNo", i)
		local old = locker:FindFirstChild("LegendPlate")
		if old then old:Destroy() end
		local normal, body = Builder.lockerFront(locker)
		local faceX = body.Position.X + normal.X * (body.Size.X / 2)
		local pos = Vector3.new(faceX + normal.X * 0.045, body.Position.Y + 1.35, body.Position.Z - 0.1)
		local plate = part({
			Name = "LegendPlate", Size = Vector3.new(1.7, 0.5, 0.06), Color = DARK, CanCollide = false,
			CanQuery = false, CanTouch = false, Material = Enum.Material.Metal,
			CFrame = CFrame.lookAt(pos, pos + normal),
		})
		local g = surface(plate, 100)
		g.Name = "PlateGui"
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = DARK
		frame.Parent = g
		local stroke = Instance.new("UIStroke")
		stroke.Color = GOLD
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame
		label(frame, "No. " .. i, { Name = "NameLabel", Size = UDim2.fromScale(0.92, 0.62), Position = UDim2.fromScale(0.04, 0.04), TextColor3 = GOLD })
		label(frame, "free locker", { Name = "TitleLabel", Size = UDim2.fromScale(0.92, 0.3), Position = UDim2.fromScale(0.04, 0.66),
			Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 195, 210) })
		plate.Parent = locker
	end
	return #list
end

------------------------------------------------------------------------
-- The "Then & Now" Photobooth (lobby, front-right corner)
------------------------------------------------------------------------
local FLOOR_Y = 2.05
local X0, X1 = 15.5, 28.5        -- stage left/right
local Z0, Z1 = 67.6, 77.5        -- stage back/front
local MID = (X0 + X1) / 2

local function stand(model, x, z, h, name)
	part({ Name = name .. "Pole", Size = Vector3.new(0.25, h, 0.25), Color = DARK, Material = Enum.Material.Metal,
		CFrame = CFrame.new(x, FLOOR_Y + 0.2 + h / 2, z), Parent = model })
	for a = 0, 2 do
		local ang = math.rad(a * 120)
		local leg = part({ Name = name .. "Leg", Size = Vector3.new(0.15, 0.15, 1.6), Color = DARK, Material = Enum.Material.Metal, CanCollide = false })
		leg.CFrame = CFrame.new(x, FLOOR_Y + 0.35, z) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -0.7) * CFrame.Angles(math.rad(-12), 0, 0)
		leg.Parent = model
	end
end

function Builder.buildPhotobooth()
	local old = LOBBY:FindFirstChild("Photobooth")
	if old then old:Destroy() end
	local booth = Instance.new("Model")
	booth.Name = "Photobooth"

	-- move the potted plant that stood in this corner
	for _, p in ipairs(LOBBY.Interior:GetChildren()) do
		if p.Name == "PottedPlant" then
			local pos = p:GetPivot().Position
			if math.abs(pos.X - 21.9) < 1 and math.abs(pos.Z - 68.5) < 1 then
				p:SetAttribute("OrigPivot", p:GetPivot())
				p:PivotTo(p:GetPivot() + Vector3.new(13.4 - pos.X, 0, 0.5))
			end
		end
	end

	-- low stage with a gold edge
	part({ Name = "Stage", Size = Vector3.new(X1 - X0, 0.2, Z1 - Z0), Color = Color3.fromRGB(70, 40, 60),
		Material = Enum.Material.Carpet, CFrame = CFrame.new(MID, FLOOR_Y + 0.1, (Z0 + Z1) / 2), Parent = booth })
	part({ Name = "StageEdge", Size = Vector3.new(X1 - X0, 0.22, 0.25), Color = GOLD, Material = Enum.Material.Metal,
		CFrame = CFrame.new(MID, FLOOR_Y + 0.11, Z1 + 0.13), Parent = booth })
	for _, x in ipairs({ X0 - 0.13, X1 + 0.13 }) do
		part({ Name = "StageEdge", Size = Vector3.new(0.25, 0.22, Z1 - Z0 + 0.5), Color = GOLD, Material = Enum.Material.Metal,
			CFrame = CFrame.new(x, FLOOR_Y + 0.11, (Z0 + Z1) / 2 + 0.12), Parent = booth })
	end
	-- "stand here" line
	part({ Name = "StandLine", Size = Vector3.new(X1 - X0 - 2, 0.03, 0.2), Color = Color3.fromRGB(90, 220, 230), Material = Enum.Material.Neon,
		CFrame = CFrame.new(MID, FLOOR_Y + 0.215, 73.2), CanCollide = false, Parent = booth })

	-- backdrop: THEN (chalkboard, left) and NOW (reunion maroon, right)
	local BZ = Z0 + 0.4
	local H = 9.5
	part({ Name = "BackdropFrame", Size = Vector3.new(X1 - X0 + 0.6, H + 0.6, 0.5), Color = Color3.fromRGB(120, 78, 40),
		Material = Enum.Material.Wood, CFrame = CFrame.new(MID, FLOOR_Y + 0.2 + (H + 0.6) / 2, BZ - 0.1), Parent = booth })
	local function panel(name, x0, x1, color, mat, title, sub, textColor)
		local pz = BZ + 0.2
		local p = part({ Name = name, Size = Vector3.new(x1 - x0, H - 0.4, 0.1), Color = color, Material = mat,
			CFrame = CFrame.lookAt(Vector3.new((x0 + x1) / 2, FLOOR_Y + 0.5 + (H - 0.4) / 2, pz), Vector3.new((x0 + x1) / 2, FLOOR_Y + 0.5 + (H - 0.4) / 2, pz + 1)),
			Parent = booth })
		local g = surface(p, 40)
		label(g, title, { Size = UDim2.fromScale(0.9, 0.16), Position = UDim2.fromScale(0.05, 0.05), TextColor3 = textColor, Font = Enum.Font.Fondamento })
		label(g, sub, { Size = UDim2.fromScale(0.8, 0.07), Position = UDim2.fromScale(0.1, 0.22), TextColor3 = textColor, Font = Enum.Font.Gotham })
		return p, g
	end
	local thenP, thenG = panel("ThenPanel", X0 + 0.1, MID - 0.1, CHALK, Enum.Material.Slate, "THEN", "class days", Color3.fromRGB(240, 240, 230))
	label(thenG, "A + B = BFF", { Size = UDim2.fromScale(0.5, 0.07), Position = UDim2.fromScale(0.08, 0.36), TextColor3 = Color3.fromRGB(230, 230, 220), Font = Enum.Font.PermanentMarker, Rotation = -6 })
	label(thenG, "Batch Reunion Homework: have fun!", { Size = UDim2.fromScale(0.6, 0.05), Position = UDim2.fromScale(0.34, 0.48), TextColor3 = Color3.fromRGB(230, 230, 220), Font = Enum.Font.PermanentMarker, Rotation = 4 })
	local nowP, nowG = panel("NowPanel", MID + 0.1, X1 - 0.1, MAROON, Enum.Material.Fabric, "NOW", "welcome back, alumni!", GOLD)
	label(nowG, "★  REUNION  ★", { Size = UDim2.fromScale(0.7, 0.07), Position = UDim2.fromScale(0.15, 0.36), TextColor3 = CREAM, Font = Enum.Font.GothamBold })
	-- chalk tray and a few balloons
	part({ Name = "ChalkTray", Size = Vector3.new(MID - X0 - 0.4, 0.15, 0.4), Color = Color3.fromRGB(120, 78, 40), Material = Enum.Material.Wood,
		CFrame = CFrame.new((X0 + MID) / 2, FLOOR_Y + 3.0, BZ + 0.4), Parent = booth })
	local balloonColors = { GOLD, Color3.fromRGB(240, 240, 245), Color3.fromRGB(170, 40, 70), GOLD, Color3.fromRGB(240, 240, 245) }
	for i, c in ipairs(balloonColors) do
		local bx = X1 - 0.7 - (i - 1) * 0.55
		local by = FLOOR_Y + 4.2 + (i % 2) * 0.7
		local b = part({ Name = "Balloon", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), Color = c,
			Material = Enum.Material.Glass, Reflectance = 0.1, CanCollide = false, CFrame = CFrame.new(bx, by, BZ + 0.85), Parent = booth })
		part({ Name = "BalloonString", Size = Vector3.new(0.04, 2.6, 0.04), Color = Color3.fromRGB(240, 240, 240), CanCollide = false,
			CFrame = CFrame.new(bx, by - 1.85, BZ + 0.8), Parent = booth })
	end
	-- header sign
	local header = part({ Name = "BoothSign", Size = Vector3.new(X1 - X0 - 2, 1.4, 0.3), Color = MAROON,
		CFrame = CFrame.lookAt(Vector3.new(MID, FLOOR_Y + H + 1.4, BZ + 0.05), Vector3.new(MID, FLOOR_Y + H + 1.4, BZ + 1.05)), Parent = booth })
	local hg = surface(header, 50)
	label(hg, "THEN & NOW PHOTOBOOTH", { TextColor3 = GOLD, Size = UDim2.fromScale(0.94, 0.8), Position = UDim2.fromScale(0.03, 0.1) })

	-- camera on a tripod, facing the backdrop
	local CZ = 77.0
	stand(booth, MID, CZ, 3.9, "Tripod")
	local cam = part({ Name = "CameraBody", Size = Vector3.new(1.4, 0.9, 0.8), Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Metal,
		CFrame = CFrame.lookAt(Vector3.new(MID, FLOOR_Y + 4.55, CZ), Vector3.new(MID, FLOOR_Y + 4.55, CZ - 1)), Parent = booth })
	local lens = part({ Name = "Lens", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.55, 0.55), Color = Color3.fromRGB(15, 15, 18), Material = Enum.Material.Glass,
		CFrame = CFrame.new(MID, FLOOR_Y + 4.55, CZ - 0.65) * CFrame.Angles(0, math.rad(90), 0), Parent = booth })
	local flash = part({ Name = "Flash", Size = Vector3.new(0.7, 0.3, 0.2), Color = Color3.fromRGB(230, 230, 230), Material = Enum.Material.SmoothPlastic,
		CFrame = CFrame.new(MID, FLOOR_Y + 5.15, CZ - 0.2), Parent = booth })
	local flashLight = Instance.new("PointLight")
	flashLight.Name = "FlashLight"
	flashLight.Brightness = 0
	flashLight.Range = 18
	flashLight.Color = Color3.fromRGB(255, 250, 240)
	flashLight.Parent = flash
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PhotoPrompt"
	prompt.ActionText = "Take Photo"
	prompt.ObjectText = "Then & Now Photobooth"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = cam

	-- two softbox lights
	for _, x in ipairs({ X0 + 1.2, X1 - 1.2 }) do
		stand(booth, x, 75.6, 5.2, "Softbox")
		local box = part({ Name = "Softbox", Size = Vector3.new(1.8, 1.8, 0.6), Color = Color3.fromRGB(250, 248, 240), Material = Enum.Material.Neon,
			CanCollide = false, Transparency = 0.15 })
		box.CFrame = CFrame.lookAt(Vector3.new(x, FLOOR_Y + 6.1, 75.6), Vector3.new(MID, FLOOR_Y + 3.5, 70.5))
		box.Parent = booth
		local pl = Instance.new("PointLight")
		pl.Brightness = 0.6
		pl.Range = 12
		pl.Color = Color3.fromRGB(255, 240, 220)
		pl.Parent = box
	end

	-- small "how to" sign beside the camera
	local howPos = Vector3.new(X0 - 0.2, FLOOR_Y + 3.2, 78.6)
	local how = part({ Name = "HowToSign", Size = Vector3.new(2.6, 1.8, 0.12), Color = CREAM,
		CFrame = CFrame.lookAt(howPos, howPos + Vector3.new(-0.6, 0, 1).Unit) })
	how.Parent = booth
	stand(booth, X0 - 0.2, 78.75, 2.3, "SignStand")
	local hw = surface(how, 60)
	label(hw, "Step on the stage, pick your THEN uniform, NOW outfit and pose, then smile!", {
		TextColor3 = MAROON, Font = Enum.Font.GothamMedium, Size = UDim2.fromScale(0.9, 0.84), Position = UDim2.fromScale(0.05, 0.08) })

	booth.Parent = LOBBY

	-- invisible zone that tells the game who is "in the photo"
	local markers = workspace:WaitForChild("GameplayMarkers")
	local mf = markers:FindFirstChild("Photobooth") or Instance.new("Folder")
	mf.Name = "Photobooth"
	mf.Parent = markers
	local oldZone = mf:FindFirstChild("PhotoboothZone")
	if oldZone then oldZone:Destroy() end
	part({ Name = "PhotoboothZone", Size = Vector3.new(X1 - X0, 10, 76.4 - Z0), Transparency = 1, CanCollide = false,
		CanQuery = false, CanTouch = false, CFrame = CFrame.new(MID, FLOOR_Y + 5, (Z0 + 76.4) / 2), Parent = mf })
	return booth
end

function Builder.undo()
	for _, l in ipairs(LOCKERS:GetChildren()) do
		local p = l:FindFirstChild("LegendPlate")
		if p then p:Destroy() end
		l:SetAttribute("LockerNo", nil)
	end
	local booth = LOBBY:FindFirstChild("Photobooth")
	if booth then booth:Destroy() end
	local mf = workspace:FindFirstChild("GameplayMarkers") and workspace.GameplayMarkers:FindFirstChild("Photobooth")
	if mf then mf:Destroy() end
	for _, p in ipairs(LOBBY.Interior:GetChildren()) do
		local orig = p:GetAttribute("OrigPivot")
		if orig then p:PivotTo(orig) p:SetAttribute("OrigPivot", nil) end
	end
end

return Builder
