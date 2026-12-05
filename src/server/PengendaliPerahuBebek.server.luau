local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local boat = script.Parent
local root = boat.PrimaryPart
local home = boat:GetPivot()
local boardwalk = boat.Parent:WaitForChild("Boardwalk")
local decks = { boardwalk:WaitForChild("Lantai utama dermaga"), boardwalk:WaitForChild("Jembatan dermaga") }
local seats = { boat:WaitForChild("Kursi 1"), boat:WaitForChild("Kursi 2") }
local prompt = root:FindFirstChildWhichIsA("Attachment"):FindFirstChildOfClass("ProximityPrompt")
local remote = ReplicatedStorage:WaitForChild("KendaliPerahuBebek")
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
waterRay.FilterDescendantsInstances = { workspace.Terrain }
local hullSamples = {
	Vector3.zero, Vector3.new(0,0,-6.8), Vector3.new(0,0,6),
	Vector3.new(-4,0,0), Vector3.new(4,0,0),
	Vector3.new(-2.8,0,-4.2), Vector3.new(2.8,0,-4.2),
	Vector3.new(-2.8,0,4.2), Vector3.new(2.8,0,4.2),
}

local speed = 0
local steer = 0
local steerUntil = 0
local lastStroke = {}
local driver
local emptySince
local away = false

local function occupant(seat)
	local humanoid = seat.Occupant
	return humanoid and humanoid.Health > 0 and humanoid or nil
end

local function updateSeats()
	local a, b = occupant(seats[1]), occupant(seats[2])
	local nextDriver = (a and seats[1]) or (b and seats[2]) or nil
	if driver ~= nextDriver then
		steer = 0
		steerUntil = 0
		driver = nextDriver
	end
	seats[1]:SetAttribute("Pengemudi", driver == seats[1])
	seats[2]:SetAttribute("Pengemudi", driver == seats[2])
	prompt.Enabled = not (a and b)
	emptySince = if driver then nil else os.clock()
	if not driver then
		speed = 0
		table.clear(lastStroke)
	end
end

for _, seat in seats do
	seat:GetPropertyChangedSignal("Occupant"):Connect(updateSeats)
end

Players.PlayerRemoving:Connect(function(player)
	lastStroke[player] = nil
end)

prompt.Triggered:Connect(function(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local riderRoot = humanoid and humanoid.RootPart
	if not riderRoot or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	local point = prompt.Parent.WorldPosition
	if (riderRoot.Position - point).Magnitude > prompt.MaxActivationDistance + 2 then
		return
	end
	for _, seat in seats do
		if not seat.Occupant and not seat:FindFirstChild("SeatWeld") then
			seat:Sit(humanoid)
			break
		end
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if (seat ~= seats[1] and seat ~= seats[2]) or occupant(seat) ~= humanoid then
		return
	end
	local now = os.clock()
	if action == "ayuh" then
		if now - (lastStroke[player] or -math.huge) >= 0.08 then
			lastStroke[player] = now
			speed = math.min(speed + 2.8, 22)
		end
	elseif action == "turun" then
		local weld = seat:FindFirstChild("SeatWeld")
		humanoid.Sit = false
		if weld then
			weld:Destroy()
		end
		if (boat:GetPivot().Position - home.Position).Magnitude < 9 then
			task.defer(function()
				if player.Character == character and humanoid.Health > 0 and not humanoid.SeatPart then
					character:PivotTo(CFrame.new(-4.8, 6.4, -5.7))
				end
			end)
		end
	elseif seat == driver and (action == "kiri" or action == "kanan") then
		steer = if action == "kiri" then 1 else -1
		steerUntil = now + 0.19
	end
end)

local function navigable(cf)
	for _, deck in decks do
		local point = deck.CFrame:PointToObjectSpace(cf.Position)
		local dx = math.max(math.abs(point.X) - deck.Size.X * 0.5, 0)
		local dz = math.max(math.abs(point.Z) - deck.Size.Z * 0.5, 0)
		if dx*dx + dz*dz < 7.05^2 then
			return false
		end
	end
	for _, offset in hullSamples do
		local point = cf:PointToWorldSpace(offset)
		local hit = workspace:Raycast(point + Vector3.new(0,10,0), Vector3.new(0,-15,0), waterRay)
		if not hit or hit.Material ~= Enum.Material.Water then
			return false
		end
	end
	return true
end

assert(navigable(home), "Posisi awal perahu harus berada di air dan di luar dermaga.")
updateSeats()
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	if not driver then
		elapsed = 0
		if away and emptySince and now - emptySince >= 5 then
			boat:PivotTo(home)
			away = false
		end
		return
	end
	elapsed += dt
	if elapsed < 1/30 then
		return
	end
	dt = math.min(elapsed, 0.067)
	elapsed = 0
	local turn = if steerUntil > now then steer else 0
	if speed <= 0 and turn == 0 then
		return
	end
	local current = boat:GetPivot()
	local heading = current * CFrame.Angles(0, turn * dt * 1.5, 0)
	local nextPose = heading + heading.LookVector * speed * dt
	if navigable(nextPose) then
		boat:PivotTo(nextPose)
		away = true
	elseif turn ~= 0 and navigable(heading) then
		boat:PivotTo(heading)
	end
	speed = math.max(0, speed - dt * 4.8)
end)
