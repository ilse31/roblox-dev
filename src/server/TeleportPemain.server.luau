--!strict
-- Teleport ke lokasi pemain lain dari popup profil. Server memvalidasi semua permintaan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local COOLDOWN = 3
local OFFSET = CFrame.new(0, 0, 4)

local remote = Instance.new("RemoteEvent")
remote.Name = "TeleportKePemain"
remote.Parent = ReplicatedStorage

local lastUse: { [Player]: number } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

remote.OnServerEvent:Connect(function(player: Player, targetUserId: unknown)
	if typeof(targetUserId) ~= "number" then
		return
	end

	local now = os.clock()
	local previous = lastUse[player]
	if previous and now - previous < COOLDOWN then
		return
	end
	lastUse[player] = now

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then
		return
	end

	local myRoot = rootOf(player)
	local targetRoot = rootOf(target)
	if not myRoot or not targetRoot then
		return
	end

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
	(myRoot.Parent :: Model):PivotTo(targetRoot.CFrame * OFFSET)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	lastUse[player] = nil
end)
