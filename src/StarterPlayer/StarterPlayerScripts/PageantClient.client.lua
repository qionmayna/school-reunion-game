--[[
  PageantClient  (LocalScript in StarterPlayerScripts)
  The "Muse & Escort of the Week" screen. It opens at the Ballot Booth
  (vote) and the Candidate Wall (run for it) on the pageant lawn.
  The server (PageantServer) checks everything; this only shows it.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local folder = ReplicatedStorage:WaitForChild("Pageant")
local Config = require(folder:WaitForChild("PageantConfig"))
local Request = folder:WaitForChild("PageantRequest")
local Event = folder:WaitForChild("PageantEvent")

local PLUM_DARK = Color3.fromRGB(46, 30, 52)
local PLUM = Color3.fromRGB(66, 44, 72)
local CHIP = Color3.fromRGB(84, 58, 88)
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 240, 220)
local MUTED = Color3.fromRGB(190, 170, 190)
local GREEN = Color3.fromRGB(60, 160, 90)
local GREY = Color3.fromRGB(110, 100, 112)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function label(props, parent)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or CREAM
	if not props.TextSize then props.TextScaled = true end
	return new("TextLabel", props, parent)
end

local function button(props, parent)
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or CREAM
	props.AutoButtonColor = true
	props.BorderSizePixel = 0
	local b = new("TextButton", props, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	return b
end

local function round(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, o)
end

local gui = new("ScreenGui", { Name = "PageantGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets }, player:WaitForChild("PlayerGui"))

------------------------------------------------------------------ toast
local toast = label({ Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.new(0, 520, 0, 44),
	BackgroundTransparency = 0.1, BackgroundColor3 = PLUM_DARK, TextSize = 17, TextWrapped = true, Visible = false, ZIndex = 20 }, gui)
round(toast, 12)
new("UIStroke", { Color = GOLD, Thickness = 2 }, toast)
new("UISizeConstraint", { MaxSize = Vector2.new(560, 80) }, toast)
local toastId = 0
local function say(text, seconds)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(seconds or 4, function()
		if toastId == id then toast.Visible = false end
	end)
end

------------------------------------------------------------------ coronation banner
local crownBanner = label({ Name = "Coronation", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0.8, 0, 0, 90),
	BackgroundTransparency = 0.05, BackgroundColor3 = Color3.fromRGB(120, 30, 50), Font = Enum.Font.GothamBlack, TextColor3 = GOLD,
	TextWrapped = true, Visible = false, ZIndex = 25 }, gui)
round(crownBanner, 16)
new("UIStroke", { Color = GOLD, Thickness = 3 }, crownBanner)
new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, crownBanner)
new("UISizeConstraint", { MaxSize = Vector2.new(900, 120) }, crownBanner)

------------------------------------------------------------------ main panel
local panel = new("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0.9, 0, 0.82, 0),
	BackgroundColor3 = PLUM_DARK, BorderSizePixel = 0, Visible = false, ZIndex = 5 }, gui)
round(panel, 16)
new("UIStroke", { Color = GOLD, Thickness = 2 }, panel)
new("UISizeConstraint", { MaxSize = Vector2.new(600, 560) }, panel)

label({ Name = "Title", Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -120, 0, 26), Font = Enum.Font.GothamBlack, TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Left, Text = "👑 MUSE & ESCORT OF THE WEEK" }, panel)
local sub = label({ Name = "Sub", Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -120, 0, 18), Font = Enum.Font.GothamMedium,
	TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, panel)
local closeBtn = button({ Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(84, 34),
	BackgroundColor3 = CHIP, TextSize = 16, Text = "Close" }, panel)

-- today's tasks
local taskBox = new("Frame", { Name = "Tasks", Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 0, 128), BackgroundColor3 = PLUM, BorderSizePixel = 0 }, panel)
round(taskBox, 12)
local taskHead = label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "TODAY'S TASKS: do any 1 to unlock your votes" }, taskBox)
local taskRows = {}
for i = 1, Config.TASKS_PER_DAY do
	taskRows[i] = label({ Position = UDim2.fromOffset(12, 6 + i * 24), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamMedium, Text = "" }, taskBox)
end
local voteLine = label({ Position = UDim2.fromOffset(12, 102), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold, TextColor3 = CREAM, Text = "" }, taskBox)

