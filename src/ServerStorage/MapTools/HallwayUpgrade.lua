--[[
  HallwayUpgrade  (ModuleScript in ServerStorage.MapTools)
  Makes the Hallway of Legends look more realistic:
   - a real ceiling with ceiling-tile grid and light panels (the open skylight is put away)
   - calmer colors: cream walls, plum wainscot, dark wood trims and door frames
   - terrazzo-style floor and softer lane colors for the tag game
   - lockers get hinges, a top cap and a kick plate
   - details: clocks, bulletin boards, fire extinguishers, segregated trash bins,
     "Bawal Tumakbo" signs, class schedule, honor roll, welcome banner,
     exit signs, Philippine flag and ceiling fans (they spin on the client)

  Run once from the command bar:
      require(game.ServerStorage.MapTools.HallwayUpgrade).run()
  Undo everything:
      require(game.ServerStorage.MapTools.HallwayUpgrade).undo()
]]

local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local M = {}

local CREAM = Color3.fromRGB(236, 226, 204)
local PLUM = Color3.fromRGB(104, 70, 100)
local PLUM_DARK = Color3.fromRGB(78, 52, 76)
local WOOD_DARK = Color3.fromRGB(88, 60, 44)
local WOOD = Color3.fromRGB(122, 86, 60)
local CEILING = Color3.fromRGB(242, 238, 228)
local GRID = Color3.fromRGB(205, 202, 196)
local WARM_LIGHT = Color3.fromRGB(255, 238, 214)

local function hallway() return workspace.School.Hallway end

-- remember the old look so undo() can put it back
local function restyle(p, color, material)
	if p:GetAttribute("HU_Color") == nil then
		p:SetAttribute("HU_Color", p.Color)
		p:SetAttribute("HU_Material", p.Material.Name)
	end
	p.Color = color
	if material then p.Material = material end
end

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
	p:SetAttribute("HU_Added", true)
	p.Parent = parent
	return p
end

local function label(p, face, text, color, font, pos, size, align)
	local gui = p:FindFirstChild("Gui_" .. face.Name)
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Gui_" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 60
		gui.LightInfluence = 1
		gui.Parent = p
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos or UDim2.fromScale(0.05, 0.1)
	l.Size = size or UDim2.fromScale(0.9, 0.8)
	l.Text = text
	l.TextScaled = true
	l.Font = font or Enum.Font.GothamBold
	l.TextColor3 = color or Color3.new(0, 0, 0)
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = gui
	return l
end

-- a flat thing on a side wall. side = -1 (west wall, x=-10) or 1 (east wall, x=10)
-- The part's Front face looks into the hallway.
local function onWall(side, y, z, depth)
	local inward = -side
	local pos = Vector3.new(side * 9.5 + inward * depth / 2, y, z)
	return CFrame.lookAt(pos, pos + Vector3.new(inward, 0, 0))
end

