--[[
  PageantServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  "Muse & Escort of the Week" on the pageant lawn
  (built by ServerStorage.MapTools.PageantLawn).

  DAILY TASK -> VOTES
   Every day (Philippine time) there are 3 tasks of the day, the same for
   everyone (PageantConfig.TasksForDay). Finishing any 1 unlocks today's
   votes: 1 for a Muse and 1 for an Escort. The other games already report
   progress to LegendsServer; LegendsServer passes it on through
   ServerStorage.LegendsProgress, and this script listens. The dance task is
   counted here (the DanceId attribute while dancing on the party floor).

  CANDIDATES
   Players sign up at the Candidate Wall (Muse or Escort, with a motto
   picked from a list). A candidate is on the ballot for the week once they
   have visited during that week. No voting for yourself, and brand-new
   accounts can't vote.

  SAVING (DataStores; in Studio they get a "Studio_" name so tests never
  touch the real game's votes)
   HallwayLegends_Pageant_v1      key p_<UserId>: your day, task, votes, candidacy
   HallwayLegends_PageantInfo_v1  key c_<UserId>: a candidate's name, category, motto
                                  key hall: the winners of past weeks
   Pageant_<Muse|Escort>_W<week>  (ordered) the votes of one week
   Your vote is saved before it is counted, so leaving and rejoining
   never gives an extra vote.

  SATURDAY RESET
   When a new week starts (Saturday 00:00 Philippine time), the top Muse and
   Escort of last week go on the Hall of Fame and get a sash and crown for
   the whole week, and every server plays a coronation with confetti.
   Voting starts from zero (each week has its own ordered DataStore).
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local folder = ReplicatedStorage:WaitForChild("Pageant")
local Config = require(folder:WaitForChild("PageantConfig"))

local Request = folder:FindFirstChild("PageantRequest") or Instance.new("RemoteFunction")
Request.Name = "PageantRequest"
Request.Parent = folder
local Event = folder:FindFirstChild("PageantEvent") or Instance.new("RemoteEvent")
Event.Name = "PageantEvent"
Event.Parent = folder

local STUDIO = RunService:IsStudio()
local PREFIX = STUDIO and "Studio_" or ""

local lawn = workspace:WaitForChild("School"):WaitForChild("PageantLawn", 30)

------------------------------------------------------------------------
-- DataStores
------------------------------------------------------------------------
local function getStore(name)
	local ok, s = pcall(function() return DataStoreService:GetDataStore(name) end)
	if ok then return s end
	warn("[Pageant] DataStore unavailable:", s)
	return nil
end

local profileStore = getStore(PREFIX .. "HallwayLegends_Pageant_v1")
local infoStore = getStore(PREFIX .. "HallwayLegends_PageantInfo_v1")

local boardCache = {}
local function board(week, cat)
	local k = cat .. week
	if boardCache[k] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(PREFIX .. "Pageant_" .. cat .. "_W" .. week) end)
		boardCache[k] = ok and s or false
	end
	return boardCache[k] or nil
end

local function retry(fn, tries)
	for i = 1, tries or 3 do
		local ok, a = pcall(fn)
		if ok then return true, a end
		if tostring(a):find("API") or tostring(a):find("403") then return false, a end
		task.wait(i)
	end
	return false, "failed"
end

------------------------------------------------------------------------
-- Player profiles
------------------------------------------------------------------------
local profiles = {}   -- [player] = { day, done, dance, voted = { Muse = day, Escort = day }, run, motto }
local canSave = {}

local function newProfile()
	return { v = 1, day = 0, done = false, dance = 0, voted = {}, run = nil, motto = 1, style = "Elegant" }
end

local function tidy(p)
	if type(p) ~= "table" then return newProfile() end
	local fresh = newProfile()
	for k, v in pairs(fresh) do if type(p[k]) ~= type(v) then p[k] = v end end
	if p.run ~= nil and not Config.GetCategory(p.run) then p.run = nil end
	if type(p.voted) ~= "table" then p.voted = {} end
	return p
end

local function save(player)
	local p = profiles[player]
	if not (profileStore and p and canSave[player]) then return true end
	local ok, err = pcall(function()
		profileStore:UpdateAsync("p_" .. player.UserId, function() return p end)
	end)
	if not ok then warn("[Pageant] Save failed for", player.Name, err) end
	return ok
end

local saveQueued = {}
local function saveSoon(player)
	if saveQueued[player] then return end
	saveQueued[player] = true
	task.delay(6, function()
		saveQueued[player] = nil
		if player.Parent then save(player) end
	end)
end

local function publish(player)
	local p = profiles[player]
	if not p then return end
	player:SetAttribute("PageantDay", p.day)
	player:SetAttribute("PageantTaskDone", p.done or nil)
	player:SetAttribute("PageantVotedMuse", p.voted.Muse == p.day)
	player:SetAttribute("PageantVotedEscort", p.voted.Escort == p.day)
	player:SetAttribute("PageantRun", p.run)
	player:SetAttribute("PageantMotto", p.motto)
	player:SetAttribute("PageantDance", p.dance)
end

-- a new day clears the task and the dance time (votes are kept per day)
local function rollDay(player)
	local p = profiles[player]
	if not p then return end
	local today = Config.DayId()
	if p.day ~= today then
		p.day = today
		p.done = false
		p.dance = 0
		publish(player)
		Event:FireClient(player, "NewDay")
	end
end

local function notice(player, text, kind)
	Event:FireClient(player, "Notice", text, kind or "info")
end

------------------------------------------------------------------------
-- Daily tasks
------------------------------------------------------------------------
local function completeTask(player, taskId)
	local p = profiles[player]
	if not p then return end
	rollDay(player)
	if p.done then return end
	local offered = false
	for _, t in ipairs(Config.TasksForDay(p.day)) do
		if t.Id == taskId then offered = true break end
	end
	if not offered then return end
	p.done = taskId
	publish(player)
	saveSoon(player)
	Event:FireClient(player, "TaskDone", taskId)
end

local function onProgress(player, stat)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or type(stat) ~= "string" then return end
	for _, t in ipairs(Config.TasksForDay(Config.DayId())) do
		if t.Stats and t.Stats[stat] then
			completeTask(player, t.Id)
			return
		end
	end
end

task.spawn(function()
	local progress = ServerStorage:WaitForChild("LegendsProgress", 60)
	if progress then
		progress.Event:Connect(onProgress)
	else
		warn("[Pageant] ServerStorage.LegendsProgress not found: games won't count as daily tasks")
	end
end)

------------------------------------------------------------------------
-- Candidates and ballots
------------------------------------------------------------------------
local infoCache = {}   -- [userId] = { info = table|false, at = os.clock() }

local function getInfo(userId)
	local npc = Config.GetNpc(userId)
	if npc then return { n = npc.n, cat = npc.cat, m = npc.m, yr = npc.yr } end
	local c = infoCache[userId]
	if c and os.clock() - c.at < 300 then return c.info or nil end
	if not infoStore then return nil end
	local ok, data = retry(function() return infoStore:GetAsync("c_" .. userId) end, 2)
	if not ok then return c and c.info or nil end
	infoCache[userId] = { info = type(data) == "table" and data or false, at = os.clock() }
	return type(data) == "table" and data or nil
end

local function setInfo(userId, info)
	infoCache[userId] = { info = info or false, at = os.clock() }
	if not infoStore then return end
	task.spawn(function()
		retry(function()
			if info then infoStore:SetAsync("c_" .. userId, info) else infoStore:RemoveAsync("c_" .. userId) end
		end, 3)
	end)
end

local function infoFor(player)
	local p = profiles[player]
	return {
		n = player.DisplayName, cat = p.run, m = p.motto,
		yr = player:GetAttribute("BatchYear"),
	}
end

local onBoard = {}   -- [player] = "week:cat" they were last put on

local function ensureOnBoard(player)
	local p = profiles[player]
	if not (p and p.run) then return end
	local week = Config.WeekId()
	local key = week .. ":" .. p.run
	if onBoard[player] == key then return end
	local b = board(week, p.run)
	if not b then return end
	local ok = retry(function()
		b:UpdateAsync(tostring(player.UserId), function(old) return old or 0 end)
	end, 3)
	if ok then onBoard[player] = key end
end

local ballots = {}   -- [cat] = { at, week, list = { { u, n, m, yr, v } } }
local fetching = {}

local function fetchBallot(cat, force)
	local week = Config.WeekId()
	local c = ballots[cat]
	if c and c.week == week and not force and os.clock() - c.at < 45 then return c.list end
	while fetching[cat] do task.wait(0.1) end
	c = ballots[cat]
	if c and c.week == week and not force and os.clock() - c.at < 45 then return c.list end
	fetching[cat] = true
	local list = {}
	local seen = {}
	local b = board(week, cat)
	if b then
		local ok, page = retry(function() return b:GetSortedAsync(false, Config.BALLOT_SIZE):GetCurrentPage() end, 2)
		if ok then
			for _, entry in ipairs(page) do
				local u = tonumber(entry.key)
				local info = u and getInfo(u)
				if info and info.cat == cat then
					table.insert(list, { u = u, n = info.n, m = info.m, yr = info.yr, v = entry.value })
					seen[u] = true
				end
			end
		elseif c then
			list = c.list
			for _, e in ipairs(list) do seen[e.u] = true end
		end
	end
	-- candidates in this server who aren't on the list yet (just signed up)
	for pl, p in pairs(profiles) do
		if p.run == cat and not seen[pl.UserId] and pl.Parent then
			local i = infoFor(pl)
			table.insert(list, { u = pl.UserId, n = i.n, m = i.m, yr = i.yr, v = 0 })
		end
	end
	-- few real candidates? the batchmate NPCs join the ballot so there's always someone to vote for
	local real = 0
	for _, e in ipairs(list) do if e.u > 0 then real += 1 end end
	if real < Config.NPC_FILL then
		for _, npc in ipairs(Config.NPC_CANDIDATES) do
			if npc.cat == cat and not seen[npc.u] then
				table.insert(list, { u = npc.u, n = npc.n, m = npc.m, yr = npc.yr, v = 0 })
			end
		end
	end
	table.sort(list, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.n < b.n end)
	ballots[cat] = { at = os.clock(), week = week, list = list }
	fetching[cat] = nil
	return list
end

local function forgetBallots()
	for _, cat in ipairs(Config.CATEGORIES) do
		if ballots[cat.Id] then ballots[cat.Id].at = -math.huge end
	end
end

------------------------------------------------------------------------
-- Hall of Fame and champions
------------------------------------------------------------------------
local hall = {}        -- newest first: { w = week, Muse = { u, n, v }, Escort = { u, n, v } }
local champions = {}   -- [cat] = { u, n, v } crowned this week (winners of last week)

local function nameOf(u)
	local info = getInfo(u)
	if info and info.n then return info.n end
	local pl = Players:GetPlayerByUserId(u)
	if pl then return pl.DisplayName end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(u) end)
	return ok and n or ("Batchmate " .. u)
end

local function winnerOf(week, cat)
	local b = board(week, cat)
	if not b then return nil end
	-- the top REAL candidate wins (batchmate NPCs have negative ids and are never crowned)
	local ok, page = retry(function() return b:GetSortedAsync(false, 10):GetCurrentPage() end, 3)
	if not ok then return nil end
	for _, entry in ipairs(page) do
		local u = tonumber(entry.key)
		if u and u > 0 and (entry.value or 0) >= 1 then
			return { u = u, n = nameOf(u), v = entry.value }
		end
	end
	return nil
end

local function setChampions()
	champions = {}
	local last = Config.WeekId() - 1
	for _, e in ipairs(hall) do
		if e.w == last then
			champions.Muse = e.Muse
			champions.Escort = e.Escort
		end
	end
end

-- makes sure every finished week (up to 4 back) is on the Hall of Fame
local function ensureHall()
	if not infoStore then return end
	local ok, data = retry(function() return infoStore:GetAsync("hall") end, 3)
	if ok and type(data) == "table" then hall = data end
	local last = Config.WeekId() - 1
	local newest = hall[1] and hall[1].w or (last - 1)
	if newest >= last then setChampions() return end
	local adds = {}
	for w = math.max(newest + 1, last - 3), last do
		table.insert(adds, 1, { w = w, Muse = winnerOf(w, "Muse"), Escort = winnerOf(w, "Escort") })
	end
	retry(function()
		infoStore:UpdateAsync("hall", function(old)
			old = type(old) == "table" and old or {}
			local top = old[1] and old[1].w or -math.huge
			for i = #adds, 1, -1 do
				if adds[i].w > top then table.insert(old, 1, adds[i]) end
			end
			while #old > Config.HALL_SIZE do table.remove(old) end
			hall = old
			return old
		end)
	end, 3)
	setChampions()
end

------------------------------------------------------------------------
-- Sash and crown
------------------------------------------------------------------------
local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = a
end

local function regaliaPart(model, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
	p.CastShadow = false
	p.Parent = model
	return p
end

local function removeRegalia(character)
	if not character then return end
	for _, c in ipairs(character:GetChildren()) do
		if c.Name == "PageantRegalia" then c:Destroy() end
	end
	local head = character:FindFirstChild("Head")
	local tag = head and head:FindFirstChild("PageantTag")
	if tag then tag:Destroy() end
end

local function giveRegalia(character, cat)
	removeRegalia(character)
	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not (head and torso) then return end
	local catInfo = Config.GetCategory(cat)
	local gold = Color3.fromRGB(240, 196, 70)
	local m = Instance.new("Model")
	m.Name = "PageantRegalia"

	-- crown
	local top = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.2, 0)
	local band = regaliaPart(m, "CrownBand", Vector3.new(0.4, 1.15, 1.15), top * CFrame.Angles(0, 0, math.pi / 2), gold, Enum.Material.Metal)
	band.Shape = Enum.PartType.Cylinder
	weld(band, head)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local tip = regaliaPart(m, "CrownTip", Vector3.new(0.18, 0.4, 0.18), top * CFrame.new(math.cos(a) * 0.48, 0.35, math.sin(a) * 0.48) * CFrame.Angles(0, -a, 0), gold, Enum.Material.Metal)
		weld(tip, head)
		local gem = regaliaPart(m, "Gem", Vector3.new(0.16, 0.16, 0.16), top * CFrame.new(math.cos(a) * 0.48, 0.6, math.sin(a) * 0.48), catInfo.Color, Enum.Material.Neon)
		gem.Shape = Enum.PartType.Ball
		weld(gem, head)
	end

	-- sash: across the chest and the back, from the shoulder to the hip
	local sz = torso.Size
	for _, side in ipairs({ -1, 1 }) do
		local cf = torso.CFrame * CFrame.new(0, 0, side * (sz.Z / 2 + 0.06)) * CFrame.Angles(0, 0, math.rad(side * -50))
		local sash = regaliaPart(m, "Sash", Vector3.new(sz.X * 1.45, 0.55, 0.08), cf, catInfo.Color, Enum.Material.Fabric)
		weld(sash, torso)
		if side == -1 then
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Front
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 60
			g.LightInfluence = 0.4
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = string.upper(catInfo.Name)
			t.TextScaled = true
			t.Font = Enum.Font.GothamBlack
			t.TextColor3 = gold
			t.Parent = g
			g.Parent = sash
		end
	end
	m.Parent = character

	-- a gold tag above the Legend title
	local tag = Instance.new("BillboardGui")
	tag.Name = "PageantTag"
	tag.Size = UDim2.new(6, 0, 0.6, 0)
	tag.StudsOffset = Vector3.new(0, 3, 0)
	tag.MaxDistance = 120
	tag.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.Text = "👑 " .. string.upper(catInfo.Name) .. " OF THE WEEK"
	l.TextColor3 = gold
	l.TextStrokeTransparency = 0.3
	l.Parent = tag
	tag.Parent = head
end

local previewCrown = {}   -- [player] = cat (Dev panel preview, this visit only)

local function championCat(player)
	if previewCrown[player] then return previewCrown[player] end
	for cat, c in pairs(champions) do
		if c and c.u == player.UserId then return cat end
	end
	return nil
end

local function refreshRegalia(player)
	local character = player.Character
	if not character then return end
	local cat = championCat(player)
	if cat then giveRegalia(character, cat) else removeRegalia(character) end
end

------------------------------------------------------------------------
-- Screens on the lawn (built here, so they can change without rebuilding the lawn)
------------------------------------------------------------------------
local GOLD = Color3.fromRGB(222, 178, 70)
local CREAM = Color3.fromRGB(250, 240, 220)
local MUTED = Color3.fromRGB(200, 180, 200)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function text(parent, props)
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.Font = props.Font or Enum.Font.GothamBold
	props.TextColor3 = props.TextColor3 or CREAM
	return new("TextLabel", props, parent)
end

local function surface(part, ppsd)
	local old = part:FindFirstChild("PageantGui")
	if old then old:Destroy() end
	return new("SurfaceGui", { Name = "PageantGui", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = ppsd or 40, LightInfluence = 0, Brightness = 1.2 }, part)
end

local function headshot(u)
	return Config.Headshot(u)
end

local function screenPart(kind)
	if not lawn then return nil end
	for _, d in ipairs(lawn:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("PageantScreen") == kind then return d end
	end
	return nil
end

local function drawTop3()
	local part = screenPart("Top3")
	if not part then return end
	local g = surface(part, 30)
	local week = Config.WeekId()
	text(g, { Size = UDim2.new(1, 0, 0.1, 0), Position = UDim2.fromScale(0, 0.02), Font = Enum.Font.GothamBlack, TextColor3 = GOLD,
		Text = "TOP 3 THIS WEEK  •  week of " .. Config.WeekLabel(week) .. "  •  crowned in " .. Config.TimeLeft(Config.WeekEndsAt(week)) })
	for i, cat in ipairs(Config.CATEGORIES) do
		local col = new("Frame", { BackgroundColor3 = cat.Color, BackgroundTransparency = 0.75, BorderSizePixel = 0,
			Size = UDim2.new(0.47, 0, 0.82, 0), Position = UDim2.new(i == 1 and 0.02 or 0.51, 0, 0.15, 0) }, g)
		new("UICorner", { CornerRadius = UDim.new(0.04, 0) }, col)
		text(col, { Size = UDim2.new(1, 0, 0.16, 0), Font = Enum.Font.GothamBlack, TextColor3 = CREAM, Text = string.upper(cat.Name) })
		local list = (ballots[cat.Id] and ballots[cat.Id].list) or {}
		for r = 1, 3 do
			local e = list[r]
			local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.94, 0, 0.25, 0), Position = UDim2.new(0.03, 0, 0.18 + (r - 1) * 0.27, 0) }, col)
			text(row, { Size = UDim2.new(0.12, 0, 1, 0), Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "#" .. r })
			if e then
				local img = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(30, 20, 36), Size = UDim2.new(0.2, 0, 1, 0), Position = UDim2.fromScale(0.13, 0),
					Image = headshot(e.u) }, row)
				new("UIAspectRatioConstraint", {}, img)
				new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, img)
				text(row, { Size = UDim2.new(0.5, 0, 0.6, 0), Position = UDim2.fromScale(0.36, 0), TextXAlignment = Enum.TextXAlignment.Left, Text = e.n })
				text(row, { Size = UDim2.new(0.5, 0, 0.38, 0), Position = UDim2.fromScale(0.36, 0.6), TextXAlignment = Enum.TextXAlignment.Left,
					Font = Enum.Font.GothamMedium, TextColor3 = MUTED, Text = e.yr and ("Batch " .. e.yr) or "Batchmate" })
				text(row, { Size = UDim2.new(0.14, 0, 0.7, 0), Position = UDim2.fromScale(0.86, 0.15), Font = Enum.Font.GothamBlack, TextColor3 = GOLD,
					Text = tostring(e.v) })
			else
				text(row, { Size = UDim2.new(0.8, 0, 0.5, 0), Position = UDim2.fromScale(0.15, 0.25), TextXAlignment = Enum.TextXAlignment.Left,
					Font = Enum.Font.GothamMedium, TextColor3 = MUTED, Text = r == 1 and "No votes yet. Be the first!" or "—" })
			end
		end
	end
