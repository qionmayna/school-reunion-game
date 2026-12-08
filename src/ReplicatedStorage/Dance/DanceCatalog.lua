--[[
  DanceCatalog  (ModuleScript in ReplicatedStorage.Dance)
  The ONE list of every dance and pose in the game. The Dance menu, its counts,
  the filters and the server's checks all come from this list.

  Every animation here is one of Roblox's own emote animations (creator: Roblox),
  so any game is allowed to play it. They were found in Studio with
  AvatarEditorService:SearchCatalog (Emote, creator Roblox) and
  InsertService:LoadAsset on each emote to read its Animation id, then tested.

  HOW TO ADD A DANCE
    1. Get an animation you are allowed to use: one you made and uploaded
       yourself (Avatar > Animation Editor > Publish to Roblox), or one Roblox made.
    2. Add one line in the right section below:
         add("Name", animationId, "Category", { Added = "YYYY-MM-DD", AddedIn = placeVersion })
       Category must be one of CATEGORIES. Optional: Partner = true (looks good
       danced together), Rig = "R6", Speed = 1.2 (its normal speed), Kind = "Pose".
    3. Playtest it once (Dance menu > New) before setting Verified = true.
       Entries with Verified = false are never shown and the server refuses them.
]]

local Catalog = {}

Catalog.SPEED_MIN = 0.5
Catalog.SPEED_MAX = 1.5
Catalog.SPEED_STEP = 0.25

-- where you can dance: the party corner (dance floor + stage), in studs
Catalog.AREA_MIN = Vector3.new(54, -5, -154)
Catalog.AREA_MAX = Vector3.new(108, 20, -104)

Catalog.CATEGORIES = { "Party", "Hip-Hop", "Pop", "Shuffle", "Classic", "Chill", "Funny" }

Catalog.Entries = {}
Catalog.ById = {}

local DEFAULTS = { Added = "2026-12-08", AddedIn = 48 }
local FIRST = { Added = "2026-12-08", AddedIn = 31 } -- the first 27 dances

local function slug(name, rig)
	local s = string.lower(name):gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
	return rig == "R6" and ("r6_" .. s) or s
end

local function add(name, animationId, category, opts)
	opts = opts or DEFAULTS
	local rig = opts.Rig or "R15"
	local e = {
		Id = slug(name, rig),
		Name = name,
		AnimationId = animationId,
		Category = category,
		Kind = opts.Kind or (category == "Poses" and "Pose" or "Dance"),
		Rig = rig,
		Looped = opts.Looped ~= false,
		Speed = opts.Speed or 1,
		Partner = opts.Partner == true,
		Added = opts.Added or DEFAULTS.Added,
		AddedIn = opts.AddedIn or DEFAULTS.AddedIn,
		Verified = opts.Verified ~= false,
		VerifiedOn = opts.VerifiedOn or "2026-12-08",
		Source = opts.Source or "Roblox emote",
	}
	assert(not Catalog.ById[e.Id], "DanceCatalog: duplicate id " .. e.Id)
	table.insert(Catalog.Entries, e)
	Catalog.ById[e.Id] = e
	e.Order = #Catalog.Entries
end

local function first(extra)
	local o = { Added = FIRST.Added, AddedIn = FIRST.AddedIn }
	for k, v in pairs(extra or {}) do o[k] = v end
	return o
end
local function newer(extra)
	local o = { Added = DEFAULTS.Added, AddedIn = DEFAULTS.AddedIn }
	for k, v in pairs(extra or {}) do o[k] = v end
	return o
end
local TOGETHER = { Partner = true }

