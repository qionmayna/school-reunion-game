--[[
  LegendsConfig  (ModuleScript in ReplicatedStorage > Legends)
  ---------------------------------------------------------------
  All the settings for three features that work together:

    1. MY LOCKER     - claim a locker in the Hallway of Legends. Your name goes on it,
                       and you can pin photos inside it.
    2. PHOTOBOOTH    - the "Then & Now" booth in the lobby. One click takes a
                       two-part photo: THEN (school uniform, classroom) and
                       NOW (alumni formal, reunion party).
    3. LEGEND TITLES - titles shown above your head, earned by playing and saved.

  Both the server and every player's screen read this list.
  It is safe to change words, colors and goals here.
]]

local Config = {}

-- How many photos a player can keep, and how many fit inside a locker.
-- Photos are never deleted automatically: when the album is full, new photos
-- aren't saved until the player deletes some in My Album.
Config.ALBUM_MAX = 60
Config.LOCKER_SLOTS = 6
Config.BOOTH_MAX_PEOPLE = 6
Config.BOOTH_COUNTDOWN = 3
Config.BOOTH_COOLDOWN = 6           -- seconds between photos in the booth
Config.STUDIO_PHOTO_BUDDIES = 0     -- Studio testing only: extra pretend batchmates in photos (0 = off)
Config.DATASTORE_NAME = "HallwayLegends_v1"

-- Batch year players can pick in the booth (shown on their photos and saved)
Config.BATCH_YEAR_FIRST = 1960
Config.BATCH_YEAR_LAST = 2026
Config.DEFAULT_BATCH_YEAR = 2010

-- Outfits players can pick in the booth (ids from UniformGallery > OutfitCatalog)
Config.THEN_OUTFITS = { "BluePolo", "BlueBlouse", "MaroonPolo", "MaroonBlouse", "PERaglan", "PEStripe" }
Config.NOW_OUTFITS = { "AlumniBarong", "AlumniFilipiniana" }

-- Poses for photos. The numbers bend the arms (in degrees).
--   Up   = raise the upper arm to the side (90 = straight out)
--   Fwd  = raise the upper arm forward
--   Bend = bend the elbow forward;  BendIn = bend the forearm in toward the body (minus = outward/up)
--   HeadTilt / Lean = tilt the head / upper body;  LegOut = kick the left leg out to the side
Config.POSES = {
	{ Id = "Smile", Name = "Smile",  R = { Up = 6, Bend = 10 },  L = { Up = 6, Bend = 10 } },
	{ Id = "Wave",  Name = "Wave",   R = { Up = 95, BendIn = -75 }, L = { Up = 6, Bend = 10 } },
	{ Id = "Peace", Name = "Peace Sign", R = { Up = 20, Fwd = 50, Bend = 115 }, L = { Up = 6, Bend = 10 }, HeadTilt = -8 },
	{ Id = "Cheer", Name = "Cheer",  R = { Up = 150 }, L = { Up = 150 } },
	{ Id = "Hips",  Name = "Hands on Hips", R = { Up = 48, BendIn = 100 }, L = { Up = 48, BendIn = 100 } },
	{ Id = "Silly", Name = "Silly!", R = { Up = 150, BendIn = -30 }, L = { Up = 70, Fwd = 20, BendIn = -40 }, HeadTilt = 18, Lean = 10, LegOut = 25 },
}

-- GROUP POSES: when one is picked, EVERYONE on the stage does it together.
--   Spacing = how close people stand (normal is 3.1)
--   Jump = how high everyone jumps (studs), Hips/Knees = bend the legs (degrees)
--   Caps = graduation caps fly in the air in the NOW picture
Config.GROUP_POSES = {
	{ Id = "Hug",     Name = "Barkada Hug",   R = { Up = 82, Fwd = 22, BendIn = 28 }, L = { Up = 82, Fwd = 22, BendIn = 28 }, HeadTilt = 7, Spacing = 2.5 },
	{ Id = "Jump",    Name = "Jump Shot",     R = { Up = 150 }, L = { Up = 150 }, Jump = 1.3, Hips = 40, Knees = 75 },
	{ Id = "CapToss", Name = "Grad Cap Toss", R = { Up = 165, BendIn = -10 }, L = { Up = 60, Bend = 15 }, Caps = true },
	{ Id = "Heart",   Name = "Finger Heart",  R = { Up = 12, Fwd = 75, Bend = 105 }, L = { Up = 6, Bend = 10 }, HeadTilt = -10 },
}

