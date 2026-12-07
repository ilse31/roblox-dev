local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("KendaliPerahuBebek")
local gui = Instance.new("ScreenGui")
gui.Name = "PetunjukPerahuBebek"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local hint = Instance.new("TextLabel")
hint.Name = "Kontrol"
hint.AnchorPoint = Vector2.new(0.5,1)
hint.Position = UDim2.new(0.5,0,1,-32)
hint.Size = UDim2.fromOffset(350,34)
hint.BackgroundColor3 = Color3.fromRGB(34,32,29)
hint.BackgroundTransparency = 0.14
hint.Font = Enum.Font.GothamMedium
hint.TextColor3 = Color3.fromRGB(255,242,209)
hint.TextSize = 14
hint.Parent = gui
local corners = Instance.new("UICorner")
corners.CornerRadius = UDim.new(0,8)
corners.Parent = hint

-- { nama aksi, perintah server, judul tombol, posisi tombol sentuh, ditahan?, hanya pengemudi?, tombol... }
local actions = {
	{ "AyuhBebek", "ayuh", "Maju", UDim2.new(1,-112,1,-125), true, false, Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.ButtonA },
	{ "RemBebek", "rem", "Rem", UDim2.new(1,-112,1,-50), true, false, Enum.KeyCode.S, Enum.KeyCode.Down, Enum.KeyCode.ButtonX },
	{ "TurunBebek", "turun", "Turun", UDim2.new(1,-112,1,-200), false, false, Enum.KeyCode.X, Enum.KeyCode.ButtonB },
	{ "KiriBebek", "kiri", "←", UDim2.new(1,-256,1,-125), true, true, Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft },
	{ "KananBebek", "kanan", "→", UDim2.new(1,-184,1,-125), true, true, Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight },
}
local held = {}
local seatConnection
local driverConnection

local function release(name)
	held[name] = nil
end

local function handle(name, action, state, repeating)
	if state ~= Enum.UserInputState.Begin then
		return
	end
	remote:FireServer(action)
	if repeating then
		local token = {}
		held[name] = token
		task.spawn(function()
			while held[name] == token do
				task.wait(0.11)
				if held[name] ~= token then
					break
				end
				remote:FireServer(action)
			end
		end)
	end
end

local function setControls(seat)
	table.clear(held)
	for _, row in actions do
		ContextActionService:UnbindAction(row[1])
	end
	if driverConnection then
		driverConnection:Disconnect()
		driverConnection = nil
	end
	gui.Enabled = seat ~= nil and not UserInputService.TouchEnabled
	if not seat then
		return
	end
	local canSteer = seat:GetAttribute("Pengemudi") == true
	hint.Text = if canSteer then "W maju · S rem · A/D belok · X turun" else "W maju · S rem · X turun"
	for _, row in actions do
		if canSteer or not row[6] then
			ContextActionService:BindActionAtPriority(row[1], function(_, state)
				if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
					release(row[1])
				else
					handle(row[1], row[2], state, row[5])
				end
				return Enum.ContextActionResult.Sink
			end, true, Enum.ContextActionPriority.High.Value + 1000, table.unpack(row, 7))
			ContextActionService:SetTitle(row[1], row[3])
			ContextActionService:SetPosition(row[1], row[4])
		end
	end
	driverConnection = seat:GetAttributeChangedSignal("Pengemudi"):Connect(function()
		setControls(seat)
	end)
end

local function observe(character)
	setControls(nil)
	if seatConnection then
		seatConnection:Disconnect()
	end
	local humanoid = character:WaitForChild("Humanoid")
	local function update()
		local seat = humanoid.SeatPart
		local model = seat and seat.Parent
		setControls(if model and model.Name == "Perahu Bebek" and model.Parent and model.Parent.Name == "Teras Sore" then seat else nil)
	end
	seatConnection = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(update)
	update()
end

player.CharacterAdded:Connect(observe)
player.CharacterRemoving:Connect(function()
	if seatConnection then
		seatConnection:Disconnect()
		seatConnection = nil
	end
	setControls(nil)
end)
if player.Character then
	observe(player.Character)
end
