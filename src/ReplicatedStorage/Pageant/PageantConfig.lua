--[[
  PageantConfig  (ModuleScript in ReplicatedStorage.Pageant)
  Settings for "Muse & Escort of the Week". The server and the screens
  both read this.

  How it works:
   - Every day there are 3 "tasks of the day" (the same for everyone).
     Do any 1 of them and your votes for today unlock:
     1 vote for a Muse and 1 vote for an Escort.
   - Anyone can run for Muse or Escort at the Candidate Wall.
     You can't vote for yourself.
   - Votes add up all week. Every Saturday at 00:00 (Philippine time)
     the week ends: the top Muse and the top Escort are crowned, go up
     on the Hall of Fame, and wear a sash and crown all next week.
     Then voting starts again from zero.
]]

local C = {}

-- days and weeks follow this time zone (8 = Philippine time, UTC+8)
C.TZ_OFFSET_HOURS = 8
-- the week starts (and the votes reset) on this day at 00:00. 0 = Sunday ... 6 = Saturday
C.RESET_WEEKDAY = 6

C.TASKS_PER_DAY = 3          -- how many tasks are offered each day (do 1 of them)
C.DANCE_SECONDS = 60         -- the dance task: dance this long on the party floor
C.MIN_ACCOUNT_AGE_DAYS = 3   -- brand-new accounts can't vote (stops throwaway accounts)
C.BALLOT_SIZE = 40           -- most candidates shown on the ballot, per category
C.HALL_SIZE = 12             -- weeks kept on the Hall of Fame

C.CATEGORIES = {
	{ Id = "Muse", Name = "Muse", Color = Color3.fromRGB(224, 92, 150) },
	{ Id = "Escort", Name = "Escort", Color = Color3.fromRGB(70, 120, 200) },
}

-- Runway walk: candidates walk the catwalk and strike 3 poses at the end,
-- then a final pose back on the stage. Roblox's own emote animations
-- (the same ones the Dance menu uses), so any game may play them.
C.RUNWAY_COOLDOWN = 60       -- seconds before the same candidate can walk again
C.RUNWAY_STYLES = {
	{ Id = "Elegant", Name = "Elegant", Poses = { 10714061912, 10714293450, 10714372526 }, Finale = 10714061912 }, -- Curtsy, Twirl, Idol
	{ Id = "Cool", Name = "Cool", Poses = { 10714389988, 10714349738, 10714349037 }, Finale = 10714389988 },    -- Salute, Swish, Greatest
	{ Id = "Fun", Name = "Fun", Poses = { 10714359093, 10714091938, 5895324424 }, Finale = 10714378156 },       -- Hello, Fashionable, Jumping Cheer, Jumping Wave
}

function C.GetRunwayStyle(id)
	for _, s in ipairs(C.RUNWAY_STYLES) do
		if s.Id == id then return s end
	end
	return nil
end

-- Daily tasks. Stats = the progress names that other scripts already report
-- to LegendsServer (through ServerStorage.LegendsAward / LegendsProgress).
C.TASKS = {
	{ Id = "Patintero", Text = "Play a round of Patintero Dash at the court", Stats = { DashRounds = true, DashTrips = true, DashTags = true, DashWins = true } },
	{ Id = "QuietPlease", Text = "Return a book in Quiet Please! at the library", Stats = { BooksReturned = true, QuietWins = true } },
	{ Id = "Memory", Text = "Finish Ma'am Grace's Memory Check (Guidance Office)", Stats = { MemoryRounds = true, MemoryPasses = true } },
	{ Id = "SlamBook", Text = "Sign a Slam Book page (Guidance Office)", Stats = { SlamEntries = true } },
	{ Id = "Canteen", Text = "Order and eat a meal at the canteen", Stats = { Foods = true, TableMeals = true } },
	{ Id = "Photo", Text = "Take a photo at the Then & Now Photobooth", Stats = { Photos = true } },
	{ Id = "Dance", Text = "Dance for 1 minute on the party floor", Dance = true },
	{ Id = "Cleaners", Text = "Pass Ma'am Rosa's check on Cleaners' Duty (Room 103)", Stats = { CleanDuties = true } },
}