end

local function drawCandidates()
	local part = screenPart("Candidates")
	if not part then return end
	local g = surface(part, 40)
	local all = {}
	for _, cat in ipairs(Config.CATEGORIES) do
		for _, e in ipairs((ballots[cat.Id] and ballots[cat.Id].list) or {}) do
			table.insert(all, { e = e, cat = cat })
		end
	end
	table.sort(all, function(a, b) return a.e.n < b.e.n end)   -- by name, so the wall doesn't give the ranking away
	if #all == 0 then
		text(g, { Size = UDim2.new(0.9, 0, 0.3, 0), Position = UDim2.fromScale(0.05, 0.35), TextColor3 = Color3.fromRGB(70, 40, 30),
			Text = "No candidates yet. Press E here to run for Muse or Escort!" })
		return
	end
	local grid = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.96, 0, 0.94, 0), Position = UDim2.fromScale(0.02, 0.03) }, g)
	new("UIGridLayout", { CellSize = UDim2.new(1 / 4, -8, 1 / 3, -8), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, math.min(12, #all) do
		local a = all[i]
		local card = new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(252, 248, 236), BorderSizePixel = 0,
			Rotation = ((i % 3) - 1) * 2 }, grid)
		new("UIStroke", { Color = a.cat.Color, Thickness = 3 }, card)
		local img = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(230, 220, 210), Size = UDim2.new(0.34, 0, 0.6, 0), Position = UDim2.fromScale(0.04, 0.08),
			Image = headshot(a.e.u) }, card)
		new("UIAspectRatioConstraint", {}, img)
		text(card, { Size = UDim2.new(0.58, 0, 0.22, 0), Position = UDim2.fromScale(0.4, 0.06), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBlack, TextColor3 = a.cat.Color, Text = string.upper(a.cat.Name) })
		text(card, { Size = UDim2.new(0.58, 0, 0.26, 0), Position = UDim2.fromScale(0.4, 0.3), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(50, 30, 40), Text = a.e.n })
		text(card, { Size = UDim2.new(0.58, 0, 0.16, 0), Position = UDim2.fromScale(0.4, 0.56), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(120, 100, 100), Text = a.e.yr and ("Batch " .. a.e.yr) or "Batchmate" })
		text(card, { Size = UDim2.new(0.92, 0, 0.22, 0), Position = UDim2.fromScale(0.04, 0.74), Font = Enum.Font.GothamMedium,
			TextColor3 = Color3.fromRGB(80, 60, 60), Text = "\"" .. (Config.MOTTOS[a.e.m or 1] or Config.MOTTOS[1]) .. "\"" })
	end
