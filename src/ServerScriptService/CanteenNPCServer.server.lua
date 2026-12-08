--[[
  CanteenNPCServer  (Script in ServerScriptService)
  Brings the canteen to life:
   - 2 canteen ladies behind the food counter. Walk up and press E ("Talk")
     and they say something and wave.
   - Batchmates sitting at the tables, eating and chatting
     (speech bubbles pop up now and then).
  Everyone is made when the game starts, so you won't see them in Edit mode.
  To change names, words or how many sit down, edit the tables below.

  CANTEEN QUESTS (they earn Legend Titles, see LegendsConfig):
   - "Order Food" (E) at Ate Nena or Manang Lorna opens the menu
     (CanteenClient). You get the food in your hand.      -> Canteen Suki (5 orders)
   - Click while holding food to take a bite; 3 bites = eaten. -> Food Tripper (6 different foods)
   - Finish a meal while sitting at a canteen table.            -> Kain Tayo! (3 meals)
   - "Chat" with the seated batchmates and "Talk" (F) to the ladies. -> Chika Champion (6 people)
  A quest board on the wall behind the counter lists them.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

-- progress for Legend Titles goes through LegendsServer
local award = ServerStorage:WaitForChild("LegendsAward", 30)
local function give(player, kind, value)
	if award then award:Fire(player, kind, value) end
end

-- the canteen menu (Id, name, emoji, and how the food looks in your hand)
local FOODS = {
	{ Id = "Pancit",    Name = "Pancit",     Emoji = "🍜", Size = Vector3.new(1.5, 0.35, 1.5), Color = Color3.fromRGB(225, 175, 80),  Shape = "Block" },
	{ Id = "Adobo",     Name = "Adobo Rice", Emoji = "🍛", Size = Vector3.new(1.4, 0.5, 1.2),  Color = Color3.fromRGB(120, 70, 40),   Shape = "Block" },
	{ Id = "Turon",     Name = "Turon",      Emoji = "🍌", Size = Vector3.new(1.5, 0.5, 0.5),  Color = Color3.fromRGB(205, 135, 50),  Shape = "Cylinder" },
	{ Id = "BananaCue", Name = "Banana Cue", Emoji = "🍢", Size = Vector3.new(0.5, 1.5, 0.5),  Color = Color3.fromRGB(175, 100, 40),  Shape = "Block" },
	{ Id = "Lumpia",    Name = "Lumpia",     Emoji = "🌯", Size = Vector3.new(1.3, 0.4, 0.4),  Color = Color3.fromRGB(225, 165, 75),  Shape = "Cylinder" },
	{ Id = "Siopao",    Name = "Siopao",     Emoji = "🥟", Size = Vector3.new(1, 1, 1),        Color = Color3.fromRGB(250, 245, 235), Shape = "Ball" },
	{ Id = "KwekKwek",  Name = "Kwek-Kwek",  Emoji = "🥚", Size = Vector3.new(0.75, 0.75, 0.75), Color = Color3.fromRGB(240, 130, 40), Shape = "Ball" },
	{ Id = "Fishball",  Name = "Fishball",   Emoji = "🍡", Size = Vector3.new(0.65, 0.65, 0.65), Color = Color3.fromRGB(190, 140, 80), Shape = "Ball" },
	{ Id = "Palamig",   Name = "Palamig",    Emoji = "🥤", Size = Vector3.new(0.6, 1.1, 0.6),  Color = Color3.fromRGB(225, 185, 125), Shape = "Block" },
}
local BITES = 3
local ORDER_COOLDOWN = 3

-- remotes the menu screen (CanteenClient) uses
local remotes = Instance.new("Folder")
remotes.Name = "Canteen"
local openMenu = Instance.new("RemoteEvent"); openMenu.Name = "OpenMenu"; openMenu.Parent = remotes
local orderEvent = Instance.new("RemoteEvent"); orderEvent.Name = "Order"; orderEvent.Parent = remotes
local toast = Instance.new("RemoteEvent"); toast.Name = "Toast"; toast.Parent = remotes
local menuValue = Instance.new("StringValue"); menuValue.Name = "Menu"; menuValue.Parent = remotes
do
	local list = {}
	for _, f in ipairs(FOODS) do table.insert(list, f.Id .. "|" .. f.Name .. "|" .. f.Emoji) end
	menuValue.Value = table.concat(list, ";")
end
remotes.Parent = ReplicatedStorage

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
local ladyBubbles = {} -- lady name -> speech bubble

-- what seated batchmates say when you chat with them (%s = your name)
local CHAT_REPLIES = {
	"Uy, %s! Ikaw ba 'yan?!",
	"%s! Upo ka, kain tayo!",
	"Grabe, %s, wala kang pinagbago!",
	"%s! Naaalala mo pa ba si Sir sa Math?",
	"Uy %s, tara photobooth mamaya!",
	"%s! Musta na? Ang tagal nating 'di nagkita!",
}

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

	-- Press E to order food (opens the menu), F to talk to her
	local order = Instance.new("ProximityPrompt")
	order.Name = "OrderPrompt"
	order.ActionText = "Order Food"
	order.ObjectText = info.Name
	order.MaxActivationDistance = 10
	order.RequiresLineOfSight = false
	order.Parent = root
	order.Triggered:Connect(function(player)
		say(bubble, "Ano sa'yo, " .. player.DisplayName .. "?", 4)
		openMenu:FireClient(player, info.Name)
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = info.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.UIOffset = Vector2.new(0, 70)
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		local line = pick(LADY_LINES)
		if math.random() < 0.3 then line = "Hello, " .. player.DisplayName .. "! " .. line end
		say(bubble, line, 4)
		if wave then wave:Play(0.2) end
		give(player, "CanteenChats", info.Name)
	end)

	ladyBubbles[info.Name] = bubble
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

	-- Press E to chat (Chika Champion quest)
	local chat = Instance.new("ProximityPrompt")
	chat.Name = "ChatPrompt"
	chat.ActionText = "Chat"
	chat.ObjectText = "Batchmate " .. name
	chat.MaxActivationDistance = 7
	chat.RequiresLineOfSight = false
	chat.Parent = root
	chat.Triggered:Connect(function(player)
		say(bubble, string.format(pick(CHAT_REPLIES), player.DisplayName), 4)
		give(player, "CanteenChats", name)
	end)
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

-- Food orders ------------------------------------------------------------
local function getFood(id)
	for _, f in ipairs(FOODS) do if f.Id == id then return f end end
	return nil
end

local function nearCounter(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	for _, info in ipairs(LADIES) do
		if (hrp.Position - info.Pos).Magnitude <= 16 then return true end
	end
	return false
end

local function makeFoodTool(player, food)
	local tool = Instance.new("Tool")
	tool.Name = food.Name
	tool.ToolTip = "Click to eat!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("CanteenFood", food.Id)
	tool:SetAttribute("Bites", BITES)
	tool.GripPos = Vector3.new(0, 0, -0.2)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = food.Size
	handle.Color = food.Color
	handle.Material = Enum.Material.SmoothPlastic
	handle.Shape = Enum.PartType[food.Shape]
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	-- a little plate or cup under the food
	if food.Id == "Pancit" or food.Id == "Adobo" then
		local plate = Instance.new("Part")
		plate.Name = "Plate"
		plate.Shape = Enum.PartType.Cylinder
		plate.Size = Vector3.new(0.12, 2, 2)
		plate.Color = Color3.fromRGB(250, 250, 250)
		plate.CanCollide = false
		plate.Massless = true
		plate.CFrame = handle.CFrame * CFrame.new(0, -food.Size.Y / 2 - 0.06, 0) * CFrame.Angles(0, 0, math.rad(90))
		plate.Parent = tool
		weld(handle, plate)
	elseif food.Id == "BananaCue" or food.Id == "Fishball" or food.Id == "KwekKwek" then
		local stick = Instance.new("Part")
		stick.Name = "Stick"
		stick.Size = Vector3.new(0.08, 2, 0.08)
		stick.Color = Color3.fromRGB(215, 190, 140)
		stick.CanCollide = false
		stick.Massless = true
		stick.CFrame = handle.CFrame * CFrame.new(0, 0.4, 0)
		stick.Parent = tool
		weld(handle, stick)
	elseif food.Id == "Palamig" then
		handle.Transparency = 0.25
		local straw = Instance.new("Part")
		straw.Name = "Straw"
		straw.Size = Vector3.new(0.1, 0.8, 0.1)
		straw.Color = Color3.fromRGB(230, 60, 70)
		straw.CanCollide = false
		straw.Massless = true
		straw.CFrame = handle.CFrame * CFrame.new(0.1, 0.8, 0)
		straw.Parent = tool
		weld(handle, straw)
	end

	local busy = false
	tool.Activated:Connect(function()
		if busy then return end
		busy = true
		local left = (tool:GetAttribute("Bites") or 1) - 1
		tool:SetAttribute("Bites", left)
		if left > 0 then
			handle.Size = handle.Size * 0.78
			task.wait(0.6)
			busy = false
			return
		end
		-- finished eating!
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local seated = hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(tables)
		give(player, "Foods", food.Id)
		if seated then give(player, "TableMeals", 1) end
		toast:FireClient(player, seated and ("Busog! You finished your " .. food.Name .. " at the table. 😋")
			or ("Busog! You finished your " .. food.Name .. ". Sit at a table next time for Kain Tayo!"))
		tool:Destroy()
	end)
	return tool
end

local lastOrder = {}
orderEvent.OnServerEvent:Connect(function(player, foodId, ladyName)
	if typeof(foodId) ~= "string" then return end
	local food = getFood(foodId)
	if not food then return end
	if not nearCounter(player) then
		toast:FireClient(player, "Go to the canteen counter to order!")
		return
	end
	local now = os.clock()
	if lastOrder[player] and now - lastOrder[player] < ORDER_COOLDOWN then
		toast:FireClient(player, "Wait lang, niluluto pa! (one order at a time)")
		return
	end
	lastOrder[player] = now

	-- only one canteen food at a time
	local char = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ char, backpack }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t:GetAttribute("CanteenFood") then t:Destroy() end
			end
		end
	end

	local tool = makeFoodTool(player, food)
	tool.Parent = backpack
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum:EquipTool(tool) end

	give(player, "FoodOrders", 1)
	local bubble = (typeof(ladyName) == "string" and ladyBubbles[ladyName]) or ladyBubbles[LADIES[1].Name]
	say(bubble, "Here's your " .. food.Name .. "! Enjoy, " .. player.DisplayName .. "!", 4)
	toast:FireClient(player, food.Emoji .. " " .. food.Name .. " is in your hand. Click 3 times to eat!")
end)

Players.PlayerRemoving:Connect(function(player) lastOrder[player] = nil end)

-- Quest board (on the wall behind the counter) ----------------------------
do
	local Config = require(ReplicatedStorage:WaitForChild("Legends"):WaitForChild("LegendsConfig"))
	local board = Instance.new("Part")
	board.Name = "CanteenQuestBoard"
	board.Anchored = true
	board.CanCollide = false
	board.Size = Vector3.new(0.3, 7.5, 9)
	board.CFrame = CFrame.new(-69.3, 8.6, 0)
	board.Color = Color3.fromRGB(60, 95, 70)
	board.Material = Enum.Material.SmoothPlastic
	board.Parent = npcFolder
	local frame = Instance.new("Part")
	frame.Name = "BoardFrame"
	frame.Anchored = true
	frame.CanCollide = false
	frame.Size = Vector3.new(0.2, 8, 9.5)
	frame.CFrame = CFrame.new(-69.45, 8.6, 0)
	frame.Color = Color3.fromRGB(120, 80, 45)
	frame.Material = Enum.Material.Wood
	frame.Parent = npcFolder

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Right
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	gui.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8); pad.PaddingLeft = UDim.new(0, 16); pad.PaddingRight = UDim.new(0, 16)
	pad.Parent = gui

	local function label(text, h, size, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, h)
		l.Text = text
		l.TextSize = size
		l.TextWrapped = true
		l.TextColor3 = color
		l.Font = font or Enum.Font.FredokaOne
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = gui
		return l
	end
	local title = label("🍽 CANTEEN QUESTS", 36, 30, Color3.fromRGB(255, 225, 120))
	title.TextXAlignment = Enum.TextXAlignment.Center
	for _, id in ipairs({ "CanteenSuki", "FoodTripper", "KainTayo", "ChikaChampion" }) do
		local t = Config.GetTitle(id)
		if t then
			label("★ " .. t.Name, 24, 22, t.Color)
			label(t.Desc, 38, 17, Color3.fromRGB(240, 240, 235), Enum.Font.GothamMedium)
		end
	end
	local hint = label("Press E at Ate Nena or Manang Lorna to order!", 26, 16, Color3.fromRGB(200, 230, 255), Enum.Font.GothamBold)
	hint.TextXAlignment = Enum.TextXAlignment.Center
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
