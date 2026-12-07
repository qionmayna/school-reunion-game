--[[
  AmbientMotionClient  (LocalScript in StarterPlayerScripts)
  Small moving details that make the school feel alive.
  Runs on each player's own computer, so it costs the server nothing.
   - Ceiling fans (any Model tagged "SpinFan") turn slowly.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local FAN_SPEED = math.rad(220) -- degrees per second

local fans = {}

local function addFan(model)
	if not model:IsA("Model") then return end
	-- remember where every part sits around the hub
	local hub = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not hub then return end
	local center = hub.Position
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "FanRod" then
			table.insert(parts, { part = p, offset = CFrame.new(center):ToObjectSpace(p.CFrame) })
		end
	end
	fans[model] = { center = center, parts = parts, angle = math.random() * math.pi }
end

for _, m in ipairs(CollectionService:GetTagged("SpinFan")) do addFan(m) end
CollectionService:GetInstanceAddedSignal("SpinFan"):Connect(addFan)
CollectionService:GetInstanceRemovedSignal("SpinFan"):Connect(function(m) fans[m] = nil end)

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, fan in pairs(fans) do
		if not model.Parent then
			fans[model] = nil
		elseif not camPos or (camPos - fan.center).Magnitude < 120 then -- only spin fans you can see
			fan.angle += FAN_SPEED * dt
			local base = CFrame.new(fan.center) * CFrame.Angles(0, fan.angle, 0)
			for _, info in ipairs(fan.parts) do
				info.part.CFrame = base * info.offset
			end
		end
	end
end)
