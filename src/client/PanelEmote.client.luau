--!strict
-- Panel dance dan pose: tab Dances / Pose / Fav, pencarian, favorit, dan slider kecepatan.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local data = require(script.Parent:WaitForChild("DataEmote") :: ModuleScript) :: any

local green = Color3.fromRGB(47, 158, 10)
local darkGreen = Color3.fromRGB(10, 110, 30)
local frameGreen = Color3.fromRGB(38, 92, 40)
local cream = Color3.fromRGB(226, 214, 186)
local gold = Color3.fromRGB(255, 200, 40)
local starOff = Color3.fromRGB(30, 60, 30)

local MIN_SPEED = 0.5
local MAX_SPEED = 2

type Item = {
	key: string,
	kind: string,
	name: string,
	emote: string?,
	animationId: string?,
}

local items: { Item } = {}
for _, entry in data.dances do
	table.insert(items, {
		key = "Dances:" .. entry.name,
		kind = "Dances",
		name = entry.name,
		emote = entry.emote,
		animationId = entry.animationId,
	})
end
for _, entry in data.poses do
	table.insert(items, {
		key = "Pose:" .. entry.name,
		kind = "Pose",
		name = entry.name,
		emote = entry.emote,
		animationId = entry.animationId,
	})
end

local tab = "Dances"
local favorites: { [string]: boolean } = {}
local speed = 1
local currentKey: string? = nil
local currentTracks: { AnimationTrack } = {}

local gui = Instance.new("ScreenGui")
gui.Name = "PanelEmote"
gui.DisplayOrder = 3
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function makeButton(parent: Instance, text: string): TextButton
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = green
	button.BorderSizePixel = 0
	round(button, 8)
	button.Parent = parent
	return button
end

-- Tombol pembuka di sisi kanan
local open = makeButton(gui, "💃")
open.Name = "Emote"
open.TextSize = 24
open.AnchorPoint = Vector2.new(1, 0.5)
open.Position = UDim2.new(1, -12, 0.5, 0)
open.Size = UDim2.fromOffset(46, 46)

-- Panel
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -68, 0.5, 0)
panel.Size = UDim2.new(0, 320, 0.8, 0)
panel.BackgroundColor3 = frameGreen
panel.BorderSizePixel = 0
panel.Visible = false
round(panel, 12)
panel.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MinSize = Vector2.new(0, 320)
limit.MaxSize = Vector2.new(320, 520)
limit.Parent = panel

local inner = Instance.new("Frame")
inner.Name = "Isi"
inner.Position = UDim2.fromOffset(8, 8)
inner.Size = UDim2.new(1, -16, 1, -16)
inner.BackgroundColor3 = cream
inner.BorderSizePixel = 0
round(inner, 8)
inner.Parent = panel

local tabButtons: { [string]: TextButton } = {}
local tabNames = { "Dances", "Pose", "Fav" }
for index, name in tabNames do
	local button = makeButton(inner, string.upper(name))
	button.Name = "Tab" .. name
	button.TextSize = 14
	button.Size = UDim2.new(1 / 3, -8, 0, 32)
	button.Position = UDim2.new((index - 1) / 3, 6, 0, 8)
	tabButtons[name] = button
end

local search = Instance.new("TextBox")
search.Name = "Cari"
search.PlaceholderText = "Search"
search.Text = ""
search.ClearTextOnFocus = false
search.Font = Enum.Font.GothamBold
search.TextSize = 14
search.TextXAlignment = Enum.TextXAlignment.Left
search.TextColor3 = Color3.new(1, 1, 1)
search.PlaceholderColor3 = Color3.fromRGB(220, 240, 220)
search.BackgroundColor3 = green
search.BorderSizePixel = 0
search.Position = UDim2.fromOffset(8, 48)
search.Size = UDim2.new(1, -16, 0, 32)
round(search, 8)
search.Parent = inner

local searchPadding = Instance.new("UIPadding")
searchPadding.PaddingLeft = UDim.new(0, 10)
searchPadding.Parent = search

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 88)
list.Size = UDim2.new(1, -16, 1, -146)
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inner

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- Slider kecepatan
local sliderHit = Instance.new("TextButton")
sliderHit.Name = "Slider"
sliderHit.Text = ""
sliderHit.BackgroundTransparency = 1
sliderHit.AnchorPoint = Vector2.new(0, 1)
sliderHit.Position = UDim2.new(0, 8, 1, -8)
sliderHit.Size = UDim2.new(1, -76, 0, 34)
sliderHit.Parent = inner

local sliderTrack = Instance.new("Frame")
sliderTrack.Name = "Jalur"
sliderTrack.AnchorPoint = Vector2.new(0, 0.5)
sliderTrack.Position = UDim2.fromScale(0, 0.5)
sliderTrack.Size = UDim2.new(1, 0, 0, 8)
sliderTrack.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
sliderTrack.BorderSizePixel = 0
round(sliderTrack, 4)
sliderTrack.Parent = sliderHit