------------------------------------------------------------------------
local function doCeiling(h, deco)
	local backup = ServerStorage:FindFirstChild("MapBackup") or Instance.new("Folder")
	backup.Name = "MapBackup"
	backup.Parent = ServerStorage
	local hb = backup:FindFirstChild("Hallway") or Instance.new("Folder")
	hb.Name = "Hallway"
	hb.Parent = backup
	for _, c in ipairs(h:GetChildren()) do
		if c.Name == "Skylight" or c.Name == "SkylightBeam" then c.Parent = hb end
	end

	part(deco, "RoofSlab", Vector3.new(20, 0.4, 120), CFrame.new(0, 15.0, 0), Color3.fromRGB(120, 116, 112), Enum.Material.Concrete)
	local ceiling = part(deco, "Ceiling", Vector3.new(19, 0.3, 119.4), CFrame.new(0, 14.6, 0), CEILING, Enum.Material.Plaster)
	ceiling.CastShadow = false
	-- ceiling-tile grid
	for z = -58, 58, 4 do
		part(deco, "CeilingGrid", Vector3.new(19, 0.06, 0.12), CFrame.new(0, 14.43, z), GRID, Enum.Material.Metal).CastShadow = false
	end
	for _, x in ipairs({ -6, -2, 2, 6 }) do
		part(deco, "CeilingGrid", Vector3.new(0.12, 0.06, 119), CFrame.new(x, 14.43, 0), GRID, Enum.Material.Metal).CastShadow = false
	end

	-- light panels: restyle the old lamps and add more
	for _, lamp in ipairs(h:GetChildren()) do
		if lamp.Name == "CeilingLamp" then
			restyle(lamp, WARM_LIGHT, Enum.Material.Neon)
			for _, l in ipairs(lamp:GetChildren()) do
				if l:IsA("Light") then
					if l:GetAttribute("HU_Bright") == nil then
						l:SetAttribute("HU_Bright", l.Brightness)
						l:SetAttribute("HU_Range", l.Range)
						l:SetAttribute("HU_LColor", l.Color)
					end
					l.Color = WARM_LIGHT
					l.Brightness = 0.6
					l.Range = 18
				end
			end
			local glow = Instance.new("SurfaceLight")
			glow.Name = "PanelGlow"
			glow.Face = Enum.NormalId.Bottom
			glow.Angle = 110
			glow.Range = 16
			glow.Brightness = 0.9
			glow.Color = WARM_LIGHT
			glow:SetAttribute("HU_Added", true)
			glow.Parent = lamp
		end
	end
	for _, z in ipairs({ -56, -30, 0, 30, 54 }) do
		local panel = part(deco, "LightPanel", Vector3.new(4, 0.15, 2), CFrame.new(0, 14.38, z), WARM_LIGHT, Enum.Material.Neon)
		panel.CastShadow = false
		local rim = part(deco, "LightPanelRim", Vector3.new(4.3, 0.1, 2.3), CFrame.new(0, 14.42, z), GRID, Enum.Material.Metal)
		rim.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = WARM_LIGHT
		light.Brightness = 0.6
		light.Range = 18
		light.Shadows = false
		light.Parent = panel
		local glow = Instance.new("SurfaceLight")
		glow.Name = "PanelGlow"
		glow.Face = Enum.NormalId.Bottom
		glow.Angle = 110
		glow.Range = 16
		glow.Brightness = 0.9
		glow.Color = WARM_LIGHT
		glow.Parent = panel
	end
end

-- the roofs of the buildings next door poked into the hallway (the red and
-- green strips); shorten their low edge so it stops just outside the hallway
local function trimNeighbourRoofs()
	for _, building in ipairs(workspace.School:GetChildren()) do
		local roof = building:FindFirstChild("Roof")
		if roof and building.Name ~= "Hallway" then
			for _, p in ipairs(roof:GetChildren()) do
				if p.Name == "RoofSlope" and p:IsA("BasePart") then
					local r = p.CFrame.RightVector * p.Size.X / 2
					local a, b = p.Position + r, p.Position - r
					local low, high = a, b
					if a.Y > b.Y then low, high = b, a end
					if math.abs(low.X) < 10.6 and math.abs(low.Z) < 62 then
						if p:GetAttribute("HU_Size") == nil then
							p:SetAttribute("HU_Size", p.Size)
							p:SetAttribute("HU_CFrame", p.CFrame)
						end
						local dir = (high - low).Unit
						local cut = (10.6 - math.abs(low.X)) / math.abs(dir.X)
						p.Size = Vector3.new(p.Size.X - cut, p.Size.Y, p.Size.Z)
						p.CFrame = p.CFrame + dir * (cut / 2)
					end
				end
			end
		end
	end
end