-- Backgrounds for the NOW picture (the THEN picture is always the classroom)
Config.SCENES = {
	{ Id = "Party",  Name = "Reunion Party" },
	{ Id = "Grad",   Name = "Graduation Stage" },
	{ Id = "Gate",   Name = "School Gate" },
	{ Id = "Fiesta", Name = "Fiesta" },
}

-- Camera click when the photo is taken (Roblox licensed sound effect by Pro Sound Effects)
Config.SHUTTER_SOUND = "rbxassetid://9113678227"

function Config.GetPose(id)
	for _, p in ipairs(Config.POSES) do if p.Id == id then return p end end
	for _, p in ipairs(Config.GROUP_POSES) do if p.Id == id then return p end end
	return nil
end

function Config.GetGroupPose(id)
	for _, p in ipairs(Config.GROUP_POSES) do if p.Id == id then return p end end
	return nil
end

function Config.GetScene(id)
	for _, s in ipairs(Config.SCENES) do if s.Id == id then return s end end
	return nil
end

-- Campus areas for the "Campus Explorer" title (boxes on the map, in studs)
Config.AREAS = {
	{ Id = "Lobby",      MinX = -31, MaxX = 31,  MinZ = 60,   MaxZ = 117 },
	{ Id = "Hallway",    MinX = -10, MaxX = 10,  MinZ = -60,  MaxZ = 60 },
	{ Id = "Cafeteria",  MinX = -70, MaxX = -10, MinZ = -40,  MaxZ = 40 },
	{ Id = "Library",    MinX = 10,  MaxX = 60,  MinZ = 0,    MaxZ = 60 },
	{ Id = "Classrooms", MinX = 10,  MaxX = 50,  MinZ = -60,  MaxZ = 0 },
	{ Id = "Gardens",    MinX = -70, MaxX = 75,  MinZ = -90,  MaxZ = -60 },
	{ Id = "Court",      MinX = -45, MaxX = 45,  MinZ = -150, MaxZ = -90 },
}

