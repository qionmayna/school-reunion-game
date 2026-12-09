--[[
  PatinteroField  (ModuleScript in ServerStorage > MapTools)
  ---------------------------------------------------------------
  One-time map tool. Paints the Patintero Dash field on the covered court
  (on top of the basketball lines, nothing is removed), and adds:
  - the PATINTERO join pad on the near side of the court
  - a scoreboard on posts at the far side
  - an invisible join box in Workspace > GameplayMarkers > Patintero
  Everything goes in Workspace > School > Court > PatinteroField.

  Use (Command Bar or MCP):
    require(game.ServerStorage.MapTools.PatinteroField:Clone()).build()
    require(game.ServerStorage.MapTools.PatinteroField:Clone()).remove()
]]

local Config = require(game.ReplicatedStorage:WaitForChild("Patintero"):WaitForChild("PatinteroConfig"))
local F = Config.FIELD

local Field = {}

local WHITE = Color3.fromRGB(245, 245, 240)
local PURPLE = Color3.fromRGB(122, 52, 168)
local TEAL = Color3.fromRGB(38, 160, 150)
local PLUM = Color3.fromRGB(92, 38, 76)
local GOLD = Color3.fromRGB(236, 204, 130)
local LINE_Y = F.FLOOR_Y + 0.2   -- lines sit just above the basketball lines (no blinking)

local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- a painted strip on the floor: walk-through, no shadow
local function paint(parent, name, size, pos, color)
	local p = part(parent, name, size, CFrame.new(pos), color)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function floorText(parent, name, pos, size, text, color, yaw)
	local p = paint(parent, name, Vector3.new(size.X, 0.04, size.Y), pos, WHITE)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0)
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return p
end

local function label(parent, name, text, pos, size, color, font)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = font or Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	l.Parent = parent
	return l
end

function Field.build()
	Field.remove()
	local court = workspace.School.Court
	local root = Instance.new("Folder")
	root.Name = "PatinteroField"
	root.Parent = court

	local len = F.HOME_X - F.FAR_X
	local midX = (F.HOME_X + F.FAR_X) / 2
	local z0 = F.CENTER_Z

	-- outside border: two side lines, the HOME line and the FAR line
	local border = Instance.new("Folder")
	border.Name = "Border"
	border.Parent = root
	paint(border, "SideLine", Vector3.new(len + 0.6, 0.08, 0.6), Vector3.new(midX, LINE_Y, z0 - F.HALF_WIDTH), WHITE)
	paint(border, "SideLine", Vector3.new(len + 0.6, 0.08, 0.6), Vector3.new(midX, LINE_Y, z0 + F.HALF_WIDTH), WHITE)
	paint(border, "HomeLine", Vector3.new(0.6, 0.08, F.HALF_WIDTH * 2), Vector3.new(F.HOME_X, LINE_Y + 0.015, z0), TEAL)
	paint(border, "FarLine", Vector3.new(0.6, 0.08, F.HALF_WIDTH * 2), Vector3.new(F.FAR_X, LINE_Y + 0.015, z0), GOLD)
	floorText(border, "HomeText", Vector3.new(F.HOME_X + 4, LINE_Y, z0), Vector2.new(5, 16), "HOME", TEAL, math.rad(90))
	floorText(border, "FarText", Vector3.new(F.FAR_X - 4, LINE_Y, z0), Vector2.new(5, 16), "FAR END", GOLD, math.rad(-90))

	-- guard lines (the referee script lights up the ones in use)
	local lines = Instance.new("Folder")
	lines.Name = "Lines"
	lines.Parent = root
	for _, info in ipairs(Config.LINES) do
		local p
		if info.Axis == "X" then
			p = paint(lines, info.Name, Vector3.new(0.6, 0.1, F.HALF_WIDTH * 2 - 0.6), Vector3.new(info.Value, LINE_Y + 0.01, z0), WHITE)
		else
			local a, b = info.Min or F.FAR_X, info.Max or F.HOME_X
			p = paint(lines, info.Name, Vector3.new(b - a, 0.1, 0.6), Vector3.new((a + b) / 2, LINE_Y + 0.02, info.Value), WHITE)
		end
		p:SetAttribute("Axis", info.Axis)
	end

	-- join pad on the near side of the court
	local pad = part(root, "JoinPad", Vector3.new(14, 0.14, 8), CFrame.new(0, F.FLOOR_Y + 0.07, -100), TEAL)
	pad.CanQuery = false
	local padGui = Instance.new("SurfaceGui")
	padGui.Face = Enum.NormalId.Top
	padGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	padGui.PixelsPerStud = 30
	padGui.Parent = pad
	local padText = label(padGui, "PadText", "PATINTERO DASH\nStand here to join (4-10 players)", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), Color3.new(1, 1, 1))
	padText.Rotation = 180   -- readable when you walk onto the pad from the courtyard side

	-- scoreboard on two posts at the far side of the court
	local board = Instance.new("Model")
	board.Name = "PatinteroScoreboard"
	board.Parent = root
	-- the posts hold the board up from the back (the court side is +Z)
	for _, x in ipairs({ -7.5, 7.5 }) do
		part(board, "Post", Vector3.new(0.8, 9, 0.8), CFrame.new(x, F.FLOOR_Y + 4.5, -149.75), Color3.fromRGB(60, 60, 66), Enum.Material.Metal)
	end
	local face = part(board, "Board", Vector3.new(17, 6.5, 0.5), CFrame.new(0, F.FLOOR_Y + 8, -149) * CFrame.Angles(0, math.pi, 0), PLUM)
	local trim = part(board, "Trim", Vector3.new(17.6, 7.1, 0.4), CFrame.new(0, F.FLOOR_Y + 8, -149.1), GOLD, Enum.Material.Metal)
	trim.CanCollide = false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ScoreGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = face
	label(gui, "Title", "PATINTERO DASH", UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.2), GOLD)
	label(gui, "ScoreLabel", "BLUE 0  -  0 GOLD", UDim2.fromScale(0.05, 0.25), UDim2.fromScale(0.9, 0.3), Color3.new(1, 1, 1))
	label(gui, "TimerLabel", "--:--", UDim2.fromScale(0.3, 0.56), UDim2.fromScale(0.4, 0.18), GOLD)
	label(gui, "StatusLabel", "Stand on the PATINTERO pad to play", UDim2.fromScale(0.05, 0.77), UDim2.fromScale(0.9, 0.18), Color3.fromRGB(230, 220, 240), Enum.Font.SourceSansBold)

	-- invisible join box used by the referee script
	local markers = workspace:FindFirstChild("GameplayMarkers")
	local folder = Instance.new("Folder")
	folder.Name = "Patintero"
	folder.Parent = markers
	local box = part(folder, "PatinteroJoinArea", Vector3.new(14, 6, 8), CFrame.new(0, F.FLOOR_Y + 3, -100), PURPLE)
	box.Transparency = 1
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	return "Patintero field built"
end

function Field.remove()
	local old = workspace.School.Court:FindFirstChild("PatinteroField")
	if old then old:Destroy() end
	local markers = workspace:FindFirstChild("GameplayMarkers")
	local m = markers and markers:FindFirstChild("Patintero")
	if m then m:Destroy() end
	return "Patintero field removed"
end

return Field