------------------------------------------------------------------------
local function doSurfaces(h, deco)
	for _, p in ipairs(h:GetChildren()) do
		if p:IsA("BasePart") then
			if p.Name == "Wall" or p.Name == "AboveDoor" then
				restyle(p, CREAM, Enum.Material.Plaster)
			elseif p.Name == "Baseboard" then
				restyle(p, WOOD_DARK, Enum.Material.Wood)
			elseif p.Name == "DoorFrame" then
				restyle(p, WOOD, Enum.Material.Wood)
			elseif p.Name == "Trim" then
				restyle(p, PLUM_DARK, Enum.Material.Wood)
			elseif p.Name == "HallFloor" then
				restyle(p, Color3.fromRGB(196, 188, 176), Enum.Material.Granite)
			elseif p.Name == "Sign" then
				restyle(p, Color3.fromRGB(245, 238, 222), Enum.Material.SmoothPlastic)
			end
		end
	end
	-- tag lane: softer colors
	local lane = h:FindFirstChild("TagLane")
	if lane then
		for _, p in ipairs(lane:GetChildren()) do
			if p.Name == "LaneFloor" then
				restyle(p, Color3.fromRGB(222, 215, 202), Enum.Material.Granite)
			elseif p.Name == "LaneBorder" or p.Name == "CenterLine" then
				restyle(p, PLUM, Enum.Material.Concrete)
			elseif p.Name == "LaneLine" or p.Name == "EndLine" then
				restyle(p, Color3.fromRGB(224, 184, 82), Enum.Material.SmoothPlastic)
			end
		end
	end

	-- plum wainscot + wood chair rail on the long walls
	for _, w in ipairs(h:GetChildren()) do
		if w.Name == "Wall" and math.abs(math.abs(w.Position.X) - 10) < 0.1 then
			local inward = w.Position.X > 0 and -1 or 1
			local x = w.Position.X + inward * 0.56
			local len = w.Size.X
			part(deco, "Wainscot", Vector3.new(0.12, 2.7, len), CFrame.new(x, 3.05, w.Position.Z), PLUM, Enum.Material.Plaster)
			part(deco, "ChairRail", Vector3.new(0.3, 0.25, len), CFrame.new(w.Position.X + inward * 0.62, 4.45, w.Position.Z), WOOD_DARK, Enum.Material.Wood)
		end
	end
end

------------------------------------------------------------------------
local function doLockers(h)
	local folder = h:FindFirstChild("Lockers")
	if not folder then return end
	for _, locker in ipairs(folder:GetChildren()) do
		local body = locker:FindFirstChild("LockerBody")
		local vent = locker:FindFirstChild("Vent")
		local handle = locker:FindFirstChild("Handle")
		if body and vent then
			restyle(body, Color3.fromRGB(116, 92, 126), Enum.Material.Metal)
			restyle(vent, Color3.fromRGB(70, 56, 78), Enum.Material.Metal)
			if handle then restyle(handle, Color3.fromRGB(200, 200, 205), Enum.Material.Metal) end
			local bp, bs = body.Position, body.Size
			local front = (vent.Position.X - bp.X) > 0 and 1 or -1
			local frontX = bp.X + front * bs.X / 2
			-- top cap and kick plate
			part(locker, "LockerCap", Vector3.new(bs.X + 0.08, 0.22, bs.Z - 0.04), CFrame.new(bp.X, bp.Y + bs.Y / 2 - 0.11, bp.Z), Color3.fromRGB(64, 50, 70), Enum.Material.Metal)
			part(locker, "KickPlate", Vector3.new(bs.X + 0.06, 0.55, bs.Z - 0.04), CFrame.new(bp.X, bp.Y - bs.Y / 2 + 0.28, bp.Z), Color3.fromRGB(58, 46, 64), Enum.Material.Metal)
			-- door seam + hinges on the side away from the handle
			local handleSide = handle and ((handle.Position.Z - bp.Z) > 0 and 1 or -1) or 1
			local hingeZ = bp.Z - handleSide * (bs.Z / 2 - 0.18)
			for _, dy in ipairs({ 2.2, -2.2 }) do
				part(locker, "Hinge", Vector3.new(0.45, 0.16, 0.16), CFrame.new(frontX + front * 0.04, bp.Y + dy, hingeZ) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(170, 170, 176), Enum.Material.Metal, Enum.PartType.Cylinder)
			end
			part(locker, "DoorSeam", Vector3.new(0.04, bs.Y - 0.9, 0.06), CFrame.new(frontX + front * 0.01, bp.Y, bp.Z + bs.Z / 2 - 0.03), Color3.fromRGB(50, 40, 56), Enum.Material.Metal)
		end
	end
end

