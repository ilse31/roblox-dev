--!strict
-- Interaksi antar pemain: gandengan tangan dan gendong (punggung). Server memegang semua status.
-- Alur: pengaju kirim "Request" lalu -> target menerima dialog -> "Respond" -> sesi dimulai.
-- Semua argumen dari client dianggap tidak tepercaya: tipe, jarak, status, dan laju divalidasi di sini.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaInteraksi") :: ModuleScript) :: any

local GROUP = "Digendong"
local CARRY_OFFSET = CFrame.new(0, 0.15, 1.05) -- di punggung penggendong, menghadap arah sama
local ROPE_LENGTH = 3.2
local CHECK_INTERVAL = 0.25

pcall(function()
	PhysicsService:RegisterCollisionGroup(GROUP)
end)
pcall(function()
	PhysicsService:CollisionGroupSetCollidable(GROUP, "Default", false)
end)

local remote = Instance.new("RemoteEvent")
remote.Name = "InteraksiPemain"
remote.Parent = ReplicatedStorage

type Session = {
	kind: string,
	a: Player,
	b: Player,
	alive: () -> boolean,
	cleanup: () -> (),
	connections: { RBXScriptConnection },
}
type Handle = { alive: () -> boolean, cleanup: () -> () }
type Pending = { from: Player, kind: string, expires: number }

local sessionOf: { [Player]: Session } = {}
local pending: { [Player]: Pending } = {}
local lastRequest: { [Player]: number } = {}

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character or not humanoidOf(player) then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function notice(player: Player, text: string)
	remote:FireClient(player, "Notice", text)
end

local function stopSession(session: Session, reason: string?)
	if sessionOf[session.a] ~= session then
		return
	end
	sessionOf[session.a] = nil
	sessionOf[session.b] = nil
	for _, connection in session.connections do
		connection:Disconnect()
	end
	session.cleanup()
	for _, player in { session.a, session.b } do
		if player.Parent then
			remote:FireClient(player, "State", nil)
			if reason then
				notice(player, reason)
			end
		end
	end
end

local function handAttachment(player: Player, side: string): Attachment?
	local character = player.Character
	if not character then
		return nil
	end
	local part = character:FindFirstChild(side .. "Hand")
		or character:FindFirstChild(side .. " Arm")
		or character:FindFirstChild("HumanoidRootPart")
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "TitikGandeng"
	attachment.Parent = part
	return attachment
end

local function startHolding(a: Player, b: Player): Handle?
	local attA = handAttachment(a, "Right")
	local attB = handAttachment(b, "Left")
	if not attA or not attB then
		if attA then
			attA:Destroy()
		end
		if attB then
			attB:Destroy()
		end
		return nil
	end
	local rope = Instance.new("RopeConstraint")
	rope.Name = "Gandengan"
	rope.Attachment0 = attA
	rope.Attachment1 = attB
	rope.Length = ROPE_LENGTH
	rope.Visible = false
	rope.Parent = attA.Parent

	local function alive(): boolean
		local rootA, rootB = rootOf(a), rootOf(b)
		if not rootA or not rootB or not rope.Parent then
			return false
		end
		return (rootA.Position - rootB.Position).Magnitude <= Logika.HOLD_DISTANCE
	end
	local function cleanup()
		rope:Destroy()
		attA:Destroy()
		attB:Destroy()
	end
	return { alive = alive, cleanup = cleanup }
end

local function startCarrying(carrier: Player, carried: Player): Handle?
	local rootA, rootB = rootOf(carrier), rootOf(carried)
	local humanoidB = humanoidOf(carried)
	local characterB = carried.Character
	if not rootA or not rootB or not humanoidB or not characterB then
		return nil
	end

	local saved: { [BasePart]: { group: string, massless: boolean } } = {}
	for _, descendant in characterB:GetDescendants() do
		if descendant:IsA("BasePart") then
			saved[descendant] = { group = descendant.CollisionGroup, massless = descendant.Massless }
			descendant.CollisionGroup = GROUP
			descendant.Massless = true
		end
	end
	local autoRotate = humanoidB.AutoRotate
	humanoidB.AutoRotate = false
	humanoidB.Sit = true

	rootB.CFrame = rootA.CFrame * CARRY_OFFSET
	local weld = Instance.new("Weld")
	weld.Name = "Gendong"
	weld.Part0 = rootA
	weld.Part1 = rootB
	weld.C0 = CARRY_OFFSET
	weld.Parent = rootA

	local function alive(): boolean
		return weld.Parent ~= nil and rootOf(carrier) ~= nil and rootOf(carried) ~= nil
	end
	local function cleanup()
		weld:Destroy()
		for part, state in saved do
			if part.Parent then
				part.CollisionGroup = state.group
				part.Massless = state.massless
			end
		end
		local humanoid = characterB:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = autoRotate
			humanoid.Sit = false
		end
		local carrierRoot = rootOf(carrier)
		if carrierRoot and rootB.Parent then
			rootB.CFrame = carrierRoot.CFrame * CFrame.new(2.5, 1, 0)
			rootB.AssemblyLinearVelocity = Vector3.zero
		end
	end
	return { alive = alive, cleanup = cleanup }
