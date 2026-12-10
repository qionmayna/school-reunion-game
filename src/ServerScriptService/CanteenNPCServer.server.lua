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
   - Press EAT (or click) while holding food: 3 bites, arm to mouth. -> Food Tripper (6 different foods)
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

-- the canteen menu: name, picture (a free Creator Store decal), pretend price and
-- a short description. How each food looks in your hand is in FOOD_BUILDERS below.
local FOODS = {
	{ Id = "Pancit",    Name = "Pancit",     Emoji = "🍜", Img = 15726551211,     Price = 35, Desc = "Stir-fried noodles with veggies" },
	{ Id = "Adobo",     Name = "Adobo Rice", Emoji = "🍛", Img = 14004629099,     Price = 45, Desc = "Classic adobo with steamed rice" },
	{ Id = "Turon",     Name = "Turon",      Emoji = "🍌", Img = 17748251582,     Price = 15, Desc = "Crispy banana roll with caramel" },
	{ Id = "BananaCue", Name = "Banana Cue", Emoji = "🍢", Img = 17880177559,     Price = 15, Desc = "Sweet fried saba on a stick" },
	{ Id = "Lumpia",    Name = "Lumpia",     Emoji = "🌯", Img = 15744572025,     Price = 20, Desc = "Golden spring rolls, 3 pcs" },
	{ Id = "Siopao",    Name = "Siopao",     Emoji = "🥟", Img = 17880169930,     Price = 30, Desc = "Soft steamed bun with asado" },
	{ Id = "KwekKwek",  Name = "Kwek-Kwek",  Emoji = "🥚", Img = 14317811072,     Price = 20, Desc = "Orange battered quail eggs" },
	{ Id = "Fishball",  Name = "Fishball",   Emoji = "🍡", Img = 104772278123338, Price = 10, Desc = "Street-style, with sweet sauce" },
	{ Id = "Palamig",   Name = "Palamig",    Emoji = "🥤", Img = 135137494207449, Price = 15, Desc = "Ice-cold sago't gulaman" },
}
-- the "Ice Cold Drinks" fridge: walk up, press E ("Get a Drink") and pick one.
-- Kind = "Can" or "Bottle" (how it looks in your hand), Color = the can/bottle color.
local DRINKS = {
	{ Id = "Cola",       Name = "Cola",            Emoji = "🥤", Price = 20, Desc = "Fizzy and ice cold",            Kind = "Can",    Color = Color3.fromRGB(200, 30, 40) },
	{ Id = "OrangeSoda", Name = "Orange Soda",     Emoji = "🍊", Price = 20, Desc = "Sweet orange fizz",             Kind = "Can",    Color = Color3.fromRGB(245, 140, 30) },
	{ Id = "IcedTea",    Name = "Iced Tea",        Emoji = "🧋", Price = 25, Desc = "Lemon iced tea, bottled",       Kind = "Bottle", Color = Color3.fromRGB(170, 95, 35), Liquid = Color3.fromRGB(170, 95, 35) },
	{ Id = "Calamansi",  Name = "Calamansi Juice", Emoji = "🍋", Price = 25, Desc = "Sour-sweet Pinoy citrus",       Kind = "Bottle", Color = Color3.fromRGB(150, 200, 60), Liquid = Color3.fromRGB(220, 220, 90) },
	{ Id = "BukoJuice",  Name = "Buko Juice",      Emoji = "🥥", Price = 30, Desc = "Fresh young coconut water",     Kind = "Bottle", Color = Color3.fromRGB(110, 170, 90), Liquid = Color3.fromRGB(240, 240, 225) },
	{ Id = "Water",      Name = "Mineral Water",   Emoji = "💧", Price = 10, Desc = "Cold and clean, stay hydrated", Kind = "Bottle", Color = Color3.fromRGB(60, 140, 220), Liquid = Color3.fromRGB(200, 230, 255) },
}
for _, d in ipairs(DRINKS) do d.Fridge = true end
local FRIDGE_FRONT = Vector3.new(-65.8, 3, -27.5)   -- just in front of the fridge glass

local BITES = 3
local ORDER_COOLDOWN = 3

