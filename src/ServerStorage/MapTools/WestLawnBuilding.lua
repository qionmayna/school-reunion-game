--[[
  WestLawnBuilding  (ModuleScript in ServerStorage.MapTools)
  Another school building on the south part of the west lawn, between the
  party tables and the front fence (asked for on 9 Dec 2026, place v51).
  It is a copy of the north-west building (same cream walls, windows,
  railing and roof), so it matches the rest of the campus. It is turned
  to face the party lawn.
  Two coconut palms that stood there are moved aside (undo() puts them back).

  Run once from the command bar:
      require(game.ServerStorage.MapTools.WestLawnBuilding).run()
  Undo:
      require(game.ServerStorage.MapTools.WestLawnBuilding).undo()
]]

local M = {}

local NAME = "SouthWestBuilding"
local SOURCE = "NorthWestBuilding"        -- the building that is copied
local CENTER = Vector3.new(-118, 0, 105)  -- middle of the new building (x, z); about 60 x 35 studs
local TURN = 180                          -- degrees, so it faces the party lawn (north)

-- trees in the way: Near = where it stands now, To = where it goes
local TREES = {
	{ Near = Vector3.new(-90, 0, 95), To = Vector3.new(-160, 0, 118) },  -- coconut palm
	{ Near = Vector3.new(-82, 0, 112), To = Vector3.new(-77, 0, 131) },  -- coconut palm
}

local function campus()
	return workspace.School:FindFirstChild("Campus")
end

local function trees()
	local g = workspace.School:FindFirstChild("Gardens")
	return g and g:FindFirstChild("CampusTrees")
end

function M.run()
	M.undo()
	local c = campus()
	local src = c and c:FindFirstChild(SOURCE)
	if not src then return "Couldn't find Campus." .. SOURCE end
	local b = src:Clone()
	b.Name = NAME
	local y = src:GetPivot().Position.Y
	b:PivotTo(CFrame.new(CENTER.X, y, CENTER.Z) * CFrame.Angles(0, math.rad(TURN), 0))
	b.Parent = c

	local t = trees()
	if t then
		for _, tree in ipairs(t:GetChildren()) do
			if tree:IsA("Model") and tree:GetAttribute("WL_OldPivot") == nil then
				local p = tree:GetPivot().Position
				for _, move in ipairs(TREES) do
					if (Vector3.new(p.X, 0, p.Z) - move.Near).Magnitude < 4 then
						tree:SetAttribute("WL_OldPivot", tree:GetPivot())
						tree:PivotTo(tree:GetPivot() + Vector3.new(move.To.X - p.X, 0, move.To.Z - p.Z))
						break
					end
				end
			end
		end
	end
	return "West lawn building built"
end

function M.undo()
	local c = campus()
	local old = c and c:FindFirstChild(NAME)
	if old then old:Destroy() end
	local t = trees()
	if t then
		for _, tree in ipairs(t:GetChildren()) do
			local cf = tree:GetAttribute("WL_OldPivot")
			if cf then
				tree:PivotTo(cf)
				tree:SetAttribute("WL_OldPivot", nil)
			end
		end
	end
	return "West lawn building removed"
end

return M