-- tabs
local tabs = {}
local tabBar = new("Frame", { Position = UDim2.fromOffset(12, 200), Size = UDim2.new(1, -24, 0, 36), BackgroundTransparency = 1 }, panel)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)
local TAB_LIST = { { "Muse", "Vote: Muse" }, { "Escort", "Vote: Escort" }, { "Run", "Run for it" } }
for i, t in ipairs(TAB_LIST) do
	tabs[t[1]] = button({ LayoutOrder = i, Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = CHIP, TextSize = 16, Text = t[2] }, tabBar)
end

local body = new("ScrollingFrame", { Name = "Body", Position = UDim2.fromOffset(12, 244), Size = UDim2.new(1, -24, 1, -256), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)

------------------------------------------------------------------ state
local state = nil
local currentTab = "Muse"
local mottoPick = 1
local stylePick = nil

local function refreshState()
	local ok, s = pcall(Request.InvokeServer, Request, "GetState")
	if ok and s then
		state = s
		mottoPick = s.motto or mottoPick
	end
	return state
end

local function drawTasks()
	if not state then return end
	sub.Text = "Week of " .. Config.WeekLabel(state.week) .. "  •  votes reset Saturday (in " .. Config.TimeLeft(state.endsAt) .. ")"
	for i, row in ipairs(taskRows) do
		local id = state.tasks[i]
		local t = id and Config.GetTask(id)
		if t then
			local done = state.done == id
			local extra = ""
			if t.Dance and not state.done then extra = "  (" .. math.min(state.dance or 0, Config.DANCE_SECONDS) .. "/" .. Config.DANCE_SECONDS .. "s)" end
			row.Text = (done and "✅  " or "⬜  ") .. t.Text .. extra
			row.TextColor3 = done and Color3.fromRGB(150, 230, 160) or CREAM
		else
			row.Text = ""
		end
	end
	if not state.canVote then
		voteLine.Text = "Your account is too new to vote. Come back in a few days!"
		voteLine.TextColor3 = MUTED
	elseif not state.done then
		voteLine.Text = "🔒 Votes locked: do 1 task above, then come back!"
		voteLine.TextColor3 = MUTED
	else
		voteLine.Text = "🗳 Muse vote: " .. (state.votedMuse and "used ✅" or "ready!") .. "     Escort vote: " .. (state.votedEscort and "used ✅" or "ready!")
		voteLine.TextColor3 = GOLD
	end
end

local function clearBody()
	for _, c in ipairs(body:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
end

local function note(text, order)
	return label({ LayoutOrder = order or 0, Size = UDim2.new(1, -8, 0, 40), TextWrapped = true, Font = Enum.Font.GothamMedium, TextColor3 = MUTED,
		TextSize = 15, TextScaled = false, Text = text }, body)
end

local drawTab

local function vote(cat, u, btn)
	btn.Text = "..."
	local ok, good, msg, s = pcall(Request.InvokeServer, Request, "Vote", cat, u)
	if not ok then say("The ballot box didn't answer. Try again!") drawTab() return end
	say(msg or (good and "Voted!" or "That didn't work."), 5)
	if s then state = s end
	drawTasks()
	drawTab()
end

local function drawBallot(cat)
	local c = Config.GetCategory(cat)
	note("Loading the " .. cat .. " ballot...", 0)
	local ok, list = pcall(Request.InvokeServer, Request, "GetBallot", cat)
	if currentTab ~= cat then return end
	clearBody()
	if not ok or not list then note("Couldn't load the ballot. Try again in a moment.") return end
	if #list == 0 then
		note("Nobody is running for " .. cat .. " yet this week. Be the first: open the \"Run for it\" tab!")
		return
	end
	local used = cat == "Muse" and state.votedMuse or state.votedEscort
	for i, e in ipairs(list) do
		local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = PLUM, BorderSizePixel = 0 }, body)
		round(row, 10)
		new("UIStroke", { Color = c.Color, Thickness = 2, Transparency = 0.3 }, row)
		local img = new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = CHIP,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. e.u .. "&w=150&h=150" }, row)
		round(img, 24)
		label({ Position = UDim2.fromOffset(66, 8), Size = UDim2.new(1, -190, 0, 22), TextXAlignment = Enum.TextXAlignment.Left,
			Text = e.n .. (e.yr and ("  •  Batch " .. e.yr) or "") }, row)
		label({ Position = UDim2.fromOffset(66, 34), Size = UDim2.new(1, -190, 0, 18), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamMedium, TextColor3 = MUTED, Text = "\"" .. (Config.MOTTOS[e.m or 1] or "") .. "\"" }, row)
		local b = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(104, 38), TextSize = 16 }, row)
		if e.me then
			b.Text, b.BackgroundColor3, b.AutoButtonColor = "That's you!", GREY, false
		elseif not state.canVote then
			b.Text, b.BackgroundColor3, b.AutoButtonColor = "Too new", GREY, false
		elseif not state.done then
			b.Text, b.BackgroundColor3, b.AutoButtonColor = "🔒 Locked", GREY, false
			b.Activated:Connect(function() say("Do 1 of today's tasks first to unlock your votes!") end)
		elseif used then
			b.Text, b.BackgroundColor3, b.AutoButtonColor = "Voted today", GREY, false
		else
			b.Text, b.BackgroundColor3 = "Vote", c.Color
			b.Activated:Connect(function() vote(cat, e.u, b) end)
		end
	end
	note("You get 1 " .. cat .. " vote a day. The top " .. cat .. " is crowned every Saturday!", #list + 1)
end

local function drawRun()
	clearBody()
	local running = state.run
	note(running and ("You're running for " .. running .. " this week! 🎀 Ask your batchmates to vote for you.")
		or "Run for Muse or Escort! Batchmates can vote for you once a day. The winners get a sash and a crown for a whole week.", 1)
	-- motto picker
	local mrow = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, -8, 0, 54), BackgroundColor3 = PLUM, BorderSizePixel = 0 }, body)
	round(mrow, 10)
	label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 16), TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "YOUR MOTTO" }, mrow)
	local mtext = label({ Position = UDim2.fromOffset(52, 24), Size = UDim2.new(1, -104, 0, 22), Font = Enum.Font.GothamMedium,
		Text = "\"" .. Config.MOTTOS[mottoPick] .. "\"" }, mrow)
	local prev = button({ Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(34, 26), BackgroundColor3 = CHIP, TextSize = 16, Text = "<" }, mrow)
	local nxt = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 22), Size = UDim2.fromOffset(34, 26), BackgroundColor3 = CHIP, TextSize = 16, Text = ">" }, mrow)
	local function shift(d)
		mottoPick = (mottoPick - 1 + d) % #Config.MOTTOS + 1
		mtext.Text = "\"" .. Config.MOTTOS[mottoPick] .. "\""
	end
	prev.Activated:Connect(function() shift(-1) end)
	nxt.Activated:Connect(function() shift(1) end)

	local brow = new("Frame", { LayoutOrder = 3, Size = UDim2.new(1, -8, 0, 44), BackgroundTransparency = 1 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, brow)
	for _, cat in ipairs(Config.CATEGORIES) do
		local mine = running == cat.Id
		local b = button({ Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = cat.Color, TextSize = 17,
			Text = mine and ("Update motto (" .. cat.Name .. ")") or ("Run for " .. cat.Name) }, brow)
		b.Activated:Connect(function()
			if running and not mine then
				say("Switching clears your " .. running .. " votes this week...", 3)
			end
			local ok, good, msg, s = pcall(Request.InvokeServer, Request, "Run", cat.Id, mottoPick)
			if not ok then say("Didn't work. Try again!") return end
			say(msg or "Done", 5)
			if s then state = s end
			drawTab()
		end)
	end
	if running then
		-- runway walk: pick a style, then walk
		local srow = new("Frame", { LayoutOrder = 4, Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = PLUM, BorderSizePixel = 0 }, body)
		round(srow, 10)
		label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 16), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "RUNWAY STYLE (your poses at the end of the catwalk)" }, srow)
		local sbar = new("Frame", { Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -20, 0, 30), BackgroundTransparency = 1 }, srow)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, sbar)
		stylePick = Config.GetRunwayStyle(stylePick) and stylePick or (state.style or "Elegant")
		for _, st in ipairs(Config.RUNWAY_STYLES) do
			local sel = st.Id == stylePick
			local sb = button({ Size = UDim2.new(1 / #Config.RUNWAY_STYLES, -4, 1, 0), TextSize = 15, Text = st.Name,
				BackgroundColor3 = sel and GOLD or CHIP, TextColor3 = sel and PLUM_DARK or CREAM }, sbar)
			sb.Activated:Connect(function()
				stylePick = st.Id
				drawTab()
			end)
		end
		local walk = button({ LayoutOrder = 5, Size = UDim2.new(1, -8, 0, 44), BackgroundColor3 = Config.GetCategory(running).Color, TextSize = 19,
			Text = "💃 Walk the Runway" }, body)
		walk.Activated:Connect(function()
			local ok, good, msg, s = pcall(Request.InvokeServer, Request, "Walk", stylePick)
			if not ok then say("Didn't work. Try again!") return end
			say(msg or "Done", 5)
			if s then state = s end
			if good then panel.Visible = false end
		end)
		local w = button({ LayoutOrder = 6, Size = UDim2.new(1, -8, 0, 38), BackgroundColor3 = GREY, TextSize = 16, Text = "Step down (clears this week's votes)" }, body)
		local armed = 0
		w.Activated:Connect(function()
			if os.clock() - armed > 3 then
				armed = os.clock()
				w.Text = "Tap again to step down"
				return
			end
			local ok, good, msg, s = pcall(Request.InvokeServer, Request, "Withdraw")
			if not ok then say("Didn't work. Try again!") return end
			say(msg or "Done", 4)
			if s then state = s end
			drawTab()
		end)
	end
	note(running and "Walk the runway so batchmates can see you model, then ask for their votes! You can also press E at the back of the stage."
		or "Fair play: you can't vote for yourself, and each batchmate gets 1 vote a day per category.", 7)
end

drawTab = function()
	for id, b in pairs(tabs) do
		b.BackgroundColor3 = (id == currentTab) and GOLD or CHIP
		b.TextColor3 = (id == currentTab) and PLUM_DARK or CREAM
	end
	if not state then return end
	clearBody()
	if currentTab == "Run" then drawRun() else task.spawn(drawBallot, currentTab) end
end

for id, b in pairs(tabs) do
	b.Activated:Connect(function()
		currentTab = id
		drawTab()
	end)
end

local function open(tab)
	panel.Visible = true
	currentTab = tab or currentTab
	if not refreshState() then
		say("Still loading the pageant... try again in a moment.")
		panel.Visible = false
		return
	end
	drawTasks()
	drawTab()
end

closeBtn.Activated:Connect(function() panel.Visible = false end)

------------------------------------------------------------------ the ballot booth shows your own status
local function boothBillboard()
	local lawn = workspace:WaitForChild("School"):WaitForChild("PageantLawn", 60)
	local box = lawn and lawn:FindFirstChild("BallotBox", true)
	if not box then return end
	local bb = new("BillboardGui", { Name = "MyVoteStatus", Adornee = box, Size = UDim2.fromOffset(240, 40), StudsOffset = Vector3.new(0, 3.2, 0),
		MaxDistance = 45, AlwaysOnTop = false, LightInfluence = 0 }, gui)
	local l = label({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.15, BackgroundColor3 = PLUM_DARK, TextSize = 15, TextWrapped = true }, bb)
	round(l, 10)
	local function update()
		local done = player:GetAttribute("PageantTaskDone")
		local m = player:GetAttribute("PageantVotedMuse")
		local e = player:GetAttribute("PageantVotedEscort")
		if not done then
			l.Text, l.TextColor3 = "🔒 Do 1 task today to vote", MUTED
		elseif m and e then
			l.Text, l.TextColor3 = "✅ You voted today. Thank you!", Color3.fromRGB(150, 230, 160)
		else
			l.Text, l.TextColor3 = "🗳 Your votes are ready! Press E", GOLD
		end
	end
	for _, a in ipairs({ "PageantTaskDone", "PageantVotedMuse", "PageantVotedEscort" }) do
		player:GetAttributeChangedSignal(a):Connect(update)
	end
	update()
end
task.spawn(boothBillboard)

-- dance task progress updates the open screen
player:GetAttributeChangedSignal("PageantDance"):Connect(function()
	if state and panel.Visible then
		state.dance = player:GetAttribute("PageantDance")
		drawTasks()
	end
end)

------------------------------------------------------------------ runway walk (when it's my turn)
local walking = false
local runwayStopped = false

local function runwayWalk(styleId)
	if walking then return end
	walking, runwayStopped = true, false
	panel.Visible = false
	local style = Config.GetRunwayStyle(styleId) or Config.RUNWAY_STYLES[1]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) then
		walking = false
		Event:FireServer("RunwayDone")
		return
	end
	-- hold the movement keys while walking (so the walk isn't interrupted)
	local CAS = game:GetService("ContextActionService")
	CAS:BindActionAtPriority("PageantRunwayFreeze", function() return Enum.ContextActionResult.Sink end, false, 3000,
		Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft,
		Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
	local controls
	pcall(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then controls = require(pm):GetControls() end
	end)
	if controls then controls:Disable() end
	local oldSpeed = hum.WalkSpeed
	hum.WalkSpeed = 9
	local animator = hum:FindFirstChildOfClass("Animator")
	local r15 = hum.RigType == Enum.HumanoidRigType.R15

	local function go(pos)
		if runwayStopped then return end
		local done = false
		local c = hum.MoveToFinished:Connect(function() done = true end)
		hum:MoveTo(pos)
		local t = os.clock()
		while not done and not runwayStopped and os.clock() - t < 8 do task.wait() end
		c:Disconnect()
	end
	local function face(dir)
		if runwayStopped or not hrp.Parent then return end
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
	end
	local function hold(seconds)
		local t = os.clock()
		while os.clock() - t < seconds and not runwayStopped do task.wait() end
	end
	local function pose(id, seconds)
		if runwayStopped then return end
		Event:FireServer("RunwayPose")
		local track
		if r15 and animator then
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. id
			local ok, t = pcall(function() return animator:LoadAnimation(a) end)
			if ok then track = t end
		end
		if track then
			track.Priority = Enum.AnimationPriority.Action
			track:Play(0.2)
		end
		hold(seconds)
		if track then track:Stop(0.3) end
	end

	hold(0.6)
	go(Vector3.new(88, 3, -152))
	go(Vector3.new(88, 3, -121))
	face(Vector3.new(0, 0, 1))
	pose(style.Poses[1], 2.8)
	face(Vector3.new(-1, 0, 0))
	pose(style.Poses[2], 2.8)
	face(Vector3.new(1, 0, 0))
	pose(style.Poses[3], 2.8)
	go(Vector3.new(88, 3, -150))
	go(Vector3.new(88, 3, -163))
	face(Vector3.new(0, 0, 1))
	pose(style.Finale, 2.5)

	hum.WalkSpeed = oldSpeed
	if controls then controls:Enable() end
	CAS:UnbindAction("PageantRunwayFreeze")
	walking = false
	if not runwayStopped then Event:FireServer("RunwayDone") end
end

------------------------------------------------------------------ "on the runway" banner for everyone
local runBanner = new("Frame", { Name = "Runway", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.new(0, 460, 0, 76),
	BackgroundColor3 = PLUM_DARK, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, ZIndex = 15 }, gui)
round(runBanner, 14)
local runStroke = new("UIStroke", { Color = GOLD, Thickness = 2 }, runBanner)
new("UISizeConstraint", { MaxSize = Vector2.new(460, 76) }, runBanner)
local runImg = new("ImageLabel", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = CHIP, ZIndex = 16 }, runBanner)
round(runImg, 28)
local runTitle = label({ Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -200, 0, 18), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "💃 NOW ON THE RUNWAY", ZIndex = 16 }, runBanner)
local runName = label({ Position = UDim2.fromOffset(76, 28), Size = UDim2.new(1, -200, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16, Text = "" }, runBanner)
local runMotto = label({ Position = UDim2.fromOffset(76, 50), Size = UDim2.new(1, -200, 0, 16), TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium, TextColor3 = MUTED, ZIndex = 16, Text = "" }, runBanner)
local runVote = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(110, 44), TextSize = 16,
	Text = "Vote", ZIndex = 16 }, runBanner)