end

local function drawHall()
	local part = screenPart("HallOfFame")
	if not part then return end
	local g = surface(part, 40)
	local rows = {}
	for _, e in ipairs(hall) do
		if e.Muse or e.Escort then table.insert(rows, e) end
		if #rows >= 6 then break end
	end
	if #rows == 0 then
		text(g, { Size = UDim2.new(0.9, 0, 0.3, 0), Position = UDim2.fromScale(0.05, 0.35), TextColor3 = Color3.fromRGB(70, 40, 30),
			Text = "The first Muse and Escort will be crowned on Saturday!" })
		return
	end
	for i, e in ipairs(rows) do
		local row = new("Frame", { BackgroundColor3 = Color3.fromRGB(252, 248, 236), BorderSizePixel = 0,
			Size = UDim2.new(0.96, 0, 1 / 6, -6), Position = UDim2.new(0.02, 0, (i - 1) / 6, 3) }, g)
		text(row, { Size = UDim2.new(0.22, 0, 0.8, 0), Position = UDim2.fromScale(0.01, 0.1), Font = Enum.Font.GothamBlack,
			TextColor3 = Color3.fromRGB(120, 30, 50), Text = "Week of " .. Config.WeekLabel(e.w) })
		for k, cat in ipairs(Config.CATEGORIES) do
			local w = e[cat.Id]
			local x = 0.24 + (k - 1) * 0.38
			if w then
				local img = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(230, 220, 210), Size = UDim2.new(0.08, 0, 0.9, 0), Position = UDim2.fromScale(x, 0.05),
					Image = headshot(w.u) }, row)
				new("UIAspectRatioConstraint", {}, img)
				new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, img)
			end
			text(row, { Size = UDim2.new(0.28, 0, 0.8, 0), Position = UDim2.fromScale(x + 0.09, 0.1), TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = cat.Color, Text = cat.Name .. ": " .. (w and w.n or "—") })
		end
	end
