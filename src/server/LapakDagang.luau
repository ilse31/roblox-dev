--!strict
-- Lapak takoyaki dan oleh-oleh di Plaza. Saldo dan simpanan tetap dipegang skrip Mancing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaLapak") :: ModuleScript) :: any
local Kios = require(script.Parent:WaitForChild("PerkakasKios") :: ModuleScript) :: any
local Barang = require(script.Parent:WaitForChild("BarangLapak") :: ModuleScript) :: any

local SHOP_DISTANCE = 10
local REMOTE_INTERVAL = 0.25

-- data: dompet pemain (nil bila belum dimuat). changed: simpan dan segarkan tampilan saldo.
export type Bank = {
	data: (Player) -> any,
	changed: (Player) -> (),
	notice: (Player, string) -> (),
}

type Stall = { counter: BasePart, say: (string) -> () }

local Lapak = {}

local bank: Bank? = nil
local remote = Instance.new("RemoteEvent")
remote.Name = "Lapak"
local stalls: { [string]: Stall } = {}
local lastRemote: { [Player]: number } = {}

local function aliveRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function findTool(player: Player, id: string): Tool?
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	for _, holder in { backpack :: Instance?, character :: Instance? } do
		if holder then
			for _, child in holder:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("BarangLapak") == id then
					return child
				end
			end
		end
	end
	return nil
end

