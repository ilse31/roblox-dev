--!strict
-- UI interaksi antar pemain: tombol Duduk/Lepas, menu saat mendekati pemain lain, dan dialog permintaan.
-- Client hanya meminta; server yang memutuskan dan menjalankan gandengan/gendong.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("InteraksiPemain") :: RemoteEvent
local Logika = require(ReplicatedStorage:WaitForChild("LogikaInteraksi") :: ModuleScript) :: any

local green = Color3.fromRGB(47, 158, 10)
local frameGreen = Color3.fromRGB(38, 92, 40)
local cream = Color3.fromRGB(226, 214, 186)
local red = Color3.fromRGB(176, 52, 44)

local role: string? = nil -- "Gandeng", "Penggendong", "Digendong" selama ada sesi
local partnerName = ""
local menuTarget: Player? = nil

local gui = Instance.new("ScreenGui")
gui.Name = "InteraksiPemain"
gui.DisplayOrder = 4
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function makeButton(parent: Instance, text: string, color: Color3?): TextButton
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = color or green
	button.BorderSizePixel = 0
	round(button, 8)
	button.Parent = parent
	return button
end

local function makePanel(name: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = frameGreen
	frame.BorderSizePixel = 0
	frame.Visible = false
	round(frame, 12)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = frame
	frame.Parent = gui
	return frame
end

local function makeLabel(parent: Instance, text: string, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 22)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.TextColor3 = cream
	label.TextWrapped = true
	label.Text = text
	label.LayoutOrder = order
	label.Parent = parent
	return label
end

-- Kolom tombol di kiri tengah: duduk, mancing (PanelMancing), tas (PanelTas), lalu lepas di paling bawah
local column = Instance.new("Frame")
column.Name = "Tombol"
column.BackgroundTransparency = 1
column.Position = UDim2.new(0, 12, 0.5, -77)
column.Size = UDim2.fromOffset(46, 208)
column.Parent = gui

local sitButton = makeButton(column, "🪑", nil)
sitButton.Name = "Duduk"
sitButton.TextSize = 24
sitButton.Size = UDim2.fromOffset(46, 46)

local releaseButton = makeButton(column, "✋", red)
releaseButton.Name = "Lepas"
releaseButton.TextSize = 24
releaseButton.Size = UDim2.fromOffset(46, 46)
releaseButton.Position = UDim2.fromOffset(0, 162)
releaseButton.Visible = false

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundColor3 = frameGreen
status.BorderSizePixel = 0
status.AnchorPoint = Vector2.new(0.5, 1)
status.Position = UDim2.new(0.5, 0, 1, -24)
status.Size = UDim2.fromOffset(280, 30)
status.Font = Enum.Font.GothamBold
status.TextSize = 15
status.TextColor3 = cream
status.Visible = false
round(status, 8)
status.Parent = gui

-- Toast
local toast = Instance.new("TextLabel")
toast.Name = "Info"
toast.BackgroundColor3 = frameGreen
toast.BorderSizePixel = 0
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 16)
toast.Size = UDim2.fromOffset(320, 34)
toast.Font = Enum.Font.GothamBold
toast.TextSize = 15
toast.TextColor3 = cream
toast.TextWrapped = true
toast.Visible = false
round(toast, 8)
toast.Parent = gui
local toastId = 0
local function showToast(text: string)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(3.5, function()
		if toastId == id then
			toast.Visible = false
		end
	end)
end

-- Menu pilihan setelah menekan prompt pada pemain lain
local menu = makePanel("Menu")
menu.AnchorPoint = Vector2.new(0.5, 1)
menu.Position = UDim2.new(0.5, 0, 1, -110)
menu.Size = UDim2.fromOffset(240, 0)
menu.AutomaticSize = Enum.AutomaticSize.Y
local menuTitle = makeLabel(menu, "", 0)

local function closeMenu()
	menu.Visible = false
	menuTarget = nil
end

local function addMenuOption(text: string, order: number, kind: string?)
	local button = makeButton(menu, text, if kind then green else red)
	button.Size = UDim2.new(1, 0, 0, 36)
	button.LayoutOrder = order
	button.Activated:Connect(function()
		local target = menuTarget
		closeMenu()
		if kind and target and target.Parent then
			remote:FireServer("Request", target.UserId, kind)
		end
	end)
end
addMenuOption("🤝 Gandengan", 1, "Gandeng")
addMenuOption("🫂 Gendong dia", 2, "Gendong")
addMenuOption("🐒 Minta digendong", 3, "Digendong")
addMenuOption("Batal", 4, nil)