end

local function drawChampions()
	local part = screenPart("Champions")
	if not part then return end
	local g = surface(part, 50)
	if not (champions.Muse or champions.Escort) then
		text(g, { Size = UDim2.new(0.94, 0, 0.8, 0), Position = UDim2.fromScale(0.03, 0.1), Font = Enum.Font.GothamBlack, TextColor3 = GOLD,
			Text = "THRONES OF THE MUSE & ESCORT  •  first crowning Saturday!" })
		return
	end
	for k, cat in ipairs(Config.CATEGORIES) do
		local w = champions[cat.Id]
		local x = (k - 1) * 0.5
		if w then
			local img = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.new(0.12, 0, 0.9, 0), Position = UDim2.fromScale(x + 0.02, 0.05),
				Image = headshot(w.u) }, g)
			new("UIAspectRatioConstraint", {}, img)
		end
		text(g, { Size = UDim2.new(0.34, 0, 0.42, 0), Position = UDim2.fromScale(x + 0.15, 0.08), TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "👑 " .. string.upper(cat.Name) .. " OF THE WEEK" })
		text(g, { Size = UDim2.new(0.34, 0, 0.42, 0), Position = UDim2.fromScale(x + 0.15, 0.5), TextXAlignment = Enum.TextXAlignment.Left,
			Text = w and w.n or "—" })
	end