-- mottos a candidate can pick (picked from a list, so no chat filter is needed)
C.MOTTOS = {
	"Vote for me, I shared my baon!",
	"Once a Legend, always a Legend.",
	"I never copied my seatmate's homework. Promise!",
	"Class clown then, class crown now!",
	"I'll bring back recess. Vote wisely!",
	"Still knows the school hymn by heart.",
	"Your friendly neighborhood Patintero champ.",
	"Ganda/pogi points since Grade 1.",
	"I survived Ma'am's surprise quizzes.",
	"For a reunion full of good vibes!",
	"Kain muna bago vote!",
	"Proud batchmate, proud candidate.",
}

-- BATCHMATE CANDIDATES: friendly NPC classmates who are always on the ballot
-- while a category has fewer than NPC_FILL real candidates, so even a player
-- alone can vote. They can get votes but are NEVER crowned: the crown goes to
-- the real candidate with the most votes. (Negative ids are never real players.)
-- Head = a free Roblox-made head, shown as their picture.
C.NPC_FILL = 4
C.NPC_CANDIDATES = {
	{ u = -101, n = "Aira (NPC)",   cat = "Muse",   m = 10, yr = 2012, Head = 12945228337 },
	{ u = -102, n = "Bea (NPC)",    cat = "Muse",   m = 8,  yr = 2015, Head = 13253943097 },
	{ u = -103, n = "Trish (NPC)",  cat = "Muse",   m = 4,  yr = 2010, Head = 12853000475 },
	{ u = -201, n = "Paolo (NPC)",  cat = "Escort", m = 7,  yr = 2012, Head = 15093144795 },
	{ u = -202, n = "Migs (NPC)",   cat = "Escort", m = 5,  yr = 2014, Head = 12778883791 },
	{ u = -203, n = "Carlo (NPC)",  cat = "Escort", m = 11, yr = 2009, Head = 11822635053 },
}

function C.GetNpc(u)
	if type(u) ~= "number" or u >= 0 then return nil end
	for _, n in ipairs(C.NPC_CANDIDATES) do
		if n.u == u then return n end
	end
	return nil
end

-- the picture for a candidate (players: their avatar; NPCs: their head)
function C.Headshot(u)
	local npc = C.GetNpc(u)
	if npc then return "rbxthumb://type=Asset&id=" .. npc.Head .. "&w=150&h=150" end
	return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(u) .. "&w=150&h=150"
end

------------------------------------------------------------------ time helpers
local DAY = 86400
local WEEK = 7 * DAY
-- 1 Jan 1970 was a Thursday (weekday 4); how many days after it the first reset day was
local FIRST_RESET = ((C.RESET_WEEKDAY - 4) % 7) * DAY

local function localTime(t)
	return (t or os.time()) + C.TZ_OFFSET_HOURS * 3600
end

function C.DayId(t)
	return math.floor(localTime(t) / DAY)
end

function C.WeekId(t)
	return math.floor((localTime(t) - FIRST_RESET) / WEEK)
end

-- the real time (os.time) when this week ends and the votes reset
function C.WeekEndsAt(week)
	return (week + 1) * WEEK + FIRST_RESET - C.TZ_OFFSET_HOURS * 3600
end

-- "Dec 12" for the first day of a week
function C.WeekLabel(week)
	return (os.date("!%b %d", week * WEEK + FIRST_RESET):gsub(" 0", " "))
end

-- the same 3 tasks for everyone on a given day
function C.TasksForDay(day)
	local r = Random.new(day * 7919 + 13)
	local order = {}
	for i = 1, #C.TASKS do order[i] = i end
	for i = #order, 2, -1 do
		local j = r:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local out = {}
	for i = 1, math.min(C.TASKS_PER_DAY, #order) do out[i] = C.TASKS[order[i]] end
	return out
end

function C.GetTask(id)
	for _, t in ipairs(C.TASKS) do
		if t.Id == id then return t end
	end
	return nil
end

function C.GetCategory(id)
	for _, c in ipairs(C.CATEGORIES) do
		if c.Id == id then return c end
	end
	return nil
end

-- "2d 5h" until a time
function C.TimeLeft(untilTime, now)
	local s = math.max(0, untilTime - (now or os.time()))
	local d = math.floor(s / DAY)
	local h = math.floor((s % DAY) / 3600)
	local m = math.floor((s % 3600) / 60)
	if d > 0 then return d .. "d " .. h .. "h" end
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end

return C