local knob = Instance.new("Frame")
knob.Name = "Kenop"
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Size = UDim2.fromOffset(22, 22)
knob.BackgroundColor3 = Color3.new(1, 1, 1)
knob.BorderSizePixel = 0
round(knob, 11)
knob.Parent = sliderTrack

local speedLabel = Instance.new("TextLabel")
speedLabel.Name = "Kecepatan"
speedLabel.BackgroundTransparency = 1
speedLabel.AnchorPoint = Vector2.new(1, 1)
speedLabel.Position = UDim2.new(1, -8, 1, -8)
speedLabel.Size = UDim2.fromOffset(60, 34)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 20
speedLabel.TextColor3 = green
speedLabel.TextXAlignment = Enum.TextXAlignment.Right
speedLabel.Parent = inner

local function stopCurrent()
	for _, track in currentTracks do
		track:Stop(0.2)
	end
	currentTracks = {}
	currentKey = nil
end

local function setSpeed(value: number)
	speed = math.clamp(math.round(value * 10) / 10, MIN_SPEED, MAX_SPEED)
	speedLabel.Text = string.format("%.1fx", speed)
	knob.Position = UDim2.fromScale((speed - MIN_SPEED) / (MAX_SPEED - MIN_SPEED), 0.5)
	for _, track in currentTracks do
		track:AdjustSpeed(speed)
	end
end

local render: () -> ()

local function play(item: Item)
	if currentKey == item.key then
		stopCurrent()
		render()
		return
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not humanoid or not animator or humanoid.Health <= 0 then
		return
	end
	stopCurrent()

	if item.animationId then
		local animation = Instance.new("Animation")
		animation.AnimationId = item.animationId
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = true
		track:Play(0.2, 1, speed)
		currentTracks = { track }
	elseif item.emote then
		local before: { [AnimationTrack]: boolean } = {}
		for _, track in animator:GetPlayingAnimationTracks() do
			before[track] = true
		end
		if not humanoid:PlayEmote(item.emote) then
			return
		end
		local started: { AnimationTrack } = {}
		for _, track in animator:GetPlayingAnimationTracks() do
			if not before[track] then
				track:AdjustSpeed(speed)
				table.insert(started, track)
			end
		end
		currentTracks = started
	else
		return
	end
	currentKey = item.key
	render()
end

local function visibleItems(): { Item }
	local query = string.lower(search.Text)
	local result: { Item } = {}
	for _, item in items do
		local inTab = if tab == "Fav" then favorites[item.key] == true else item.kind == tab
		if inTab and (query == "" or string.find(string.lower(item.name), query, 1, true) ~= nil) then
			table.insert(result, item)
		end
	end
	return result
end

function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	for name, button in tabButtons do
		button.BackgroundColor3 = if name == tab then darkGreen else green
		button.TextTransparency = if name == tab then 0 else 0.35
	end

	local shown = visibleItems()
	if #shown == 0 then
		local empty = Instance.new("TextLabel")
		empty.Name = "Kosong"
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 60)
		empty.Font = Enum.Font.GothamMedium
		empty.TextSize = 14
		empty.TextWrapped = true
		empty.TextColor3 = darkGreen
		empty.Text = if tab == "Fav"
			then "Belum ada favorit. Tekan bintang pada dance atau pose."
			else "Tidak ada hasil."
		empty.Parent = list
		return
	end

	for index, item in shown do
		local row = Instance.new("Frame")
		row.Name = item.key
		row.LayoutOrder = index
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -6, 0, 40)
		row.Parent = list

		local main = makeButton(row, item.name)
		main.Size = UDim2.new(1, -46, 1, 0)
		main.BackgroundColor3 = if currentKey == item.key then darkGreen else green
		main.Activated:Connect(function()
			play(item)
		end)

		local star = makeButton(row, "★")
		star.AnchorPoint = Vector2.new(1, 0)
		star.Position = UDim2.fromScale(1, 0)
		star.Size = UDim2.fromOffset(40, 40)
		star.TextSize = 26
		star.TextColor3 = if favorites[item.key] then gold else starOff
		star.Activated:Connect(function()
			if favorites[item.key] then
				favorites[item.key] = nil
			else
				favorites[item.key] = true
			end
			render()
		end)
	end
end

for name, button in tabButtons do
	button.Activated:Connect(function()
		tab = name
		render()
	end)
end
search:GetPropertyChangedSignal("Text"):Connect(render)

-- Slider: seret di jalur
local dragging = false
local function setFromX(x: number)
	local track = sliderTrack
	local fraction = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
	setSpeed(MIN_SPEED + fraction * (MAX_SPEED - MIN_SPEED))
end

sliderHit.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		setFromX(input.Position.X)
	end
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if
		dragging
		and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch)
	then
		setFromX(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

-- Berhenti otomatis saat karakter bergerak atau mati
RunService.Heartbeat:Connect(function()
	if not currentKey then
		return
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.MoveDirection.Magnitude > 0 then
		stopCurrent()
		if panel.Visible then
			render()
		end
	end
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

setSpeed(1)
render()
gui.Parent = playerGui
