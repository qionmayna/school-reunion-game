--[[
  LobbyMusicClient  (LocalScript in StarterPlayerScripts)
  ---------------------------------------------------------------
  Background sound for four places (plus PAGEANT: catwalk music and a soft audience):
   - LOBBY: cheerful music.
   - CANTEEN: soft music plus the sound of people chatting and plates clinking.
   - PARTY: the song picked at the DJ Batchmate booth on the party stage
     (everyone hears the same song at the same spot; list in ReplicatedStorage.PartySongs).
  - The sound fades in when you walk in and fades out when you leave.
  - The songs take turns (one ends, the next one starts).
  - The "Music: On / Off" button on the left turns it all off just for you.

  WHY THE SOUNDS ARE SAFE TO USE:
  Everything comes from Roblox's Creator Store, uploaded by verified accounts
  ("DistrokidOfficial", "APMOfficial" and "ProSoundEffects"). Roblox licenses
  these so any Roblox experience may play them. They may only be used inside Roblox.

  To change songs, put other Creator Store audio ids in ZONES below.
]]

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local FADE_TIME = 1.5       -- seconds to fade in / out

local ZONES = {
	Lobby = {
		-- the front building with the spawn, plus the front yard
		Min = Vector3.new(-33, -10, 59), Max = Vector3.new(33, 60, 141),
		Volume = 0.32,
		-- lively, feel-good "welcome back, batchmates!" songs for the reunion homecoming
		Tracks = {
			{ Id = 1839029545, Name = "Happy Friends" },
			{ Id = 1835421366, Name = "Party" },
			{ Id = 1840144398, Name = "Smile!" },
			{ Id = 1842576480, Name = "Funky Party" },
		},
	},
	Canteen = {
		Min = Vector3.new(-70, -10, -40), Max = Vector3.new(-10, 60, 40),
		Volume = 0.18,
		Tracks = {
			{ Id = 1836905105, Name = "Day Off" },
		},
		Ambience = { Id = 9119445848, Volume = 0.35 }, -- dining room chatter + plates
	},
	Pageant = {
		-- the Muse & Escort lawn: stage, catwalk, gazebo and the red-carpet entrance
		Min = Vector3.new(58, -10, -180), Max = Vector3.new(118, 60, -68),
		Volume = 0.3,
		Tracks = {
			{ Id = 94990469549032, Name = "Runway Model (Fashion Walk)" },
			{ Id = 78462872090186, Name = "Velvet Catwalk Dreams" },
			{ Id = 140004927867614, Name = "Night Fashion" },
		},
		Ambience = { Id = 9119996106, Volume = 0.22 }, -- soft audience chatter
	},
	Party = {
		-- the party stage, dance floor and party tables on the lawn between the west fence and the cafeteria
		Min = Vector3.new(-166, -10, -50), Max = Vector3.new(-72, 60, 62),
		Volume = 0.4,
		DJ = true,    -- plays the song picked at the DJ Batchmate booth (ReplicatedStorage.PartySongs)
		Tracks = {},
	},
}

local player = Players.LocalPlayer

-- The party zone plays whatever the DJ booth picked (PartyDJServer), at the same spot for everyone
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartySongs = require(ReplicatedStorage:WaitForChild("PartySongs"))
local dj = ReplicatedStorage:WaitForChild("PartyDJ", 15)

local music = Instance.new("Sound")
music.Name = "ZoneMusic"
music.Volume = 0
music.Looped = false
music.Parent = SoundService

local ambience = Instance.new("Sound")
ambience.Name = "ZoneAmbience"
ambience.Volume = 0
ambience.Looped = true
ambience.Parent = SoundService

local zoneName = nil
local trackIndex = 1
local musicOn = true
local tweens = {}

local function fade(sound, volume, thenPause)
	if tweens[sound] then tweens[sound]:Cancel() end
	local t = TweenService:Create(sound, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine), { Volume = volume })
	tweens[sound] = t
	t:Play()
	if thenPause then
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then sound:Pause() end
		end)
	end
end

local function loadTrack(zone, i)
	trackIndex = i
	music.SoundId = "rbxassetid://" .. zone.Tracks[i].Id
	music.TimePosition = 0
end

