--[[
  PassConfig  (ModuleScript in ReplicatedStorage > Passes)
  ---------------------------------------------------------------
  Every Game Pass the game sells, in one place.

  HOW TO ADD A PASS NUMBER:
    1. Make the pass on create.roblox.com (your game > Monetization > Passes).
    2. Open it and copy the long number from the web address.
    3. Put it after "Id =" below. 0 = the pass isn't made yet
       (the shop then shows "Coming soon" and nobody can buy it).

  Players who own a pass get the player attribute "Pass_<Key>" = true
  (set by PassServer), so any script can check it with PassConfig.Has().
]]

local C = {}

local GOLD = Color3.fromRGB(232, 188, 80)

C.PASSES = {
	{
		Key = "VIP", Id = 0, Name = "VIP Alumni", Price = 199, Icon = "👑", Color = GOLD,
		Perks = {
			"Gold \"VIP ALUMNI\" tag above your head",
			"Rooftop VIP Lounge (glass elevator at the back building)",
			"2x Batch Points from everything",
		},
	},
	{
		Key = "DoubleBP", Id = 0, Name = "2x Batch Points", Price = 99, Icon = "⚡", Color = Color3.fromRGB(110, 200, 255),
		IncludedIn = "VIP",   -- VIP Alumni already gives 2x, so the shop says so
		Perks = {
			"Double Batch Points from every activity",
			"Double daily reward too",
			"Level up and earn level titles twice as fast",
		},
	},
	{
		Key = "YearbookPro", Id = 0, Name = "Yearbook Pro", Price = 49, Icon = "📒", Color = Color3.fromRGB(240, 120, 160),
		Perks = {
			"My Album holds 150 photos (instead of 60)",
			"6 special photo frames for your album and locker",
		},
	},
	{
		Key = "DJ", Id = 2117676874, Name = "DJ Pass", Price = 100, Icon = "🎧", Color = Color3.fromRGB(170, 110, 240),
		Perks = {
			"Pick the songs at the party DJ booth",
			"Play any Roblox music ID",
		},
	},
}

function C.Get(key)
	for _, p in ipairs(C.PASSES) do
		if p.Key == key then return p end
	end
	return nil
end

function C.GetById(id)
	for _, p in ipairs(C.PASSES) do
		if p.Id == id and id ~= 0 then return p end
	end
	return nil
end

function C.Attr(key)
	return "Pass_" .. key
end

function C.Has(player, key)
	return player ~= nil and player:GetAttribute("Pass_" .. key) == true
end

-- VIP Alumni and 2x Batch Points both double points; owning both is still 2x
function C.BPMultiplier(player)
	if C.Has(player, "VIP") or C.Has(player, "DoubleBP") then return 2 end
	return 1
end

------------------------------------------------------------------------
-- Yearbook Pro
------------------------------------------------------------------------
C.ALBUM_MAX_PRO = 150

-- Photo frames: how your photos look in My Album and in your locker.
-- Classic is free; the others need Yearbook Pro.
C.FRAMES = {
	{ Id = "Classic",    Name = "Classic",      Free = true, Bg = Color3.fromRGB(252, 246, 232), Line = nil,                          Badge = "" },
	{ Id = "GoldFoil",   Name = "Gold Foil",    Bg = Color3.fromRGB(255, 236, 170), Line = Color3.fromRGB(200, 150, 40),  Badge = "✨" },
	{ Id = "Sampaguita", Name = "Sampaguita",   Bg = Color3.fromRGB(246, 250, 240), Line = Color3.fromRGB(110, 165, 105), Badge = "🌼" },
	{ Id = "Retro",      Name = "Retro 90s",    Bg = Color3.fromRGB(255, 214, 232), Line = Color3.fromRGB(60, 175, 200),  Badge = "📼" },
	{ Id = "Graduation", Name = "Graduation",   Bg = Color3.fromRGB(128, 30, 48),   Line = Color3.fromRGB(232, 188, 80),  Badge = "🎓", Dark = true },
	{ Id = "Barkada",    Name = "Barkada Blue", Bg = Color3.fromRGB(205, 226, 255), Line = Color3.fromRGB(40, 80, 170),   Badge = "🤝" },
	{ Id = "Fiesta",     Name = "Fiesta",       Bg = Color3.fromRGB(255, 240, 200), Line = Color3.fromRGB(215, 60, 60),   Badge = "🎉" },
}

function C.GetFrame(id)
	for _, f in ipairs(C.FRAMES) do
		if f.Id == id then return f end
	end
	return C.FRAMES[1]
end

------------------------------------------------------------------------
-- VIP Rooftop Lounge (built by ServerStorage.MapTools.VIPLounge)
------------------------------------------------------------------------
-- the lounge area: anyone inside it without VIP is sent back down
C.LOUNGE_MIN = Vector3.new(-17, 37, -205)
C.LOUNGE_MAX = Vector3.new(17, 60, -167)

function C.InLounge(pos)
	local a, b = C.LOUNGE_MIN, C.LOUNGE_MAX
	return pos.X >= a.X and pos.X <= b.X and pos.Y >= a.Y and pos.Y <= b.Y and pos.Z >= a.Z and pos.Z <= b.Z
end

return C