local runFor = nil   -- { u, cat }

runVote.Activated:Connect(function()
	if not runFor or runFor.u == player.UserId then return end
	runVote.Text = "..."
	local ok, good, msg, s = pcall(Request.InvokeServer, Request, "Vote", runFor.cat, runFor.u)
	if s then state = s end
	say(ok and (msg or "Done") or "The ballot box didn't answer. Try again!", 5)
	runVote.Text = (ok and good) and "Voted ✅" or "Vote"
	if not (ok and good) and ok and msg and msg:find("task") then
		runVote.Text = "🔒 Do a task"
	end
end)

local function showRunway(u, name, cat, motto, yr)
	local c = Config.GetCategory(cat)
	if not c then return end
	runFor = { u = u, cat = cat }
	runImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. u .. "&w=150&h=150"
	runName.Text = name .. "  •  " .. c.Name .. " candidate" .. (yr and ("  •  Batch " .. yr) or "")
	runMotto.Text = "\"" .. (Config.MOTTOS[motto or 1] or "") .. "\""
	runStroke.Color = c.Color
	runVote.BackgroundColor3 = c.Color
	if u == player.UserId then
		runVote.Text, runVote.AutoButtonColor, runVote.BackgroundColor3 = "That's you!", false, GREY
	else
		runVote.Text, runVote.AutoButtonColor = "Vote " .. c.Name, true
	end
	runBanner.Visible = true