-- the DJ booth's song and how far into it everyone is
local function djApply()
	if not dj then return false end
	local soundId, length
	local custom = dj:FindFirstChild("CustomId")
	if custom and custom.Value > 0 then
		-- a music ID typed by a DJ Pass owner
		soundId, length = custom.Value, dj.CustomLength.Value
	else
		local s = PartySongs[dj.SongIndex.Value]
		if not s then return false end
		soundId, length = s.Id, s.Length
	end
	local id = "rbxassetid://" .. soundId
	if music.SoundId ~= id then
		music:Stop()
		music.SoundId = id
	end
	local offset = workspace:GetServerTimeNow() - dj.StartTime.Value
	music.TimePosition = math.clamp(offset, 0, length)
	return true
end

-- swap sounds when you walk into another zone
local function enterZone(name)
	local zone = name and ZONES[name]
	if zone and zone.DJ then
		music:Stop()
		music.Volume = 0
		ambience.Volume = 0
	elseif zone then
		local sameList = false
		for _, t in ipairs(zone.Tracks) do
			if music.SoundId == "rbxassetid://" .. t.Id then sameList = true end
		end
		if not sameList then
			music:Stop()
			loadTrack(zone, 1)
			music.Volume = 0
		end
		if zone.Ambience then
			local id = "rbxassetid://" .. zone.Ambience.Id
			if ambience.SoundId ~= id then
				ambience:Stop(); ambience.SoundId = id; ambience.Volume = 0
			end
		end
	end
end

local function update()
	local zone = zoneName and ZONES[zoneName]
	if zone and musicOn then
		if zone.DJ then
			-- always jump to where the party is in the song
			if djApply() then music:Play() end
		elseif not music.IsPlaying then
			if music.TimePosition > 0 then music:Resume() else music:Play() end
		end
		fade(music, zone.Volume, false)
		if zone.Ambience then
			if not ambience.IsPlaying then ambience:Play() end
			fade(ambience, zone.Ambience.Volume, false)
		else
			fade(ambience, 0, true)
		end
	else
		fade(music, 0, true)
		fade(ambience, 0, true)
	end
end

-- next song when one finishes
music.Ended:Connect(function()
	local zone = zoneName and ZONES[zoneName]
	if not zone or zone.DJ then return end   -- the DJ booth picks the next party song
	loadTrack(zone, trackIndex % #zone.Tracks + 1)
	if musicOn then music:Play() end
end)

-- a new song was picked at the DJ booth
if dj then
	dj.StartTime.Changed:Connect(function()
		local zone = zoneName and ZONES[zoneName]
		if zone and zone.DJ and musicOn then
			if djApply() then music:Play() end
		end
	end)
end

-- On / Off button (under the Titles and My Locker buttons)
local gui = Instance.new("ScreenGui")
gui.Name = "LobbyMusicGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "MusicButton"
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 12, 0.5, 104)
button.Size = UDim2.fromOffset(150, 40)
button.BackgroundColor3 = Color3.fromRGB(60, 90, 140)
button.Font = Enum.Font.GothamBold
button.TextScaled = true
button.TextColor3 = Color3.new(1, 1, 1)
button.Visible = false
button.Parent = gui
local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 10); corner.Parent = button
local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(222, 178, 70); stroke.Thickness = 2
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = button
local pad = Instance.new("UIPadding"); pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8); pad.Parent = button

-- join the button list on the left (LegendsClient's Hud), so buttons never overlap
task.spawn(function()
	local legends = player.PlayerGui:WaitForChild("LegendsGui", 20)
	local hud = legends and legends:WaitForChild("Hud", 10)
	if hud then
		button.AnchorPoint = Vector2.new(0, 0)
		button.Position = UDim2.new()
		button.LayoutOrder = 10
		button.Parent = hud
	end
end)

local function refreshButton()
	button.Text = musicOn and "♪ Music: On" or "♪ Music: Off"
	button.BackgroundColor3 = musicOn and Color3.fromRGB(60, 90, 140) or Color3.fromRGB(80, 80, 90)
end
refreshButton()

button.Activated:Connect(function()
	musicOn = not musicOn
	refreshButton()
	update()
end)

-- which zone is the player in?
local function currentZone()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local p = root.Position
	for name, z in pairs(ZONES) do
		if p.X >= z.Min.X and p.X <= z.Max.X and p.Y >= z.Min.Y and p.Y <= z.Max.Y
			and p.Z >= z.Min.Z and p.Z <= z.Max.Z then
			return name
		end
	end
	return nil
end

while true do
	local now = currentZone()
	if now ~= zoneName then
		zoneName = now
		button.Visible = now ~= nil
		enterZone(now)
		update()
	end
	task.wait(0.3)
end
