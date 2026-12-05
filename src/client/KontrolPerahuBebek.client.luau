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

local actions = {
	{ "AyuhBebek", "ayuh", "Ayuh", UDim2.new(1,-112,1,-125), Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
	{ "TurunBebek", "turun", "Turun", UDim2.new(1,-112,1,-200), Enum.KeyCode.X, Enum.KeyCode.ButtonB },
	{ "KiriBebek", "kiri", "←", UDim2.new(1,-256,1,-125), Enum.KeyCode.A, Enum.KeyCode.Left, Enum.KeyCode.DPadLeft },
	{ "KananBebek", "kanan", "→", UDim2.new(1,-184,1,-125), Enum.KeyCode.D, Enum.KeyCode.Right, Enum.KeyCode.DPadRight },
}
local steeringAction
local seatConnection
local driverConnection

local function handle(action, state, repeats)
	if state == Enum.UserInputState.Begin then
		remote:FireServer(action)
		if repeats then
			local token = {}
			steeringAction = token
			task.spawn(function()
				repeat
					task.wait(0.11)
					if steeringAction ~= token then
						break
					end
					remote:FireServer(action)
				until false
			end)
			return token
		end
	end
	return nil
end

local function setControls(seat)
	steeringAction = nil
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
	hint.Text = if canSteer then "Spasi berulang · A/D atau ←/→ · X turun" else "Spasi berulang untuk mengayuh · X turun"
	for index, row in actions do
		if index <= 2 or canSteer then
			local token
			ContextActionService:BindActionAtPriority(row[1], function(_, state)
				if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
					if token and steeringAction == token then
						steeringAction = nil
					end
				else
					token = handle(row[2], state, index >= 3) or token
				end
				return Enum.ContextActionResult.Sink
			end, true, Enum.ContextActionPriority.High.Value + 1000, table.unpack(row,5))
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