------------------------------------------------------------------ R15 dances
-- Party
add("Party Dance", 507771019, "Party", first(TOGETHER))
add("Block Partier", 10713988674, "Party", first(TOGETHER))
add("Around Town", 10713981723, "Party", first())
add("Fast Hands", 10714100539, "Party", first())
add("Rock On", 10714403700, "Party", first())
add("Celebrate", 10714016223, "Party", newer())
add("Jumping Cheer", 5895324424, "Party", newer())
add("Stadium", 10714356920, "Party", newer())
add("Louder", 10714385204, "Party", newer())
-- Hip-Hop
add("Hip Hop", 507777268, "Hip-Hop", first(TOGETHER))
add("Break Dance", 10714003221, "Hip-Hop", first())
add("Top Rock", 10714336041, "Hip-Hop", first())
add("Robot", 10714392151, "Hip-Hop", first())
add("Swish", 10714349738, "Hip-Hop", first())
add("Fancy Feet", 10714076981, "Hip-Hop", first())
-- Pop
add("Groove", 507776043, "Pop", first(TOGETHER))
add("Floss", 10714340543, "Pop", first(TOGETHER))
add("Side to Side", 10714366910, "Pop", first(TOGETHER))
add("Idol", 10714372526, "Pop", newer())
add("Fashionable", 10714091938, "Pop", newer())
add("Air Dance", 10713957138, "Pop", first())
add("Keeping Time", 10714380563, "Pop", first())
-- Shuffle
add("Shuffle", 10714371274, "Shuffle", first(TOGETHER))
add("Line Dance", 10714383856, "Shuffle", first(TOGETHER))
add("Jumping Jacks", 10714375667, "Shuffle", newer(TOGETHER))
-- Classic
add("Cha Cha", 6862001787, "Classic", first(TOGETHER))
add("Samba", 10714386947, "Classic", first(TOGETHER))
add("Twirl", 10714293450, "Classic", first())
add("Swan Dance", 10714352930, "Classic", first())
-- Chill
add("Flowing Breeze", 10714342957, "Chill", first())
add("Quiet Waves", 10714390497, "Chill", first())
add("Dolphin Dance", 10714068222, "Chill", first())
add("Tilt", 10714338461, "Chill", newer())
add("Sneaky", 10714358528, "Chill", newer())
-- Funny
add("Baby Dance", 10713983178, "Funny", first())
add("Dorky Dance", 10714069471, "Funny", first())
add("Monkey", 10714388352, "Funny", newer())
add("Zombie", 10714089137, "Funny", newer())
add("Bodybuilder", 10713990381, "Funny", newer())
add("Godlike", 10714347256, "Funny", newer())
add("Dizzy", 10714066964, "Funny", newer())
add("Happy", 10714352626, "Funny", newer())
add("Applaud", 10713966026, "Funny", newer())

------------------------------------------------------------------ R15 poses and gestures
for _, p in ipairs({
	{ "Wave", 507770239 }, { "Hello", 10714359093 }, { "High Wave", 10714362852 }, { "Jumping Wave", 10714378156 },
	{ "Salute", 10714389988 }, { "Curtsy", 10714061912 }, { "Point", 507770453 }, { "Point Out", 10714395441 },
	{ "Cheer", 507770677 }, { "Laugh", 507770818 }, { "Haha", 10714350889 }, { "Greatest", 10714349037 },
	{ "Hero Landing", 10714360164 }, { "Power Blast", 10714389396 }, { "Shrug", 10714374484 }, { "Agree", 10713954623 },
	{ "Disagree", 10714065135 }, { "Confused", 4940561610 }, { "Beckon", 10713984554 }, { "Get Out", 10714345862 },
	{ "Shy", 10714369325 }, { "Sad", 10714392876 }, { "Cower", 4940563117 }, { "Tantrum", 10714340558 },
	{ "Bored", 10713992055 }, { "Sleep", 10714360343 }, { "Tree", 10714330764 }, { "Fishing", 10714101749 },
	{ "Y", 10714164866 }, { "T", 10714347453 },
}) do
	add(p[1], p[2], "Poses", newer())
end

------------------------------------------------------------------ older blocky (R6) avatars
add("Dance 1", 182435998, "Party", first({ Rig = "R6" }))
add("Dance 2", 182491037, "Pop", first({ Rig = "R6" }))
add("Dance 3", 182491065, "Hip-Hop", first({ Rig = "R6" }))

------------------------------------------------------------------ helpers
-- every shown entry for a rig ("R15" or "R6"), optionally only one Kind
function Catalog.ForRig(rig, kind)
	local out = {}
	for _, e in ipairs(Catalog.Entries) do
		if e.Verified and e.Rig == rig and (kind == nil or e.Kind == kind) then
			table.insert(out, e)
		end
	end
	return out
end

-- newest first, using the real date and place version each entry was added
function Catalog.RecentlyAdded(rig, limit)
	local list = Catalog.ForRig(rig)
	local newest = 0
	for _, e in ipairs(list) do newest = math.max(newest, e.AddedIn) end
	local out = {}
	for _, e in ipairs(list) do
		if e.AddedIn == newest then table.insert(out, e) end
	end
	table.sort(out, function(a, b)
		if a.Added ~= b.Added then return a.Added > b.Added end
		if a.Kind ~= b.Kind then return a.Kind == "Dance" end
		return a.Order < b.Order
	end)
	if limit then
		while #out > limit do table.remove(out) end
	end
	return out, newest
end

function Catalog.ClampSpeed(s)
	s = tonumber(s) or 1
	if s ~= s then s = 1 end -- NaN
	s = math.clamp(s, Catalog.SPEED_MIN, Catalog.SPEED_MAX)
	return math.floor(s / Catalog.SPEED_STEP + 0.5) * Catalog.SPEED_STEP
end

function Catalog.InArea(p, margin)
	margin = margin or 0
	return p.X >= Catalog.AREA_MIN.X - margin and p.X <= Catalog.AREA_MAX.X + margin
		and p.Y >= Catalog.AREA_MIN.Y - margin and p.Y <= Catalog.AREA_MAX.Y + margin
		and p.Z >= Catalog.AREA_MIN.Z - margin and p.Z <= Catalog.AREA_MAX.Z + margin
end

return Catalog
