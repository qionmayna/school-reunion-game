--[[
  QuietPleaseServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  Runs "Quiet Please!", the library sneaking game (like Red Light, Green Light).

  - The Librarian NPC walks a loop around the library, READING.
  - Every few seconds she says "Hmm...?" (WARN), then turns to LOOK at the
    nearest player. Anyone in the game she can see moving is sent back to
    the door and drops their book.
  - Running close behind her while she reads makes noise: she turns early.
  - Glowing books appear on the shelves. Grab one (hold E), carry it to the
    BOOK RETURN cart. 1 point, golden books 3 points.
  - Rounds start when someone stands on the QUIET PLEASE mat. People can
    join a round that is already running by stepping on the mat.

  Settings: ReplicatedStorage > QuietPlease > QuietConfig
  Props:    Workspace.School.Library.QuietPlease (built by MapTools.QuietPleaseBuilder)
  Titles:   reports "BooksReturned" and "QuietWins" to ServerStorage.LegendsAward
  Screen:   StarterPlayerScripts.QuietPleaseClient reads the attributes set here.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local folder = ReplicatedStorage:WaitForChild("QuietPlease")
local Config = require(folder:WaitForChild("QuietConfig"))
local QuietEvent = folder:WaitForChild("QuietEvent")

local lib = workspace:WaitForChild("School"):WaitForChild("Library")
local props = lib:WaitForChild("QuietPlease")
local cart = props:WaitForChild("ReturnCart")
local returnSpot = props:WaitForChild("ReturnSpot")
local startSpot = props:WaitForChild("LibrarianStart")
local joinZone = workspace:WaitForChild("GameplayMarkers"):WaitForChild("QuietPlease"):WaitForChild("JoinZone")

local route = {}
for i = 1, #props.Route:GetChildren() do
	local p = props.Route:FindFirstChild("P" .. i)
	if p then table.insert(route, p.Position) end
end

-- library box (players outside it leave the game)
local LIB_MIN = Vector3.new(9.5, -5, -0.5)
local LIB_MAX = Vector3.new(60.5, 30, 60.5)

local function inBox(pos, cf, size)
	local rel = cf:PointToObjectSpace(pos)
	return math.abs(rel.X) <= size.X / 2 and math.abs(rel.Y) <= size.Y / 2 and math.abs(rel.Z) <= size.Z / 2
end

local function inLibrary(pos)
	return pos.X > LIB_MIN.X and pos.X < LIB_MAX.X and pos.Z > LIB_MIN.Z and pos.Z < LIB_MAX.Z and pos.Y > LIB_MIN.Y and pos.Y < LIB_MAX.Y
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	return char:FindFirstChild("HumanoidRootPart"), hum
end

local function flatSpeed(root)
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

local function toast(player, text, color)
	QuietEvent:FireClient(player, "Toast", text, color)
end

local award = ServerStorage:FindFirstChild("LegendsAward")
local function legend(player, stat, amount)
	award = award or ServerStorage:FindFirstChild("LegendsAward")
	if award then award:Fire(player, stat, amount) end
end

------------------------------------------------------------------------
-- The Librarian
------------------------------------------------------------------------
local librarian, libHum, libRoot, bubble, lookLight
local sfx = {}

local function playSfx(name)
	local snd = sfx[name]
	if snd then snd.TimePosition = 0; snd:Play() end
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function deco(parent, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function buildLibrarian()
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(204, 152, 112)
	desc.HeadColor = skin
	desc.LeftArmColor = Color3.fromRGB(110, 60, 90)     -- plum cardigan sleeves
	desc.RightArmColor = Color3.fromRGB(110, 60, 90)
	desc.TorsoColor = Color3.fromRGB(110, 60, 90)
	desc.LeftLegColor = Color3.fromRGB(60, 50, 45)      -- long dark skirt
	desc.RightLegColor = Color3.fromRGB(60, 50, 45)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[QuietPlease] could not build the Librarian: " .. tostring(model))
		return
	end
	model.Name = "Librarian"
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.WalkSpeed = Config.LIBRARIAN_SPEED
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)  -- don't sit on the bean bags!
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	model:PivotTo(startSpot.CFrame)
	model.Parent = lib
	task.wait()

	local head = model:WaitForChild("Head")
	local hcf = head.CFrame
	local hs = head.Size
	-- hair, bun and glasses (simple parts)
	local HAIR = Color3.fromRGB(85, 80, 85)
	local hair = deco(model, "Hair", Vector3.new(hs.X * 1.12, hs.Y * 0.55, hs.Z * 1.12), hcf * CFrame.new(0, hs.Y * 0.42, hs.Z * 0.04), HAIR, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	weld(head, hair)
	local back = deco(model, "HairBack", Vector3.new(hs.X * 1.1, hs.Y * 0.8, hs.Z * 0.35), hcf * CFrame.new(0, hs.Y * 0.1, hs.Z * 0.42), HAIR)
	weld(head, back)
	for _, x in ipairs({ -1, 1 }) do
		local side = deco(model, "HairSide", Vector3.new(hs.X * 0.14, hs.Y * 0.6, hs.Z * 0.8), hcf * CFrame.new(x * hs.X * 0.52, hs.Y * 0.2, hs.Z * 0.12), HAIR)
		weld(head, side)
	end
	local bun = deco(model, "HairBun", Vector3.new(0.8, 0.8, 0.8), hcf * CFrame.new(0, hs.Y * 0.65, hs.Z * 0.45), HAIR, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	weld(head, bun)
	local pencil = deco(model, "Pencil", Vector3.new(0.08, 1.1, 0.08), bun.CFrame * CFrame.Angles(0, 0, math.rad(60)), Color3.fromRGB(255, 200, 40))
	weld(head, pencil)
	for _, x in ipairs({ -0.22, 0.22 }) do
		local lens = deco(model, "Glasses", Vector3.new(0.05, 0.34, 0.34), hcf * CFrame.new(x * hs.X / 1.2, hs.Y * 0.06, -hs.Z * 0.52) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(30, 30, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		lens.Transparency = 0.15
		weld(head, lens)
	end
	local bridge = deco(model, "GlassesBridge", Vector3.new(0.18, 0.05, 0.05), hcf * CFrame.new(0, hs.Y * 0.06, -hs.Z * 0.53), Color3.fromRGB(30, 30, 30))
	weld(head, bridge)

	-- the book she reads, held in front of her
	local upper = model:FindFirstChild("UpperTorso")
	if upper then
		local book = deco(model, "ReadingBook", Vector3.new(1.5, 1.1, 0.2), upper.CFrame * CFrame.new(0, 0.9, -1.05) * CFrame.Angles(math.rad(30), 0, 0), Color3.fromRGB(150, 40, 40))
		weld(upper, book)
		local pages = deco(model, "Pages", Vector3.new(1.4, 1.0, 0.08), book.CFrame * CFrame.new(0, 0, 0.13), Color3.fromRGB(250, 245, 230))
		weld(book, pages)
	end

	-- name tag + speech bubble
	local bb = Instance.new("BillboardGui")
	bb.Name = "LibrarianTag"
	bb.Size = UDim2.fromScale(6, 2.2)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 90
	bb.Parent = head
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.35)
	name.Position = UDim2.fromScale(0, 0.65)
	name.BackgroundTransparency = 1
	name.Text = Config.LIBRARIAN_NAME .. " (Librarian)"
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = Color3.fromRGB(255, 235, 245)
	name.TextStrokeTransparency = 0.4
	name.Parent = bb
	bubble = Instance.new("TextLabel")
	bubble.Name = "Bubble"
	bubble.Size = UDim2.fromScale(0.7, 0.6)
	bubble.Position = UDim2.fromScale(0.15, 0)
	bubble.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bubble.TextColor3 = Color3.fromRGB(40, 40, 40)
	bubble.Text = "📖"
	bubble.TextScaled = true
	bubble.Font = Enum.Font.FredokaOne
	bubble.Parent = bb
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0.4, 0); corner.Parent = bubble

	-- red "look" light from her eyes
	lookLight = Instance.new("SpotLight")
	lookLight.Face = Enum.NormalId.Front
	lookLight.Angle = 80
	lookLight.Range = 40
	lookLight.Brightness = 4
	lookLight.Color = Color3.fromRGB(255, 70, 70)
	lookLight.Enabled = false
	lookLight.Parent = head

	-- her sounds (3D: louder when you are close to her)
	for name, vol in pairs({ PageTurn = 0.6, Hmm = 0.7, Caught = 0.45 }) do
		local id = Config.SOUNDS and Config.SOUNDS[name]
		if id and id ~= 0 then
			local snd = Instance.new("Sound")
			snd.Name = name
			snd.SoundId = "rbxassetid://" .. id
			snd.Volume = vol
			snd.RollOffMinDistance = 15
			snd.RollOffMaxDistance = 90
			snd.Parent = head
			sfx[name] = snd
		end
	end

	-- server owns her physics
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			pcall(function() d:SetNetworkOwner(nil) end)
		end
	end

	-- walking / idle animations
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local walkA = Instance.new("Animation"); walkA.AnimationId = "rbxassetid://507777826"
	local idleA = Instance.new("Animation"); idleA.AnimationId = "rbxassetid://507766388"
	local okW, walkTrack = pcall(function() return animator:LoadAnimation(walkA) end)
	local okI, idleTrack = pcall(function() return animator:LoadAnimation(idleA) end)
	if okI and idleTrack then idleTrack.Looped = true; idleTrack:Play() end
	if okW and walkTrack then
		walkTrack.Looped = true
		hum.Running:Connect(function(speed)
			if speed > 0.5 then
				if not walkTrack.IsPlaying then walkTrack:Play(0.2) end
				walkTrack:AdjustSpeed(speed / 12)
			elseif walkTrack.IsPlaying then
				walkTrack:Stop(0.2)
			end
		end)
	end

	librarian, libHum, libRoot = model, hum, model:FindFirstChild("HumanoidRootPart")
	folder:SetAttribute("LibrarianReady", true)
end

local function say(text, color)
	if bubble then
		bubble.Text = text
		bubble.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
	end
end

------------------------------------------------------------------------
-- Game state
------------------------------------------------------------------------
local inGame = {}      -- [player] = true
local score = {}       -- [player] = points this round
local carrying = {}    -- [player] = { value = n, part = Part }
local immuneUntil = {} -- [player] = time
local roundRunning = false
local phase = "Read"

local function setPhase(p)
	phase = p
	folder:SetAttribute("Phase", p)
end

local function leaderstat(player, amount)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	local v = stats:FindFirstChild("Books")
	if not v then
		v = Instance.new("IntValue")
		v.Name = "Books"
		v.Parent = stats
	end
	v.Value += amount
end

local function dropBook(player)
	local c = carrying[player]
	if c then
		if c.part then c.part:Destroy() end
		carrying[player] = nil
	end
	player:SetAttribute("QP_Carrying", 0)
end

local function sendToDoor(player)
	local root = rootOf(player)
	if not root then return end
	local offset = Vector3.new(0, 0, math.random(-25, 25) / 10)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Parent:PivotTo(returnSpot.CFrame + offset)
	immuneUntil[player] = os.clock() + 1.5
end

local function joinGame(player)
	if inGame[player] then return end
	inGame[player] = true
	score[player] = score[player] or 0
	player:SetAttribute("QP_InGame", true)
	player:SetAttribute("QP_Score", score[player])
	player:SetAttribute("QP_Carrying", 0)
	sendToDoor(player)
	toast(player, "You joined Quiet Please! Sneak while she reads, FREEZE when she looks.", Color3.fromRGB(140, 255, 170))
end

local function leaveGame(player, why)
	if not inGame[player] then return end
	inGame[player] = nil
	dropBook(player)
	player:SetAttribute("QP_InGame", false)
	if why then toast(player, why) end
end

Players.PlayerRemoving:Connect(function(player)
	inGame[player] = nil
	score[player] = nil
	carrying[player] = nil
	immuneUntil[player] = nil
end)

------------------------------------------------------------------------
-- Glowing books
------------------------------------------------------------------------
local shelfBooks = {}
for _, d in ipairs(lib:WaitForChild("Bookshelves"):GetDescendants()) do
	if d:IsA("BasePart") and d.Name == "Book" then table.insert(shelfBooks, d) end
end

local glowing = {}  -- [glowPart] = { book = original, value = n }
local usedBook = {}

local spawnBook -- forward

-- hide or show a shelf book (and the little spine stripes on it)
local function setBookHidden(book, hidden, oldTransparency)
	book.Transparency = hidden and 1 or (oldTransparency or 0)
	for _, d in ipairs(book:GetChildren()) do
		if d:IsA("BasePart") then d.Transparency = hidden and 1 or 0 end
	end
end

local function grab(player, glow)
	local info = glowing[glow]
	if not info then return end
	if not inGame[player] then
		toast(player, Config.TEXT.JoinHint)
		return
	end
	if carrying[player] then
		toast(player, "You're already carrying a book. Take it to the BOOK RETURN cart!")
		return
	end
	local root = rootOf(player)
	if not root then return end
	glowing[glow] = nil
	usedBook[info.book] = nil
	setBookHidden(info.book, false, info.oldTransparency)
	glow:Destroy()

	-- carry it in the right hand
	local hand = player.Character:FindFirstChild("RightHand") or root
	local held = Instance.new("Part")
	held.Name = "QP_CarriedBook"
	held.Size = Vector3.new(0.35, 1.2, 0.9)
	held.Color = info.value > 1 and Color3.fromRGB(255, 210, 60) or Color3.fromRGB(110, 220, 255)
	held.Material = Enum.Material.Neon
	held.CanCollide = false
	held.CanQuery = false
	held.CanTouch = false
	held.Massless = true
	held.CFrame = hand.CFrame * CFrame.new(0, -0.6, 0)
	held.Parent = player.Character
	weld(hand, held)
	carrying[player] = { value = info.value, part = held }
	player:SetAttribute("QP_Carrying", info.value)
	toast(player, info.value > 1 and "GOLDEN book! Bring it to the BOOK RETURN cart." or "Got a book! Bring it to the BOOK RETURN cart.",
		info.value > 1 and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(150, 230, 255))
	task.delay(1, function()
		if roundRunning then spawnBook() end
	end)
end

spawnBook = function()
	local count = 0
	for _ in pairs(glowing) do count += 1 end
	if count >= Config.BOOKS_AT_ONCE then return end
	local book
	for _ = 1, 40 do
		local b = shelfBooks[math.random(1, #shelfBooks)]
		if not usedBook[b] and b.Transparency < 0.5 then
			-- keep glowing books apart from each other
			local nearOther = false
			for _, info in pairs(glowing) do
				if (info.book.Position - b.Position).Magnitude < 3 then nearOther = true break end
			end
			if not nearOther then book = b break end
		end
	end
	if not book then return end
	local golden = math.random() < Config.GOLDEN_CHANCE
	local value = golden and Config.GOLDEN_POINTS or 1
	local out = (book.Position.X > 55) and Vector3.new(-1, 0, 0) or Vector3.new(0, 0, 1)

	local glow = book:Clone()
	for _, c in ipairs(glow:GetChildren()) do c:Destroy() end
	glow.Name = "QP_GlowingBook"
	glow.Anchored = true
	glow.CanCollide = false
	glow.Material = Enum.Material.Neon
	glow.Color = golden and Color3.fromRGB(255, 205, 50) or Color3.fromRGB(100, 215, 255)
	glow.CFrame = book.CFrame + out * 0.55
	glow.Transparency = 0
	local light = Instance.new("PointLight")
	light.Color = glow.Color
	light.Range = 7
	light.Brightness = 2
	light.Parent = glow
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = glow.Color
	sp.Parent = glow
	local marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	marker.Size = UDim2.fromOffset(34, 34)
	marker.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0) + out * 0.6
	marker.AlwaysOnTop = false
	marker.MaxDistance = 70
	marker.Parent = glow
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.fromScale(1, 1)
	icon.BackgroundColor3 = glow.Color
	icon.TextColor3 = Color3.fromRGB(30, 30, 50)
	icon.Font = Enum.Font.FredokaOne
	icon.Text = golden and "3" or "1"
	icon.TextScaled = true
	icon.Parent = marker
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = icon
	local ring = Instance.new("UIStroke")
	ring.Color = Color3.new(1, 1, 1)
	ring.Thickness = 3
	ring.Parent = icon
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GrabPrompt"
	prompt.ActionText = "Grab Book"
	prompt.ObjectText = golden and "Golden Book (3 pts)" or "Glowing Book"
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = glow
	prompt.Triggered:Connect(function(player) grab(player, glow) end)

	usedBook[book] = true
	glowing[glow] = { book = book, value = value, oldTransparency = book.Transparency }
	setBookHidden(book, true)
	glow.Parent = props
end

local function clearBooks()
	for glow, info in pairs(glowing) do
		setBookHidden(info.book, false, info.oldTransparency)
		usedBook[info.book] = nil
		glow:Destroy()
	end
	glowing = {}
end

------------------------------------------------------------------------
-- Watching (only while she LOOKS)
------------------------------------------------------------------------
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function canSee(player, root)
	if not libRoot then return false end
	local head = librarian:FindFirstChild("Head") or libRoot
	local eye = head.Position
	local to = root.Position - eye
	local flat = Vector3.new(to.X, 0, to.Z)
	if flat.Magnitude > Config.VIEW_RANGE then return false end
	local look = libRoot.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z).Unit
	if flat.Magnitude > 1 then
		local angle = math.deg(math.acos(math.clamp(look:Dot(flat.Unit), -1, 1)))
		if angle > Config.VIEW_ANGLE / 2 then return false end
	end
	-- walls, shelves and tables block her view
	local ignore = { librarian, props }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(ignore, p.Character) end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(eye, to, rayParams)
	return hit == nil
end

local function caught(player)
	dropBook(player)
	toast(player, Config.TEXT.Caught, Color3.fromRGB(255, 120, 120))
	sendToDoor(player)
	say("Shhh! Out!", Color3.fromRGB(255, 170, 170))
	playSfx("Caught")
	QuietEvent:FireClient(player, "Caught")
end

local function nearestPlayer()
	local best, bestD
	for player in pairs(inGame) do
		local root = rootOf(player)
		if root and libRoot then
			local d = (root.Position - libRoot.Position).Magnitude
			if not bestD or d < bestD then best, bestD = root, d end
		end
	end
	return best
end

local function faceTowards(pos, duration)
	if not libRoot then return end
	local from = libRoot.CFrame
	local flatTarget = Vector3.new(pos.X, from.Position.Y, pos.Z)
	if (flatTarget - from.Position).Magnitude < 0.5 then return end
	local goal = CFrame.lookAt(from.Position, flatTarget)
	local t0 = os.clock()
	while os.clock() - t0 < duration do
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		libRoot.CFrame = from:Lerp(goal, a)
		RunService.Heartbeat:Wait()
	end
	libRoot.CFrame = CFrame.new(libRoot.Position) * goal.Rotation
end

------------------------------------------------------------------------
-- The Librarian's loop: read (walk) -> warn -> look -> read ...
------------------------------------------------------------------------
local heardNoise = false
local nextPoint = 1

local function walkLoop()
	while true do
		if not librarian or not librarian.Parent or not libHum then
			buildLibrarian()
			if not librarian then task.wait(5) continue end
		end
		-- READ: walk the route
		setPhase("Read")
		say("📖")
		if roundRunning then playSfx("PageTurn") end
		lookLight.Enabled = false
		libHum.AutoRotate = true
		heardNoise = false
		local readFor = math.random(Config.READ_TIME[1] * 10, Config.READ_TIME[2] * 10) / 10
		local t0 = os.clock()
		while os.clock() - t0 < readFor and not (heardNoise and os.clock() - t0 > 0.8) do
			local target = route[nextPoint]
			if target then
				libHum:MoveTo(target)
				if (Vector3.new(libRoot.Position.X, 0, libRoot.Position.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude < 2 then
					nextPoint = nextPoint % #route + 1
				end
			end
			task.wait(0.1)
		end
		-- Only stop and look if someone is playing; otherwise keep strolling
		if not roundRunning then continue end

		-- WARN
		libHum:MoveTo(libRoot.Position)
		libHum.AutoRotate = false
		setPhase("Warn")
		playSfx("Hmm")
		if heardNoise then
			say("Shhh!!", Color3.fromRGB(255, 220, 150))
			task.wait(Config.WARN_TIME * 0.6)
		else
			say("Hmm...?", Color3.fromRGB(255, 240, 170))
			task.wait(Config.WARN_TIME)
		end

		-- LOOK
		setPhase("Look")
		say("👀", Color3.fromRGB(255, 190, 190))
		lookLight.Enabled = true
		local target = nearestPlayer()
		if target then faceTowards(target.Position, Config.TURN_TIME) else task.wait(Config.TURN_TIME) end
		task.wait(Config.GRACE)
		local lookFor = math.random(Config.LOOK_TIME[1] * 10, Config.LOOK_TIME[2] * 10) / 10
		local strikes = {}
		local l0 = os.clock()
		while os.clock() - l0 < lookFor and roundRunning do
			for player in pairs(inGame) do
				local root = rootOf(player)
				if root and (immuneUntil[player] or 0) < os.clock() then
					if flatSpeed(root) > Config.MOVE_LIMIT and canSee(player, root) then
						strikes[player] = (strikes[player] or 0) + 1
						if strikes[player] >= 2 then
							strikes[player] = 0
							caught(player)
						end
					else
						strikes[player] = 0
					end
				end
			end
			task.wait(0.1)
		end
		lookLight.Enabled = false
		say("📖")
	end
end

------------------------------------------------------------------------
-- Round loop
------------------------------------------------------------------------
local function playersOnMat()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if root and inBox(root.Position, joinZone.CFrame, joinZone.Size) then table.insert(list, player) end
	end
	return list
end

local function endRound()
	roundRunning = false
	setPhase("Read")
	clearBooks()
	local results = {}
	for player in pairs(inGame) do
		table.insert(results, { name = player.DisplayName, score = score[player] or 0, player = player })
	end
	table.sort(results, function(a, b) return a.score > b.score end)
	local top = results[1]
	local winners = {}
	if top and top.score >= Config.WIN_MIN_BOOKS then
		for _, r in ipairs(results) do
			if r.score == top.score then
				table.insert(winners, r.name)
				legend(r.player, "QuietWins", 1)
			end
		end
	end
	local list = {}
	for i, r in ipairs(results) do
		if i > 8 then break end
		table.insert(list, { name = r.name, score = r.score })
	end
	for player in pairs(inGame) do
		QuietEvent:FireClient(player, "Results", list, winners, Config.WIN_MIN_BOOKS)
	end
	for player in pairs(inGame) do leaveGame(player) end
	score = {}
	folder:SetAttribute("TimeLeft", 0)
end

local function roundLoop()
	folder:SetAttribute("State", "Waiting")
	while true do
		task.wait(0.25)
		if #playersOnMat() > 0 then
			-- countdown
			folder:SetAttribute("State", "Countdown")
			local cancelled = false
			for i = Config.LOBBY_COUNTDOWN, 1, -1 do
				folder:SetAttribute("Countdown", i)
				task.wait(1)
				if #playersOnMat() == 0 then cancelled = true break end
			end
			if cancelled then
				folder:SetAttribute("State", "Waiting")
				continue
			end
			-- start!
			score = {}
			for _, player in ipairs(playersOnMat()) do joinGame(player) end
			roundRunning = true
			folder:SetAttribute("State", "Running")
			for _ = 1, Config.BOOKS_AT_ONCE do spawnBook() end
			local endsAt = os.clock() + Config.ROUND_TIME
			while os.clock() < endsAt do
				folder:SetAttribute("TimeLeft", math.ceil(endsAt - os.clock()))
				-- late joiners step on the mat
				for _, player in ipairs(playersOnMat()) do
					if not inGame[player] then joinGame(player) end
				end
				local anyone = false
				for player in pairs(inGame) do
					anyone = true
					local root = rootOf(player)
					if not player.Parent then
						inGame[player] = nil
					elseif not root then
						-- respawning: just drop the book
						dropBook(player)
					elseif not inLibrary(root.Position) then
						leaveGame(player, "You left the library, so you left Quiet Please!")
					else
						-- noise: running close behind her while she reads
						if phase == "Read" and libRoot and not heardNoise
							and (root.Position - libRoot.Position).Magnitude < Config.HEAR_RANGE
							and flatSpeed(root) > Config.NOISE_SPEED then
							heardNoise = true
							toast(player, Config.TEXT.Heard, Color3.fromRGB(255, 220, 140))
						end
						-- returning a book at the cart
						local c = carrying[player]
						if c and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(cart:GetPivot().Position.X, 0, cart:GetPivot().Position.Z)).Magnitude < Config.RETURN_RADIUS then
							dropBook(player)
							score[player] = (score[player] or 0) + c.value
							player:SetAttribute("QP_Score", score[player])
							leaderstat(player, c.value)
							legend(player, "BooksReturned", c.value)
							toast(player, ("+%d! Book returned. (%d points)"):format(c.value, score[player]), Color3.fromRGB(140, 255, 170))
							QuietEvent:FireClient(player, "Returned", c.value)
						end
					end
				end
				if not anyone then break end
				task.wait(0.1)
			end
			endRound()
			folder:SetAttribute("State", "Break")
			task.wait(Config.BREAK_TIME)
			folder:SetAttribute("State", "Waiting")
		end
	end
end

folder:SetAttribute("Phase", "Read")
folder:SetAttribute("TimeLeft", 0)
buildLibrarian()
task.spawn(walkLoop)
task.spawn(roundLoop)
