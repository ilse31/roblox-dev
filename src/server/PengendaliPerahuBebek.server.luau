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

local MAX_SPEED = 20
local speed = 0
local angVel = 0
local roll = 0
local steer = 0
local steerUntil = 0
local throttleUntil = 0
local brakeUntil = 0
local base = home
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
		throttleUntil = now + 0.25
		brakeUntil = 0
	elseif action == "rem" then
		brakeUntil = now + 0.25
		throttleUntil = 0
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
		steerUntil = now + 0.25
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
local function approach(value, target, rate, dt)
	return value + (target - value) * (1 - math.exp(-rate * dt))
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	if not driver then
		if away and emptySince and now - emptySince >= 5 then
			boat:PivotTo(home)
			base = home
			angVel = 0
			roll = 0
			away = false
		end
		return
	end
	dt = math.min(dt, 0.1)
	local throttle = throttleUntil > now
	local braking = brakeUntil > now
	local turn = if steerUntil > now then steer else 0

	local rate = if braking then 3.2 elseif throttle then 1.1 else 0.55
	speed = approach(speed, if throttle then MAX_SPEED else 0, rate, dt)
	local grip = 0.45 + 0.55 * math.min(speed / 10, 1)
	angVel = approach(angVel, turn * 1.5 * grip, if turn ~= 0 then 3.5 else 2.5, dt)
	roll = approach(roll, angVel * 0.1 * math.min(speed / MAX_SPEED + 0.25, 1), 4, dt)
	if speed < 0.03 then
		speed = 0
	end
	if math.abs(angVel) < 0.002 then
		angVel = 0
	end
	if math.abs(roll) < 0.0005 then
		roll = 0
	end
	if speed == 0 and angVel == 0 and roll == 0 then
		return
	end

	local heading = base * CFrame.Angles(0, angVel * dt, 0)
	local nextPose = heading + heading.LookVector * speed * dt
	if navigable(nextPose) then
		base = nextPose
		away = true
	elseif navigable(heading) then
		base = heading
		speed = speed * math.exp(-6 * dt)
	else
		speed = speed * math.exp(-10 * dt)
		angVel = 0
	end
	local bob = math.sin(now * 2.4) * 0.05 * math.min(speed / 6, 1)
	boat:PivotTo(base * CFrame.Angles(0, 0, roll) + Vector3.new(0, bob, 0))
end)
