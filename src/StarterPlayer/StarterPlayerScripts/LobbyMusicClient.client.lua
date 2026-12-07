--[[
  LobbyMusicClient  (LocalScript in StarterPlayerScripts)
  ---------------------------------------------------------------
  Plays cheerful background music while you are in the LOBBY.
  - The music fades in when you walk into the lobby and fades out when you leave.
  - The tracks take turns (one ends, the next one starts).
  - The "Music: On / Off" button on the left turns it off just for you.

  WHY THE MUSIC IS SAFE TO USE:
  The tracks come from Roblox's Creator Store, uploaded by the verified
  "DistrokidOfficial" account. Roblox licenses these songs so any Roblox
  experience may play them. They may only be used inside Roblox.

  To change songs, put other Creator Store audio ids in TRACKS below.
]]

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local TRACKS = {
	{ Id = 75731310700627, Name = "Sunny Side" },
	{ Id = 121626073601812, Name = "Sunshine Strum" },
}
local VOLUME = 0.3          -- 0 = silent, 1 = loud
local FADE_TIME = 1.5       -- seconds to fade in / out

-- the lobby area (the front building with the spawn, plus the front yard)
local LOBBY_MIN = Vector3.new(-33, -10, 59)
local LOBBY_MAX = Vector3.new(33, 60, 141)

local player = Players.LocalPlayer

local sound = Instance.new("Sound")
sound.Name = "LobbyMusic"
sound.Volume = 0
sound.Looped = false
sound.Parent = SoundService

local trackIndex = 1
local inLobby = false
local musicOn = true
local fadeTween

local function loadTrack(i)
	trackIndex = i
	sound.SoundId = "rbxassetid://" .. TRACKS[i].Id
	sound.TimePosition = 0
end

local function fadeTo(volume, thenStop)
	if fadeTween then fadeTween:Cancel() end
	fadeTween = TweenService:Create(sound, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine), { Volume = volume })
	fadeTween:Play()
	if thenStop then
		local t = fadeTween
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then sound:Pause() end
		end)
	end
end

local function update()
	local shouldPlay = inLobby and musicOn
	if shouldPlay then
		if not sound.IsPlaying then sound:Resume() end
		fadeTo(VOLUME, false)
	else
		fadeTo(0, true)
	end
end

-- next song when one finishes
sound.Ended:Connect(function()
	loadTrack(trackIndex % #TRACKS + 1)
	if inLobby and musicOn then sound:Play() end
end)

loadTrack(1)

-- On / Off button (under the Titles and My Locker buttons)
local gui = Instance.new("ScreenGui")
gui.Name = "LobbyMusicGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "MusicButton"
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 12, 0.5, 78)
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

-- check where the player is
local function isInLobby()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = root.Position
	return p.X >= LOBBY_MIN.X and p.X <= LOBBY_MAX.X and p.Y >= LOBBY_MIN.Y and p.Y <= LOBBY_MAX.Y
		and p.Z >= LOBBY_MIN.Z and p.Z <= LOBBY_MAX.Z
end

while true do
	local now = isInLobby()
	if now ~= inLobby then
		inLobby = now
		button.Visible = now
		update()
	end
	task.wait(0.3)
end