-- remotes the menu screen (CanteenClient) uses
local remotes = Instance.new("Folder")
remotes.Name = "Canteen"
local openMenu = Instance.new("RemoteEvent"); openMenu.Name = "OpenMenu"; openMenu.Parent = remotes
local orderEvent = Instance.new("RemoteEvent"); orderEvent.Name = "Order"; orderEvent.Parent = remotes
local toast = Instance.new("RemoteEvent"); toast.Name = "Toast"; toast.Parent = remotes
local eatEvent = Instance.new("RemoteEvent"); eatEvent.Name = "Eat"; eatEvent.Parent = remotes
local menuValue = Instance.new("StringValue"); menuValue.Name = "Menu"; menuValue.Parent = remotes
do
	local list = {}
	for _, f in ipairs(FOODS) do
		table.insert(list, { Id = f.Id, Name = f.Name, Emoji = f.Emoji, Img = f.Img, Price = f.Price, Desc = f.Desc })
	end
	menuValue.Value = game:GetService("HttpService"):JSONEncode(list)
	local drinks = {}
	for _, d in ipairs(DRINKS) do
		table.insert(drinks, { Id = d.Id, Name = d.Name, Emoji = d.Emoji, Price = d.Price, Desc = d.Desc, Kind = d.Kind,
			Color = { math.floor(d.Color.R * 255), math.floor(d.Color.G * 255), math.floor(d.Color.B * 255) } })
	end
	local drinkValue = Instance.new("StringValue"); drinkValue.Name = "DrinkMenu"; drinkValue.Parent = remotes
	drinkValue.Value = game:GetService("HttpService"):JSONEncode(drinks)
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
	for _, d in ipairs(DRINKS) do if d.Id == id then return d end end
	return nil
end