-- Samakan Tool di tas dengan barang yang dimiliki
function Lapak.sync(player: Player)
	local current = bank
	local data = current and current.data(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not current or not data or not backpack then
		return
	end
	for _, item in Logika.ITEMS do
		local id: string = item.id
		local count = data.barang[id] or 0
		local tool = findTool(player, id)
		if count > 0 and not tool then
			local made = Barang.make(id, item.name, {
				player = player,
				use = function(): boolean
					if not Logika.use(data, id) then
						return false
					end
					current.changed(player)
					return true
				end,
				done = function()
					Lapak.sync(player)
				end,
				say = function(text: string)
					current.notice(player, text)
				end,
			})
			if made then
				made.Parent = backpack
			end
		elseif count == 0 and tool and not tool:GetAttribute("Menyala") then
			tool:Destroy()
		end
	end
end

local function sendState(player: Player, shop: string?)
	local current = bank
	local data = current and current.data(player)
	if data then
		remote:FireClient(player, "State", data.rupiah, data.barang, shop)
	end
end

local function build(world: Folder, shop: string, base: CFrame, roofColor: Color3, look: any): Stall
	local info = Logika.SHOPS[shop]
	local wood = Kios.WOOD
	local counter = Kios.part(world, "Meja " .. shop, Vector3.new(8, 2.4, 2), base * CFrame.new(0, 1.2, 0), wood)
	local top = wood:Lerp(Color3.new(1, 1, 1), 0.25)
	Kios.part(world, "Papan Meja", Vector3.new(8.6, 0.25, 2.6), base * CFrame.new(0, 2.5, 0), top)
	for _, x in { -4, 4 } do
		Kios.part(world, "Tiang Kios", Vector3.new(0.35, 6, 0.35), base * CFrame.new(x, 3, 0.9), wood)
	end
	local roof = Kios.part(world, "Atap Kios", Vector3.new(9.4, 0.4, 3.8), base * CFrame.new(0, 6.1, 0), roofColor)
	roof.Material = Enum.Material.Fabric
	Kios.sign(roof, info.title, 1.2)

	local say = Kios.keeper(world, base, counter, info.keeper, look)
	local stall: Stall = { counter = counter, say = say }

	Kios.prompt(counter, info.keeper, "Belanja", SHOP_DISTANCE).Triggered:Connect(function(player: Player)
		sendState(player, shop)
		say(if shop == "takoyaki" then "Masih panas, silakan!" else "Heh heh... barang langka, lho.")
	end)
	return stall
end

-- Hiasan di atas meja supaya kedua lapak mudah dibedakan
local function decorate(world: Folder, takoyaki: CFrame, souvenir: CFrame)
	local pan = Kios.part(
		world,
		"Cetakan Takoyaki",
		Vector3.new(2.6, 0.25, 1.4),
		takoyaki * CFrame.new(-2.4, 2.75, 0),
		Color3.fromRGB(40, 40, 44)
	)
	pan.Material = Enum.Material.Metal
	for column = -2, 2 do
		for _, row in { -0.35, 0.35 } do
			local ball = Kios.part(
				world,
				"Takoyaki Pajangan",
				Vector3.one * 0.42,
				takoyaki * CFrame.new(-2.4 + column * 0.48, 3.02, row),
				Color3.fromRGB(190, 126, 56)
			)
			ball.Shape = Enum.PartType.Ball
		end
	end

	for index, x in { -2.8, 2.8 } do
		local lantern = Kios.part(
			world,
			"Lampion Pajangan",
			Vector3.new(1.2, 1, 1),
			souvenir * CFrame.new(x, 5.1, -1.5) * CFrame.Angles(0, 0, math.pi / 2),
			if index == 1 then Color3.fromRGB(255, 120, 70) else Color3.fromRGB(255, 214, 120)
		)
		lantern.Shape = Enum.PartType.Cylinder
		lantern.Material = Enum.Material.Neon
		lantern.Transparency = 0.3
		Kios.ghost(lantern)
	end
	for index, color in
		{
			Color3.fromRGB(190, 44, 52),
			Color3.fromRGB(244, 240, 232),
			Color3.fromRGB(70, 110, 190),
		}
	do
		local curio =
			Kios.part(world, "Barang Aneh", Vector3.one * 0.8, souvenir * CFrame.new(1.4 + index * 0.7, 3.05, 0), color)
		curio.Shape = Enum.PartType.Ball
	end
end

function Lapak.start(wallet: Bank)
	bank = wallet
	remote.Parent = ReplicatedStorage

	local plaza = workspace:WaitForChild("Teras Sore"):WaitForChild("Plaza")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { plaza, workspace.Terrain }
	-- Di sisi utara Plaza, menghadap titik muncul pemain
	local function standAt(x: number, z: number): CFrame
		local hit = workspace:Raycast(Vector3.new(x, 30, z), Vector3.new(0, -60, 0), params)
		return CFrame.new(x, if hit then hit.Position.Y else 0.5, z) * CFrame.Angles(0, math.pi, 0)
	end

	local world = Instance.new("Folder")
	world.Name = "LapakPlaza"
	local takoyaki = standAt(-15, 94)
	local souvenir = standAt(15, 94)
	stalls.takoyaki = build(world, "takoyaki", takoyaki, Color3.fromRGB(200, 96, 40), {
		shirt = Color3.fromRGB(150, 50, 60),
		apron = Color3.fromRGB(244, 240, 232),
		band = Color3.fromRGB(244, 200, 80),
	})
	stalls.oleholeh = build(world, "oleholeh", souvenir, Color3.fromRGB(78, 56, 112), {
		shirt = Color3.fromRGB(58, 70, 56),
		apron = Color3.fromRGB(92, 66, 120),
		band = Color3.fromRGB(180, 180, 180),
	})
	decorate(world, takoyaki, souvenir)
	world.Parent = workspace

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		local now = os.clock()
		if action ~= "Buy" or now - (lastRemote[player] or 0) < REMOTE_INTERVAL then
			return
		end
		lastRemote[player] = now

		local data = wallet.data(player)
		local item = Logika.item(value)
		local root = aliveRoot(player)
		if not data or not item or not root then
			return
		end
		local stall = stalls[item.shop]
		if (root.Position - stall.counter.Position).Magnitude > SHOP_DISTANCE + 4 then
			wallet.notice(player, `Datang ke lapak {Logika.SHOPS[item.shop].keeper} dulu.`)
			return
		end
		local ok, message = Logika.buy(data, item.id)
		wallet.notice(player, message)
		if ok then
			wallet.changed(player)
			Lapak.sync(player)
			sendState(player, nil)
			stall.say("Terima kasih!")
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastRemote[player] = nil
	end)
end

return Lapak