end

-- camera flashes from the audience when the walker poses
local SHUTTER = "rbxassetid://9113678227"
local function flashes()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - Vector3.new(88, 3, -138)).Magnitude > 120 then return end
	local snd = new("Sound", { SoundId = SHUTTER, Volume = 0.35 }, workspace)
	snd:Play()
	game:GetService("Debris"):AddItem(snd, 3)
	for i = 1, 5 do
		task.delay(i * 0.12, function()
			local side = (math.random() < 0.5) and -1 or 1
			local pos = Vector3.new(88 + side * math.random(5, 9), math.random(30, 50) / 10, math.random(-147, -123))
			local f = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.5, 0.5, 0.5), Material = Enum.Material.Neon, Color = Color3.new(1, 1, 1), Position = pos, CastShadow = false }, workspace)
			new("PointLight", { Brightness = 6, Range = 10, Color = Color3.new(1, 1, 1) }, f)
			game:GetService("Debris"):AddItem(f, 0.12)
		end)
	end
end

-- the audience cheers and whistles when a walk ends (Pro Sound Effects, free to use in Roblox)
local CHEER = "rbxassetid://9120974365"
local WHISTLE = "rbxassetid://9125997043"
local function cheer()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - Vector3.new(88, 3, -138)).Magnitude > 120 then return end
	for _, s in ipairs({ { CHEER, 0.5, 0 }, { WHISTLE, 0.3, 0.6 } }) do
		task.delay(s[3], function()
			local snd = new("Sound", { SoundId = s[1], Volume = s[2] }, workspace)
			snd:Play()
			game:GetService("Debris"):AddItem(snd, 12)
		end)
	end
