--!strict
-- Menyembunyikan tombol duduk, mancing, dan tas selama bermain biliar, basket, atau perahu bebek.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- ScreenGui yang aktif hanya selama permainannya berlangsung
local GAME_GUIS = { "Teras Biliar", "Pilih Mode Biliar", "Basket Teras Sore" }
local BUTTONS = {
	{ "InteraksiPemain", "Tombol", "Duduk" },
	{ "PanelMancing", "Mancing" },
	{ "PanelTas", "Tas" },
}

local function onDuckBoat(): boolean
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local boat = seat and seat.Parent
	local map = boat and boat.Parent
	return boat ~= nil and boat.Name == "Perahu Bebek" and map ~= nil and map.Name == "Teras Sore"
end

local function inGame(): boolean
	for _, name in GAME_GUIS do
		local screen = playerGui:FindFirstChild(name)
		if screen and screen:IsA("ScreenGui") and screen.Enabled then
			return true
		end
	end
	return onDuckBoat()
end

local function find(path: { string }): GuiObject?
	local current: Instance? = playerGui
	for _, name in path do
		current = current and current:FindFirstChild(name)
	end
	return if current and current:IsA("GuiObject") then current else nil
end

RunService.Heartbeat:Connect(function()
	local visible = not inGame()
	for _, path in BUTTONS do
		local button = find(path)
		if button then
			button.Visible = visible
		end
	end
end)