------------------------------------------------------------------------
local function clock(deco, side, y, z)
	local inward = -side
	local center = Vector3.new(side * 9.5 + inward * 0.12, y, z)
	part(deco, "ClockRim", Vector3.new(0.2, 1.9, 1.9), CFrame.new(center), Color3.fromRGB(40, 40, 44), Enum.Material.Metal, Enum.PartType.Cylinder)
	local faceC = center + Vector3.new(inward * 0.06, 0, 0)
	part(deco, "ClockFace", Vector3.new(0.12, 1.65, 1.65), CFrame.new(faceC), Color3.fromRGB(250, 248, 240), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	local frontC = faceC + Vector3.new(inward * 0.07, 0, 0)
	for k = 0, 11 do
		local len = (k % 3 == 0) and 0.22 or 0.12
		part(deco, "ClockTick", Vector3.new(0.03, len, 0.05), CFrame.new(frontC) * CFrame.Angles(math.rad(k * 30), 0, 0) * CFrame.new(0, 0.68, 0), Color3.fromRGB(30, 30, 30))
	end
	part(deco, "HourHand", Vector3.new(0.03, 0.42, 0.07), CFrame.new(frontC + Vector3.new(inward * 0.01, 0, 0)) * CFrame.Angles(math.rad(-105), 0, 0) * CFrame.new(0, 0.21, 0), Color3.fromRGB(25, 25, 25))
	part(deco, "MinuteHand", Vector3.new(0.03, 0.62, 0.05), CFrame.new(frontC + Vector3.new(inward * 0.02, 0, 0)) * CFrame.Angles(math.rad(60), 0, 0) * CFrame.new(0, 0.31, 0), Color3.fromRGB(25, 25, 25))
	part(deco, "ClockPin", Vector3.new(0.06, 0.1, 0.1), CFrame.new(frontC + Vector3.new(inward * 0.03, 0, 0)), Color3.fromRGB(190, 40, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
end

local function bulletinBoard(deco, side, y, z, title)
	part(deco, "BoardFrame", Vector3.new(2.9, 2.6, 0.1), onWall(side, y, z, 0.1), WOOD_DARK, Enum.Material.Wood)
	local cork = part(deco, "Corkboard", Vector3.new(2.65, 2.35, 0.1), onWall(side, y, z, 0.18), Color3.fromRGB(184, 140, 92), Enum.Material.Fabric)
	local header = part(deco, "BoardTitle", Vector3.new(2.3, 0.42, 0.04), onWall(side, y + 0.85, z, 0.25), PLUM)
	label(header, Enum.NormalId.Front, title, Color3.fromRGB(255, 236, 190), Enum.Font.GothamBlack)
	local notes = {
		{ -0.65, 0.15, Color3.fromRGB(255, 250, 235), 6, "Reunion\nparty\n6PM!" },
		{ 0.6, 0.2, Color3.fromRGB(255, 236, 140), -5, "Lost:\nblue\numbrella" },
		{ -0.55, -0.7, Color3.fromRGB(255, 196, 214), -4, "Intrams\ntryouts" },
		{ 0.55, -0.65, Color3.fromRGB(190, 226, 255), 7, "Library\nopen 7-5" },
	}
	for _, n in ipairs(notes) do
		local cf = onWall(side, y + n[2], z, 0.22) * CFrame.new(n[1], 0, 0) * CFrame.Angles(0, 0, math.rad(n[4]))
		local note = part(deco, "Note", Vector3.new(0.85, 0.7, 0.02), cf, n[3])
		label(note, Enum.NormalId.Front, n[5], Color3.fromRGB(40, 40, 60), Enum.Font.PatrickHand)
		part(deco, "Pin", Vector3.new(0.08, 0.08, 0.06), cf * CFrame.new(0, 0.28, -0.03), Color3.fromRGB(220, 40, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	return cork
end

local function extinguisher(deco, side, z)
	local inward = -side
	local x = side * 9.5 + inward * 0.42
	part(deco, "ExtBracket", Vector3.new(0.12, 0.5, 0.35), CFrame.new(side * 9.5 + inward * 0.06, 3.3, z), Color3.fromRGB(60, 60, 64), Enum.Material.Metal)
	part(deco, "Extinguisher", Vector3.new(1.5, 0.55, 0.55), CFrame.new(x, 2.55, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(196, 28, 32), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	part(deco, "ExtTop", Vector3.new(0.3, 0.3, 0.3), CFrame.new(x, 3.4, z), Color3.fromRGB(30, 30, 30), Enum.Material.Metal, Enum.PartType.Ball)
	part(deco, "ExtHose", Vector3.new(0.08, 0.9, 0.08), CFrame.new(x + inward * 0.3, 2.95, z) * CFrame.Angles(0, 0, math.rad(15)), Color3.fromRGB(25, 25, 25))
	local sign = part(deco, "ExtSign", Vector3.new(1.0, 1.0, 0.04), onWall(side, 4.6, z, 0.04), Color3.fromRGB(200, 30, 30))
	label(sign, Enum.NormalId.Front, "FIRE\nEXTINGUISHER", Color3.new(1, 1, 1), Enum.Font.GothamBlack)
end

local function bin(deco, side, z, color, text)
	local inward = -side
	local x = side * 9.5 + inward * 0.65
	part(deco, "TrashBin", Vector3.new(1.8, 1.1, 1.1), CFrame.new(x, 1.35, z) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	part(deco, "BinLid", Vector3.new(0.12, 1.2, 1.2), CFrame.new(x, 2.3, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(color.R * 0.7, color.G * 0.7, color.B * 0.7), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	local tag = part(deco, "BinLabel", Vector3.new(0.9, 0.35, 0.03), CFrame.lookAt(Vector3.new(x + inward * 0.56, 1.5, z), Vector3.new(x + inward * 5, 1.5, z)), Color3.new(1, 1, 1))
	label(tag, Enum.NormalId.Front, text, color, Enum.Font.GothamBlack)
end

local function wallSign(deco, side, y, z, w, hgt, bg, lines)
	local p = part(deco, "WallSign", Vector3.new(w, hgt, 0.08), onWall(side, y, z, 0.08), bg)
	local n = #lines
	for i, ln in ipairs(lines) do
		label(p, Enum.NormalId.Front, ln[1], ln[2], ln[3] or Enum.Font.GothamBlack,
			UDim2.fromScale(0.06, (i - 1) / n + 0.04), UDim2.fromScale(0.88, 1 / n - 0.08))
	end
	return p
end

local function scheduleBoard(deco, side, y, z)
	part(deco, "BoardFrame", Vector3.new(4.6, 3.2, 0.1), onWall(side, y, z, 0.1), WOOD_DARK, Enum.Material.Wood)
	local board = part(deco, "ScheduleBoard", Vector3.new(4.35, 2.95, 0.08), onWall(side, y, z, 0.18), Color3.fromRGB(42, 72, 58), Enum.Material.Slate)
	local rows = {
		"CLASS SCHEDULE",
		"7:00  Flag Ceremony",
		"7:30  Mathematics",
		"8:30  English",
		"9:30  Recess",
		"10:00  Science",
		"11:00  Filipino",
		"12:00  Lunch",
	}
	for i, r in ipairs(rows) do
		label(board, Enum.NormalId.Front, r, i == 1 and Color3.fromRGB(255, 226, 140) or Color3.fromRGB(240, 240, 230),
			i == 1 and Enum.Font.GothamBlack or Enum.Font.PatrickHand,
			UDim2.fromScale(0.08, 0.04 + (i - 1) * 0.118), UDim2.fromScale(0.84, 0.11),
			i == 1 and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left)
	end
end

local function phFlag(deco, side, y, z)
	-- flat on the wall, hoist (white triangle) toward +Z
	local inward = -side
	local x = side * 9.5 + inward * 0.05
	local W, H = 6, 3.2
	part(deco, "FlagBlue", Vector3.new(0.06, H / 2, W), CFrame.new(x, y + H / 4, z), Color3.fromRGB(0, 56, 168))
	part(deco, "FlagRed", Vector3.new(0.06, H / 2, W), CFrame.new(x, y - H / 4, z), Color3.fromRGB(206, 17, 38))
	local tw = H * 0.866
	local tx = x + inward * 0.05
	local hoist = z + W / 2
	-- the two halves of the white triangle (WedgeParts, right angle at the hoist)
	local upper = part(deco, "FlagTriangle", Vector3.new(0.06, H / 2, tw), CFrame.new(tx, y + H / 4, hoist - tw / 2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Wedge")
	local lower = part(deco, "FlagTriangle", Vector3.new(0.06, H / 2, tw), CFrame.new(tx, y - H / 4, hoist - tw / 2) * CFrame.Angles(0, 0, math.pi), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, "Wedge")
	local gold = Color3.fromRGB(252, 209, 22)
	local sx = tx + inward * 0.04
	part(deco, "FlagSun", Vector3.new(0.03, 0.62, 0.62), CFrame.new(sx, y, hoist - tw * 0.36), gold, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	for k = 0, 7 do
		part(deco, "FlagSunRay", Vector3.new(0.03, 0.22, 0.07), CFrame.new(sx, y, hoist - tw * 0.36) * CFrame.Angles(math.rad(k * 45), 0, 0) * CFrame.new(0, 0.42, 0), gold)
	end
	-- three stars in the corners of the triangle
	for _, s in ipairs({ { H / 2 - 0.35, -0.22 }, { -(H / 2 - 0.35), -0.22 }, { 0, -(tw - 0.4) } }) do
		part(deco, "FlagStar", Vector3.new(0.03, 0.18, 0.18), CFrame.new(sx, y + s[1], hoist + s[2]) * CFrame.Angles(math.rad(45), 0, 0), gold)
	end
	part(deco, "FlagPole", Vector3.new(0.1, H + 0.6, 0.1), CFrame.new(x, y, hoist + 0.1), Color3.fromRGB(200, 200, 205), Enum.Material.Metal)
	return upper, lower
end

local function banner(deco, z, text)
	local b = part(deco, "WelcomeBanner", Vector3.new(13, 1.5, 0.08), CFrame.new(0, 12.6, z), PLUM, Enum.Material.Fabric)
	label(b, Enum.NormalId.Front, text, Color3.fromRGB(255, 220, 130), Enum.Font.GothamBlack)
	label(b, Enum.NormalId.Back, text, Color3.fromRGB(255, 220, 130), Enum.Font.GothamBlack)
	for _, x in ipairs({ -6, 6 }) do
		part(deco, "BannerString", Vector3.new(0.05, 1.1, 0.05), CFrame.new(x, 13.9, z), Color3.fromRGB(60, 60, 60))
	end
	part(deco, "BannerRod", Vector3.new(13.4, 0.12, 0.12), CFrame.new(0, 13.35, z), WOOD_DARK, Enum.Material.Wood)
end

local function exitSign(deco, z)
	local s = part(deco, "ExitSign", Vector3.new(2.4, 0.8, 0.3), CFrame.new(0, 13.6, z), Color3.fromRGB(30, 120, 60), Enum.Material.SmoothPlastic)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		label(s, face, "EXIT", Color3.new(1, 1, 1), Enum.Font.GothamBlack)
	end
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Bottom
	glow.Color = Color3.fromRGB(120, 255, 160)
	glow.Brightness = 0.4
	glow.Range = 4
	glow.Parent = s
end

local function fan(deco, z)
	local model = Instance.new("Model")
	model.Name = "CeilingFan"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- arrives on the client in one piece
	model:SetAttribute("HU_Added", true)
	model.Parent = deco
	part(model, "FanRod", Vector3.new(0.15, 1.0, 0.15), CFrame.new(0, 13.9, z), Color3.fromRGB(90, 90, 95), Enum.Material.Metal)
	local hub = part(model, "FanHub", Vector3.new(0.5, 0.9, 0.9), CFrame.new(0, 13.2, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 232, 225), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	for k = 0, 2 do
		part(model, "FanBlade", Vector3.new(3.2, 0.08, 0.6), CFrame.new(0, 13.1, z) * CFrame.Angles(0, math.rad(k * 120), 0) * CFrame.new(1.9, 0, 0), WOOD, Enum.Material.Wood)
	end
	model.PrimaryPart = hub
	CollectionService:AddTag(model, "SpinFan")
end

------------------------------------------------------------------------
local function doDetails(deco)
	clock(deco, -1, 11.0, -35)
	clock(deco, 1, 11.0, 10)
	bulletinBoard(deco, -1, 6.4, 23.8, "ANUNSYO")
	bulletinBoard(deco, 1, 6.4, 23.8, "BATCH NEWS")
	extinguisher(deco, -1, 35.2)
	extinguisher(deco, 1, -10.2)
	bin(deco, -1, 7.7, Color3.fromRGB(46, 140, 70), "NABUBULOK")
	bin(deco, -1, 9.1, Color3.fromRGB(40, 100, 190), "DI-NABUBULOK")
	wallSign(deco, -1, 10.4, -47, 3.8, 1.7, Color3.fromRGB(252, 250, 244), {
		{ "BAWAL TUMAKBO!", Color3.fromRGB(196, 30, 36) },
		{ "No running in the hallway", Color3.fromRGB(60, 60, 60), Enum.Font.GothamBold },
	})
	wallSign(deco, 1, 10.4, -30, 3.8, 1.7, Color3.fromRGB(252, 250, 244), {
		{ "BAWAL MAG-INGAY", Color3.fromRGB(196, 30, 36) },
		{ "Classes ongoing", Color3.fromRGB(60, 60, 60), Enum.Font.GothamBold },
	})
	wallSign(deco, 1, 10.6, 45, 4.6, 3.0, Color3.fromRGB(70, 46, 70), {
		{ "HONOR ROLL", Color3.fromRGB(255, 220, 130) },
		{ "Carlo  ★  Bea  ★  Migs", Color3.fromRGB(245, 240, 230), Enum.Font.GothamBold },
		{ "Joy  ★  Paolo  ★  Trish", Color3.fromRGB(245, 240, 230), Enum.Font.GothamBold },
		{ "Mabuhay, Batch!", Color3.fromRGB(255, 220, 130), Enum.Font.GothamBold },
	})
	scheduleBoard(deco, -1, 10.6, -22)
	phFlag(deco, -1, 10.9, 45)
	banner(deco, -4, "WELCOME HOME, BATCHMATES!")
	exitSign(deco, -55)
	exitSign(deco, 52)
	fan(deco, -22)
	fan(deco, 22)
end

------------------------------------------------------------------------
function M.run()
	local h = hallway()
	if h:FindFirstChild("Upgrade") then
		warn("[HallwayUpgrade] already run; call undo() first to redo")
		return
	end
	local deco = Instance.new("Folder")
	deco.Name = "Upgrade"
	deco.Parent = h
	doCeiling(h, deco)
	trimNeighbourRoofs()
	doSurfaces(h, deco)
	doLockers(h)
	doDetails(deco)
	print("[HallwayUpgrade] done")
end

function M.undo()
	local h = hallway()
	local deco = h:FindFirstChild("Upgrade")
	if deco then deco:Destroy() end
	for _, d in ipairs(h:GetDescendants()) do
		if d:GetAttribute("HU_Added") then
			d:Destroy()
		elseif d:IsA("BasePart") and d:GetAttribute("HU_Color") ~= nil then
			d.Color = d:GetAttribute("HU_Color")
			d.Material = Enum.Material[d:GetAttribute("HU_Material")]
			d:SetAttribute("HU_Color", nil)
			d:SetAttribute("HU_Material", nil)
		elseif d:IsA("Light") and d:GetAttribute("HU_Bright") ~= nil then
			d.Brightness = d:GetAttribute("HU_Bright")
			d.Range = d:GetAttribute("HU_Range")
			d.Color = d:GetAttribute("HU_LColor")
			d:SetAttribute("HU_Bright", nil)
			d:SetAttribute("HU_Range", nil)
			d:SetAttribute("HU_LColor", nil)
		end
	end
	for _, p in ipairs(workspace.School:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("HU_Size") ~= nil then
			p.Size = p:GetAttribute("HU_Size")
			p.CFrame = p:GetAttribute("HU_CFrame")
			p:SetAttribute("HU_Size", nil)
			p:SetAttribute("HU_CFrame", nil)
		end
	end
	local hb = ServerStorage:FindFirstChild("MapBackup") and ServerStorage.MapBackup:FindFirstChild("Hallway")
	if hb then
		for _, c in ipairs(hb:GetChildren()) do c.Parent = h end
	end
	print("[HallwayUpgrade] undone")
end

return M
