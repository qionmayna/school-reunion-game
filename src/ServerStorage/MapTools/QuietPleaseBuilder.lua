--[[
  QuietPleaseBuilder  (ModuleScript in ServerStorage > MapTools)
  Builds the props for "Quiet Please!" in the library:
    Workspace.School.Library.QuietPlease
      JoinMat      - green mat (front-left corner) with "QUIET PLEASE" painted on it
      RulesBoard   - board on the wall next to the mat
      ReturnCart   - BOOK RETURN cart near the door
      ReturnSpot   - invisible spot by the door where caught players go
      LibrarianStart - invisible spot where the Librarian starts
    Workspace.GameplayMarkers.QuietPlease.JoinZone - invisible box over the mat
  Run once from the command bar:
    require(game.ServerStorage.MapTools.QuietPleaseBuilder).build()
  Remove again with .undo()
]]

local B = {}

local FLOOR = 0.5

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

local function label(parent, face, text, size, color, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.LightInfluence = 0.2
	g.Parent = parent
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Text = text
	t.TextColor3 = color
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.RichText = true
	t.Parent = g
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0); pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.06, 0); pad.PaddingBottom = UDim.new(0.06, 0)
	pad.Parent = t
	if size then
		local c = Instance.new("UITextSizeConstraint"); c.MaxTextSize = size; c.Parent = t
	end
	return t
end

