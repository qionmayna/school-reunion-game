--[[
  GuidanceServer  (Script in ServerScriptService)
  Runs the Guidance Office (built by ServerStorage > MapTools > GuidanceRoom):

  MEMORY CHECK (the game)
    Talk to Ma'am Grace, the guidance counselor, and press E ("Memory Check").
    She asks 5 "Remember when...?" questions about Filipino school days.
    Pick 1 of 4 answers within 20 seconds. 4 or 5 right = you pass!
    Titles: Memory Keeper (20 right answers), Guidance Graduate (pass 3 times).
    The "Top Memory Keepers" board shows who has the most right answers today.

  SLAM BOOK
    At the table in the Slam Book Corner, press E ("Write in Slam Book").
    Pick your answers (favorite subject, dream job, merienda, best memory,
    message to the batch). Your page shows on the Slam Book Wall for everyone.
    Title: Slam Book Star (write 3 times).

  Talks to the player's screen through ReplicatedStorage > Guidance > GuidanceEvent
  (StarterPlayerScripts > GuidanceClient draws the windows).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local room = workspace:WaitForChild("School"):WaitForChild("Classrooms"):WaitForChild("GuidanceRoom", 30)
if not room then
	warn("[Guidance] no GuidanceRoom in the map, run MapTools > GuidanceRoom first")
	return
end
local office = room:WaitForChild("Office")
local slamCorner = room:WaitForChild("SlamCorner")

local folder = ReplicatedStorage:FindFirstChild("Guidance") or Instance.new("Folder")
folder.Name = "Guidance"
folder.Parent = ReplicatedStorage
local remote = folder:FindFirstChild("GuidanceEvent") or Instance.new("RemoteEvent")
remote.Name = "GuidanceEvent"
remote.Parent = folder

local award = ServerStorage:WaitForChild("LegendsAward", 30)
local function give(player, kind, value)
	if award then award:Fire(player, kind, value) end
end

local QUESTIONS_PER_ROUND = 5
local ANSWER_TIME = 20
local PASS_SCORE = 4
local MAX_DISTANCE = 45        -- leave the office and the quiz stops

------------------------------------------------------------------------
-- The questions. The first choice is always the right one
-- (the choices are shuffled before they are shown).
------------------------------------------------------------------------
local QUESTIONS = {
	{ "Every Monday morning, the whole school lined up for the...", { "Flag Ceremony", "Field Trip", "Fire Drill", "Foundation Day" } },
	{ "What is the name of the Philippine national anthem?", { "Lupang Hinirang", "Bayan Ko", "Pilipinas Kong Mahal", "Ako ay Pilipino" } },
	{ "How much paper did the teacher ask for a short quiz?", { "1/4 sheet of pad paper", "A whole notebook", "Bond paper", "Cartolina" } },
	{ "In Tumbang Preso, what do you throw to knock down the can?", { "Your slipper", "A ball", "A stone", "Your bag" } },
	{ "Which game is played by jumping over a stretched rubber band?", { "Chinese Garter", "Patintero", "Luksong Tinik", "Sipa" } },
	{ "In Patintero, what do the taggers guard?", { "The lines", "A flag", "A can", "The ball" } },
	{ "What do you call the short break between classes?", { "Recess", "Dismissal", "Homeroom", "Assembly" } },
	{ "Turon is a banana wrapped in...", { "Lumpia wrapper", "Banana leaf", "Bread", "Rice paper" } },
	{ "What snack is skewered and dipped in sweet or spicy sauce outside the school gate?", { "Fishball", "Pandesal", "Halo-halo", "Puto" } },
	{ "What do Filipinos call a close group of friends?", { "Barkada", "Kapitbahay", "Kumare", "Pamilya" } },
	{ "What does \"Kain tayo!\" mean?", { "Let's eat!", "Let's go home!", "Let's study!", "Let's play!" } },
	{ "What is the Filipino word for classmate?", { "Kaklase", "Kaibigan", "Kapatid", "Kababata" } },
	{ "What is the Filipino word for teacher?", { "Guro", "Mag-aaral", "Punong-guro", "Kawal" } },
	{ "Who do you visit at school when you need advice?", { "The guidance counselor", "The security guard", "The canteen lady", "The janitor" } },
	{ "What is the national flower of the Philippines?", { "Sampaguita", "Gumamela", "Rose", "Santan" } },
	{ "At a reunion, what does your \"batch\" mean?", { "The year you graduated", "Your section", "Your barkada", "Your favorite subject" } },
	{ "What do graduates throw in the air after the ceremony?", { "Their caps", "Their diplomas", "Their shoes", "Flowers" } },
	{ "What does \"JS Prom\" stand for?", { "Junior-Senior Prom", "Just Smile Prom", "June School Prom", "Junior Student Prom" } },
	{ "Intramurals are...", { "Sports games between classes", "Final exams", "A school play", "A field trip" } },
	{ "In Sipa, what do you keep in the air with your feet?", { "A washer with a tassel", "A basketball", "A shuttlecock", "A tennis ball" } },
	{ "What is \"Pabitin\" at a party?", { "Prizes hanging from a frame you jump for", "A dance contest", "A spelling game", "A singing contest" } },
	{ "What is the Filipino name of hide-and-seek?", { "Taguan", "Habulan", "Agawan Base", "Luksong Baka" } },
	{ "What pledge did we recite after the anthem in the morning?", { "Panatang Makabayan", "Lupang Hinirang", "Pledge of Allegiance", "Ama Namin" } },
	{ "What book has everyone's photos and messages from your graduating batch?", { "The yearbook", "The slam book", "The class record", "The dictionary" } },
	{ "What did we write our crush and favorite things in, and pass around the class?", { "A slam book", "A yearbook", "A diary", "A test paper" } },
	{ "\"Sir, pa-CR po!\" means you are asking to go to the...", { "Comfort room", "Canteen", "Clinic", "Library" } },
}

local RIGHT_LINES = { "Tama! You still remember!", "Ang galing! Correct!", "Yes! Very good, anak!", "Correct! Legend ka talaga!" }
local WRONG_LINES = { "Sayang! The answer is: %s", "Hala! It was: %s", "Almost! The right one is: %s" }

------------------------------------------------------------------------
-- Ma'am Grace, the guidance counselor
------------------------------------------------------------------------
local npcFolder = Instance.new("Folder")
npcFolder.Name = "GuidanceNPC"
npcFolder.Parent = room

local function pick(list) return list[math.random(1, #list)] end

local function deco(parent, name, size, cf, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local bubble
local counselorRoot

local function say(line, seconds)
	if not bubble then return end
	bubble.Text = line
	bubble.Visible = true
	local token = (bubble:GetAttribute("Token") or 0) + 1
	bubble:SetAttribute("Token", token)
	task.delay(seconds or 4, function()
		if bubble and bubble:GetAttribute("Token") == token then bubble.Visible = false end
	end)
end

local function makeCounselor()
	local spot = office:WaitForChild("CounselorSpot")
	local desc = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(214, 168, 128)
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = Color3.fromRGB(60, 140, 140)       -- teal blazer
	desc.LeftLegColor = Color3.fromRGB(45, 45, 60)
	desc.RightLegColor = Color3.fromRGB(45, 45, 60)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[Guidance] could not make Ma'am Grace: " .. tostring(model))
		return
	end
	model.Name = "Ma'am Grace"
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.CanCollide = false; d.CanTouch = false end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local height = hum.HipHeight + root.Size.Y / 2
	local base = spot.CFrame - Vector3.new(0, spot.Size.Y / 2, 0)
	model:PivotTo(base + Vector3.new(0, height, 0))
	root.Anchored = true
	model.Parent = npcFolder
	task.wait()

	local head = model:FindFirstChild("Head")
	if head then
		local hcf, hs = head.CFrame, head.Size
		local hairColor = Color3.fromRGB(40, 28, 22)
		local top = deco(model, "Hair", Vector3.new(hs.X * 1.12, hs.Y * 0.55, hs.Z * 1.12), hcf * CFrame.new(0, hs.Y * 0.42, hs.Z * 0.04), hairColor, Enum.PartType.Ball)
		weld(head, top)
		-- hair in a neat bun
		local bun = deco(model, "HairBun", Vector3.new(hs.X * 0.5, hs.X * 0.5, hs.X * 0.5), hcf * CFrame.new(0, hs.Y * 0.35, hs.Z * 0.55), hairColor, Enum.PartType.Ball)
		weld(head, bun)
		-- glasses
		for _, x in ipairs({ -1, 1 }) do
			local lens = deco(model, "Glasses", Vector3.new(hs.X * 0.3, hs.Y * 0.22, 0.05), hcf * CFrame.new(x * hs.X * 0.2, hs.Y * 0.08, -hs.Z / 2 - 0.03), Color3.fromRGB(30, 30, 30))
			lens.Transparency = 0.3
			weld(head, lens)
		end
		local bridge = deco(model, "GlassesBridge", Vector3.new(hs.X * 0.12, 0.05, 0.05), hcf * CFrame.new(0, hs.Y * 0.1, -hs.Z / 2 - 0.03), Color3.fromRGB(30, 30, 30))
		weld(head, bridge)
	end
	-- ID lace and clipboard
	local upper = model:FindFirstChild("UpperTorso")
	if upper then
		local id = deco(model, "IDCard", Vector3.new(0.45, 0.6, 0.05), upper.CFrame * CFrame.new(0.25, -0.2, -upper.Size.Z / 2 - 0.05), Color3.fromRGB(250, 250, 250))
		weld(upper, id)
	end
	local hand = model:FindFirstChild("LeftHand")
	if hand then
		local board = deco(model, "Clipboard", Vector3.new(0.1, 1.2, 0.9), hand.CFrame * CFrame.new(0.1, -0.2, -0.3), Color3.fromRGB(150, 100, 60))
		weld(hand, board)
	end

	-- name tag and speech bubble
	local bb = Instance.new("BillboardGui")
	bb.Name = "NPCTag"
	bb.Size = UDim2.fromScale(7, 2.4)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = 60
	bb.Parent = head
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.3)
	name.Position = UDim2.fromScale(0, 0.7)
	name.BackgroundTransparency = 1
	name.Text = "Ma'am Grace (Guidance Counselor)"
	name.TextScaled = true
	name.Font = Enum.Font.FredokaOne
	name.TextColor3 = Color3.fromRGB(150, 235, 220)
	name.TextStrokeTransparency = 0.4
	name.Parent = bb
	bubble = Instance.new("TextLabel")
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

	-- idle animation
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local a = Instance.new("Animation")
	a.AnimationId = "rbxassetid://507766388"
	local okA, idle = pcall(function() return animator:LoadAnimation(a) end)
	if okA and idle then idle.Looped = true; idle:Play() end

	counselorRoot = root
	return root
end

------------------------------------------------------------------------
-- Memory Check (the quiz)
------------------------------------------------------------------------
local sessions = {}      -- [player] = { answer = number?, token = number }
local todayRight = {}    -- [player name] = right answers this server
local board = office:WaitForChild("MemoryBoard"):FindFirstChildWhichIsA("SurfaceGui"):WaitForChild("Board")

local function refreshBoard()
	local list = {}
	for name, n in pairs(todayRight) do table.insert(list, { name = name, n = n }) end
	table.sort(list, function(a, b) return a.n > b.n end)
	for i = 1, 5 do
		local row = board:FindFirstChild("Row" .. i)
		if row then
			local e = list[i]
			row.Text = e and string.format("%d.  %s  -  %d", i, e.name, e.n) or (i .. ".  ---")
		end
	end
end

local function shuffle(t)
	for i = #t, 2, -1 do
		local j = math.random(1, i)
		t[i], t[j] = t[j], t[i]
	end
	return t
end

local function tooFar(player)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not counselorRoot then return true end
	return (hrp.Position - counselorRoot.Position).Magnitude > MAX_DISTANCE
end

local function runQuiz(player)
	if sessions[player] then return end
	local session = { token = 0 }
	sessions[player] = session
	say("Kumusta, " .. player.DisplayName .. "! Let's see how much you remember from school days...", 5)

	-- pick 5 different questions
	local order = {}
	for i = 1, #QUESTIONS do order[i] = i end
	shuffle(order)

	local score = 0
	for n = 1, QUESTIONS_PER_ROUND do
		if sessions[player] ~= session or not player.Parent then return end
		local q = QUESTIONS[order[n]]
		local choices = {}
		for i, c in ipairs(q[2]) do choices[i] = { text = c, right = (i == 1) } end
		shuffle(choices)
		local rightIndex = 1
		local texts = {}
		for i, c in ipairs(choices) do
			texts[i] = c.text
			if c.right then rightIndex = i end
		end

		session.answer = nil
		session.token += 1
		remote:FireClient(player, "Question", { n = n, total = QUESTIONS_PER_ROUND, text = q[1], choices = texts, time = ANSWER_TIME })
		local deadline = os.clock() + ANSWER_TIME + 0.5
		while session.answer == nil and os.clock() < deadline do
			task.wait(0.1)
			if sessions[player] ~= session or not player.Parent then return end
			if tooFar(player) then
				sessions[player] = nil
				remote:FireClient(player, "Cancel", "You left the Guidance Office. Talk to Ma'am Grace to try again!")
				return
			end
		end
		local right = session.answer == rightIndex
		if right then
			score += 1
			todayRight[player.DisplayName] = (todayRight[player.DisplayName] or 0) + 1
			give(player, "MemoryCorrect", 1)
		end
		local line = right and pick(RIGHT_LINES) or string.format(pick(WRONG_LINES), texts[rightIndex])
		if session.answer == nil then line = "Time's up! The answer is: " .. texts[rightIndex] end
		remote:FireClient(player, "Result", { right = right, answer = rightIndex, picked = session.answer, line = line, score = score })
		task.wait(2.4)
	end
	refreshBoard()

	give(player, "MemoryRounds", 1)   -- finished a round (a pageant daily task)
	local passed = score >= PASS_SCORE
	if passed then give(player, "MemoryPasses", 1) end
	local line
	if score == QUESTIONS_PER_ROUND then
		line = "Perfect! Ikaw na talaga ang Legend ng batch!"
	elseif passed then
		line = "Ang galing! You passed with flying colors."
	elseif score >= 2 then
		line = "Not bad! Memories come back slowly. Try again, anak!"
	else
		line = "Hala! Did you even go to class? Hehe. Try again!"
	end
	say(player.DisplayName .. ": " .. score .. "/" .. QUESTIONS_PER_ROUND .. "! " .. line, 6)
	remote:FireClient(player, "Done", { score = score, total = QUESTIONS_PER_ROUND, passed = passed, line = line })
	sessions[player] = nil
end

------------------------------------------------------------------------
-- Slam book
------------------------------------------------------------------------
local SLAM = {
	{ Key = "Subject", Q = "Favorite subject", Options = { "Math", "English", "Science", "Filipino", "MAPEH", "Recess!" } },
	{ Key = "Dream",   Q = "Dream job back then", Options = { "Doctor", "Teacher", "Pilot", "Artista", "Engineer", "Seaman" } },
	{ Key = "Snack",   Q = "Favorite merienda", Options = { "Turon", "Fishball", "Banana Cue", "Kwek-Kwek", "Siopao", "Pancit" } },
	{ Key = "Memory",  Q = "Best school memory", Options = { "Field trip", "JS Prom", "Intramurals", "Graduation", "Recess with barkada", "Flag ceremony" } },
	{ Key = "Message", Q = "Message to the batch", Options = { "Miss you all!", "Walang iwanan!", "Batch forever!", "Kita-kits ulit!", "Mahal ko kayo!", "Legends never graduate!" } },
}
local slamEntries = {}   -- newest first: { userId, text }
local lastSlam = {}      -- [player] = time

local slamBoards = {}
for _, n in ipairs({ "SlamWall1", "SlamWall2" }) do
	local b = slamCorner:WaitForChild(n):FindFirstChildWhichIsA("SurfaceGui"):WaitForChild("Board")
	table.insert(slamBoards, b)
end

local function refreshSlam()
	for i = 1, 12 do
		local b = slamBoards[math.floor((i - 1) / 6) + 1]
		local row = b and b:FindFirstChild("Entry" .. ((i - 1) % 6 + 1))
		if row then
			local e = slamEntries[i]
			row.Text = e and e.text or (i == 1 and "Be the first to sign the slam book!" or "")
		end
	end
end
refreshSlam()

local function slamPrompt()
	local spot = slamCorner:WaitForChild("SlamBookSpot")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SlamPrompt"
	prompt.ActionText = "Write in Slam Book"
	prompt.ObjectText = "Slam Book"
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		local qs = {}
		for i, s in ipairs(SLAM) do qs[i] = { q = s.Q, options = s.Options } end
		remote:FireClient(player, "SlamOpen", qs)
	end)
end

local function submitSlam(player, picks)
	if type(picks) ~= "table" then return end
	local now = os.clock()
	if lastSlam[player] and now - lastSlam[player] < 15 then
		remote:FireClient(player, "Toast", "Wait a moment before writing again.")
		return
	end
	local parts = {}
	for i, s in ipairs(SLAM) do
		local idx = tonumber(picks[i])
		if not idx or idx ~= math.floor(idx) or idx < 1 or idx > #s.Options then
			remote:FireClient(player, "Toast", "Pick one answer for every question.")
			return
		end
		parts[i] = s.Options[idx]
	end
	lastSlam[player] = now
	local text = string.format("%s: Fav subject %s · Dream job %s · Merienda %s · Best memory %s · \"%s\"",
		player.DisplayName, parts[1], parts[2], parts[3], parts[4], parts[5])
	-- one page per batchmate: a new page replaces your old one
	for i = #slamEntries, 1, -1 do
		if slamEntries[i].userId == player.UserId then table.remove(slamEntries, i) end
	end
	table.insert(slamEntries, 1, { userId = player.UserId, text = text })
	while #slamEntries > 12 do table.remove(slamEntries) end
	refreshSlam()
	give(player, "SlamEntries", 1)
	remote:FireClient(player, "SlamDone", "Your page is on the Slam Book Wall!")
end

------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------
remote.OnServerEvent:Connect(function(player, kind, data)
	if kind == "Answer" then
		local s = sessions[player]
		if s and s.answer == nil and type(data) == "number" and data >= 1 and data <= 4 and data == math.floor(data) then
			s.answer = data
		end
	elseif kind == "Quit" then
		if sessions[player] then
			sessions[player] = nil
			say("Okay, " .. player.DisplayName .. "! Come back anytime.", 3)
		end
	elseif kind == "Slam" then
		submitSlam(player, data)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
	lastSlam[player] = nil
end)

local root = makeCounselor()
if root then
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MemoryPrompt"
	prompt.ActionText = "Memory Check"
	prompt.ObjectText = "Ma'am Grace"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		if sessions[player] then return end
		task.spawn(runQuiz, player)
	end)

	local TALK = {
		"Welcome back! Remember when you were sent here for being noisy? Hehe.",
		"Kumusta na? I'm so proud of all of you, batch!",
		"Take your time. Memories are treasures, anak.",
		"Have you signed the slam book next door?",
		"Your story matters. Never forget that!",
	}
	local talk = Instance.new("ProximityPrompt")
	talk.Name = "TalkPrompt"
	talk.ActionText = "Talk"
	talk.ObjectText = "Ma'am Grace"
	talk.KeyboardKeyCode = Enum.KeyCode.F
	talk.UIOffset = Vector2.new(0, 70)
	talk.MaxActivationDistance = 12
	talk.RequiresLineOfSight = false
	talk.Parent = root
	talk.Triggered:Connect(function(player)
		say(pick(TALK), 4)
	end)
end
slamPrompt()
refreshBoard()
