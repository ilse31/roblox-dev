--!strict
-- Wujud dan cara pakai barang lapak sebagai Tool. Semua dibuat dari Part dan efek bawaan.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Kios = require(script.Parent:WaitForChild("PerkakasKios") :: ModuleScript) :: any

local B = {}

local WHITE = Color3.fromRGB(244, 240, 232)
local RED = Color3.fromRGB(190, 44, 52)
local GOLD = Color3.fromRGB(240, 190, 60)
local DARK = Color3.fromRGB(40, 32, 28)
local ROCKET_WAIT = 5

local function newTool(name: string, tip: string, handleSize: Vector3, color: Color3): (Tool, Part)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = tip
	tool.CanBeDropped = false
	local handle = Kios.part(tool, "Handle", handleSize, CFrame.identity, color)
	handle.Anchored = false
	handle.CanCollide = false
	handle.Massless = true
	return tool, handle
end

local function piece(
	parent: Instance,
	handle: BasePart,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local part = Kios.part(parent, "Bagian", size, handle.CFrame * offset, color)
	part.Material = material or Enum.Material.SmoothPlastic
	if shape then
		part.Shape = shape
	end
	Kios.attach(handle, part)
	return part
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range
	lamp.Brightness = brightness
	lamp.Parent = parent
end

-- use: kurangi satu barang sekali pakai, false bila sudah tidak punya. done: samakan lagi isi tas.
export type Context = {
	player: Player,
	use: () -> boolean,
	done: () -> (),
	say: (text: string) -> (),
}

local function takoyaki(context: Context, name: string): Tool
	local tool, handle = newTool(name, "Klik untuk makan satu butir", Vector3.new(1.5, 0.25, 1), Kios.WOOD)
	tool.Grip = CFrame.new(0, -0.2, 0)
	local balls: { { Part } } = {}
	for column = -1, 1 do
		for _, row in { -0.23, 0.23 } do
			local offset = CFrame.new(column * 0.45, 0.32, row)
			local brown = Color3.fromRGB(190, 126, 56)
			local ball = piece(tool, handle, Vector3.one * 0.42, offset, brown, nil, Enum.PartType.Ball)
			local sauce = piece(tool, handle, Vector3.new(0.24, 0.08, 0.24), offset * CFrame.new(0, 0.2, 0), DARK)
			table.insert(balls, { ball, sauce })
		end
	end

	local busy = false
	tool.Activated:Connect(function()
		if busy or #balls == 0 then
			return
		end
		busy = true
		for _, part in table.remove(balls) :: { Part } do
			part:Destroy()
		end
		context.say(if #balls > 0 then `Nyam! Sisa {#balls} butir.` else "Habis! Enak sekali.")
		if #balls == 0 and context.use() then
			tool:Destroy()
			context.done()
			return
		end
		task.wait(0.8)
		busy = false
	end)
	return tool
end

local function hanabi(context: Context, name: string): Tool
	local tool, handle = newTool(name, "Klik untuk menyalakan", Vector3.new(0.12, 0.12, 2.4), Kios.WOOD)
	tool.Grip = CFrame.new(0, 0, 0.9)
	local tip = piece(tool, handle, Vector3.new(0.22, 0.22, 0.5), CFrame.new(0, 0, -1.4), RED)

	tool.Activated:Connect(function()
		if tool:GetAttribute("Menyala") or not context.use() then
			return
		end
		tool:SetAttribute("Menyala", true)
		tip.Material = Enum.Material.Neon
		tip.Color = GOLD
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = GOLD
		sparkles.Parent = tip
		light(tip, GOLD, 12, 2)
		task.delay(15, function()
			tool:Destroy()
			context.done()
		end)
	end)
	return tool
end

local function burst(position: Vector3, color: Color3)
	local core = Kios.part(workspace, "Ledakan Kembang Api", Vector3.one, CFrame.new(position), color)
	core.Transparency = 1
	Kios.ghost(core)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(1.2, 0)
	sparks.Lifetime = NumberRange.new(1, 1.8)
	sparks.Speed = NumberRange.new(24, 34)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Drag = 2
	sparks.Acceleration = Vector3.new(0, -8, 0)
	sparks.Rate = 600
	sparks.Parent = core
	light(core, color, 60, 4)
	-- Emit() dari server tidak tersalin ke client, jadi nyalakan sebentar saja
	task.delay(0.25, function()
		sparks.Enabled = false
		local lamp = core:FindFirstChildOfClass("PointLight")
		if lamp then
			lamp.Enabled = false
		end
	end)
	Debris:AddItem(core, 3)
end

local lastRocket: { [number]: number } = {}
local random = Random.new()
local BURST_COLORS = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(110, 200, 255),
	Color3.fromRGB(255, 200, 70),
	Color3.fromRGB(150, 255, 140),
}

local function launch(origin: Vector3)
	local rocket = Kios.part(workspace, "Roket", Vector3.new(0.35, 1.6, 0.35), CFrame.new(origin), RED)
	Kios.ghost(rocket)
	local trail = Instance.new("Fire")
	trail.Size = 2
	trail.Heat = -8
	trail.Parent = rocket
	local target = origin + Vector3.new(random:NextNumber(-6, 6), random:NextNumber(38, 52), random:NextNumber(-6, 6))
	local flight = TweenService:Create(rocket, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Position = target })
	flight.Completed:Once(function()
		rocket:Destroy()
		burst(target, BURST_COLORS[random:NextInteger(1, #BURST_COLORS)])
	end)
	flight:Play()
	Debris:AddItem(rocket, 4)
end

local function roket(context: Context, name: string): Tool
	local tool, handle = newTool(name, "Klik untuk meluncurkan", Vector3.new(0.12, 1.8, 0.12), Kios.WOOD)
	piece(tool, handle, Vector3.new(0.45, 1, 0.45), CFrame.new(0, 1.1, 0), RED)
	piece(tool, handle, Vector3.one * 0.46, CFrame.new(0, 1.65, 0), GOLD, nil, Enum.PartType.Ball)

	tool.Activated:Connect(function()
		local character = context.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") or tool.Parent ~= character then
			return
		end
		local last = lastRocket[context.player.UserId]
		if last and os.clock() - last < ROCKET_WAIT then
			context.say("Tunggu sebentar sebelum meluncurkan lagi.")
			return
		end
		if not context.use() then
			return
		end
		lastRocket[context.player.UserId] = os.clock()
		launch((root.CFrame * CFrame.new(0, 3, -4)).Position)
		tool:Destroy()
		context.done()
	end)
	return tool
end

-- Lampion kertas berisi lilin, digantung di ujung gagang
local function lampion(_: Context, name: string): Tool
	local tool, handle = newTool(name, "Lampion lilin", Vector3.new(0.16, 0.16, 2.6), DARK)
	tool.Grip = CFrame.new(0, 0, 1)
	local tipZ = -1.35
	piece(tool, handle, Vector3.new(0.05, 0.5, 0.05), CFrame.new(0, -0.25, tipZ), DARK)
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local paper = piece(
		tool,
		handle,
		Vector3.new(1.2, 1, 1),
		CFrame.new(0, -1.1, tipZ) * upright,
		Color3.fromRGB(255, 120, 70),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	paper.Transparency = 0.35
	for _, y in { -0.45, -1.75 } do
		piece(
			tool,
			handle,
			Vector3.new(0.14, 0.72, 0.72),
			CFrame.new(0, y, tipZ) * upright,
			DARK,
			nil,
			Enum.PartType.Cylinder
		)
	end
	piece(tool, handle, Vector3.new(0.16, 0.5, 0.16), CFrame.new(0, -1.4, tipZ), WHITE)
	local flame =
		piece(tool, handle, Vector3.new(0.14, 0.26, 0.14), CFrame.new(0, -1.02, tipZ), GOLD, Enum.Material.Neon)
	light(flame, Color3.fromRGB(255, 176, 96), 22, 1.6)
	return tool
end

local function foxMask(model: Instance, base: BasePart, center: CFrame)
	local function add(size: Vector3, offset: CFrame, color: Color3)
		local part = Kios.part(model, "Topeng", size, center * offset, color)
		part.Material = Enum.Material.SmoothPlastic
		Kios.attach(base, part)
	end
	add(Vector3.new(1.15, 0.9, 0.12), CFrame.identity, WHITE)
	add(Vector3.new(0.4, 0.3, 0.3), CFrame.new(0, -0.25, -0.15), WHITE)
	add(Vector3.new(0.14, 0.1, 0.08), CFrame.new(0, -0.18, -0.32), DARK)
	for _, side in { -1, 1 } do
		add(Vector3.new(0.28, 0.5, 0.12), CFrame.new(side * 0.4, 0.62, 0) * CFrame.Angles(0, 0, -side * 0.35), WHITE)
		add(Vector3.new(0.12, 0.28, 0.04), CFrame.new(side * 0.4, 0.62, -0.08) * CFrame.Angles(0, 0, -side * 0.35), RED)
		add(Vector3.new(0.3, 0.09, 0.04), CFrame.new(side * 0.25, 0.1, -0.08) * CFrame.Angles(0, 0, side * 0.3), RED)
	end
end

local function topeng(context: Context, name: string): Tool
	local tool, handle = newTool(name, "Klik untuk pakai atau lepas", Vector3.new(0.2, 0.2, 0.2), RED)
	handle.Transparency = 1
	foxMask(tool, handle, handle.CFrame * CFrame.new(0, 0.5, 0))

	tool.Activated:Connect(function()
		local character = context.player.Character
		local head = character and character:FindFirstChild("Head")
		if not character or not head or not head:IsA("BasePart") then
			return
		end
		local worn = character:FindFirstChild("TopengKitsune")
		if worn then
			worn:Destroy()
			return
		end
		local mask = Instance.new("Model")
		mask.Name = "TopengKitsune"
		foxMask(mask, head, head.CFrame * CFrame.new(0, 0.05, -head.Size.Z / 2 - 0.08))
		mask.Parent = character
	end)
	return tool
end

local function maneki(_: Context, name: string): Tool
	local tool, handle = newTool(name, "Kucing keberuntungan", Vector3.new(1, 0.3, 0.8), RED)
	tool.Grip = CFrame.new(0, 1.1, 0)
	piece(tool, handle, Vector3.one * 0.9, CFrame.new(0, 0.55, 0), WHITE, nil, Enum.PartType.Ball)
	piece(tool, handle, Vector3.one * 0.7, CFrame.new(0, 1.2, 0), WHITE, nil, Enum.PartType.Ball)
	for _, side in { -1, 1 } do
		piece(tool, handle, Vector3.new(0.2, 0.28, 0.12), CFrame.new(side * 0.22, 1.55, 0), WHITE)
		piece(tool, handle, Vector3.new(0.09, 0.09, 0.06), CFrame.new(side * 0.14, 1.28, -0.33), DARK)
	end
	-- satu tangan terangkat memanggil rezeki
	piece(tool, handle, Vector3.new(0.22, 0.7, 0.22), CFrame.new(-0.45, 1.05, -0.15), WHITE)
	piece(tool, handle, Vector3.new(0.7, 0.14, 0.14), CFrame.new(0, 0.9, -0.28), RED)
	piece(tool, handle, Vector3.one * 0.3, CFrame.new(0, 0.62, -0.45), GOLD, nil, Enum.PartType.Ball)
	return tool
end

local MAKERS: { [string]: (Context, string) -> Tool } = {
	takoyaki = takoyaki,
	hanabi = hanabi,
	roket = roket,
	lampion = lampion,
	topeng = topeng,
	maneki = maneki,
}

function B.make(id: string, name: string, context: Context): Tool?
	local maker = MAKERS[id]
	if not maker then
		return nil
	end
	local tool = maker(context, name)
	tool:SetAttribute("BarangLapak", id)
	return tool
end

return B
