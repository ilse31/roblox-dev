--!strict
-- Isi tas: server hanya mengirim data pemain; client hanya boleh memintanya.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataPemain = require((script.Parent :: Instance):WaitForChild("DataPemain") :: ModuleScript) :: any

local SYNC_INTERVAL = 0.5

local lastSync: { [Player]: number } = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "Tas"
remote.Parent = ReplicatedStorage

local function send(player: Player)
	local data = DataPemain.peek(player)
	if data then
		remote:FireClient(player, "State", data, DataPemain.canSave(player))
	end
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown)
	local now = os.clock()
	if action ~= "Sync" or now - (lastSync[player] or 0) < SYNC_INTERVAL then
		return
	end
	lastSync[player] = now
	if DataPemain.wait(player) then
		send(player)
	end
end)

DataPemain.onChanged(send)

Players.PlayerRemoving:Connect(function(player: Player)
	lastSync[player] = nil
end)
