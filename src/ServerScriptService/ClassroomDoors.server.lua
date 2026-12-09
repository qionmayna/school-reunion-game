--[[
  ClassroomDoors  (Script in ServerScriptService)
  The classroom doors in the yellow back building open by themselves when a
  player walks up to them, and close again a moment after everyone has left.
  Doors are the parts tagged "ClassroomDoor" (set up by MapTools > BackBuildingInteriors).
  The door turns on its left edge and swings out into the corridor.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local OPEN_DISTANCE = 7     -- studs from the door
local CLOSE_DELAY = 1.5     -- seconds after the last player leaves
local SWING = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local doors = {}

local function setup(door)
	if doors[door] then return end
	local closed = door:GetAttribute("ClosedCFrame") or door.CFrame
	door:SetAttribute("ClosedCFrame", closed)
	-- the hinge is the door's left edge (the knob is on the right)
	local hinge = closed * CFrame.new(-door.Size.X / 2, 0, 0)
	local open = hinge * CFrame.Angles(0, -math.pi / 2, 0) * hinge:ToObjectSpace(closed)
	-- the door is anchored, so we move it with a CFrameValue tween
	local value = Instance.new("CFrameValue")
	value.Value = closed
	value.Changed:Connect(function(cf) door.CFrame = cf end)
	doors[door] = { closed = closed, open = open, value = value, isOpen = false, lastNear = 0 }
end

for _, d in ipairs(CollectionService:GetTagged("ClassroomDoor")) do setup(d) end
CollectionService:GetInstanceAddedSignal("ClassroomDoor"):Connect(setup)

local function swing(door, info, open)
	info.isOpen = open
	-- an open door doesn't block the corridor
	door.CanCollide = not open
	TweenService:Create(info.value, SWING, { Value = open and info.open or info.closed }):Play()
end

while true do
	task.wait(0.25)
	local now = os.clock()
	local roots = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then table.insert(roots, hrp.Position) end
	end
	-- NPCs that walk through doors (like Ma'am in Cleaners' Duty) have the tag "DoorOpener"
	for _, npc in ipairs(game:GetService("CollectionService"):GetTagged("DoorOpener")) do
		if npc:IsA("BasePart") and npc:IsDescendantOf(workspace) then table.insert(roots, npc.Position) end
	end
	for door, info in pairs(doors) do
		if not door.Parent then
			doors[door] = nil
		else
			local near = false
			local center = info.closed.Position
			for _, pos in ipairs(roots) do
				if (pos - center).Magnitude <= OPEN_DISTANCE then near = true break end
			end
			if near then
				info.lastNear = now
				if not info.isOpen then swing(door, info, true) end
			elseif info.isOpen and now - info.lastNear > CLOSE_DELAY then
				swing(door, info, false)
			end
		end
	end
end
