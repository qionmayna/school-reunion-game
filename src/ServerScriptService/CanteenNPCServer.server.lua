--[[
  CanteenNPCServer  (Script in ServerScriptService)
  Brings the canteen to life:
   - 2 canteen ladies behind the food counter. Walk up and press E ("Talk")
     and they say something and wave.
   - Batchmates sitting at the tables, eating and chatting
     (speech bubbles pop up now and then).
  Everyone is made when the game starts, so you won't see them in Edit mode.
  To change names, words or how many sit down, edit the tables below.
]]

local Players = game:GetService("Players")

local canteen = workspace:WaitForChild("School"):WaitForChild("Cafeteria")
local tables = canteen:WaitForChild("Tables")

-- Settings --------------------------------------------------------------
local SEATED_COUNT = 10        -- how many batchmates sit at the tables
local CHAT_EVERY = { 4, 8 }    -- seconds between speech bubbles

local LADIES = {
	{ Name = "Ate Nena", Pos = Vector3.new(-65, 1.6, -8), Apron = Color3.fromRGB(240, 120, 150) },
	{ Name = "Manang Lorna", Pos = Vector3.new(-65, 1.6, 8), Apron = Color3.fromRGB(120, 190, 240) },
}
-- the ladies stand on a low step so they can see over the counter
local STEP = { Center = Vector3.new(-65.2, 0.95, 0), Size = Vector3.new(2.6, 1.3, 34) }

local LADY_LINES = {
	"Ano sa'yo, anak?",
	"Fresh ang adobo today!",
	"Pila lang po, ha!",
	"Turon, sampung piso lang!",
	"Uy, ikaw pala! Ang laki mo na!",
	"Kain muna bago laro!",
	"Pancit or spaghetti?",
	"Ubos na ang lumpia, sorry!",
}

local STUDENT_NAMES = { "Carlo", "Bea", "Migs", "Joy", "Paolo", "Trish", "Nico", "Aira", "Jun", "Kat", "Enzo", "Ria" }

local STUDENT_LINES = {
	"Uy, batchmate! Long time no see!",
	"Ang sarap ng pancit!",
	"Naaalala mo si Ma'am?",
	"Tara, picture tayo!",
	"Libre mo ako, ha!",
	"Miss ko na 'tong canteen!",
	"Haha, same pa rin tayo!",
	"Pa-share ng turon!",
	"Sino crush mo dati?",
	"Grabe, 10 years na!",
}

local SKINS = {
	Color3.fromRGB(234, 192, 158), Color3.fromRGB(204, 152, 112),
	Color3.fromRGB(176, 124, 86), Color3.fromRGB(150, 100, 70),
}
local HAIRS = {
	Color3.fromRGB(25, 20, 20), Color3.fromRGB(45, 30, 25), Color3.fromRGB(70, 45, 30),
}
-- school uniform: white top + dark pants / checkered-color skirt
local BOTTOMS = {
	Color3.fromRGB(35, 45, 80), Color3.fromRGB(30, 30, 35), Color3.fromRGB(110, 40, 50), Color3.fromRGB(40, 70, 60),
}

-- R15 animations (Roblox default)
local ANIM_IDLE = "rbxassetid://507766388"
local ANIM_SIT = "rbxassetid://2506281703"
local ANIM_WAVE = "rbxassetid://507770239"

local npcFolder = Instance.new("Folder")
npcFolder.Name = "CanteenNPCs"
npcFolder.Parent = canteen