end

------------------------------------------------------------------ messages from the server
Event.OnClientEvent:Connect(function(kind, a, b, c, d, e)
	if kind == "Open" then
		open(a)
	elseif kind == "Notice" then
		say(a, 5)
	elseif kind == "TaskDone" then
		local t = Config.GetTask(a)
		say("✅ Daily task done" .. (t and (": " .. t.Text) or "") .. "! Your votes are unlocked. Vote at the Ballot Booth on the pageant lawn.", 7)
		if panel.Visible then refreshState() drawTasks() drawTab() end
	elseif kind == "NewDay" then
		if panel.Visible then refreshState() drawTasks() drawTab() end
	elseif kind == "RunwayGo" then
		task.spawn(runwayWalk, a)
	elseif kind == "RunwayStop" then
		runwayStopped = true
	elseif kind == "RunwayStart" then
		showRunway(a, b, c, d, e)
	elseif kind == "RunwayEnd" then
		if runFor and runFor.u == a then runBanner.Visible = false runFor = nil end
		if b then cheer() end
	elseif kind == "RunwayFlash" then
		flashes()
	elseif kind == "Coronation" then
		crownBanner.Text = a
		crownBanner.Visible = true
		crownBanner.Size = UDim2.new(0.4, 0, 0, 50)
		TweenService:Create(crownBanner, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.new(0.8, 0, 0, 90) }):Play()
		task.delay(9, function() crownBanner.Visible = false end)
	end
end)
