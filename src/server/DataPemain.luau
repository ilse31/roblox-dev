--!strict
-- Satu-satunya pemegang muat dan simpan data pemain. Dipakai skrip Mancing, DoaKuil, dan Tas.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function shared(name: string): any
	return require(ReplicatedStorage:WaitForChild(name) :: ModuleScript) :: any
end

local Logika = shared("LogikaPemain")
local parts = { mancing = shared("LogikaMancing"), lapak = shared("LogikaLapak"), doa = shared("LogikaDoa") }

local AUTOSAVE = 60

type Entry = { data: any, canSave: boolean, dirty: boolean }

local entries: { [Player]: Entry } = {}
local listeners: { (Player) -> () } = {}
local queue = Logika.newQueue() -- giliran simpan per UserId

local DataPemain = {}

-- DataStore gagal di place yang belum dipublish; progres lalu hanya bertahan selama sesi.
local function getStore(name: string): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if not ok then
		warn(`DataPemain: DataStore {name} tidak tersedia:`, result)
		return nil
	end
	return result
end

local function keyOf(player: Player): string
	return `player_{player.UserId}`
end

local function load(player: Player)
	-- Masuk lagi sebelum simpanan sesi lalu selesai akan membaca data lama
	while Logika.busy(queue, player.UserId) do
		task.wait(0.1)
	end
	local data, canSave, migrated = Logika.load(parts, function(name: string): (boolean, unknown)
		local store = getStore(name)
		if not store then
			return false, nil
		end
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(keyOf(player))
			end)
			if ok then
				return true, result
			end
			warn(`DataPemain: gagal memuat {player.Name} dari {name} (percobaan {attempt}):`, result)
			task.wait(attempt)
		end
		return false, nil
	end)
	-- Pemain yang keluar saat memuat tidak boleh disimpan
	if player.Parent then
		entries[player] = { data = data, canSave = canSave, dirty = migrated }
	end
end

local function save(player: Player, entry: Entry)
	Logika.save(queue, player.UserId, entry, function(): boolean
		local store = getStore(Logika.STORE)
		if not store then
			return false
		end
		local ok, problem = pcall(function()
			store:UpdateAsync(keyOf(player), function()
				return entry.data
			end)
		end)
		if not ok then
			warn(`DataPemain: gagal menyimpan {player.Name}:`, problem)
		end
		return ok
	end, task.wait)
end

function DataPemain.peek(player: Player): any?
	local entry = entries[player]
	return if entry then entry.data else nil
end

-- Menunggu sampai data siap; nil bila pemain keburu keluar
function DataPemain.wait(player: Player): any?
	while not entries[player] and player.Parent do
		task.wait(0.1)
	end
	return DataPemain.peek(player)
end

function DataPemain.canSave(player: Player): boolean
	local entry = entries[player]
	return entry ~= nil and entry.canSave
end

-- Tandai berubah tanpa memberi tahu pendengar (waktu sewa)
function DataPemain.touch(player: Player)
	local entry = entries[player]
	if entry then
		entry.dirty = true
	end
end

function DataPemain.changed(player: Player)
	DataPemain.touch(player)
	for _, listener in listeners do
		task.spawn(listener, player)
	end
end

function DataPemain.flush(player: Player)
	local entry = entries[player]
	if entry then
		task.spawn(save, player, entry)
	end
end

function DataPemain.onChanged(listener: (Player) -> ())
	table.insert(listeners, listener)
end

Players.PlayerAdded:Connect(load)
for _, player in Players:GetPlayers() do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player: Player)
	local entry = entries[player]
	if entry then
		entries[player] = nil
		save(player, entry)
	end
end)

game:BindToClose(function()
	for player, entry in entries do
		task.spawn(save, player, entry)
	end
	while next(queue.waiting) do
		task.wait()
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for player, entry in entries do
			task.spawn(save, player, entry)
		end
	end
end)

return DataPemain
