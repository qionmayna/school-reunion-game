--[[
  LegendsServer  (Script in ServerScriptService)
  ---------------------------------------------------------------
  The "school registrar" for three features:

  1. MY LOCKER
     Every hallway locker has a prompt. A free locker says "Claim Locker".
     Claiming puts your name (and your Legend title) on the door plate.
     One locker per player; claiming another one moves you there.
     Your locker number is saved, so next visit you get it back if it's free.
     Inside your locker are 6 photo spots. Pin any photo from your album.
     Other players can "Peek Inside" your locker to see your photos.

  2. THEN & NOW PHOTOBOOTH  (lobby, front-right corner)
     Everyone standing on the booth stage is in the photo. Each person picks a
     THEN school uniform, a NOW alumni outfit and a pose. One click makes a
     two-part picture: THEN (in uniform, at the chalkboard) and NOW (in formal
     wear, at the reunion). Everyone in it gets a copy in their album.

     Why not a real screenshot? Roblox games can't save screenshots. So the
     photo is saved as a small "recipe" (who was in it, their outfit and pose).
     When someone looks at it, the server rebuilds the scene as frozen avatar
     figures and the screen shows them in a little 3D picture frame
     (a ViewportFrame). See the PhotoStudio module inside this script.

  3. LEGEND TITLES
     Earned by playing (photos, Patintero, Uniform Gallery, exploring...).
     The chosen title floats above your head and appears on your locker plate.
     Other scripts report progress with:
        game.ServerStorage.LegendsAward:Fire(player, "DashTrips", 1)
        game.ServerStorage.LegendsAward:Fire(player, "Outfits", "BluePolo")

  Everything is saved with a DataStore (key "p_<UserId>").
  In Studio, saving only works if Game Settings > Security >
  "Enable Studio Access to API Services" is ON. If it is off, the game still
  works but forgets everything when you stop.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local folder = ReplicatedStorage:WaitForChild("Legends")
local Config = require(folder:WaitForChild("LegendsConfig"))
local Request = folder:WaitForChild("LegendsRequest")
local Event = folder:WaitForChild("LegendsEvent")
local Catalog = require(ReplicatedStorage:WaitForChild("UniformGallery"):WaitForChild("OutfitCatalog"))
local PhotoStudio = require(script:WaitForChild("PhotoStudio"))
local Passes = require(ReplicatedStorage:WaitForChild("Passes"):WaitForChild("PassConfig"))

local lockersFolder = workspace:WaitForChild("School"):WaitForChild("Hallway"):WaitForChild("Lockers")
local booth = workspace.School:WaitForChild("Lobby"):WaitForChild("Photobooth")
local zone = workspace:WaitForChild("GameplayMarkers"):WaitForChild("Photobooth"):WaitForChild("PhotoboothZone")

-- other scripts tell us about progress through this
local award = ServerStorage:FindFirstChild("LegendsAward") or Instance.new("BindableEvent")
award.Name = "LegendsAward"
award.Parent = ServerStorage

-- other scripts (like PageantServer's daily tasks) hear about every bit of progress here
local progress = ServerStorage:FindFirstChild("LegendsProgress") or Instance.new("BindableEvent")
progress.Name = "LegendsProgress"
progress.Parent = ServerStorage

local profiles = {}      -- [player] = saved data
local canSave = {}       -- [player] = true if their data loaded properly
local knownPhotos = {}   -- [photoId] = photo recipe (from players in this server)
local lastRequest = {}   -- [player] = time of last screen request

------------------------------------------------------------------------
-- Saving and loading
------------------------------------------------------------------------
local store
do
	local ok, result = pcall(function() return DataStoreService:GetDataStore(Config.DATASTORE_NAME) end)
	if ok then store = result else warn("[Legends] DataStore unavailable:", result) end
end

local function emptyPins()
	local t = {}
	for i = 1, Config.LOCKER_SLOTS do t[i] = "" end
	return t
end

local function newProfile()
	return { v = 1, locker = 0, album = {}, pins = emptyPins(), title = Config.DEFAULT_TITLE,
		earned = { [Config.DEFAULT_TITLE] = true }, stats = {}, sets = {}, batchYear = Config.DEFAULT_BATCH_YEAR,
		bp = 0, daily = { d = 0, s = 0 }, frame = "Classic" }
end

-- makes sure every field exists (older saves may miss some)
local function tidy(p)
	local fresh = newProfile()
	if type(p) ~= "table" then return fresh end
	if p.bp == nil then
		-- a save from before Batch Points: count the points for what was already done
		local bp = 0
		for stat, n in pairs(type(p.stats) == "table" and p.stats or {}) do
			if Config.POINTS[stat] and type(n) == "number" then bp += Config.POINTS[stat] * n end
		end
		for set, items in pairs(type(p.sets) == "table" and p.sets or {}) do
			if Config.SET_POINTS[set] and type(items) == "table" then
				for _ in pairs(items) do bp += Config.SET_POINTS[set] end
			end
		end
		p.bp = math.floor(bp)
	end
	for k, v in pairs(fresh) do if type(p[k]) ~= type(v) then p[k] = v end end
	for i = 1, Config.LOCKER_SLOTS do if type(p.pins[i]) ~= "string" then p.pins[i] = "" end end
	p.earned[Config.DEFAULT_TITLE] = true
	return p
end

local function key(player) return "p_" .. player.UserId end

local function load(player)
	if not store then return newProfile(), false end
	for attempt = 1, 3 do
		local ok, result = pcall(function() return store:GetAsync(key(player)) end)
		if ok then return tidy(result), true end
		warn("[Legends] Load failed for", player.Name, "(try " .. attempt .. "):", result)
		if tostring(result):find("API") or tostring(result):find("403") then break end   -- Studio access is off: no point retrying
		task.wait(1.5 * attempt)
	end
	return newProfile(), false
end

local function save(player)
	local p = profiles[player]
	if not (store and p and canSave[player]) then return end
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function() return p end)
	end)
	if not ok then warn("[Legends] Save failed for", player.Name, err) end
end

-- save soon (used right after a photo is added or deleted), at most every 8 seconds
local saveQueued = {}
local function saveSoon(player)
	if saveQueued[player] then return end
	saveQueued[player] = true
	task.delay(8, function()
		saveQueued[player] = nil
		if player.Parent then save(player) end
	end)
end

------------------------------------------------------------------------
-- Little helpers
------------------------------------------------------------------------
local function notice(player, text, kind)
	Event:FireClient(player, "Notice", text, kind or "info")
end

local function countKeys(t)
	local n = 0
	for _ in pairs(t or {}) do n += 1 end
	return n
end

local function inBox(part, pos)
	local p = part.CFrame:PointToObjectSpace(pos)
	local h = part.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

local function findPhoto(profile, id)
	for _, ph in ipairs(profile.album) do if ph.id == id then return ph end end
	return nil
end

------------------------------------------------------------------------
-- Titles and progress
------------------------------------------------------------------------
local updatePlate   -- defined below (lockers)

local function progressOf(p, t)
	if t.Stat then return p.stats[t.Stat] or 0 end
	if t.Set then return countKeys(p.sets[t.Set]) end
	return 1
end

local function progressTable(p)
	local out = {}
	for _, t in ipairs(Config.TITLES) do out[t.Id] = progressOf(p, t) end
	return out
end

local function showTitle(player)
	local p = profiles[player]
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not (p and head) then return end
	local t = Config.GetTitle(p.title) or Config.GetTitle(Config.DEFAULT_TITLE)
	local gui = head:FindFirstChild("LegendTitle")
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = "LegendTitle"
		gui.Size = UDim2.new(5.5, 0, 0.6, 0)
		gui.StudsOffset = Vector3.new(0, 2.2, 0)
		gui.MaxDistance = 90
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.Name = "TitleText"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextStrokeTransparency = 0.35
		label.TextStrokeColor3 = Color3.fromRGB(30, 20, 40)
		label.Parent = gui
		gui.Parent = head
	end
	local level = player:GetAttribute("BatchLevel")
	gui.TitleText.Text = "★ " .. t.Name .. " ★" .. (level and ("  Lv " .. level) or "")
	gui.TitleText.TextColor3 = t.Color
end

local function checkTitles(player)
	local p = profiles[player]
	if not p then return end
	for _, t in ipairs(Config.TITLES) do
		if t.Goal and not p.earned[t.Id] and progressOf(p, t) >= t.Goal then
			p.earned[t.Id] = true
			Event:FireClient(player, "TitleEarned", t.Id)
		end
	end
	-- how many titles you've earned (not counting the starting "Batchmate"); the DJ booth reads this
	local n = 0
	for id in pairs(p.earned) do
		if id ~= Config.DEFAULT_TITLE and Config.GetTitle(id) then n += 1 end
	end
	player:SetAttribute("TitlesEarned", n)
end

local function setStatMax(player, stat, n)
	local p = profiles[player]
	if not p then return end
	if n > (p.stats[stat] or 0) then p.stats[stat] = n end
	checkTitles(player)
end

------------------------------------------------------------------------
-- Batch Points and Batch Levels (see LegendsConfig)
------------------------------------------------------------------------
-- shows your level on the player list and on your character (the screens read the attributes)
local function showLevel(player)
	local p = profiles[player]
	if not p then return end
	local level, into, need = Config.LevelFromPoints(p.bp)
	player:SetAttribute("BatchPoints", p.bp)
	player:SetAttribute("BatchLevel", level)
	player:SetAttribute("LevelInto", into)
	player:SetAttribute("LevelNeed", need)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	local lv = stats:FindFirstChild("Level")
	if not lv then
		lv = Instance.new("IntValue")
		lv.Name = "Level"
		lv.Parent = stats
	end
	lv.Value = level
	return level
end

local function giveBP(player, amount, reason)
	local p = profiles[player]
	if not p or not amount or amount <= 0 then return end
	-- VIP Alumni / 2x Batch Points passes double everything (not dev test points)
	if reason ~= "Dev" then amount *= Passes.BPMultiplier(player) end
	local before = Config.LevelFromPoints(p.bp)
	p.bp += math.floor(amount)
	local after = showLevel(player)
	Event:FireClient(player, "BP", math.floor(amount), reason)
	if after > before then
		setStatMax(player, "Level", after)
		Event:FireClient(player, "LevelUp", after)
		showTitle(player)
		saveSoon(player)
	end
end

local function addStat(player, stat, n)
	progress:Fire(player, stat, n or 1)
	local p = profiles[player]
	if not p then return end
	p.stats[stat] = (p.stats[stat] or 0) + (n or 1)
	checkTitles(player)
	local each = Config.POINTS[stat]
	if each then giveBP(player, each * (n or 1), stat) end
end

local function addToSet(player, set, item)
	progress:Fire(player, set, item)
	local p = profiles[player]
	if not p then return end
	p.sets[set] = p.sets[set] or {}
	if p.sets[set][item] then return end
	p.sets[set][item] = true
	checkTitles(player)
	local pts = Config.SET_POINTS[set]
	if pts then giveBP(player, pts, set) end
end

-- the daily reward: once per day (Philippine time), bigger with every day in a row
local function dailyReward(player)
	local p = profiles[player]
	if not p then return end
	local today = Config.DayNumber()
	local d = p.daily
	if d.d == today then return end
	d.s = (d.d == today - 1) and (d.s + 1) or 1
	d.d = today
	local amount = Config.DailyReward(d.s)
	setStatMax(player, "BestStreak", d.s)
	task.delay(4, function()
		if not player.Parent then return end
		Event:FireClient(player, "Daily", amount, d.s)
		giveBP(player, amount, "Daily")
	end)
	saveSoon(player)
end

award.Event:Connect(function(player, kind, value)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or type(kind) ~= "string" then return end
	if type(value) == "string" then addToSet(player, kind, value) else addStat(player, kind, tonumber(value) or 1) end
end)

------------------------------------------------------------------------
-- Lockers
------------------------------------------------------------------------
local lockerByNo = {}   -- [number] = locker model
local owner = {}        -- [number] = player

local NAME_FREE = Color3.fromRGB(222, 178, 70)
local NAME_TAKEN = Color3.fromRGB(255, 255, 255)

local function firstPin(p)
	for i = 1, Config.LOCKER_SLOTS do
		if p.pins[i] ~= "" then return p.pins[i] end
	end
	return ""
end

updatePlate = function(no)
	local locker = lockerByNo[no]
	if not locker then return end
	local who = owner[no]
	local p = who and profiles[who]
	local plate = locker:FindFirstChild("LegendPlate")
	local gui = plate and plate:FindFirstChild("PlateGui")
	local frame = gui and gui:FindFirstChildOfClass("Frame")
	if frame then
		local t = p and Config.GetTitle(p.title)
		frame.NameLabel.Text = who and who.DisplayName or ("No. " .. no)
		frame.NameLabel.TextColor3 = who and NAME_TAKEN or NAME_FREE
		frame.TitleLabel.Text = t and t.Name or "free locker"
		frame.TitleLabel.TextColor3 = t and t.Color or Color3.fromRGB(200, 195, 210)
	end
	local prompt = locker.LockerBody:FindFirstChild("LockerPrompt")
	if prompt then
		prompt.ActionText = who and "Peek Inside" or "Claim Locker"
		prompt.ObjectText = who and (who.DisplayName .. "'s Locker") or ("Locker No. " .. no)
	end
	locker:SetAttribute("OwnerId", who and who.UserId or nil)
	locker:SetAttribute("OwnerName", who and who.DisplayName or nil)
	-- the first pinned photo is shown on the outside of the door (the screens draw it)
	local pin = p and firstPin(p) or ""
	locker:SetAttribute("DoorPhoto", pin ~= "" and pin or nil)
	local frameP = locker:FindFirstChild("DoorPhotoFrame")
	if pin ~= "" and not frameP then
		local normal = Vector3.new((locker.Vent.Position.X - locker.LockerBody.Position.X) > 0 and 1 or -1, 0, 0)
		local body = locker.LockerBody
		local pos = Vector3.new(body.Position.X + normal.X * (body.Size.X / 2 + 0.04), body.Position.Y - 0.6, body.Position.Z - 0.15)
		frameP = Instance.new("Part")
		frameP.Name = "DoorPhotoFrame"
		frameP.Anchored, frameP.CanCollide, frameP.CanQuery, frameP.CanTouch = true, false, false, false
		frameP.Size = Vector3.new(1.5, 1.05, 0.05)
		frameP.Color = Color3.fromRGB(250, 248, 240)
		frameP.Material = Enum.Material.SmoothPlastic
		frameP.CFrame = CFrame.lookAt(pos, pos + normal) * CFrame.Angles(0, 0, math.rad(-4))
		frameP.Parent = locker
	elseif pin == "" and frameP then
		frameP:Destroy()
	end
end

local function lockerView(no, viewer)
	local who = owner[no]
	local p = who and profiles[who]
	if not p then return nil end
	local slots = {}
	for i = 1, Config.LOCKER_SLOTS do
		slots[i] = (p.pins[i] ~= "" and findPhoto(p, p.pins[i])) or false
	end
	local mine = (who == viewer)
	return {
		no = no, ownerId = who.UserId, ownerName = who.DisplayName, title = p.title, mine = mine,
		slots = slots, album = mine and p.album or nil, frame = p.frame,
	}
end

local function release(player)
	for no, who in pairs(owner) do
		if who == player then
			owner[no] = nil
			updatePlate(no)
		end
	end
	player:SetAttribute("LockerNo", nil)
end

local function claim(player, no)
	local p = profiles[player]
	if not p or owner[no] then return false end
	release(player)
	owner[no] = player
	p.locker = no
	player:SetAttribute("LockerNo", no)
	updatePlate(no)
	return true
end

local function onLockerPrompt(player, no)
	local p = profiles[player]
	if not p then notice(player, "Still loading your locker key... try again in a second.") return end
	local who = owner[no]
	if not who then
		local had = player:GetAttribute("LockerNo")
		claim(player, no)
		notice(player, had and ("You moved to Locker No. " .. no .. ". Your photos came with you!")
			or ("Locker No. " .. no .. " is yours! Pin photos from the Then & Now Photobooth inside it."), "good")
	end
	Event:FireClient(player, "ShowLocker", lockerView(no, player))
end

for _, locker in ipairs(lockersFolder:GetChildren()) do
	local no = locker:GetAttribute("LockerNo")
	local body = locker:FindFirstChild("LockerBody")
	if no and body then
		lockerByNo[no] = locker
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "LockerPrompt"
		prompt.HoldDuration = 0.25
		prompt.MaxActivationDistance = 6
		prompt.RequiresLineOfSight = false
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		prompt.UIOffset = Vector2.new(0, 0)
		prompt.Parent = body
		prompt.Triggered:Connect(function(player) onLockerPrompt(player, no) end)
		updatePlate(no)
	end
end

------------------------------------------------------------------------
-- Photobooth
------------------------------------------------------------------------
local choices = {}      -- [player] = { th = THEN outfit ("" = own clothes), nw = "" (NOW = own avatar), pose = id }
local boothBusy = false
local lastShot = 0
local flashLight = booth:FindFirstChild("Flash") and booth.Flash:FindFirstChild("FlashLight")

local function validChoice(list, id)
	for _, v in ipairs(list) do if v == id then return true end end
	return false
end

local function getChoice(player)
	local c = choices[player]
	if not c then
		c = { th = Config.THEN_OUTFITS[1], nw = "", pose = "Smile", grp = "None", sc = Config.SCENES[1].Id }
		choices[player] = c
	end
	if not c.yr then
		local p = profiles[player]
		c.yr = p and p.batchYear or nil
	end
	return c
end

local function validYear(y)
	return type(y) == "number" and y == math.floor(y) and y >= Config.BATCH_YEAR_FIRST and y <= Config.BATCH_YEAR_LAST
end

local function playersInBooth()
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and inBox(zone, root.Position) then
			table.insert(list, { player = pl, x = root.Position.X })
		end
	end
	table.sort(list, function(a, b) return a.x < b.x end)   -- left to right, as the camera sees them
	local out = {}
	for i, e in ipairs(list) do
		if i > Config.BOOTH_MAX_PEOPLE then break end
		out[i] = e.player
	end
	return out
end

-- Saves the photo in the player's album (it stays until they delete it) and,
-- if they have a locker with an empty spot, pins it there too.
-- Returns { saved = bool, pinned = slot or nil, count = photos in album }
-- Yearbook Pro owners get a bigger album
local function albumMax(player)
	return Passes.Has(player, "YearbookPro") and Passes.ALBUM_MAX_PRO or Config.ALBUM_MAX
end

local function addToAlbum(player, photo)
	local p = profiles[player]
	if not p then return { saved = false, count = 0 } end
	if #p.album >= albumMax(player) then
		return { saved = false, full = true, count = #p.album }
	end
	table.insert(p.album, photo)
	local pinned
	local no = player:GetAttribute("LockerNo")
	if no then
		for i = 1, Config.LOCKER_SLOTS do
			if p.pins[i] == "" then
				p.pins[i] = photo.id
				pinned = i
				break
			end
		end
		if pinned then
			local count = 0
			for i = 1, Config.LOCKER_SLOTS do if p.pins[i] ~= "" then count += 1 end end
			setStatMax(player, "MostPins", count)
			updatePlate(no)
		end
	end
	saveSoon(player)
	return { saved = true, pinned = pinned, count = #p.album }
end

local shutter = Instance.new("Sound")
shutter.Name = "Shutter"
shutter.SoundId = Config.SHUTTER_SOUND
shutter.Volume = 0.8
shutter.RollOffMaxDistance = 60
shutter.Parent = booth:FindFirstChild("CameraBody") or booth:FindFirstChildWhichIsA("BasePart", true)

local function flash()
	if shutter.Parent then shutter:Play() end
	if not flashLight then return end
	flashLight.Brightness = 10
	TweenService:Create(flashLight, TweenInfo.new(0.6), { Brightness = 0 }):Play()
end

local function takePhoto(trigger)
	if boothBusy then notice(trigger, "Say cheese! A photo is already being taken.") return end
	if os.clock() - lastShot < Config.BOOTH_COOLDOWN then notice(trigger, "The camera is getting ready... try again in a moment.") return end
	local people = playersInBooth()
	if #people == 0 then notice(trigger, "Step onto the photobooth stage first, then take the photo!") return end
	boothBusy = true
	local ok, err = pcall(function()
		-- the group pose and background: the person who pressed the button decides,
		-- otherwise the first person on the stage who picked a group pose
		local tc = getChoice(trigger)
		local grp = Config.GetGroupPose(tc.grp) and tc.grp or nil
		if not grp then
			for _, pl in ipairs(people) do
				local g = getChoice(pl).grp
				if Config.GetGroupPose(g) then grp = g break end
			end
		end
		local sc = Config.GetScene(tc.sc) and tc.sc or Config.SCENES[1].Id
		local grpName = grp and Config.GetGroupPose(grp).Name or nil
		for s = Config.BOOTH_COUNTDOWN, 1, -1 do
			for _, pl in ipairs(people) do Event:FireClient(pl, "BoothCountdown", s, grpName) end
			task.wait(1)
		end
		people = playersInBooth()     -- whoever is still on the stage
		if #people == 0 then notice(trigger, "Everyone left the stage! No photo this time.") return end
		flash()
		local ppl = {}
		for _, pl in ipairs(people) do
			local c = getChoice(pl)
			table.insert(ppl, { u = pl.UserId, n = pl.DisplayName, p = grp or c.pose, th = c.th, nw = "", yr = c.yr })   -- NOW = your own avatar
		end
		if RunService:IsStudio() then
			-- pretend batchmates so a group photo can be tested alone
			for b = 1, Config.STUDIO_PHOTO_BUDDIES do
				local pose = Config.POSES[math.random(#Config.POSES)].Id
				table.insert(ppl, { u = -b, n = "Test Batchmate " .. b, p = grp or pose, yr = getChoice(trigger).yr,
					th = Config.THEN_OUTFITS[math.random(#Config.THEN_OUTFITS)], nw = Config.NOW_OUTFITS[math.random(#Config.NOW_OUTFITS)] })
			end
		end
		local photo = { id = HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 16), t = os.time(), ppl = ppl, g = grp, sc = sc }
		knownPhotos[photo.id] = photo
		task.spawn(PhotoStudio.ensure, photo)
		for _, pl in ipairs(people) do
			local result = addToAlbum(pl, photo)
			if not grp and getChoice(pl).pose == "Silly" then addStat(pl, "SillyPhotos", 1) end
			for _, other in ipairs(people) do
				if other ~= pl then addToSet(pl, "Friends", tostring(other.UserId)) end
			end
			addStat(pl, "Photos", 1)
			result.max = albumMax(pl)
			Event:FireClient(pl, "PhotoTaken", photo, result)
		end
	end)
	if not ok then warn("[Legends] Photo error:", err) end
	lastShot = os.clock()
	boothBusy = false
end

local camPrompt = booth:FindFirstChild("CameraBody") and booth.CameraBody:FindFirstChild("PhotoPrompt")
if camPrompt then camPrompt.Triggered:Connect(takePhoto) end

------------------------------------------------------------------------
-- Requests from players' screens
------------------------------------------------------------------------
local function stateFor(player)
	local p = profiles[player]
	if not p then return nil end
	return {
		locker = player:GetAttribute("LockerNo") or 0, title = p.title, earned = p.earned, bp = p.bp,
		streak = p.daily and p.daily.s or 0,
		progress = progressTable(p), choice = getChoice(player), albumCount = #p.album, albumMax = albumMax(player), frame = p.frame,
		saving = canSave[player] == true,
	}
end

local handlers = {}

function handlers.GetState(player)
	return stateFor(player)
end

-- Yearbook Pro: pick the frame your photos are shown in
function handlers.SetFrame(player, id)
	local p = profiles[player]
	if not p or type(id) ~= "string" then return false, "That didn't work." end
	local f = Passes.GetFrame(id)
	if f.Id ~= id then return false, "Unknown frame." end
	if not f.Free and not Passes.Has(player, "YearbookPro") then
		return false, "Photo frames come with the Yearbook Pro pass."
	end
	p.frame = id
	saveSoon(player)
	return true, stateFor(player)
end

function handlers.MyLocker(player)
	local no = player:GetAttribute("LockerNo")
	if not no then return nil end
	return lockerView(no, player)
end

function handlers.Album(player)
	local p = profiles[player]
	return p and p.album or {}
end

function handlers.Pin(player, slot, photoId)
	local p = profiles[player]
	local no = player:GetAttribute("LockerNo")
	if not (p and no) then return false, "Claim a locker in the hallway first!" end
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > Config.LOCKER_SLOTS then return false end
	if type(photoId) ~= "string" or not findPhoto(p, photoId) then return false, "That photo isn't in your album." end
	for i = 1, Config.LOCKER_SLOTS do if p.pins[i] == photoId then p.pins[i] = "" end end   -- one spot per photo
	p.pins[slot] = photoId
	local count = 0
	for i = 1, Config.LOCKER_SLOTS do if p.pins[i] ~= "" then count += 1 end end
	setStatMax(player, "MostPins", count)
	updatePlate(no)
	return true, lockerView(no, player)
end

function handlers.Unpin(player, slot)
	local p = profiles[player]
	local no = player:GetAttribute("LockerNo")
	if not (p and no) or type(slot) ~= "number" or not p.pins[slot] then return false end
	p.pins[slot] = ""
	updatePlate(no)
	return true, lockerView(no, player)
end

function handlers.EquipTitle(player, id)
	local p = profiles[player]
	if not p or type(id) ~= "string" or not p.earned[id] or not Config.GetTitle(id) then return false end
	p.title = id
	showTitle(player)
	local no = player:GetAttribute("LockerNo")
	if no then updatePlate(no) end
	return true, stateFor(player)
end

function handlers.BoothChoice(player, kind, value)
	local c = getChoice(player)
	-- THEN outfit: a school uniform, an alumni outfit, or "" (deselected = your own clothes)
	if kind == "th" and (value == "" or validChoice(Config.THEN_OUTFITS, value) or validChoice(Config.NOW_OUTFITS, value)) then c.th = value
	elseif kind == "pose" and type(value) == "string" and Config.GetPose(value) then c.pose = value
	elseif kind == "grp" and (value == "None" or Config.GetGroupPose(value)) then c.grp = value
	elseif kind == "sc" and Config.GetScene(value) then c.sc = value
	elseif kind == "yr" and validYear(value) then
		c.yr = value
		local p = profiles[player]
		if p then p.batchYear = value end
		player:SetAttribute("BatchYear", value)
	else return false end
	return true, c
end

-- deletes a photo from the album (and from the locker if it was pinned)
function handlers.DeletePhoto(player, photoId)
	local p = profiles[player]
	if not p or type(photoId) ~= "string" then return false end
	local index
	for i, ph in ipairs(p.album) do if ph.id == photoId then index = i break end end
	if not index then return false, "That photo isn't in your album." end
	table.remove(p.album, index)
	local unpinned = false
	for i = 1, Config.LOCKER_SLOTS do
		if p.pins[i] == photoId then p.pins[i] = "" unpinned = true end
	end
	local no = player:GetAttribute("LockerNo")
	if unpinned and no then updatePlate(no) end
	saveSoon(player)
	return true, #p.album
end

function handlers.TakePhoto(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (root and inBox(zone, root.Position)) then return false, "Step onto the photobooth stage first!" end
	task.spawn(takePhoto, player)
	return true
end

-- builds a photo's frozen figures (if needed) so screens can show it
function handlers.EnsurePhoto(player, photoId)
	local photo = type(photoId) == "string" and knownPhotos[photoId]
	if not photo then return false end
	return PhotoStudio.ensure(photo)
end

Request.OnServerInvoke = function(player, action, ...)
	local h = type(action) == "string" and handlers[action]
	if not h then return false end
	-- spam guard: each player has a small bucket of requests that refills over time
	local now = os.clock()
	local b = lastRequest[player] or { tokens = 12, at = now }
	b.tokens = math.min(12, b.tokens + (now - b.at) * 6)
	b.at = now
	lastRequest[player] = b
	if action ~= "EnsurePhoto" then   -- looking at photos is free; building each one only happens once
		if b.tokens < 1 then return false, "Slow down a little!" end
		b.tokens -= 1
	end
	local ok, a, b = pcall(h, player, ...)
	if not ok then warn("[Legends] Request error:", action, a) return false end
	return a, b
end

------------------------------------------------------------------------
-- Joining and leaving
------------------------------------------------------------------------
local function onCharacter(player, character)
	character:WaitForChild("Head", 10)
	task.wait(0.5)   -- let outfits/appearance settle first
	showTitle(player)
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	local profile, ok = load(player)
	if player.Parent == nil then return end
	profiles[player] = profile
	canSave[player] = ok
	player:SetAttribute("BatchYear", profile.batchYear)   -- the pageant boards show it
	-- take the old pretend "Test Batchmate" figures (Studio testing) out of saved photos
	local cleaned = false
	for _, ph in ipairs(profile.album) do
		if type(ph.ppl) == "table" then
			for i = #ph.ppl, 1, -1 do
				local person = ph.ppl[i]
				if type(person) == "table" and type(person.n) == "string" and person.n:match("^Test Batchmate") then
					table.remove(ph.ppl, i)
					cleaned = true
				end
			end
		end
		knownPhotos[ph.id] = ph
	end
	if cleaned then saveSoon(player) end
	addToSet(player, "Days", os.date("!%Y-%m-%d"))
	showLevel(player)
	setStatMax(player, "Level", player:GetAttribute("BatchLevel") or 1)
	dailyReward(player)
	checkTitles(player)
	-- get your saved locker back if nobody else has it
	local no = profile.locker
	if no and no > 0 and lockerByNo[no] and not owner[no] then
		claim(player, no)
	end
	if player.Character then task.spawn(onCharacter, player, player.Character) end
	Event:FireClient(player, "State", stateFor(player))
	if not ok then
		if RunService:IsStudio() then
			warn("[Legends] Saving is off in Studio. Turn on Game Settings > Security > Enable Studio Access to API Services to test saving.")
		else
			notice(player, "Your saved lockers and titles couldn't load right now. This visit won't be saved.", "alert")
		end
	end
end

-- Dev panel hook (ServerStorage.LegendsDev). Only DevPanelServer calls this, after checking
-- that the player is the game's owner. These change the player's real saved progress.
local devHook = ServerStorage:FindFirstChild("LegendsDev") or Instance.new("BindableFunction")
devHook.Name = "LegendsDev"
devHook.Parent = ServerStorage
devHook.OnInvoke = function(player, action)
	local p = profiles[player]
	if not p then return false, "Profile not loaded yet" end
	if action == "GrantAllTitles" then
		for _, t in ipairs(Config.TITLES) do
			if not p.earned[t.Id] then
				p.earned[t.Id] = true
				Event:FireClient(player, "TitleEarned", t.Id)
			end
		end
	elseif action == "ResetTitles" then
		-- titles come back from progress, so progress is cleared too
		p.earned = { [Config.DEFAULT_TITLE] = true }
		p.stats, p.sets = {}, {}
		p.bp = 0
		p.daily = { d = 0, s = 0 }
		p.title = Config.DEFAULT_TITLE
		showLevel(player)
		showTitle(player)
	elseif action == "AddBP" then
		giveBP(player, 500, "Dev")
	elseif action == "CleanTestItems" then
		-- removes collection items made by automated tests (names starting with "Test")
		for set, items in pairs(p.sets) do
			for item in pairs(items) do
				if tostring(item):find("^Test") then
					items[item] = nil
					p.bp = math.max(0, p.bp - (Config.SET_POINTS[set] or 0))
				end
			end
		end
		showLevel(player)
	else
		return false, "Unknown action"
	end
	checkTitles(player)
	saveSoon(player)
	Event:FireClient(player, "State", stateFor(player))
	return true, "Done"
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, pl in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, pl) end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	release(player)
	profiles[player], canSave[player], choices[player], lastRequest[player] = nil, nil, nil, nil
end)

game:BindToClose(function()
	local waiting = 0
	for _, pl in ipairs(Players:GetPlayers()) do
		waiting += 1
		task.spawn(function() save(pl) waiting -= 1 end)
	end
	local t = os.clock()
	while waiting > 0 and os.clock() - t < 20 do task.wait(0.2) end
end)

-- autosave every 2 minutes, and check which campus areas people are in
task.spawn(function()
	local lastSave = os.clock()
	while true do
		task.wait(2)
		for _, pl in ipairs(Players:GetPlayers()) do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if root and profiles[pl] then
				local pos = root.Position
				for _, a in ipairs(Config.AREAS) do
					if pos.X >= a.MinX and pos.X <= a.MaxX and pos.Z >= a.MinZ and pos.Z <= a.MaxZ then
						if not (profiles[pl].sets.Areas and profiles[pl].sets.Areas[a.Id]) then
							addToSet(pl, "Areas", a.Id)
							Event:FireClient(pl, "Notice", "Explored: " .. a.Id .. " (" .. countKeys(profiles[pl].sets.Areas) .. "/" .. #Config.AREAS .. ")", "info")
						end
						break
					end
				end
			end
		end
		if os.clock() - lastSave > 120 then
			lastSave = os.clock()
			for _, pl in ipairs(Players:GetPlayers()) do task.spawn(save, pl) end
		end
	end
end)