local function nearFridge(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and (hrp.Position - FRIDGE_FRONT).Magnitude <= 14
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

local startEating -- defined below (Eating)

-- Food models -----------------------------------------------------------------
-- Each food is built from many small parts (plate, rice, meat, noodles, sauce...)
-- so it looks like its menu photo. They are welded to an invisible Handle that
-- sits in your hand. +Y is up. A part with "bite = n" disappears after bite n,
-- "shrink" parts get smaller each bite, and the drink level goes down.
local UP = CFrame.Angles(0, 0, math.rad(90)) -- stands a cylinder upright
local TAU = math.pi * 2

local function vary(c, amount, r)
	local k = 1 + r:NextNumber(-amount, amount)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

local function plate(add, d)
	add({ name = "Plate", shape = "Cylinder", size = Vector3.new(0.06, d, d), cf = CFrame.new(0, 0, 0) * UP, color = Color3.fromRGB(250, 250, 247) })
	add({ name = "PlateRim", shape = "Cylinder", size = Vector3.new(0.05, d + 0.08, d + 0.08), cf = CFrame.new(0, -0.012, 0) * UP, color = Color3.fromRGB(70, 110, 190) })
end

local function stick(add, height)
	add({ name = "Stick", shape = "Cylinder", size = Vector3.new(height, 0.05, 0.05), cf = CFrame.new(0, height / 2 - 0.3, 0) * UP, color = Color3.fromRGB(215, 190, 140), mat = Enum.Material.Wood })
end

local FOOD_BUILDERS = {}

FOOD_BUILDERS.Pancit = function(add, r)
	plate(add, 1.3)
	-- golden noodles in 3 layers, eaten from the top
	for i = 1, 42 do
		local layer = (i - 1) % 3 + 1
		local a, rad = r:NextNumber(0, TAU), r:NextNumber(0, 0.2 + layer * 0.08)
		local y = 0.05 + (3 - layer) * 0.06 + r:NextNumber(0, 0.04)
		add({ name = "Noodle", shape = "Cylinder", size = Vector3.new(r:NextNumber(0.4, 0.6), 0.045, 0.045),
			cf = CFrame.new(math.cos(a) * rad, y, math.sin(a) * rad) * CFrame.Angles(0, r:NextNumber(0, TAU), r:NextNumber(-0.25, 0.25)),
			color = vary(Color3.fromRGB(226, 178, 92), 0.08, r), bite = layer })
	end
	-- carrots, cabbage and chicken bits on top
	for i = 1, 14 do
		local layer = (i - 1) % 2 + 1
		local a, rad = r:NextNumber(0, TAU), r:NextNumber(0, 0.38)
		local kind = i % 3
		local color = kind == 0 and Color3.fromRGB(240, 120, 40) or kind == 1 and Color3.fromRGB(120, 185, 70) or Color3.fromRGB(205, 160, 110)
		local size = kind == 0 and Vector3.new(0.22, 0.04, 0.04) or kind == 1 and Vector3.new(0.16, 0.03, 0.12) or Vector3.new(0.1, 0.08, 0.1)
		add({ name = "Topping", size = size, cf = CFrame.new(math.cos(a) * rad, 0.2 + (2 - layer) * 0.05, math.sin(a) * rad) * CFrame.Angles(0, r:NextNumber(0, TAU), 0),
			color = color, bite = layer })
	end
	-- calamansi halves on the side
	for _, z in ipairs({ -0.08, 0.1 }) do
		add({ name = "Calamansi", shape = "Ball", size = Vector3.new(0.16, 0.12, 0.16), cf = CFrame.new(0.5, 0.06, z), color = Color3.fromRGB(110, 170, 50) })
	end
end

FOOD_BUILDERS.Adobo = function(add, r)
	plate(add, 1.3)
	-- a mound of steamed rice
	add({ name = "Rice", shape = "Ball", size = Vector3.new(0.62, 0.36, 0.62), cf = CFrame.new(-0.24, 0.13, 0), color = Color3.fromRGB(252, 250, 244), mat = Enum.Material.Sand, shrink = true })
	for i = 1, 6 do
		local a = r:NextNumber(0, TAU)
		add({ name = "Onion", size = Vector3.new(0.05, 0.02, 0.05), cf = CFrame.new(-0.24 + math.cos(a) * 0.12, 0.31, math.sin(a) * 0.12), color = Color3.fromRGB(90, 170, 70), bite = 1 })
	end
	-- glossy adobo sauce and pork/chicken pieces
	add({ name = "Sauce", shape = "Cylinder", size = Vector3.new(0.02, 0.62, 0.62), cf = CFrame.new(0.24, 0.04, 0) * UP, color = Color3.fromRGB(55, 28, 12), refl = 0.15 })
	for i = 1, 6 do
		local a = (i / 6) * TAU + r:NextNumber(-0.3, 0.3)
		add({ name = "Adobo", size = Vector3.new(0.2, 0.15, 0.17), cf = CFrame.new(0.24 + math.cos(a) * 0.15, 0.11 + (i % 2) * 0.05, math.sin(a) * 0.17) * CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(0, TAU), r:NextNumber(-0.3, 0.3)),
			color = vary(Color3.fromRGB(85, 42, 20), 0.12, r), refl = 0.12, bite = (i - 1) % 3 + 1 })
	end
	-- half a boiled egg and a bay leaf
	add({ name = "EggWhite", shape = "Ball", size = Vector3.new(0.26, 0.14, 0.2), cf = CFrame.new(0.05, 0.08, 0.38), color = Color3.fromRGB(245, 240, 225), bite = 2 })
	add({ name = "EggYolk", shape = "Ball", size = Vector3.new(0.13, 0.08, 0.11), cf = CFrame.new(0.05, 0.12, 0.38), color = Color3.fromRGB(245, 185, 40), bite = 2 })
	add({ name = "BayLeaf", size = Vector3.new(0.24, 0.015, 0.09), cf = CFrame.new(0.3, 0.22, -0.05) * CFrame.Angles(0, 0.6, 0.15), color = Color3.fromRGB(110, 120, 50), bite = 1 })
end

FOOD_BUILDERS.Turon = function(add, r)
	add({ name = "Paper", size = Vector3.new(1.05, 0.02, 0.75), cf = CFrame.new(0, 0, 0), color = Color3.fromRGB(245, 240, 225) })
	-- two crispy rolls with shiny caramel, eaten from one end
	for _, z in ipairs({ -0.16, 0.16 }) do
		for seg = 1, 3 do
			add({ name = "Roll", shape = "Cylinder", size = Vector3.new(0.3, 0.26, 0.26), cf = CFrame.new(0.3 - (seg - 1) * 0.3, 0.14, z),
				color = vary(Color3.fromRGB(200, 128, 48), 0.06, r), refl = 0.25, bite = seg })
		end
		for i = 1, 4 do
			add({ name = "Caramel", shape = "Ball", size = Vector3.new(0.09, 0.05, 0.09), cf = CFrame.new(r:NextNumber(-0.4, 0.4), 0.27, z + r:NextNumber(-0.05, 0.05)),
				color = Color3.fromRGB(150, 75, 20), refl = 0.35, bite = 1 })
		end
	end
