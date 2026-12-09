--[[
  CampusBoundsServer
  Players stay inside the school. The invisible walls in
  workspace.School.CampusBounds stop them at the fence; this script is the
  safety net: anyone who still ends up outside the fence (or falls under
  the map) is sent back to the lobby spawn.
]]

local Players = game:GetService("Players")

local MIN_X, MAX_X = -168, 168     -- the fence is at x -166 / +166
local MIN_Z, MAX_Z = -220, 144     -- back fence z -218, front fence (and gate) z 141
local MIN_Y = -30
local CHECK_EVERY = 1

local spawnPoint = workspace:FindFirstChild("SpawnLocation", true)

local function home()
	if spawnPoint and spawnPoint:IsA("BasePart") then
		return spawnPoint.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 6, 100)
end

while true do
	task.wait(CHECK_EVERY)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			if p.X < MIN_X or p.X > MAX_X or p.Z < MIN_Z or p.Z > MAX_Z or p.Y < MIN_Y then
				root.AssemblyLinearVelocity = Vector3.zero
				char:PivotTo(home())
			end
		end
	end
end
