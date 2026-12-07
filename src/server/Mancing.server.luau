--!strict
-- Mancing di dermaga: server memegang saldo, undian ikan, dan transaksi. Simpanan dipegang DataPemain.
-- Client hanya boleh meminta status, menjual, membeli, menarik, atau membatalkan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaMancing") :: ModuleScript) :: any
local Pelukis = require(ReplicatedStorage:WaitForChild("PelukisIkan") :: ModuleScript) :: any
local folder = script.Parent :: Instance
local Kios = require(folder:WaitForChild("PerkakasKios") :: ModuleScript) :: any
local Lapak = require(folder:WaitForChild("LapakDagang") :: ModuleScript) :: any
local DataPemain = require(folder:WaitForChild("DataPemain") :: ModuleScript) :: any

local SPOT_DISTANCE = 7
local SHOP_DISTANCE = 10
local LEASH = 7 -- sejauh ini dari titik lempar, pancingan batal
local REMOTE_INTERVAL = 0.25
local WATER_Y = -1.8

type Session = {
	rod: string,
	bait: boolean,
	origin: Vector3,
	bitAt: number?,
	gear: Model,
	bobber: BasePart,
}

type State = {
	data: any,
	canSave: boolean,
	lastRemote: number,
	session: Session?,
}

local states: { [Player]: State } = {}
local random = Random.new()

local remote = Instance.new("RemoteEvent")
remote.Name = "Mancing"
remote.Parent = ReplicatedStorage

local function sendState(player: Player, state: State)
	remote:FireClient(player, "State", state.data, state.canSave)
end

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

local function aliveRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil, nil
	end
	return root, humanoid
end

local makePart = Kios.part
local ghost = Kios.ghost
local attachTo = Kios.attach

local ROD_COLORS: { [string]: Color3 } = {
	bambu = Color3.fromRGB(186, 156, 88),
	serat = Color3.fromRGB(60, 110, 170),
	karbon = Color3.fromRGB(35, 35, 40),
}

local function makeGear(character: Model, root: BasePart, rod: string, target: Vector3): (Model, BasePart)
	local gear = Instance.new("Model")
	gear.Name = "PerlengkapanMancing"

	local grip = root.CFrame * CFrame.new(0.9, 0.9, -2.4) * CFrame.Angles(math.rad(32), 0, 0)
	local stick = makePart(gear, "Joran", Vector3.new(0.16, 0.16, 5), grip, ROD_COLORS[rod])
	attachTo(root, stick)

	local bobber = makePart(gear, "Pelampung", Vector3.new(0.7, 0.7, 0.7), CFrame.new(target), Color3.new(1, 0.25, 0.2))
	bobber.Shape = Enum.PartType.Ball
	bobber.Material = Enum.Material.SmoothPlastic
	ghost(bobber)

	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, 0, -2.5)
	tip.Parent = stick
	local float = Instance.new("Attachment")
	float.Parent = bobber

	local line = Instance.new("Beam")
	line.Attachment0 = tip
	line.Attachment1 = float
	line.Width0 = 0.04
	line.Width1 = 0.04
	line.FaceCamera = true
	line.Color = ColorSequence.new(Color3.new(1, 1, 1))
	line.Parent = stick

	gear.Parent = character
	return gear, bobber
end

-- Pamerkan hasil tangkapan sebentar di atas kepala
local function showCatch(player: Player, fish: any)
	local root = aliveRoot(player)
	local character = player.Character
	if not root or not character then
		return
	end
	local color = Color3.fromRGB(fish.color[1], fish.color[2], fish.color[3])
	local model = Instance.new("Model")
	model.Name = "Tangkapan"

	local middle = root.CFrame * CFrame.new(0, 3.6, 0)
	local body = makePart(model, "Badan", Vector3.new(2, 0.9, 0.5), middle, color)
	local tail = makePart(model, "Ekor", Vector3.new(0.7, 0.9, 0.12), middle * CFrame.new(-1.25, 0, 0), color)
	local eye = makePart(model, "Mata", Vector3.new(0.18, 0.18, 0.56), middle * CFrame.new(0.65, 0.12, 0), Color3.new())
	for _, part in { body, tail, eye } do
		part.Material = Enum.Material.SmoothPlastic
		attachTo(root, part)
	end
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body

	model.Parent = character
	task.delay(3, function()
		model:Destroy()
	end)
end

local function stopFishing(player: Player, state: State, message: string?)
	local session = state.session
	if not session then
		return
	end
	state.session = nil
	session.gear:Destroy()
	remote:FireClient(player, "Done")
	if message then
		notice(player, message)
	end
end