end

local function drawBoothStatus()
	local part = screenPart("BoothStatus")
	if not part then return end
	local g = part:FindFirstChild("PageantGui") or surface(part, 50)
	local label = g:FindFirstChild("Status") or text(g, { Name = "Status", Size = UDim2.new(0.94, 0, 0.8, 0), Position = UDim2.fromScale(0.03, 0.1), TextColor3 = GOLD })
	label.Text = "Votes reset in " .. Config.TimeLeft(Config.WeekEndsAt(Config.WeekId()))
end

local function redrawAll()
	for _, cat in ipairs(Config.CATEGORIES) do fetchBallot(cat.Id) end
	drawTop3()
	drawCandidates()
	drawHall()
	drawChampions()
	drawBoothStatus()
end

------------------------------------------------------------------------
-- Coronation (confetti and an announcement on every server)
------------------------------------------------------------------------
local function coronation()
	local point = lawn and lawn:FindFirstChild("ConfettiPoint", true)
	if point then
		local e = point:FindFirstChild("Confetti") or Instance.new("ParticleEmitter")
		e.Name = "Confetti"
		e.Rate = 0
		e.Lifetime = NumberRange.new(4, 6)
		e.Speed = NumberRange.new(4, 10)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = Vector3.new(0, -6, 0)
		e.Drag = 1.2
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Rotation = NumberRange.new(0, 360)
		e.Size = NumberSequence.new(0.35)
		e.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 150, 190)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(240, 200, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(110, 170, 240)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(250, 250, 250)),
		})
		e.LightEmission = 0.3
		e.Parent = point
		task.spawn(function()
			for _ = 1, 6 do
				e:Emit(150)
				task.wait(1)
			end
		end)
	end
	-- the catwalk lights flash
	if lawn then
		for _, d in ipairs(lawn:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("PageantGlow") then
				task.spawn(function()
					for i = 1, 8 do
						d.Color = (i % 2 == 0) and GOLD or Color3.fromRGB(240, 150, 190)
						task.wait(0.4)
					end
					d.Color = GOLD
				end)
			end
		end
	end
	local parts = {}
	for _, cat in ipairs(Config.CATEGORIES) do
		local c = champions[cat.Id]
		if c then table.insert(parts, cat.Name .. ": " .. c.n) end
	end
	local msg = #parts > 0 and ("👑 CORONATION! " .. table.concat(parts, "  •  ") .. "  — a new week of voting starts now!")
		or "👑 A new pageant week starts now! Do a task and cast your votes."
	Event:FireAllClients("Coronation", msg)
end

------------------------------------------------------------------------
-- Requests from the screen
------------------------------------------------------------------------
local handlers = {}

local function stateFor(player)
	local p = profiles[player]
	if not p then return nil end
	rollDay(player)
	local tasks = {}
	for _, t in ipairs(Config.TasksForDay(p.day)) do table.insert(tasks, t.Id) end
	return {
		day = p.day, tasks = tasks, done = p.done or nil, dance = p.dance,
		votedMuse = p.voted.Muse == p.day, votedEscort = p.voted.Escort == p.day,
		run = p.run, motto = p.motto, week = Config.WeekId(), endsAt = Config.WeekEndsAt(Config.WeekId()),
		canVote = STUDIO or player.AccountAge >= Config.MIN_ACCOUNT_AGE_DAYS,
		champion = championCat(player),
		saving = canSave[player] == true,
		style = p.style,
	}
end

function handlers.GetState(player)
	return stateFor(player)
end

function handlers.GetBallot(player, cat)
	if not Config.GetCategory(cat) then return nil end
	local list = fetchBallot(cat)
	local out = {}
	for _, e in ipairs(list) do
		-- the ballot doesn't show vote counts (only the Top 3 screen does)
		table.insert(out, { u = e.u, n = e.n, m = e.m, yr = e.yr, me = e.u == player.UserId })
	end
	table.sort(out, function(a, b) return a.n < b.n end)
	return out
end

local voting = {}
function handlers.Vote(player, cat, target)
	local p = profiles[player]
	if not p then return false, "Still loading... try again in a moment." end
	if not Config.GetCategory(cat) or type(target) ~= "number" or target ~= math.floor(target) then return false, "That didn't work." end
	rollDay(player)
	if not p.done then return false, "Finish 1 of today's tasks first to unlock your votes!" end
	if p.voted[cat] == p.day then return false, "You already voted for a " .. cat .. " today. Come back tomorrow!" end
	if target == player.UserId then return false, "Nice try! You can't vote for yourself. 😄" end
	if not (STUDIO or player.AccountAge >= Config.MIN_ACCOUNT_AGE_DAYS) then
		return false, "Your account is too new to vote. Come back in a few days!"
	end
	local info = getInfo(target)
	if not (info and info.cat == cat) then return false, "That batchmate isn't running for " .. cat .. " anymore." end
	if voting[player] then return false, "Counting your vote..." end
	voting[player] = true
	-- save the vote first, so leaving and rejoining can't give a second vote
	p.voted[cat] = p.day
	publish(player)
	if canSave[player] and not save(player) then
		p.voted[cat] = nil
		publish(player)
		voting[player] = nil
		return false, "Couldn't save your vote right now. Please try again."
	end
	local b = board(Config.WeekId(), cat)
	local ok = b and retry(function() b:IncrementAsync(tostring(target), 1) end, 3)
	voting[player] = nil
	if not ok then
		p.voted[cat] = nil
		publish(player)
		saveSoon(player)
		return false, "The ballot box is busy. Please try again!"
	end
	-- count it on this server's list too, so the Top 3 screen moves right away
	local c = ballots[cat]
	if c then
		local found = false
		for _, e in ipairs(c.list) do
			if e.u == target then e.v += 1 found = true end
		end
		if not found then table.insert(c.list, { u = target, n = info.n, m = info.m, yr = info.yr, v = 1 }) end
		table.sort(c.list, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.n < b.n end)
	end
	task.spawn(drawTop3)
	award(player, "PageantVotes", 1)
	return true, "🗳 Your vote for " .. info.n .. " as " .. cat .. " is in! Thank you!", stateFor(player)
end

function handlers.Run(player, cat, motto)
	local p = profiles[player]
	if not p then return false, "Still loading..." end
	if not Config.GetCategory(cat) then return false, "That didn't work." end
	if type(motto) ~= "number" or not Config.MOTTOS[motto] then motto = p.motto end
	local week = Config.WeekId()
	if p.run and p.run ~= cat then
		-- switching category clears this week's votes in the old one
		local old = board(week, p.run)
		local oldKey = tostring(player.UserId)
		if old then task.spawn(function() retry(function() old:RemoveAsync(oldKey) end, 3) end) end
	end
	p.run = cat
	p.motto = motto
	onBoard[player] = nil
	setInfo(player.UserId, infoFor(player))
	task.spawn(ensureOnBoard, player)
	publish(player)
	saveSoon(player)
	forgetBallots()
	task.delay(2, redrawAll)
	return true, "You're running for " .. cat .. "! Ask your batchmates for their votes. 🎀", stateFor(player)
end

function handlers.Withdraw(player)
	local p = profiles[player]
	if not (p and p.run) then return false, "You aren't running this week." end
	local b = board(Config.WeekId(), p.run)
	local key = tostring(player.UserId)
	if b then task.spawn(function() retry(function() b:RemoveAsync(key) end, 3) end) end
	p.run = nil
	onBoard[player] = nil
	setInfo(player.UserId, nil)
	publish(player)
	saveSoon(player)
	forgetBallots()
	task.delay(2, redrawAll)
	return true, "You stepped down. You can run again anytime.", stateFor(player)
end

local lastRequest = {}
Request.OnServerInvoke = function(player, action, ...)
	local h = type(action) == "string" and handlers[action]
	if not h then return false end
	local now = os.clock()
	-- reading is free; voting, running and getting the ballot are slowed down a little
	if action ~= "GetState" then
		if lastRequest[player] and now - lastRequest[player] < 0.4 then return false, "Slow down a little!" end
		lastRequest[player] = now
	end
	local ok, a, b, c = pcall(h, player, ...)
	if not ok then warn("[Pageant] Request error:", action, a) return false, "Something went wrong." end
	return a, b, c
end

------------------------------------------------------------------------
-- Runway walk: a candidate walks the catwalk and poses while everyone
-- watches. One walker at a time (the rest wait in line). The walker's own
-- screen does the walking and posing (PageantClient); the server picks who
-- walks, moves them to the stage, aims the stage lights at them, and tells
-- everyone who is on the runway (with a Vote button).
------------------------------------------------------------------------
local RUNWAY_START = CFrame.lookAt(Vector3.new(88, 6, -169), Vector3.new(88, 6, -150))
local RUNWAY_MAX = 50       -- seconds before a walk is ended no matter what
local runway = nil          -- { player, cat, token }
local runwayQueue = {}      -- { { player, style } }
local lastWalk = {}

local heads = {}
local function findHeads()
	if not lawn then return end
	local lenses = {}
	for _, d in ipairs(lawn:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Lens" then table.insert(lenses, d) end
	end
	for _, d in ipairs(lawn:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "MovingHead" then
			local best, bd = nil, math.huge
			for _, l in ipairs(lenses) do
				local dist = (l.Position - d.Position).Magnitude
				if dist < bd then best, bd = l, dist end
			end
			if best then table.insert(heads, { head = d, lens = best, pos = d.Position, home = d.CFrame, lensHome = best.CFrame }) end
		end
	end
end
findHeads()

-- the stage lights follow the walker (nil = back to normal)
local function aimHeads(target)
	for _, h in ipairs(heads) do
		local cf = target and CFrame.lookAt(h.pos, target) or h.home
		h.head.CFrame = cf
		h.lens.CFrame = target and (cf * CFrame.new(0, 0, -0.82)) or h.lensHome
		-- the light beams are only on while someone is on the runway
		local beam = h.lens:FindFirstChildOfClass("SpotLight")
		if beam then beam.Enabled = target ~= nil end
	end
end

local function runwayTag(player, cat, on)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("RunwayTag")
	if old then old:Destroy() end
	if not on then return end
	local c = Config.GetCategory(cat)
	local p = profiles[player]
	local tag = new("BillboardGui", { Name = "RunwayTag", Size = UDim2.new(9, 0, 1.8, 0), StudsOffset = Vector3.new(0, 4.4, 0),
		MaxDistance = 150, LightInfluence = 0, AlwaysOnTop = true }, head)
	text(tag, { Size = UDim2.fromScale(1, 0.55), Font = Enum.Font.GothamBlack, TextColor3 = c.Color, TextStrokeTransparency = 0.3,
		Text = "🎀 " .. string.upper(cat) .. " CANDIDATE" })
	text(tag, { Size = UDim2.fromScale(1, 0.4), Position = UDim2.fromScale(0, 0.58), TextStrokeTransparency = 0.4,
		Text = "\"" .. (Config.MOTTOS[p and p.motto or 1] or "") .. "\"" })
end

local function sparkle(n)
	local point = lawn and lawn:FindFirstChild("ConfettiPoint", true)
	if not point then return end
	local e = point:FindFirstChild("RunwaySparkle") or new("ParticleEmitter", { Name = "RunwaySparkle", Rate = 0,
		Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -5, 0),
		Drag = 1, RotSpeed = NumberRange.new(-180, 180), Size = NumberSequence.new(0.3), LightEmission = 0.4,
		Color = ColorSequence.new(Color3.fromRGB(240, 150, 190), Color3.fromRGB(240, 200, 80)) }, point)
	e:Emit(n)
end

local startNext

-- Batch Points and Legend progress (LegendsServer)
local function award(player, stat, n)
	local a = ServerStorage:FindFirstChild("LegendsAward")
	if a and player and player.Parent then a:Fire(player, stat, n or 1) end
end

local function endRunway(token, finished)
	if not runway or (token and runway.token ~= token) then return end
	local r = runway
	runway = nil
	aimHeads(nil)
	if finished == true then award(r.player, "RunwayWalks", 1) end
	if r.player.Parent then
		runwayTag(r.player, r.cat, false)
		Event:FireClient(r.player, "RunwayStop")
	end
	Event:FireAllClients("RunwayEnd", r.player.UserId, finished == true)
	task.delay(2, startNext)
end

startNext = function()
	if runway then return end
	while #runwayQueue > 0 do
		local q = table.remove(runwayQueue, 1)
		local pl = q.player
		local p = profiles[pl]
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		if pl.Parent and p and p.run and hum and hum.Health > 0 then
			local token = {}
			runway = { player = pl, cat = p.run, token = token }
			lastWalk[pl] = os.clock()
			hum.Sit = false
			pl.Character:PivotTo(RUNWAY_START)
			runwayTag(pl, p.run, true)
			local info = infoFor(pl)
			Event:FireAllClients("RunwayStart", pl.UserId, info.n, p.run, info.m, info.yr)
			Event:FireClient(pl, "RunwayGo", q.style)
			for i, other in ipairs(runwayQueue) do
				if other.player.Parent then notice(other.player, "You're #" .. i .. " in line for the runway. Get ready!") end
			end
			task.spawn(function()
				while runway and runway.token == token do
					local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if not (pl.Parent and hrp) then break end
					aimHeads(hrp.Position)
					task.wait(0.15)
				end
				endRunway(token)   -- they left or their character is gone
			end)
			task.delay(RUNWAY_MAX, function() endRunway(token) end)
			return
		end
	end
end

function handlers.Walk(player, style)
	local p = profiles[player]
	if not (p and p.run) then return false, "Only candidates can walk the runway. Sign up in the \"Run for it\" tab first!" end
	if Config.GetRunwayStyle(style) then p.style = style saveSoon(player) end
	if runway and runway.player == player then return false, "You're on the runway now!" end
	for i, q in ipairs(runwayQueue) do
		if q.player == player then return false, "You're already in line (#" .. i .. ")." end
	end
	local wait = lastWalk[player] and (Config.RUNWAY_COOLDOWN - (os.clock() - lastWalk[player])) or 0
	if wait > 0 then return false, "Catch your breath! You can walk again in " .. math.ceil(wait) .. "s." end
	if #runwayQueue >= 6 then return false, "The line is full. Try again soon!" end
	table.insert(runwayQueue, { player = player, style = p.style })
	local now = runway == nil and #runwayQueue == 1
	task.defer(startNext)
	if now then return true, "Lights, camera... walk! 💃", stateFor(player) end
	return true, "You're #" .. #runwayQueue .. " in line for the runway. Get ready!", stateFor(player)
end

Event.OnServerEvent:Connect(function(player, kind)
	if not (runway and runway.player == player) then return end
	if kind == "RunwayPose" then
		local now = os.clock()
		if runway.lastPose and now - runway.lastPose < 1 then return end
		runway.lastPose = now
		Event:FireAllClients("RunwayFlash", player.UserId)
	elseif kind == "RunwayDone" then
		sparkle(120)
		endRunway(runway.token, true)
	end
end)

Players.PlayerRemoving:Connect(function(pl)
	for i = #runwayQueue, 1, -1 do
		if runwayQueue[i].player == pl then table.remove(runwayQueue, i) end
	end
	lastWalk[pl] = nil
	if runway and runway.player == pl then endRunway(runway.token) end
end)

------------------------------------------------------------------------
-- Prompts on the lawn
------------------------------------------------------------------------
local function addPrompt(part, action, object, tab)
	if not part then return end
	local old = part:FindFirstChild("PageantPrompt")
	if old then old:Destroy() end
	local prompt = new("ProximityPrompt", { Name = "PageantPrompt", ActionText = action, ObjectText = object, HoldDuration = 0.2,
		MaxActivationDistance = 9, RequiresLineOfSight = false }, part)
	prompt.Triggered:Connect(function(player) Event:FireClient(player, "Open", tab) end)
end

if lawn then
	addPrompt(lawn:FindFirstChild("BallotBox", true), "Vote", "Ballot Booth", "Muse")
	addPrompt(screenPart("Candidates"), "Run or see candidates", "Candidate Wall", "Run")
	addPrompt(screenPart("HallOfFame"), "Open", "Muse & Escort", "Muse")
	-- the back of the stage: candidates start their runway walk here
	local mark = lawn:FindFirstChild("RunwayMark") or new("Part", { Name = "RunwayMark", Anchored = true, CanCollide = false, CanTouch = false,
		CanQuery = false, Transparency = 1, Size = Vector3.new(1, 1, 1), Position = Vector3.new(88, 5, -166) }, lawn)
	local walkPrompt = new("ProximityPrompt", { Name = "PageantPrompt", ActionText = "Walk the Runway", ObjectText = "Candidates", HoldDuration = 0.3,
		MaxActivationDistance = 10, RequiresLineOfSight = false }, mark)
	walkPrompt.Triggered:Connect(function(player)
		local ok, msg = handlers.Walk(player, profiles[player] and profiles[player].style)
		notice(player, msg or "", ok and "good" or "info")
	end)
else
	warn("[Pageant] workspace.School.PageantLawn not found: run MapTools.PageantLawn")
end

------------------------------------------------------------------------
-- Joining and leaving
------------------------------------------------------------------------
local function onCharacter(player, character)
	character:WaitForChild("Head", 10)
	task.wait(1)
	if character.Parent then refreshRegalia(player) end
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	local p, ok = newProfile(), false
	if profileStore then
		local good, data = retry(function() return profileStore:GetAsync("p_" .. player.UserId) end, 3)
		if good then p, ok = tidy(data), true end
	end
	if not player.Parent then return end
	profiles[player] = p
	canSave[player] = ok
	p.day = p.day or 0
	rollDay(player)
	publish(player)
	if p.run then
		setInfo(player.UserId, infoFor(player))
		task.spawn(ensureOnBoard, player)
	end
	if player.Character then task.spawn(onCharacter, player, player.Character) end
	local cat = championCat(player)
	if cat then
		Event:FireAllClients("Notice", "👑 " .. player.DisplayName .. ", the " .. cat .. " of the Week, has arrived!", "good")
	end
	Event:FireClient(player, "State", stateFor(player))
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, pl in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, pl) end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player], canSave[player], onBoard[player], lastRequest[player], previewCrown[player], voting[player] = nil, nil, nil, nil, nil, nil
end)