function B.build()
	B.undo()
	local lib = workspace.School.Library
	local root = Instance.new("Folder")
	root.Name = "QuietPlease"

	-- Join mat (front-left corner of the library, next to the door)
	local matCF = CFrame.new(18, FLOOR + 0.05, 11)
	local mat = part(root, "JoinMat", Vector3.new(8, 0.1, 8), matCF, Color3.fromRGB(70, 140, 95), Enum.Material.Fabric, { CanCollide = false, CanQuery = false })
	part(root, "JoinMatBorder", Vector3.new(8.6, 0.08, 8.6), matCF * CFrame.new(0, -0.02, 0), Color3.fromRGB(240, 220, 150), Enum.Material.SmoothPlastic, { CanCollide = false, CanQuery = false })
	local t = label(mat, Enum.NormalId.Top, '<font size="70">🤫</font>\nQUIET PLEASE!\n<font size="40">Stand here to play</font>', 90, Color3.fromRGB(255, 250, 230))
	t.Rotation = 90  -- reads correctly when walking in from the door

	-- Rules board on the west wall above the mat
	local board = part(root, "RulesBoard", Vector3.new(0.3, 5.4, 8), CFrame.new(10.75, 6.6, 11), Color3.fromRGB(60, 45, 35), Enum.Material.Wood)
	label(board, Enum.NormalId.Right,
		'<b>QUIET PLEASE!</b>\n'
		.. '<font size="30">1. Stand on the green mat to join.\n'
		.. '2. While the Librarian <font color="#8CFFA0">READS</font>, sneak to a <font color="#8CE6FF">glowing book</font>.\n'
		.. '3. "Hmm...?" means she turns. <font color="#FF7A7A">FREEZE!</font>\n'
		.. '4. Moving while she looks = back to the door.\n'
		.. '5. Hold <b>C</b> to tiptoe. Running near her is noisy!\n'
		.. '6. Bring books to the BOOK RETURN cart. <font color="#FFD54A">Gold = 3 pts</font></font>',
		52, Color3.fromRGB(255, 248, 225), Color3.fromRGB(40, 70, 55))

	-- Book return cart near the door
	local cart = Instance.new("Model")
	cart.Name = "ReturnCart"
	local c0 = CFrame.new(15, FLOOR, 20)
	local wood = Color3.fromRGB(120, 80, 50)
	local base = part(cart, "Base", Vector3.new(4.2, 0.3, 2.4), c0 * CFrame.new(0, 1.0, 0), wood, Enum.Material.Wood)
	part(cart, "MidShelf", Vector3.new(4.2, 0.25, 2.4), c0 * CFrame.new(0, 2.2, 0), wood, Enum.Material.Wood)
	part(cart, "Top", Vector3.new(4.2, 0.3, 2.4), c0 * CFrame.new(0, 3.4, 0), wood, Enum.Material.Wood)
	for _, x in ipairs({ -2, 2 }) do
		part(cart, "SidePanel", Vector3.new(0.2, 2.6, 2.4), c0 * CFrame.new(x, 2.2, 0), Color3.fromRGB(95, 60, 38), Enum.Material.Wood)
		for _, z in ipairs({ -1, 1 }) do
			part(cart, "Wheel", Vector3.new(0.3, 0.7, 0.7), c0 * CFrame.new(x * 0.9, 0.35, z) , Color3.fromRGB(40, 40, 40), Enum.Material.Rubber, { Shape = Enum.PartType.Cylinder })
		end
	end
	-- a few books lying in the cart
	local bookColors = { Color3.fromRGB(180, 60, 60), Color3.fromRGB(60, 100, 170), Color3.fromRGB(70, 140, 80), Color3.fromRGB(200, 160, 60) }
	for i = 1, 4 do
		part(cart, "CartBook", Vector3.new(0.5, 1.3, 1.6), c0 * CFrame.new(-1.4 + i * 0.6, 4.2, 0) * CFrame.Angles(0, 0, math.rad(-12)), bookColors[i])
	end
	local signPost = part(cart, "SignBoard", Vector3.new(4, 1.2, 0.2), c0 * CFrame.new(0, 5.6, -1.1), Color3.fromRGB(40, 70, 55))
	label(signPost, Enum.NormalId.Back, "BOOK RETURN", 60, Color3.fromRGB(255, 230, 140))
	label(signPost, Enum.NormalId.Front, "BOOK RETURN", 60, Color3.fromRGB(255, 230, 140))
	part(cart, "SignPole", Vector3.new(0.15, 1.6, 0.15), c0 * CFrame.new(0, 4.4, -1.1), Color3.fromRGB(60, 60, 60), Enum.Material.Metal)
	local ring = part(cart, "ReturnRing", Vector3.new(0.06, 12, 12), c0 * CFrame.new(0, 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 215, 90), Enum.Material.Neon,
		{ Shape = Enum.PartType.Cylinder, Transparency = 0.75, CanCollide = false, CanQuery = false, CastShadow = false })
	cart.PrimaryPart = base
	cart.Parent = root

	-- invisible spots
	part(root, "ReturnSpot", Vector3.new(1, 1, 1), CFrame.lookAt(Vector3.new(12.5, FLOOR + 3, 30), Vector3.new(30, FLOOR + 3, 30)), Color3.new(1, 1, 1), nil,
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	part(root, "LibrarianStart", Vector3.new(1, 1, 1), CFrame.lookAt(Vector3.new(33, FLOOR + 3, 30), Vector3.new(20, FLOOR + 3, 30)), Color3.new(1, 1, 1), nil,
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })

	-- Librarian patrol points (the server walks her through these in order)
	local route = Instance.new("Folder")
	route.Name = "Route"
	local pts = { Vector3.new(33, FLOOR, 10), Vector3.new(53, FLOOR, 10), Vector3.new(54, FLOOR, 30), Vector3.new(53, FLOOR, 50), Vector3.new(33, FLOOR, 50), Vector3.new(32, FLOOR, 30) }
	for i, p in ipairs(pts) do
		part(route, "P" .. i, Vector3.new(1, 1, 1), CFrame.new(p + Vector3.new(0, 0.5, 0)), Color3.new(1, 1, 1), nil,
			{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	end
	route.Parent = root

	root.Parent = lib

	-- Join zone marker
	local gm = workspace.GameplayMarkers
	local mf = Instance.new("Folder")
	mf.Name = "QuietPlease"
	part(mf, "JoinZone", Vector3.new(8, 8, 8), matCF * CFrame.new(0, 4, 0), Color3.fromRGB(70, 200, 120), nil,
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	mf.Parent = gm
	return "built"
end

function B.undo()
	local lib = workspace.School.Library
	local old = lib:FindFirstChild("QuietPlease")
	if old then old:Destroy() end
	local m = workspace.GameplayMarkers:FindFirstChild("QuietPlease")
	if m then m:Destroy() end
	return "removed"
end

return B