end

FOOD_BUILDERS.BananaCue = function(add, r)
	stick(add, 1.7)
	-- three caramelized saba bananas on a stick, the top one goes first
	for i = 1, 3 do
		local y = 1.12 - (i - 1) * 0.4
		add({ name = "Banana", shape = "Ball", size = Vector3.new(0.3, 0.42, 0.26), cf = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, 0.15 * (i % 2 == 0 and 1 or -1)),
			color = vary(Color3.fromRGB(170, 95, 32), 0.06, r), refl = 0.3, bite = i })
		for k = 1, 3 do
			add({ name = "Sugar", shape = "Ball", size = Vector3.new(0.06, 0.06, 0.06), cf = CFrame.new(r:NextNumber(-0.12, 0.12), y + r:NextNumber(-0.12, 0.15), -0.12),
				color = Color3.fromRGB(230, 170, 80), refl = 0.4, bite = i })
		end
	end
end

FOOD_BUILDERS.Lumpia = function(add, r)
	plate(add, 1.15)
	-- three golden spring rolls, one per bite
	for i = 1, 3 do
		local z = -0.27 + (i - 1) * 0.24
		local cf = CFrame.new(-0.05, 0.12, z) * CFrame.Angles(0, r:NextNumber(-0.1, 0.1), 0)
		add({ name = "Roll", shape = "Cylinder", size = Vector3.new(0.78, 0.19, 0.19), cf = cf, color = vary(Color3.fromRGB(218, 152, 62), 0.05, r), mat = Enum.Material.Sand, bite = 4 - i })
		for _, x in ipairs({ -0.4, 0.4 }) do
			add({ name = "RollEnd", shape = "Cylinder", size = Vector3.new(0.04, 0.16, 0.16), cf = cf * CFrame.new(x, 0, 0), color = Color3.fromRGB(175, 105, 35), bite = 4 - i })
		end
	end
	-- sweet chili dip
	add({ name = "DipBowl", shape = "Cylinder", size = Vector3.new(0.12, 0.34, 0.34), cf = CFrame.new(0.4, 0.07, 0.38) * UP, color = Color3.fromRGB(245, 245, 245) })
	add({ name = "Dip", shape = "Cylinder", size = Vector3.new(0.02, 0.27, 0.27), cf = CFrame.new(0.4, 0.13, 0.38) * UP, color = Color3.fromRGB(210, 60, 40), refl = 0.2 })
end

FOOD_BUILDERS.Siopao = function(add, r)
	add({ name = "Paper", size = Vector3.new(0.8, 0.02, 0.8), cf = CFrame.new(0, 0, 0), color = Color3.fromRGB(245, 240, 225) })
	-- the asado filling shows when you bite into the bun
	add({ name = "Filling", shape = "Ball", size = Vector3.new(0.42, 0.28, 0.42), cf = CFrame.new(0, 0.26, 0), color = Color3.fromRGB(150, 60, 35), bite = 3 })
	add({ name = "Bun", shape = "Ball", size = Vector3.new(0.86, 0.6, 0.86), cf = CFrame.new(0, 0.28, 0), color = Color3.fromRGB(252, 247, 236), shrink = true, bite = 3 })
	add({ name = "RedDot", shape = "Cylinder", size = Vector3.new(0.02, 0.12, 0.12), cf = CFrame.new(0, 0.585, 0) * UP, color = Color3.fromRGB(220, 40, 50), bite = 1 })
end