game:BindToClose(function()
	local waiting = 0
	for _, pl in ipairs(Players:GetPlayers()) do
		waiting += 1
		task.spawn(function() save(pl) waiting -= 1 end)
	end
	local t = os.clock()
	while waiting > 0 and os.clock() - t < 15 do task.wait(0.2) end
end)

------------------------------------------------------------------------
-- Dev panel hook (DevPanelServer checks that the player is a dev first)
------------------------------------------------------------------------
local devHook = ServerStorage:FindFirstChild("PageantDev") or Instance.new("BindableFunction")
devHook.Name = "PageantDev"
devHook.Parent = ServerStorage
devHook.OnInvoke = function(player, action)
	local p = profiles[player]
	if not p then return false, "Not loaded yet" end
	rollDay(player)
	if action == "CompleteTask" then
		if p.done then return true, "Today's task is already done" end
		completeTask(player, Config.TasksForDay(p.day)[1].Id)
		return true, "Today's task done: votes unlocked"
	elseif action == "ResetToday" then
		p.done, p.dance, p.voted = false, 0, {}
		publish(player)
		saveSoon(player)
		return true, "Today's task and votes cleared"
	elseif action == "CrownMe" then
		previewCrown[player] = (previewCrown[player] == nil) and "Muse" or (previewCrown[player] == "Muse" and "Escort" or nil)
		refreshRegalia(player)
		return true, previewCrown[player] and ("Preview: " .. previewCrown[player] .. " sash and crown") or "Preview off"
	elseif action == "Coronation" then
		coronation()
		return true, "Coronation effect played (no votes changed)"
	end
	return false, "Unknown action"
