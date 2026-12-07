--!strict
-- Aktivitas perapian: ambil marshmallow, panggang di dekat bara, klik/ketuk untuk memakannya.
-- Semua keadaan dipegang server; tidak ada RemoteEvent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaMarshmallow") :: ModuleScript) :: any

local perapian = workspace:WaitForChild("Teras Sore"):WaitForChild("Perapian")
local bara = perapian:WaitForChild("Bara") :: BasePart

local TOOL_NAME = "Marshmallow"
local TICK = 0.2

type Stick = {
	player: Player,
	tool: Tool,
	puff: BasePart,
	label: TextLabel,
	heat: number,
}

local sticks: { [Tool]: Stick } = {}

local function textGui(adornee: BasePart, height: number): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 34)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = 40
	gui.Adornee = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui

	gui.Parent = adornee
	return gui, label
end

local function say(character: Model, text: string)
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local gui, label = textGui(head, 2.5)
		label.Text = text
		task.delay(3, function()
			gui:Destroy()
		end)
	end
end

local function hasStick(player: Player): boolean
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	return (backpack ~= nil and backpack:FindFirstChild(TOOL_NAME) ~= nil)
		or (character ~= nil and character:FindFirstChild(TOOL_NAME) ~= nil)
end

local function refresh(stick: Stick)
	local stage = Logika.stage(stick.heat)
	local r, g, b = Logika.color(stick.heat)
	stick.puff.Color = Color3.fromRGB(r, g, b)
	stick.label.Text = stage .. " (klik untuk makan)"
	if stage == "Gosong" and not stick.puff:FindFirstChildOfClass("Smoke") then
		local smoke = Instance.new("Smoke")
		smoke.Size = 0.2
		smoke.Opacity = 0.35
		smoke.RiseVelocity = 3
		smoke.Color = Color3.fromRGB(60, 60, 60)
		smoke.Parent = stick.puff
		stick.puff.Material = Enum.Material.Slate
		stick.label.TextColor3 = Color3.fromRGB(255, 120, 90)
	end
end

local function weldTo(handle: BasePart, part: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = handle
end

local function eat(stick: Stick)
	local character = stick.player.Character
	if not character or stick.tool.Parent ~= character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	say(character, Logika.eatText(Logika.stage(stick.heat)))
	sticks[stick.tool] = nil
	stick.tool:Destroy()
end

local function giveStick(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not backpack or not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or (root.Position - bara.Position).Magnitude > Logika.HEAT_DISTANCE + 4 then
		return
	end
	if hasStick(player) then
		say(character, "Habiskan dulu marshmallow-mu!")
		return
	end

	local tool = Instance.new("Tool")
	tool.Name = TOOL_NAME
	tool.CanBeDropped = false
	tool.ToolTip = "Panggang di dekat api, klik untuk makan"
	tool.Grip = CFrame.new(0, 0, 1.6)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 4)
	handle.Color = Color3.fromRGB(120, 84, 50)
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	local puff = Instance.new("Part")
	puff.Name = "Marshmallow"
	puff.Shape = Enum.PartType.Cylinder
	puff.Size = Vector3.new(0.9, 0.75, 0.75)
	puff.CFrame = handle.CFrame * CFrame.new(0, 0, -2.2) * CFrame.Angles(0, math.pi / 2, 0)
	puff.Material = Enum.Material.SmoothPlastic
	puff.CanCollide = false
	puff.CanTouch = false
	puff.Massless = true
	puff.Parent = tool
	weldTo(handle, puff)

	local _, label = textGui(puff, 1.2)
	local stick: Stick = { player = player, tool = tool, puff = puff, label = label, heat = 0 }
	sticks[tool] = stick
	refresh(stick)

	tool.Activated:Connect(function()
		eat(stick)
	end)
	tool.Destroying:Connect(function()
		sticks[tool] = nil
	end)

	tool.Parent = backpack
	humanoid:EquipTool(tool)
end

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "AmbilMarshmallow"
prompt.ObjectText = "Perapian"
prompt.ActionText = "Ambil marshmallow"
prompt.HoldDuration = 0.3
prompt.MaxActivationDistance = Logika.HEAT_DISTANCE
prompt.RequiresLineOfSight = false
prompt.Parent = bara
prompt.Triggered:Connect(giveStick)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt: number)
	elapsed += dt
	if elapsed < TICK then
		return
	end
	local step = elapsed
	elapsed = 0
	for tool, stick in sticks do
		-- hanya terpanggang saat dipegang
		if tool.Parent ~= stick.player.Character then
			continue
		end
		local offset = stick.puff.Position - bara.Position
		local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
		local heat = Logika.heat(stick.heat, step, distance)
		if heat ~= stick.heat then
			stick.heat = heat
			refresh(stick)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	for tool, stick in sticks do
		if stick.player == player then
			sticks[tool] = nil
		end
	end
end)