-- LEGEND TITLES, in the order they appear in the Titles list.
--   Stat = a counter that goes up (Goal = how many needed)
--   Set  = a collection of different things (Goal = how many different ones)
Config.DEFAULT_TITLE = "Batchmate"
Config.TITLES = {
	{ Id = "Batchmate",       Name = "Batchmate",        Color = Color3.fromRGB(235, 235, 235), Desc = "Welcome back! Everyone starts as a Batchmate." },
	{ Id = "MostFriendly",    Name = "Most Friendly",    Color = Color3.fromRGB(255, 150, 190), Desc = "Take booth photos with 5 different batchmates.", Set = "Friends", Goal = 5 },
	{ Id = "ClassClown",      Name = "Class Clown",      Color = Color3.fromRGB(255, 200, 60),  Desc = "Strike the Silly! pose in 3 booth photos.", Stat = "SillyPhotos", Goal = 3 },
	{ Id = "Photogenic",      Name = "Photogenic",       Color = Color3.fromRGB(150, 220, 255), Desc = "Take 5 photos in the Then & Now Photobooth.", Stat = "Photos", Goal = 5 },
	{ Id = "LockerLegend",    Name = "Locker Legend",    Color = Color3.fromRGB(190, 140, 255), Desc = "Pin 4 photos inside your locker.", Stat = "MostPins", Goal = 4 },
	{ Id = "PatinteroLegend", Name = "Patintero Legend", Color = Color3.fromRGB(255, 120, 80),  Desc = "Make 10 trips HOME in Patintero Dash.", Stat = "DashTrips", Goal = 10 },
	{ Id = "LineGuardian",    Name = "Line Guardian",    Color = Color3.fromRGB(120, 170, 255), Desc = "Tag 5 runners while guarding in Patintero Dash.", Stat = "DashTags", Goal = 5 },
	{ Id = "ChampionBatch",   Name = "Champion Batch",   Color = Color3.fromRGB(255, 215, 0),   Desc = "Win 3 Patintero Dash matches.", Stat = "DashWins", Goal = 3 },
	{ Id = "FashionIcon",     Name = "Fashion Icon",     Color = Color3.fromRGB(255, 130, 220), Desc = "Wear 4 different uniforms from the Uniform Gallery.", Set = "Outfits", Goal = 4 },
	{ Id = "CampusExplorer",  Name = "Campus Explorer",  Color = Color3.fromRGB(120, 230, 140), Desc = "Visit all 7 parts of the campus.", Set = "Areas", Goal = 7 },
	{ Id = "Bookworm",        Name = "Bookworm",         Color = Color3.fromRGB(110, 215, 255), Desc = "Return 15 points of books in Quiet Please! (golden books count 3).", Stat = "BooksReturned", Goal = 15 },
	{ Id = "LibraryNinja",    Name = "Library Ninja",    Color = Color3.fromRGB(170, 120, 255), Desc = "Win 3 rounds of Quiet Please! (with at least 5 points).", Stat = "QuietWins", Goal = 3 },
	{ Id = "ReunionRegular",  Name = "Reunion Regular",  Color = Color3.fromRGB(255, 180, 100), Desc = "Come to the reunion on 3 different days.", Set = "Days", Goal = 3 },
	-- canteen titles (the quests are run by CanteenNPCServer)
	{ Id = "CanteenSuki",     Name = "Canteen Suki",     Color = Color3.fromRGB(255, 170, 90),  Desc = "Order food from Ate Nena or Manang Lorna 5 times.", Stat = "FoodOrders", Goal = 5 },
	{ Id = "FoodTripper",     Name = "Food Tripper",     Color = Color3.fromRGB(255, 215, 120), Desc = "Eat 6 different canteen foods (press EAT while holding it).", Set = "Foods", Goal = 6 },
	{ Id = "KainTayo",        Name = "Kain Tayo!",       Color = Color3.fromRGB(130, 225, 170), Desc = "Finish 3 meals while sitting at a canteen table.", Stat = "TableMeals", Goal = 3 },
	{ Id = "ChikaChampion",   Name = "Chika Champion",   Color = Color3.fromRGB(255, 140, 200), Desc = "Chat with 6 different people in the canteen.", Set = "CanteenChats", Goal = 6 },
	-- Guidance Office titles (run by GuidanceServer)
	{ Id = "MemoryKeeper",    Name = "Memory Keeper",    Color = Color3.fromRGB(120, 215, 205), Desc = "Answer 20 Memory Check questions right in the Guidance Office.", Stat = "MemoryCorrect", Goal = 20 },
	{ Id = "GuidanceGraduate", Name = "Guidance Graduate", Color = Color3.fromRGB(185, 230, 120), Desc = "Pass Ma'am Grace's Memory Check 3 times (4 or 5 right).", Stat = "MemoryPasses", Goal = 3 },
	{ Id = "SlamBookStar",    Name = "Slam Book Star",   Color = Color3.fromRGB(255, 165, 215), Desc = "Write in the Slam Book 3 times.", Stat = "SlamEntries", Goal = 3 },
	-- Cleaners' Duty title (run by CleanersDutyServer)
	{ Id = "CleanerOfTheYear", Name = "Cleaner of the Year", Color = Color3.fromRGB(150, 225, 160), Desc = "Help pass Ma'am Rosa's room check on Cleaners' Duty 3 times.", Stat = "CleanDuties", Goal = 3 },
	-- covered court basketball (run by BasketballServer)
	{ Id = "HoopLegend",      Name = "Hoop Legend",      Color = Color3.fromRGB(255, 140, 50),  Desc = "Score 25 baskets at the covered court.", Stat = "Buckets", Goal = 25 },
	-- coming back day after day
	{ Id = "LoyalBatchmate",  Name = "Loyal Batchmate",  Color = Color3.fromRGB(255, 225, 140), Desc = "Come back 7 days in a row (daily reward streak).", Stat = "BestStreak", Goal = 7 },
	-- Batch Levels (every activity gives Batch Points)
	{ Id = "HonorStudent",    Name = "Honor Student",    Color = Color3.fromRGB(160, 230, 255), Desc = "Reach Batch Level 5.", Stat = "Level", Goal = 5 },
	{ Id = "BatchOfficer",    Name = "Batch Officer",    Color = Color3.fromRGB(120, 200, 255), Desc = "Reach Batch Level 10.", Stat = "Level", Goal = 10 },
	{ Id = "BatchPresident",  Name = "Batch President",  Color = Color3.fromRGB(255, 200, 80),  Desc = "Reach Batch Level 20.", Stat = "Level", Goal = 20 },
	{ Id = "Valedictorian",   Name = "Valedictorian",    Color = Color3.fromRGB(255, 230, 120), Desc = "Reach Batch Level 35.", Stat = "Level", Goal = 35 },
	{ Id = "HallOfFamer",     Name = "Hall of Famer",    Color = Color3.fromRGB(255, 120, 200), Desc = "Reach Batch Level 50. A true Hallway Legend!", Stat = "Level", Goal = 50 },
}