local function cast(player: Player, spot: BasePart, direction: Vector3)
	local state = states[player]
	if not state then
		notice(player, "Data mancingmu masih dimuat, coba sebentar lagi.")
		return
	end
	local root, humanoid = aliveRoot(player)
	local character = player.Character
	if state.session or not root or not humanoid or not character or humanoid.SeatPart then
		return
	end
	if (root.Position - spot.Position).Magnitude > SPOT_DISTANCE + 4 then
		return
	end
	if Logika.basketCount(state.data) >= Logika.BASKET_MAX then
		notice(player, "Keranjang penuh. Jual ikan di Kios Ikan Sakura dulu.")
		return
	end

	local rod = Logika.rodOf(state.data)
	local bait = Logika.useBait(state.data)
	if bait then
		DataPemain.changed(player)
		sendState(player, state)
	end

	root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
	local landing = spot.Position + direction * 11
	local target = Vector3.new(landing.X, WATER_Y, landing.Z)
	local gear, bobber = makeGear(character, root, rod, target)
	local session: Session = {
		rod = rod,
		bait = bait,
		origin = root.Position,
		bitAt = nil,
		gear = gear,
		bobber = bobber,
	}
	state.session = session
	remote:FireClient(player, "Wait")

	task.delay(random:NextNumber(3, 8), function()
		if state.session ~= session then
			return
		end
		session.bitAt = os.clock()
		session.bobber.Position -= Vector3.new(0, 0.55, 0)
		local window = Logika.RODS[rod].window
		remote:FireClient(player, "Bite", window)
		task.delay(window + Logika.GRACE, function()
			if state.session == session then
				stopFishing(player, state, "Terlambat! Ikannya lepas.")
			end
		end)
	end)
end

local function reel(player: Player, state: State)
	local session = state.session
	if not session then
		return
	end
	local bitAt = session.bitAt
	if not bitAt then
		stopFishing(player, state, "Terlalu cepat, belum ada ikan yang menggigit.")
		return
	end
	if not Logika.isOnTime(os.clock() - bitAt, session.rod) then
		stopFishing(player, state, "Terlambat! Ikannya lepas.")
		return
	end
	local id = Logika.roll(session.rod, session.bait, random:NextNumber())
	stopFishing(player, state, nil)
	if Logika.addFish(state.data, id) then
		local fish = Logika.fish(id)
		DataPemain.changed(player)
		showCatch(player, fish)
		remote:FireClient(player, "Catch", id)
		notice(player, `Dapat {fish.name}! Nilai jual {Logika.rupiah(fish.price)}.`)
		sendState(player, state)
	end
end

-- Kios dan titik mancing dibuat saat game berjalan, di lantai utama dermaga
local boardwalk = workspace:WaitForChild("Teras Sore"):WaitForChild("Boardwalk")
local deck = boardwalk:WaitForChild("Lantai utama dermaga") :: BasePart
local deckTop = deck.Position.Y + deck.Size.Y / 2 + 0.1

local world = Instance.new("Folder")
world.Name = "DermagaMancing"

local makeSign = Kios.sign
local makePrompt = Kios.prompt

-- offsetX, offsetZ relatif terhadap tengah dek; arah menuju air
local SPOTS: { { x: number, z: number, direction: Vector3 } } = {
	{ x = -12, z = -19, direction = Vector3.new(0, 0, -1) },
	{ x = 0, z = -19, direction = Vector3.new(0, 0, -1) },
	{ x = 12, z = -19, direction = Vector3.new(0, 0, -1) },
	{ x = -30, z = 0, direction = Vector3.new(-1, 0, 0) },
	{ x = 30, z = 0, direction = Vector3.new(1, 0, 0) },
}

for _, entry in SPOTS do
	local direction = entry.direction
	local position = Vector3.new(deck.Position.X + entry.x, deckTop, deck.Position.Z + entry.z)
	local mat =
		makePart(world, "Titik Mancing", Vector3.new(2.6, 0.1, 2.6), CFrame.new(position), Color3.fromRGB(70, 120, 150))
	mat.Material = Enum.Material.Fabric
	ghost(mat)
	makeSign(mat, "🎣", 1.4)
	makePrompt(mat, "Titik Mancing", "Lempar kail", SPOT_DISTANCE).Triggered:Connect(function(player: Player)
		cast(player, mat, direction)
	end)
end

local shopBase = CFrame.new(deck.Position.X - 15, deckTop, deck.Position.Z + 18)
local wood = Color3.fromRGB(112, 74, 48)
local counter = makePart(world, "Meja Kios", Vector3.new(8, 2.4, 2), shopBase * CFrame.new(0, 1.2, 0), wood)
makePart(
	world,
	"Papan Meja",
	Vector3.new(8.6, 0.25, 2.6),
	shopBase * CFrame.new(0, 2.5, 0),
	wood:Lerp(Color3.new(1, 1, 1), 0.25)
)
for _, x in { -4, 4 } do
	makePart(world, "Tiang Kios", Vector3.new(0.35, 6, 0.35), shopBase * CFrame.new(x, 3, 0.9), wood)
end
local roof = makePart(
	world,
	"Atap Kios",
	Vector3.new(9.4, 0.4, 3.8),
	shopBase * CFrame.new(0, 6.1, 0),
	Color3.fromRGB(152, 52, 62)
)
roof.Material = Enum.Material.Fabric
makeSign(roof, "Kios Ikan Sakura", 1.2)

