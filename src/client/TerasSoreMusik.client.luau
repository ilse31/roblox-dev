--!strict
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local titles = { "Kataware Doki", "Slow Mornings", "Evening Pages" }
local sounds: { [string]: Sound } = {}
local buttons: { [string]: TextButton } = {}

local group = Instance.new("SoundGroup")
group.Name = "MusikTerasSore"
group.Parent = SoundService
for _, title in ipairs(titles) do
	local sound = SoundService:WaitForChild("Backsound - " .. title) :: Sound
	sound.SoundGroup = group
	sounds[title] = sound
end

local base = Color3.fromRGB(35, 52, 48)
local card = Color3.fromRGB(63, 83, 75)
local gold = Color3.fromRGB(245, 183, 114)
local cream = Color3.fromRGB(252, 233, 199)

local gui = Instance.new("ScreenGui")
gui.Name = "MusikTerasSore"
gui.DisplayOrder = 2
gui.ResetOnSpawn = false

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function button(parent: Instance, name: string, label: string): TextButton
	local control = Instance.new("TextButton")
	control.Name = name
	control.Text = label
	control.Font = Enum.Font.GothamMedium
	control.TextSize = 15
	control.TextColor3 = cream
	control.BackgroundColor3 = card
	control.BorderSizePixel = 0
	control.Size = UDim2.new(1, 0, 0, 40)
	round(control, 8)
	control.Parent = parent
	return control
end

-- Tombol pembuka berada di topbar, sejajar dengan tombol bawaan Roblox di kiri
local topbar = Instance.new("ScreenGui")
topbar.Name = "TombolMusik"
topbar.DisplayOrder = 2
topbar.ResetOnSpawn = false
topbar.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets

local open = button(topbar, "Musik", "Musik")
open.AnchorPoint = Vector2.new(1, 0)
open.Position = UDim2.new(1, -12, 0, 12)
open.Size = UDim2.fromOffset(108, 44)
open.BackgroundColor3 = base

local panel = Instance.new("Frame")
panel.Name = "Pilihan"
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -12, 0, 8)
panel.Size = UDim2.new(0.88, 0, 0, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = base
panel.BorderSizePixel = 0
panel.Visible = false
round(panel, 12)
panel.Parent = gui

local maxSize = Instance.new("UISizeConstraint")
maxSize.MaxSize = Vector2.new(240, math.huge)
maxSize.Parent = panel

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = panel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = panel

local mute = button(panel, "Mute", "Bisukan musik")
local selected: string? = nil

local function choose(title: string)
	if selected == title then
		return
	end
	if selected then
		sounds[selected]:Stop()
		buttons[selected].BackgroundColor3 = card
		buttons[selected].TextColor3 = cream
	end
	selected = title
	buttons[title].BackgroundColor3 = gold
	buttons[title].TextColor3 = base
	sounds[title]:Play()
end

for index, title in ipairs(titles) do
	local option = button(panel, title, title)
	option.LayoutOrder = index
	option.Activated:Connect(function()
		choose(title)
	end)
	buttons[title] = option
end

mute.Activated:Connect(function()
	local muted = group.Volume > 0
	group.Volume = if muted then 0 else 1
	mute.Text = if muted then "Nyalakan musik" else "Bisukan musik"
	open.Text = if muted then "Musik off" else "Musik"
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

choose(titles[1])
gui.Parent = playerGui
topbar.Parent = playerGui