end

------------------------------------------------------------------------
-- Main loop: dance task, new day, new week, screens
------------------------------------------------------------------------
local currentWeek = Config.WeekId()
task.spawn(function()
	ensureHall()
	for _, pl in ipairs(Players:GetPlayers()) do refreshRegalia(pl) end
	redrawAll()
end)

local lastDraw = os.clock()
local TICK = 2
local danceAcc = {}   -- [player] = seconds danced toward the next Batch Points minute
Players.PlayerRemoving:Connect(function(pl) danceAcc[pl] = nil end)
while true do
	task.wait(TICK)
	-- the dance task: time spent dancing on the party floor
	for pl, p in pairs(profiles) do
		if pl.Parent then
			rollDay(pl)
			local dance = pl:GetAttribute("DanceId")
			if dance and dance ~= "" then
				-- every full minute of dancing gives Batch Points
				danceAcc[pl] = (danceAcc[pl] or 0) + TICK
				if danceAcc[pl] >= 60 then
					danceAcc[pl] -= 60
					award(pl, "DanceMinutes", 1)
				end
			end
			if not p.done and dance and dance ~= "" then
				p.dance += TICK
				pl:SetAttribute("PageantDance", p.dance)
				if p.dance >= Config.DANCE_SECONDS then completeTask(pl, "Dance") end
			end
		end
	end
	-- a new week: crown last week's winners
	local week = Config.WeekId()
	if week ~= currentWeek then
		currentWeek = week
		forgetBallots()
		ensureHall()
		for pl in pairs(profiles) do
			onBoard[pl] = nil
			task.spawn(ensureOnBoard, pl)
			refreshRegalia(pl)
		end
		redrawAll()
		coronation()
		lastDraw = os.clock()
	elseif os.clock() - lastDraw > 60 then
		lastDraw = os.clock()
		task.spawn(redrawAll)
	end
end