-- Dialog permintaan masuk
local incoming = makePanel("Permintaan")
incoming.AnchorPoint = Vector2.new(0.5, 0)
incoming.Position = UDim2.new(0.5, 0, 0, 64)
incoming.Size = UDim2.fromOffset(300, 0)
incoming.AutomaticSize = Enum.AutomaticSize.Y
local incomingText = makeLabel(incoming, "", 0)
incomingText.Size = UDim2.new(1, 0, 0, 40)
local answerRow = Instance.new("Frame")
answerRow.BackgroundTransparency = 1
answerRow.Size = UDim2.new(1, 0, 0, 36)
answerRow.LayoutOrder = 1
answerRow.Parent = incoming
local accept = makeButton(answerRow, "Terima", nil)
accept.Size = UDim2.new(0.5, -4, 1, 0)
local decline = makeButton(answerRow, "Tolak", red)
decline.AnchorPoint = Vector2.new(1, 0)
decline.Position = UDim2.fromScale(1, 0)
decline.Size = UDim2.new(0.5, -4, 1, 0)

local incomingId = 0
local function closeIncoming()
	incomingId += 1
	incoming.Visible = false
end
accept.Activated:Connect(function()
	closeIncoming()
	remote:FireServer("Respond", true)
end)
decline.Activated:Connect(function()
	closeIncoming()
	remote:FireServer("Respond", false)
end)

-- Prompt pada pemain lain (dibuat lokal agar tidak muncul di diri sendiri)
local prompts: { [Player]: ProximityPrompt } = {}

local function refreshPrompts()
	for _, prompt in prompts do
		prompt.Enabled = role == nil
	end
end

local function attachPrompt(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") or player.Parent == nil then
		return
	end
	local old = prompts[player]
	if old then
		old:Destroy()
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteraksiPrompt"
	prompt.ActionText = "Interaksi"
	prompt.ObjectText = player.DisplayName
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.UIOffset = Vector2.new(0, -30)
	prompt.Enabled = role == nil
	prompt.Triggered:Connect(function()
		if role ~= nil then
			return
		end
		menuTarget = player
		menuTitle.Text = player.DisplayName
		menu.Visible = true
	end)
	prompt.Parent = root
	prompts[player] = prompt
end

local function track(player: Player)
	if player == localPlayer then
		return
	end
	player.CharacterAdded:Connect(function(character: Model)
		attachPrompt(player, character)
	end)
	if player.Character then
		task.spawn(attachPrompt, player, player.Character)
	end
end
for _, player in Players:GetPlayers() do
	track(player)
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(player: Player)
	prompts[player] = nil
	if menuTarget == player then
		closeMenu()
	end
end)

-- Tombol duduk dan lepas
local function localHumanoid(): Humanoid?
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

sitButton.Activated:Connect(function()
	if role == "Digendong" then
		return
	end
	local humanoid = localHumanoid()
	if humanoid then
		humanoid.Sit = not humanoid.Sit
	end
end)

releaseButton.Activated:Connect(function()
	remote:FireServer("Stop")
end)

-- Lompat saat digendong = turun
UserInputService.JumpRequest:Connect(function()
	if role == "Digendong" then
		remote:FireServer("Stop")
	end
end)

local function applyState(newRole: string?, partner: string?)
	role = newRole
	partnerName = partner or ""
	releaseButton.Visible = newRole ~= nil
	if newRole == nil then
		status.Visible = false
	else
		closeMenu()
		status.Visible = true
		status.Text = if newRole == "Gandeng"
			then `🤝 Bergandengan dengan {partnerName}`
			elseif newRole == "Penggendong" then `🫂 Menggendong {partnerName}`
			else `🐒 Digendong {partnerName} (lompat untuk turun)`
	end
	refreshPrompts()
end

remote.OnClientEvent:Connect(function(action: unknown, argument1: unknown, argument2: unknown)
	if action == "State" then
		applyState(
			if typeof(argument1) == "string" then argument1 else nil,
			if typeof(argument2) == "string" then argument2 else nil
		)
	elseif action == "Notice" then
		if typeof(argument1) == "string" then
			showToast(argument1)
		end
	elseif action == "Incoming" then
		if typeof(argument1) == "string" and typeof(argument2) == "string" and Logika.kinds[argument2] then
			incomingText.Text = Logika.describe(argument2, argument1)
			incoming.Visible = true
			incomingId += 1
			local id = incomingId
			task.delay(Logika.REQUEST_TTL, function()
				if incomingId == id then
					incoming.Visible = false
				end
			end)
		end
	elseif action == "Dismiss" then
		closeIncoming()
	end
end)

gui.Parent = playerGui
