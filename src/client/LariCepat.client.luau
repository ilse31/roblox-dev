--!strict
-- Lari cepat: tahan Shift (PC) atau ketuk tombol LARI (HP) untuk berlari lebih cepat.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local WALK_SPEED = 16
local SPRINT_SPEED = 30

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local sprinting = false

local function apply()
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if sprinting then SPRINT_SPEED else WALK_SPEED
	end
end

local function setSprinting(value: boolean)
	sprinting = value
	apply()
end

localPlayer.CharacterAdded:Connect(function()
	apply()
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		setSprinting(true)
	end
end)

UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		setSprinting(false)
	end
end)

-- Tombol toggle untuk layar sentuh.
if UserInputService.TouchEnabled then
	local gui = Instance.new("ScreenGui")
	gui.Name = "LariCepat"
	gui.DisplayOrder = 3
	gui.ResetOnSpawn = false

	local button = Instance.new("TextButton")
	button.Name = "TombolLari"
	button.AnchorPoint = Vector2.new(1, 1)
	-- Di kiri tombol lompat; kolom kanan dipakai tombol emote dan yukata
	button.Position = UDim2.new(1, -120, 1, -20)
	button.Size = UDim2.fromOffset(64, 64)
	button.Text = "LARI"
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = Color3.fromRGB(38, 92, 40)
	button.BackgroundTransparency = 0.2
	button.AutoButtonColor = true
	button.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button

	button.Activated:Connect(function()
		setSprinting(not sprinting)
		button.BackgroundColor3 = if sprinting then Color3.fromRGB(47, 158, 10) else Color3.fromRGB(38, 92, 40)
	end)

	gui.Parent = playerGui
end