-- Helpers ----------------------------------------------------------------
local function pick(list) return list[math.random(1, #list)] end

local function deco(parent, name, size, cf, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = parent
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function makeBody(name, skin, top, bottom)
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = top
	desc.LeftLegColor = bottom
	desc.RightLegColor = bottom
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[Canteen] could not make " .. name .. ": " .. tostring(model))
		return nil
	end
	model.Name = name
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	-- NPCs never push players around
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	return model, hum
end

local function addHair(model, color, long)
	local head = model:FindFirstChild("Head")
	if not head then return end
	local hcf, hs = head.CFrame, head.Size
	local top = deco(model, "Hair", Vector3.new(hs.X * 1.12, hs.Y * 0.55, hs.Z * 1.12), hcf * CFrame.new(0, hs.Y * 0.42, hs.Z * 0.04), color, Enum.PartType.Ball)
	weld(head, top)
	local back = deco(model, "HairBack", Vector3.new(hs.X * 1.08, long and hs.Y * 1.3 or hs.Y * 0.7, hs.Z * 0.3), hcf * CFrame.new(0, long and -hs.Y * 0.15 or hs.Y * 0.15, hs.Z * 0.45), color)
	weld(head, back)
	if long then
		for _, x in ipairs({ -1, 1 }) do
			local side = deco(model, "HairSide", Vector3.new(hs.X * 0.14, hs.Y * 1.0, hs.Z * 0.8), hcf * CFrame.new(x * hs.X * 0.52, 0, hs.Z * 0.12), color)
			weld(head, side)
		end
	end
end

local function addTag(model, title, titleColor)
	local head = model:FindFirstChild("Head")
	local bb = Instance.new("BillboardGui")
	bb.Name = "NPCTag"
	bb.Size = UDim2.fromScale(6, 2.2)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 60
	bb.Parent = head
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.3)
	name.Position = UDim2.fromScale(0, 0.7)
	name.BackgroundTransparency = 1
	name.Text = title
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = titleColor or Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.4
	name.Parent = bb
	local bubble = Instance.new("TextLabel")
	bubble.Name = "Bubble"
	bubble.Size = UDim2.fromScale(1, 0.62)
	bubble.BackgroundColor3 = Color3.new(1, 1, 1)
	bubble.TextColor3 = Color3.fromRGB(40, 40, 40)
	bubble.TextScaled = true
	bubble.Font = Enum.Font.FredokaOne
	bubble.Visible = false
	bubble.Parent = bb
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.3, 0); c.Parent = bubble
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0); pad.PaddingRight = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.08, 0); pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = bubble
	return bubble
end

local function say(bubble, line, seconds)
	if not bubble then return end
	bubble.Text = line
	bubble.Visible = true
	local token = (bubble:GetAttribute("Token") or 0) + 1
	bubble:SetAttribute("Token", token)
	task.delay(seconds or 4, function()
		if bubble:GetAttribute("Token") == token then bubble.Visible = false end
	end)
end

local function loadAnim(hum, id)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, track = pcall(function() return animator:LoadAnimation(a) end)
	return ok and track or nil
end

local talkers = {} -- { bubble = ..., wave = track } for random chatter

-- Canteen ladies ---------------------------------------------------------
local function makeLady(info)
	local model, hum = makeBody(info.Name, pick(SKINS), info.Apron, Color3.fromRGB(50, 50, 60))
	if not model then return end
	local root = model:FindFirstChild("HumanoidRootPart")
	local height = hum.HipHeight + root.Size.Y / 2
	-- face the tables (towards +X)
	model:PivotTo(CFrame.lookAt(info.Pos + Vector3.new(0, height + 0.25, 0), info.Pos + Vector3.new(10, height + 0.25, 0)))
	root.Anchored = true
	model.Parent = npcFolder
	task.wait()

	addHair(model, pick(HAIRS), true)
	local head = model:FindFirstChild("Head")
	local hcf, hs = head.CFrame, head.Size
	-- white hairnet cap
	local cap = deco(model, "Hairnet", Vector3.new(hs.X * 1.2, hs.Y * 0.5, hs.Z * 1.2), hcf * CFrame.new(0, hs.Y * 0.5, hs.Z * 0.04), Color3.fromRGB(245, 245, 245), Enum.PartType.Ball)
	weld(head, cap)
	-- white apron on the front
	local upper = model:FindFirstChild("UpperTorso")
	if upper then
		local apron = deco(model, "Apron", Vector3.new(upper.Size.X * 0.8, upper.Size.Y * 0.95, 0.1), upper.CFrame * CFrame.new(0, -0.05, -upper.Size.Z / 2 - 0.05), Color3.fromRGB(250, 250, 250))
		weld(upper, apron)
	end
	local lower = model:FindFirstChild("LowerTorso")
	if lower then
		local skirt = deco(model, "ApronSkirt", Vector3.new(lower.Size.X * 0.9, 1.6, 0.1), lower.CFrame * CFrame.new(0, -0.6, -lower.Size.Z / 2 - 0.08), Color3.fromRGB(250, 250, 250))
		weld(lower, skirt)
	end
	-- serving ladle in the right hand
	local hand = model:FindFirstChild("RightHand")
	if hand then
		local stick = deco(model, "Ladle", Vector3.new(0.12, 1.6, 0.12), hand.CFrame * CFrame.new(0, -0.2, -0.3) * CFrame.Angles(math.rad(70), 0, 0), Color3.fromRGB(190, 190, 200))
		weld(hand, stick)
		local cup = deco(model, "LadleCup", Vector3.new(0.5, 0.5, 0.5), stick.CFrame * CFrame.new(0, 0.85, 0), Color3.fromRGB(190, 190, 200), Enum.PartType.Ball)
		weld(stick, cup)
	end

	local bubble = addTag(model, info.Name .. " (Canteen)", Color3.fromRGB(255, 230, 150))
	local idle = loadAnim(hum, ANIM_IDLE)
	if idle then idle.Looped = true; idle:Play() end
	local wave = loadAnim(hum, ANIM_WAVE)

	-- Press E to talk to her
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Talk"
	prompt.ObjectText = info.Name
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		local line = pick(LADY_LINES)
		if math.random() < 0.3 then line = "Hello, " .. player.DisplayName .. "! " .. line end
		say(bubble, line, 4)
		if wave then wave:Play(0.2) end
	end)

	table.insert(talkers, { bubble = bubble, lines = LADY_LINES })