FOOD_BUILDERS.KwekKwek = function(add, r)
	-- a paper cup of orange battered quail eggs
	add({ name = "Cup", shape = "Cylinder", size = Vector3.new(0.45, 0.55, 0.55), cf = CFrame.new(0, 0.1, 0) * UP, color = Color3.fromRGB(250, 250, 250) })
	add({ name = "CupStripe", shape = "Cylinder", size = Vector3.new(0.1, 0.565, 0.565), cf = CFrame.new(0, 0.18, 0) * UP, color = Color3.fromRGB(220, 50, 60) })
	for i = 1, 6 do
		local a = (i / 6) * TAU
		local rad = i <= 4 and 0.13 or 0.03
		add({ name = "Egg", shape = "Ball", size = Vector3.new(0.24, 0.2, 0.22), cf = CFrame.new(math.cos(a) * rad, 0.38 + (i > 4 and 0.12 or 0), math.sin(a) * rad),
			color = vary(Color3.fromRGB(245, 122, 30), 0.06, r), mat = Enum.Material.Sand, bite = 3 - math.floor((i - 1) / 2) })
	end
	for _, x in ipairs({ -0.08, 0.1 }) do
		add({ name = "Skewer", shape = "Cylinder", size = Vector3.new(0.7, 0.03, 0.03), cf = CFrame.new(x, 0.5, 0.05) * UP * CFrame.Angles(0.2 * x * 10, 0, 0), color = Color3.fromRGB(215, 190, 140) })
	end
end

FOOD_BUILDERS.Fishball = function(add, r)
	stick(add, 1.6)
	-- five fishballs with sweet brown sauce, two go per bite
	for i = 1, 5 do
		add({ name = "Fishball", shape = "Ball", size = Vector3.new(0.25, 0.25, 0.25), cf = CFrame.new(0, 1.12 - (i - 1) * 0.23, 0),
			color = vary(Color3.fromRGB(205, 155, 85), 0.07, r), mat = Enum.Material.Sand, bite = math.min(3, math.floor((i - 1) / 2) + 1) })
		add({ name = "Sauce", shape = "Ball", size = Vector3.new(0.1, 0.07, 0.08), cf = CFrame.new(r:NextNumber(-0.06, 0.06), 1.2 - (i - 1) * 0.23, -0.1),
			color = Color3.fromRGB(110, 50, 25), refl = 0.3, bite = math.min(3, math.floor((i - 1) / 2) + 1) })
	end
end

FOOD_BUILDERS.Palamig = function(add, r)
	-- a clear cup of sago't gulaman with a straw; the drink goes down each sip
	add({ name = "Cup", shape = "Cylinder", size = Vector3.new(1.0, 0.52, 0.52), cf = CFrame.new(0, 0.42, 0) * UP, color = Color3.fromRGB(240, 248, 255), t = 0.7 })
	add({ name = "Liquid", shape = "Cylinder", size = Vector3.new(0.84, 0.47, 0.47), cf = CFrame.new(0, 0.36, 0) * UP, color = Color3.fromRGB(165, 105, 45), t = 0.15, drink = true })
	for i = 1, 8 do
		local a, rad = r:NextNumber(0, TAU), r:NextNumber(0.05, 0.17)
		add({ name = "Sago", shape = "Ball", size = Vector3.new(0.09, 0.09, 0.09), cf = CFrame.new(math.cos(a) * rad, r:NextNumber(0.0, 0.2), math.sin(a) * rad), color = Color3.fromRGB(40, 30, 30), refl = 0.2 })
	end
	for i = 1, 5 do
		local a, rad = r:NextNumber(0, TAU), r:NextNumber(0.05, 0.16)
		add({ name = "Gulaman", size = Vector3.new(0.1, 0.1, 0.1), cf = CFrame.new(math.cos(a) * rad, r:NextNumber(0.1, 0.35), math.sin(a) * rad) * CFrame.Angles(r:NextNumber(0, TAU), r:NextNumber(0, TAU), 0),
			color = (i % 2 == 0) and Color3.fromRGB(200, 50, 60) or Color3.fromRGB(90, 170, 90), t = 0.2 })
	end
	add({ name = "Lid", shape = "Ball", size = Vector3.new(0.54, 0.2, 0.54), cf = CFrame.new(0, 0.92, 0), color = Color3.fromRGB(240, 248, 255), t = 0.65 })
	add({ name = "Straw", shape = "Cylinder", size = Vector3.new(1.1, 0.07, 0.07), cf = CFrame.new(0.06, 1.0, 0) * UP * CFrame.Angles(0.15, 0, 0), color = Color3.fromRGB(230, 60, 70) })
end