end

local function beginSession(kind: string, initiator: Player, target: Player): boolean
	local lead, follow = Logika.roles(kind, initiator, target)
	local handle: Handle? = if kind == "Gandeng" then startHolding(lead, follow) else startCarrying(lead, follow)
	if not handle then
		return false
	end

	local session: Session = {
		kind = kind,
		a = lead,
		b = follow,
		alive = handle.alive,
		cleanup = handle.cleanup,
		connections = {},
	}
	sessionOf[lead] = session
	sessionOf[follow] = session

	for _, player in { lead, follow } do
		local humanoid = humanoidOf(player)
		if humanoid then
			table.insert(
				session.connections,
				humanoid.Died:Connect(function()
					stopSession(session, "Interaksi berakhir.")
				end)
			)
		end
		table.insert(
			session.connections,
			player.CharacterRemoving:Connect(function()
				stopSession(session, "Interaksi berakhir.")
			end)
		)
	end

	-- kirim status: peran masing-masing ("Gandeng", "Penggendong", "Digendong")
	local leadRole = if kind == "Gandeng" then "Gandeng" else "Penggendong"
	local followRole = if kind == "Gandeng" then "Gandeng" else "Digendong"
	remote:FireClient(lead, "State", leadRole, follow.DisplayName)
	remote:FireClient(follow, "State", followRole, lead.DisplayName)
	return true
end

local function handleRequest(player: Player, targetUserId: unknown, kind: unknown)
	if typeof(targetUserId) ~= "number" or typeof(kind) ~= "string" then
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then
		return
	end
	local rootA, rootB = rootOf(player), rootOf(target)
	if not rootA or not rootB then
		notice(player, "Pemain tidak tersedia.")
		return
	end

	local now = os.clock()
	local ok, reason = Logika.checkRequest(
		kind,
		(rootA.Position - rootB.Position).Magnitude,
		sessionOf[player] ~= nil,
		sessionOf[target] ~= nil,
		pending[target] ~= nil,
		now - (lastRequest[player] or -math.huge)
	)
	lastRequest[player] = now
	if not ok then
		notice(player, reason or "Tidak bisa sekarang.")
		return
	end

	local request: Pending = { from = player, kind = kind, expires = now + Logika.REQUEST_TTL }
	pending[target] = request
	remote:FireClient(target, "Incoming", player.DisplayName, kind)
	notice(player, `Menunggu {target.DisplayName}...`)

	task.delay(Logika.REQUEST_TTL, function()
		if pending[target] == request then
			pending[target] = nil
			remote:FireClient(target, "Dismiss")
			if player.Parent then
				notice(player, `{target.DisplayName} tidak merespons.`)
			end
		end
	end)
end

local function handleRespond(player: Player, accept: unknown)
	local request = pending[player]
	if not request then
		return
	end
	pending[player] = nil
	local from = request.from
	if accept ~= true then
		if from.Parent then
			notice(from, `{player.DisplayName} menolak.`)
		end
		return
	end
	if os.clock() > request.expires or not from.Parent then
		notice(player, "Permintaan sudah kedaluwarsa.")
		return
	end
	local rootA, rootB = rootOf(from), rootOf(player)
	if
		not rootA
		or not rootB
		or sessionOf[from] ~= nil
		or sessionOf[player] ~= nil
		or (rootA.Position - rootB.Position).Magnitude > Logika.ACCEPT_DISTANCE
	then
		notice(player, "Tidak bisa dimulai, terlalu jauh atau sedang sibuk.")
		notice(from, "Tidak bisa dimulai, terlalu jauh atau sedang sibuk.")
		return
	end
	if not beginSession(request.kind, from, player) then
		notice(from, "Gagal memulai interaksi.")
		notice(player, "Gagal memulai interaksi.")
	end
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown, argument1: unknown, argument2: unknown)
	if action == "Request" then
		handleRequest(player, argument1, argument2)
	elseif action == "Respond" then
		handleRespond(player, argument1)
	elseif action == "Stop" then
		local session = sessionOf[player]
		if session then
			stopSession(session, `{player.DisplayName} menyudahi interaksi.`)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	local session = sessionOf[player]
	if session then
		stopSession(session, `{player.DisplayName} keluar.`)
	end
	pending[player] = nil
	for target, request in pending do
		if request.from == player then
			pending[target] = nil
			remote:FireClient(target, "Dismiss")
		end
	end
	lastRequest[player] = nil
end)

-- Putus otomatis jika terlalu jauh atau karakter hilang
task.spawn(function()
	while true do
		task.wait(CHECK_INTERVAL)
		local seen: { [Session]: boolean } = {}
		for _, session in sessionOf do
			if not seen[session] then
				seen[session] = true
				if not session.alive() then
					stopSession(session, "Interaksi terputus.")
				end
			end
		end
	end
end)
