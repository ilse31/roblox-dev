--!strict
-- Achievement doa di Kuil Sakura: server menghitung doa, mengundi yukata, dan memakaikannya. Simpanan dipegang DataPemain.
-- Client hanya boleh meminta status atau mengganti yukata yang sudah dimiliki.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaDoa") :: ModuleScript) :: any
local DataPemain = require((script.Parent :: Instance):WaitForChild("DataPemain") :: ModuleScript) :: any

local OUTFIT_NAME = "YukataTerasSore"
local PROMPT_DISTANCE = 11
local REMOTE_INTERVAL = 0.4

type State = {
	data: any,
	canSave: boolean,
	lastPrayer: number?,
	lastRemote: number,
}

local states: { [Player]: State } = {}
local random = Random.new()

local remote = Instance.new("RemoteEvent")
remote.Name = "DoaKuil"
remote.Parent = ReplicatedStorage

local function sendState(player: Player, state: State)
	remote:FireClient(player, "State", state.data, state.canSave)
end

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

-- Yukata dibuat dari Part yang dilas ke badan, jadi tidak butuh aset unggahan.
local COLLAR = Color3.fromRGB(246, 241, 230)
local WOOD = Color3.fromRGB(92, 60, 40)
local MOTIF_SPOTS = {
	{ Vector2.new(-0.2, 0.24), Vector2.new(0.22, -0.2) },
	{ Vector2.new(0.2, 0.18), Vector2.new(-0.2, -0.26) },
}