-- fridge drinks: a can or a bottle in its own color
local function canBuilder(d)
	return function(add, r)
		local SILVER = Color3.fromRGB(200, 205, 212)
		add({ name = "Can", shape = "Cylinder", size = Vector3.new(0.78, 0.44, 0.44), cf = CFrame.new(0, 0.39, 0) * UP, color = d.Color, mat = Enum.Material.Metal, refl = 0.15 })
		add({ name = "Stripe", shape = "Cylinder", size = Vector3.new(0.14, 0.445, 0.445), cf = CFrame.new(0, 0.44, 0) * UP, color = Color3.fromRGB(250, 250, 250) })
		add({ name = "TopRim", shape = "Cylinder", size = Vector3.new(0.05, 0.4, 0.4), cf = CFrame.new(0, 0.8, 0) * UP, color = SILVER, mat = Enum.Material.Metal })
		add({ name = "BottomRim", shape = "Cylinder", size = Vector3.new(0.05, 0.4, 0.4), cf = CFrame.new(0, 0.0, 0) * UP, color = SILVER, mat = Enum.Material.Metal })
		add({ name = "PullTab", size = Vector3.new(0.12, 0.02, 0.06), cf = CFrame.new(0.06, 0.835, 0), color = SILVER, mat = Enum.Material.Metal })
	end
end
local function bottleBuilder(d)
	return function(add, r)
		add({ name = "Bottle", shape = "Cylinder", size = Vector3.new(0.9, 0.42, 0.42), cf = CFrame.new(0, 0.45, 0) * UP, color = Color3.fromRGB(235, 245, 250), t = 0.6, refl = 0.1 })
		add({ name = "Liquid", shape = "Cylinder", size = Vector3.new(0.78, 0.38, 0.38), cf = CFrame.new(0, 0.4, 0) * UP, color = d.Liquid or d.Color, t = 0.15, drink = true })
		add({ name = "Label", shape = "Cylinder", size = Vector3.new(0.32, 0.43, 0.43), cf = CFrame.new(0, 0.42, 0) * UP, color = d.Color })
		add({ name = "Shoulder", shape = "Ball", size = Vector3.new(0.42, 0.26, 0.42), cf = CFrame.new(0, 0.9, 0), color = Color3.fromRGB(235, 245, 250), t = 0.6 })
		add({ name = "Neck", shape = "Cylinder", size = Vector3.new(0.22, 0.18, 0.18), cf = CFrame.new(0, 1.07, 0) * UP, color = Color3.fromRGB(235, 245, 250), t = 0.5 })
		add({ name = "Cap", shape = "Cylinder", size = Vector3.new(0.1, 0.2, 0.2), cf = CFrame.new(0, 1.2, 0) * UP, color = d.Color })
	end
end
for _, d in ipairs(DRINKS) do
	FOOD_BUILDERS[d.Id] = d.Kind == "Can" and canBuilder(d) or bottleBuilder(d)
end

local STICK_FOODS = { BananaCue = true, Fishball = true }