end

-- Seated batchmates ------------------------------------------------------
local function allSeats()
	local list = {}
	for _, t in ipairs(tables:GetChildren()) do
		for _, s in ipairs(t:GetChildren()) do
			if s:IsA("Seat") then table.insert(list, s) end
		end
	end
	return list
end

local function makeStudent(seat, index)
	local isGirl = index % 2 == 0
	local name = STUDENT_NAMES[(index - 1) % #STUDENT_NAMES + 1]
	local model, hum = makeBody(name, pick(SKINS), Color3.fromRGB(248, 248, 248), pick(BOTTOMS))
	if not model then return end
	local root = model:FindFirstChild("HumanoidRootPart")
	model:PivotTo(seat.CFrame * CFrame.new(0, 2.5, 0))
	model.Parent = npcFolder
	task.wait()
	addHair(model, pick(HAIRS), isGirl)

	-- sit down on the seat (the seat is anchored, so they stay put)
	seat:Sit(hum)
	local sit = loadAnim(hum, ANIM_SIT)
	if sit then sit.Looped = true; sit.Priority = Enum.AnimationPriority.Action; sit:Play(0) end
	local bubble = addTag(model, "Batchmate " .. name, Color3.fromRGB(200, 230, 255))
	table.insert(talkers, { bubble = bubble, lines = STUDENT_LINES })
	return model
end

-- Build -----------------------------------------------------------------
local step = Instance.new("Part")
step.Name = "ServerStep"
step.Anchored = true
step.Size = STEP.Size
step.Position = STEP.Center
step.Color = Color3.fromRGB(150, 110, 80)
step.Material = Enum.Material.WoodPlanks
step.Parent = npcFolder

for _, info in ipairs(LADIES) do
	task.spawn(makeLady, info)
end

-- spread the students across tables, a few per table, leaving free seats
local seats = allSeats()
for i = #seats, 2, -1 do
	local j = math.random(1, i)
	seats[i], seats[j] = seats[j], seats[i]
end
local used = 0
local perTable = {}
for _, seat in ipairs(seats) do
	if used >= SEATED_COUNT then break end
	local t = seat.Parent
	if (perTable[t] or 0) < 3 and not seat.Occupant then
		perTable[t] = (perTable[t] or 0) + 1
		used += 1
		task.spawn(makeStudent, seat, used)
	end
end

-- Random chatter --------------------------------------------------------
task.spawn(function()
	task.wait(3)
	while true do
		task.wait(math.random(CHAT_EVERY[1] * 10, CHAT_EVERY[2] * 10) / 10)
		if #talkers > 0 then
			local t = pick(talkers)
			if t.bubble and t.bubble.Parent and not t.bubble.Visible then
				say(t.bubble, pick(t.lines), 4)
			end
		end
	end
end)