local function rgb(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function addPiece(
	outfit: Model,
	body: BasePart,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?
)
	local piece = Instance.new("Part")
	piece.Name = "Kain"
	piece.Shape = shape or Enum.PartType.Block
	piece.Size = size
	piece.Color = color
	piece.Material = Enum.Material.Fabric
	piece.CanCollide = false
	piece.CanTouch = false
	piece.CanQuery = false
	piece.CastShadow = false
	piece.Massless = true
	piece.CFrame = body.CFrame * offset

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = outfit
end

-- Satu motif menempel pada bidang; sumbu Z lokal `face` mengarah keluar dari kain
local function addMotif(outfit: Model, body: BasePart, face: CFrame, width: number, yukata: any)
	if yukata.pattern == "geometri" then
		local tilted = CFrame.Angles(0, 0, math.rad(45))
		local outer = Vector3.new(width * 0.6, width * 0.6, 0.02)
		addPiece(outfit, body, outer, face * tilted, rgb(yukata.motif))
		local inner = Vector3.new(width * 0.28, width * 0.28, 0.02)
		addPiece(outfit, body, inner, face * CFrame.new(0, 0, 0.012) * tilted, rgb(yukata.center))
		return
	end
	-- Cylinder memanjang di sumbu X, jadi diputar supaya menjadi cakram datar
	local flat = CFrame.Angles(0, math.rad(90), 0)
	local petal = width * 0.52
	for index = 0, 4 do
		local angle = math.rad(index * 72 + 18)
		local center = CFrame.new(math.cos(angle) * width * 0.27, math.sin(angle) * width * 0.27, index * 0.002)
		local size = Vector3.new(0.02, petal, petal)
		addPiece(outfit, body, size, face * center * flat, rgb(yukata.motif), Enum.PartType.Cylinder)
	end
	local dot = Vector3.new(0.02, width * 0.36, width * 0.36)
	addPiece(outfit, body, dot, face * CFrame.new(0, 0, 0.018) * flat, rgb(yukata.center), Enum.PartType.Cylinder)
end

local function dress(character: Model, id: string?)
	local old = character:FindFirstChild(OUTFIT_NAME)
	if old then
		old:Destroy()
	end
	local yukata = id and Logika.find(id)
	if not yukata then
		return
	end

	local function bodyPart(name: string): BasePart?
		local part = character:FindFirstChild(name)
		return if part and part:IsA("BasePart") then part else nil
	end

	local torso = bodyPart("UpperTorso") or bodyPart("Torso")
	local hips = bodyPart("LowerTorso") or torso
	if not torso or not hips then
		return
	end
	local r15 = torso.Name == "UpperTorso"

	local main = rgb(yukata.main)
	local obi = rgb(yukata.obi)
	local cord = rgb(yukata.cord)

	local outfit = Instance.new("Model")
	outfit.Name = OUTFIT_NAME

	-- Selembar kain dengan motif di bidang depan dan belakang
	local variation = 0
	local function cloth(body: BasePart, size: Vector3, offset: CFrame, motifs: number)
		addPiece(outfit, body, size, offset, main)
		variation += 1
		local width = math.min(0.4, size.X * 0.36)
		local spots = MOTIF_SPOTS[variation % #MOTIF_SPOTS + 1]
		for index = 1, motifs do
			local spot = spots[index]
			for _, turn in { 0, math.pi } do
				local face = offset
					* CFrame.Angles(0, turn, 0)
					* CFrame.new(spot.X * size.X, spot.Y * size.Y, size.Z / 2 + 0.012)
				addMotif(outfit, body, face, width, yukata)
			end
		end
	end

	local function wrap(name: string, grow: Vector3, motifs: number)
		local part = bodyPart(name)
		if part then
			cloth(part, part.Size + grow, CFrame.identity, motifs)
		end
	end

	-- Lengan lebar menggantung ke belakang
	local function sleeve(name: string, drop: number)
		local arm = bodyPart(name)
		if arm then
			local size = Vector3.new(arm.Size.X + 0.2, arm.Size.Y * 0.9 + drop, arm.Size.Z + 0.85)
			cloth(arm, size, CFrame.new(0, -drop / 2 + 0.05, 0.34), 2)
		end
	end

	-- Jubah bawah: dibuat lebih lebar dari kaki supaya kedua sisinya menyatu.
	-- Kanan sedikit lebih tebal agar tampak seperti lipatan depan dan tidak berkedip.
	wrap(torso.Name, Vector3.new(0.14, 0.06, 0.14), 2)
	if r15 then
		wrap("LowerTorso", Vector3.new(0.18, 0.08, 0.18), 0)
		for _, side in { "Left", "Right" } do
			local fold = if side == "Right" then 0.04 else 0
			wrap(side .. "UpperArm", Vector3.new(0.16, 0.06, 0.16), 1)
			sleeve(side .. "LowerArm", 0.35)
			wrap(side .. "UpperLeg", Vector3.new(0.18, 0.14, 0.2 + fold), 2)
			wrap(side .. "LowerLeg", Vector3.new(0.18, 0.08, 0.2 + fold), 2)

			local foot = bodyPart(side .. "Foot")
			if foot then
				local sole = Vector3.new(foot.Size.X + 0.08, 0.14, foot.Size.Z + 0.2)
				addPiece(outfit, foot, sole, CFrame.new(0, -foot.Size.Y / 2, 0), WOOD)
			end
		end
	else
		for _, side in { "Left", "Right" } do
			local fold = if side == "Right" then 0.04 else 0
			sleeve(side .. " Arm", 0)
			wrap(side .. " Leg", Vector3.new(0.14, -0.1, 0.16 + fold), 2)
		end
	end

	-- Obi lebar, tali hias, dan simpul pita di belakang
	local waistY = if r15 then hips.Size.Y / 2 + 0.05 else -hips.Size.Y / 2 + 0.35
	local width, depth = torso.Size.X + 0.28, torso.Size.Z + 0.3
	addPiece(outfit, hips, Vector3.new(width, 0.56, depth), CFrame.new(0, waistY, 0), obi)
	addPiece(outfit, hips, Vector3.new(width + 0.04, 0.09, depth + 0.04), CFrame.new(0, waistY, 0), cord)
	local back = depth / 2 + 0.14
	for _, direction in { -1, 1 } do
		local loop = CFrame.new(direction * width * 0.2, waistY + 0.06, back)
			* CFrame.Angles(0, 0, direction * math.rad(16))
		addPiece(outfit, hips, Vector3.new(width * 0.38, 0.42, 0.24), loop, obi)
	end
	addPiece(outfit, hips, Vector3.new(0.3, 0.34, 0.34), CFrame.new(0, waistY, back + 0.03), cord)

	-- Kerah menyilang: sisi kiri pemakai menimpa sisi kanan
	for _, direction in { 1, -1 } do
		local lift = if direction == -1 then 0.025 else 0
		local offset = CFrame.new(
			direction * torso.Size.X * 0.14,
			torso.Size.Y * 0.2,
			-(torso.Size.Z / 2 + 0.115 + lift)
		) * CFrame.Angles(0, 0, -direction * math.rad(27))
		addPiece(outfit, torso, Vector3.new(0.2, torso.Size.Y * 0.66, 0.04), offset, COLLAR)
		local trim = offset * CFrame.new(direction * 0.13, 0, 0)
		addPiece(outfit, torso, Vector3.new(0.07, torso.Size.Y * 0.64, 0.035), trim, obi)
	end

	outfit.Parent = character
end

local function redress(player: Player)
	local state = states[player]
	local character = player.Character
	if state and character then
		dress(character, state.data.worn)
	end
end

local function pray(player: Player, shrine: BasePart)
	local state = states[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not state or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	if (root.Position - shrine.Position).Magnitude > PROMPT_DISTANCE + 4 then
		return
	end

	local now = os.clock()
	local wait = Logika.cooldownLeft(now, state.lastPrayer)
	if wait > 0 then
		notice(player, `Tenangkan hati dulu. Bisa berdoa lagi dalam {math.ceil(wait)} detik.`)
		return
	end
	state.lastPrayer = now

	local function roll(): number
		return random:NextNumber()
	end
	local reward = Logika.pray(state.data, roll, roll)
	if reward then
		state.data.worn = reward
		redress(player)
		notice(player, `Doamu terjawab! Kamu mendapat {Logika.find(reward).name}.`)
	else
		notice(player, "Kamu menunduk sejenak dan berdoa. Semoga harimu damai.")
	end
	DataPemain.changed(player)
	sendState(player, state)
	if reward then
		DataPemain.flush(player)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		-- Tunggu badan dan ukuran avatar siap sebelum memasang kain
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait()
		end
		if player.Character == character then
			redress(player)
		end
	end)

	local data = DataPemain.wait(player)
	if not data then
		return
	end
	local state: State = { data = data.doa, canSave = DataPemain.canSave(player), lastPrayer = nil, lastRemote = 0 }
	states[player] = state

	-- Atribut Gelar dipasang GelarPemain di server; urutan kedua skrip tidak dijamin
	local function applyTitle()
		Logika.grantTitle(state.data, player:GetAttribute("Gelar"))
		DataPemain.changed(player)
		sendState(player, state)
	end
	player:GetAttributeChangedSignal("Gelar"):Connect(applyTitle)
	applyTitle()
	redress(player)
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
	local state = states[player]
	if not state then
		return
	end
	local now = os.clock()
	if now - state.lastRemote < REMOTE_INTERVAL then
		return
	end
	state.lastRemote = now

	if action == "Sync" then
		sendState(player, state)
	elseif action == "Wear" and Logika.wear(state.data, value) then
		redress(player)
		DataPemain.changed(player)
		sendState(player, state)
	end
end)

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

-- Pasang prompt berdoa di Kuil Sakura, menggantikan Dialog bawaan saat game berjalan
local place = workspace
	:WaitForChild("Teras Sore")
	:WaitForChild("Kuil Sakura")
	:WaitForChild("Lonceng dan Tempat Berdoa")
	:WaitForChild("Tempat Berdoa")
local shrine = place:WaitForChild("Titik interaksi doa") :: BasePart

local dialog = shrine:FindFirstChildOfClass("Dialog")
if dialog then
	dialog:Destroy()
end

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "PromptDoa"
prompt.ObjectText = "Kuil Sakura"
prompt.ActionText = "Berdoa"
prompt.HoldDuration = 1.5
prompt.MaxActivationDistance = PROMPT_DISTANCE
prompt.RequiresLineOfSight = false
prompt.Parent = shrine

prompt.Triggered:Connect(function(player: Player)
	pray(player, shrine)
end)