function Config.GetTitle(id)
	for _, t in ipairs(Config.TITLES) do if t.Id == id then return t end end
	return nil
end

------------------------------------------------------------------------
-- BATCH POINTS (BP) AND BATCH LEVELS
-- Everything you do gives Batch Points. Points fill your Batch Level.
------------------------------------------------------------------------
-- points for each time a counter goes up by 1
Config.POINTS = {
	DashTrips = 10, DashTags = 8, DashWins = 25, DashRounds = 10,      -- Patintero Dash
	BooksReturned = 4, QuietWins = 20,                                -- Quiet Please!
	MemoryCorrect = 3, MemoryPasses = 15, SlamEntries = 10,            -- Guidance Office
	FoodOrders = 5, TableMeals = 10,                                   -- Canteen
	Photos = 10, SillyPhotos = 5,                                      -- Photobooth
	ChoresDone = 3, CleanDuties = 25,                                  -- Cleaners' Duty
	Buckets = 5,                                                       -- Basketball
	DanceMinutes = 5, RunwayWalks = 15, PageantVotes = 15,             -- Party and Pageant
}
-- points for something NEW in a collection (a new food, a new uniform...)
Config.SET_POINTS = { Foods = 15, Outfits = 15, Areas = 20, Friends = 20, CanteenChats = 10 }

-- Batch Points needed to go from level L to level L+1
function Config.PointsForLevel(level)
	return 100 + 50 * (level - 1)
end

-- level, points into this level, points needed for the next one
function Config.LevelFromPoints(bp)
	local level, left = 1, math.max(0, math.floor(bp or 0))
	while left >= Config.PointsForLevel(level) and level < 999 do
		left -= Config.PointsForLevel(level)
		level += 1
	end
	return level, left, Config.PointsForLevel(level)
end

-- DAILY REWARD: come back every day. The streak grows up to 7 days.
Config.DAILY_BASE = 50          -- day 1
Config.DAILY_STEP = 25          -- + this for every day of the streak
Config.DAILY_MAX_STREAK = 7     -- day 7 and after: 50 + 6 * 25 = 200 BP
Config.DAILY_TZ_HOURS = 8       -- a new day starts at midnight Philippine time

function Config.DayNumber(t)
	return math.floor(((t or os.time()) + Config.DAILY_TZ_HOURS * 3600) / 86400)
end

function Config.DailyReward(streak)
	return Config.DAILY_BASE + Config.DAILY_STEP * (math.min(streak, Config.DAILY_MAX_STREAK) - 1)
end

return Config