local KEEPER = "Pak Kenji"
local GREETINGS = {
	"Irasshaimase! Mau jual ikan atau cari perlengkapan?",
	"Selamat datang! Airnya lagi tenang, cocok buat mancing.",
	"Konon koi suka muncul bagi yang sabar.",
}
local say = Kios.keeper(world, shopBase, counter, KEEPER, {
	shirt = Color3.fromRGB(44, 62, 104),
	apron = Color3.fromRGB(176, 44, 52),
	band = Color3.fromRGB(242, 238, 228),
})

-- Papan harga bergambar di samping kios
local function makeBoard()
	local board =
		makePart(world, "Papan Harga", Vector3.new(4.4, 5.2, 0.3), shopBase * CFrame.new(-6.8, 3.4, 0.6), wood)
	for _, x in { -1.8, 1.8 } do
		makePart(
			world,
			"Tiang Papan Harga",
			Vector3.new(0.3, 0.9, 0.3),
			shopBase * CFrame.new(-6.8 + x, 0.45, 0.6),
			wood
		)
	end

	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.Parent = board

	local function text(y: number, rows: number, x: number, width: number, value: string)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(x, y)
		label.Size = UDim2.fromScale(width, rows)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 236, 200)
		label.Text = value
		label.Parent = surface
	end

	text(0.02, 0.1, 0.05, 0.9, "HARGA IKAN")
	for index, fish in Logika.FISH do
		local y = 0.14 + (index - 1) * 0.17
		local picture = Pelukis.paint(surface, fish.id)
		picture.Position = UDim2.fromScale(0.04, y)
		picture.Size = UDim2.fromScale(0.44, 0.155)
		text(y + 0.02, 0.06, 0.5, 0.47, fish.name)
		text(y + 0.085, 0.06, 0.5, 0.47, Logika.rupiah(fish.price))
	end
end

makeBoard()

makePrompt(counter, KEEPER, "Jual & belanja", SHOP_DISTANCE).Triggered:Connect(function(player: Player)
	local state = states[player]
	if state then
		sendState(player, state)
		remote:FireClient(player, "Open")
		say(GREETINGS[random:NextInteger(1, #GREETINGS)])
	end
end)

world.Parent = workspace

local function nearShop(player: Player): boolean
	local root = aliveRoot(player)
	return root ~= nil and (root.Position - counter.Position).Magnitude <= SHOP_DISTANCE + 4
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
	local state = states[player]
	if not state then
		return
	end
	-- Tarik/batal hanya memakai sesi sekali, jadi tidak perlu dibatasi lajunya
	if action == "Reel" then
		reel(player, state)
		return
	elseif action == "Cancel" then
		stopFishing(player, state, nil)
		return
	end

	local now = os.clock()
	if now - state.lastRemote < REMOTE_INTERVAL then
		return
	end
	state.lastRemote = now

	if action == "Sync" then
		sendState(player, state)
	elseif action == "Sell" or action == "Buy" then
		if not nearShop(player) then
			notice(player, "Datang ke Kios Ikan Sakura di dermaga dulu.")
			return
		end
		if action == "Sell" then
			local count, total = Logika.sell(state.data)
			if count == 0 then
				notice(player, "Keranjangmu masih kosong.")
				return
			end
			notice(player, `{count} ikan terjual, +{Logika.rupiah(total)}.`)
			say("Arigatou! Ikannya segar sekali.")
		else
			local ok, message = Logika.buy(state.data, value)
			notice(player, message)
			if not ok then
				return
			end
		end
		DataPemain.changed(player)
		sendState(player, state)
		DataPemain.flush(player)
	end
end)

Lapak.start({
	data = function(player: Player): any
		local state = states[player]
		return state and state.data
	end,
	changed = function(player: Player)
		local state = states[player]
		if state then
			DataPemain.changed(player)
			sendState(player, state)
		end
	end,
	notice = notice,
})

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		-- tas baru dibuat sesaat setelah karakter muncul
		task.delay(1, Lapak.sync, player)
	end)
	player.CharacterRemoving:Connect(function()
		local state = states[player]
		if state then
			stopFishing(player, state, nil)
		end
	end)

	local data = DataPemain.wait(player)
	if not data then
		return
	end
	local state: State = { data = data, canSave = DataPemain.canSave(player), lastRemote = 0, session = nil }
	states[player] = state
	sendState(player, state)
	Lapak.sync(player)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	local state = states[player]
	if state then
		states[player] = nil
		state.session = nil
	end
end)

-- Pantau pemancing yang pergi, dan jalankan waktu sewa
local sinceSecond = 0
while true do
	local step = task.wait(0.2)
	sinceSecond += step
	for player, state in states do
		local session = state.session
		if session then
			local root, humanoid = aliveRoot(player)
			if not root or not humanoid or humanoid.SeatPart or (root.Position - session.origin).Magnitude > LEASH then
				stopFishing(player, state, "Kamu meninggalkan kail.")
			end
		end
		if sinceSecond >= 1 and next(state.data.sewa) then
			DataPemain.touch(player)
			if Logika.tick(state.data, sinceSecond) then
				DataPemain.changed(player)
				notice(player, "Masa sewa joran habis.")
				sendState(player, state)
			end
		end
	end
	if sinceSecond >= 1 then
		sinceSecond = 0
	end
end