local function makeFoodTool(player, food)
	local tool = Instance.new("Tool")
	tool.Name = food.Name
	tool.ToolTip = "Press EAT (or click) to eat!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("CanteenFood", food.Id)
	tool:SetAttribute("Bites", BITES)
	if food.Fridge then
		tool:SetAttribute("IsDrink", true)
		tool.ToolTip = "Press DRINK (or click) to drink!"
	end
	-- dishes sit on top of the hand; sticks are held at the bottom
	tool.GripPos = STICK_FOODS[food.Id] and Vector3.new(0, 0, 0) or Vector3.new(0, -0.12, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool

	-- smaller avatars get a smaller plate
	local char = player.Character
	local s = 1
	if char then
		local ok, size = pcall(function() return char:GetExtentsSize() end)
		if ok then s = math.clamp(size.Y / 5.2, 0.6, 1.1) end
	end
	tool:SetAttribute("FoodScale", s)

	local function add(info)
		local p = Instance.new("Part")
		p.Name = info.name or "Piece"
		p.Shape = Enum.PartType[info.shape or "Block"]
		p.Size = info.size * s
		p.Color = info.color
		p.Material = info.mat or Enum.Material.SmoothPlastic
		p.Transparency = info.t or 0
		p.Reflectance = info.refl or 0
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		local cf = info.cf or CFrame.new()
		cf = CFrame.new(cf.Position * s) * cf.Rotation
		p.CFrame = handle.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0 = handle
		w.Part1 = p
		w.C0 = cf
		w.Parent = p
		if info.bite then p:SetAttribute("GoneAfterBite", info.bite) end
		if info.shrink then p:SetAttribute("Shrink", true) end
		if info.drink then p:SetAttribute("Drink", true) end
		p.Parent = tool
		return p
	end
	local build = FOOD_BUILDERS[food.Id]
	if build then build(add, Random.new(#food.Id * 7919)) end

	-- one click (or the Eat button) eats the whole thing
	tool.Activated:Connect(function() startEating(player, tool) end)
	return tool
end

-- what happens to the food after each bite
local function takeBite(tool, bite)
	for _, p in ipairs(tool:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "Handle" then
			local gone = p:GetAttribute("GoneAfterBite")
			if gone and bite >= gone then
				p.Transparency = 1
			elseif p:GetAttribute("Shrink") then
				local w = p:FindFirstChildOfClass("Weld")
				local bottom = w and (w.C0.Position.Y - p.Size.Y / 2)
				p.Size = p.Size * 0.78
				if w then w.C0 = CFrame.new(w.C0.Position.X, bottom + p.Size.Y / 2, w.C0.Position.Z) * w.C0.Rotation end
			elseif p:GetAttribute("Drink") then
				-- an upright cylinder: its height is Size.X; keep the bottom in place
				local w = p:FindFirstChildOfClass("Weld")
				local h = p.Size.X
				local newH = bite >= BITES and 0.02 or h * 0.6
				p.Size = Vector3.new(newH, p.Size.Y, p.Size.Z)
				if w then
					local pos = w.C0.Position
					w.C0 = CFrame.new(pos.X, pos.Y - h / 2 + newH / 2, pos.Z) * w.C0.Rotation
				end
				if bite >= BITES then p.Transparency = 1 end
			end
		end
	end
end

-- Eating ---------------------------------------------------------------------
-- For each bite the right hand brings the food up to the mouth. This uses an
-- IKControl (Roblox's built-in arm reaching), which works on R15 and R6 avatars of
-- any size, and everyone nearby sees it too.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local function mouthTarget(char, s)
	local head = char:FindFirstChild("Head")
	if not head then return nil end
	local a = head:FindFirstChild("CanteenMouth") or Instance.new("Attachment")
	a.Name = "CanteenMouth"
	-- just under the chin and a little in front, so the food reaches the mouth
	a.Position = Vector3.new(0.05 * s, -head.Size.Y * 0.45, -head.Size.Z * 0.5 - 0.3 * s)
	a.Parent = head
	return a
end

local function makeEatIK(char, hum, s)
	local upper = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local grip = hand and hand:FindFirstChild("RightGripAttachment")
	local target = mouthTarget(char, s)
	if not (upper and grip and target) then return nil end
	local old = hum:FindFirstChild("CanteenEatIK")
	if old then old:Destroy() end
	local ik = Instance.new("IKControl")
	ik.Name = "CanteenEatIK"
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upper
	ik.EndEffector = grip
	ik.Target = target
	ik.Weight = 0
	ik.SmoothTime = 0.05
	ik.Priority = 5
	ik.Parent = hum
	return ik
end

-- crumbs (or drops for drinks) at the mouth for each bite
local function crumbs(char, food)
	local head = char:FindFirstChild("Head")
	local a = head and head:FindFirstChild("CanteenMouth")
	if not a then return end
	local e = a:FindFirstChild("Crumbs")
	if not e then
		e = Instance.new("ParticleEmitter")
		e.Name = "Crumbs"
		e.Enabled = false
		e.Lifetime = NumberRange.new(0.4, 0.7)
		e.Speed = NumberRange.new(1.5, 3)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = Vector3.new(0, -12, 0)
		e.Size = NumberSequence.new(0.08)
		e.Parent = a
	end
	e.Color = ColorSequence.new((food.Fridge and (food.Liquid or food.Color)) or (food.Id == "Palamig" and Color3.fromRGB(165, 105, 45)) or Color3.fromRGB(225, 170, 90))
	e:Emit(6)
end

local eating = {}
function startEating(player, tool)
	if eating[player] or not tool.Parent or tool.Parent ~= player.Character then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local food = getFood(tool:GetAttribute("CanteenFood"))
	if not (hum and food) then return end
	eating[player] = true
	tool:SetAttribute("Eating", true)
	local ik = makeEatIK(char, hum, tool:GetAttribute("FoodScale") or 1)
	-- while the hand is up, turn the food in the hand so the plate or cup stays level
	local baseGrip = tool.Grip
	local root = char:FindFirstChild("HumanoidRootPart")
	local gripAtt = ik and ik.EndEffector
	local level = ik and root and gripAtt and RunService.Heartbeat:Connect(function()
		if not (ik.Parent and gripAtt.Parent and tool.Parent) then return end
		local g = gripAtt.WorldCFrame
		local want = CFrame.new(g.Position) * root.CFrame.Rotation * baseGrip:Inverse()
		tool.Grip = baseGrip:Lerp(want:Inverse() * g, ik.Weight)
	end)
	for bite = 1, BITES do
		if tool.Parent ~= char then break end
		if ik then TweenService:Create(ik, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { Weight = 1 }):Play() end
		task.wait(0.5)
		takeBite(tool, bite)
		crumbs(char, food)
		tool:SetAttribute("Bites", BITES - bite)
		task.wait(0.35)
		if ik then TweenService:Create(ik, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { Weight = 0 }):Play() end
		task.wait(0.55)
	end
	if level then level:Disconnect() end
	if tool.Parent then tool.Grip = baseGrip end
	if ik then ik:Destroy() end
	eating[player] = nil
	if tool.Parent ~= char then
		-- put away before finishing: keep the food for later
		if tool.Parent then tool:SetAttribute("Eating", false) end
		return
	end
	-- finished eating!
	local seated = hum.SeatPart and hum.SeatPart:IsDescendantOf(tables)
	give(player, "Foods", food.Id)
	if seated then give(player, "TableMeals", 1) end
	if food.Fridge then
		toast:FireClient(player, "Ahh, refreshing! You finished your " .. food.Name .. ". 😎")
		tool:Destroy()
		return
	end
	toast:FireClient(player, seated and ("Busog! You finished your " .. food.Name .. " at the table. 😋")
		or ("Busog! You finished your " .. food.Name .. ". Sit at a table next time for Kain Tayo!"))
	tool:Destroy()
end

eatEvent.OnServerEvent:Connect(function(player)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool and tool:GetAttribute("CanteenFood") then startEating(player, tool) end
end)
Players.PlayerRemoving:Connect(function(player) eating[player] = nil end)

local lastOrder = {}
orderEvent.OnServerEvent:Connect(function(player, foodId, ladyName)
	if typeof(foodId) ~= "string" then return end
	local food = getFood(foodId)
	if not food then return end
	if food.Fridge and not nearFridge(player) then
		toast:FireClient(player, "Go to the Ice Cold Drinks fridge to get a drink!")
		return
	elseif not food.Fridge and not nearCounter(player) then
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

	if food.Fridge then
		toast:FireClient(player, food.Emoji .. " " .. food.Name .. " is in your hand. Press DRINK (or click) to drink it!")
		return
	end
	give(player, "FoodOrders", 1)
	local bubble = (typeof(ladyName) == "string" and ladyBubbles[ladyName]) or ladyBubbles[LADIES[1].Name]
	say(bubble, "Here's your " .. food.Name .. "! Enjoy, " .. player.DisplayName .. "!", 4)
	toast:FireClient(player, food.Emoji .. " " .. food.Name .. " is in your hand. Press EAT (or click) to eat it!")
end)

Players.PlayerRemoving:Connect(function(player) lastOrder[player] = nil end)

-- "Get a Drink" at the Ice Cold Drinks fridge (opens the drinks menu) -------
do
	local spot = Instance.new("Part")
	spot.Name = "FridgePromptSpot"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Transparency = 1
	spot.Size = Vector3.new(0.2, 0.2, 0.2)
	spot.Position = FRIDGE_FRONT
	spot.Parent = npcFolder
	local p = Instance.new("ProximityPrompt")
	p.Name = "DrinkPrompt"
	p.ActionText = "Get a Drink"
	p.ObjectText = "Ice Cold Drinks"
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Parent = spot
	p.Triggered:Connect(function(player)
		openMenu:FireClient(player, "Ice Cold Drinks", "Drinks")
	end)
end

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
