--!strict
-- Panel achievement doa: progres, koleksi yukata, dan tombol pakai/lepas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local Logika = require(ReplicatedStorage:WaitForChild("LogikaDoa") :: ModuleScript) :: any
local remote = ReplicatedStorage:WaitForChild("DoaKuil") :: RemoteEvent

local frameColor = Color3.fromRGB(92, 38, 52)
local cream = Color3.fromRGB(238, 226, 205)
local ink = Color3.fromRGB(70, 30, 40)
local accent = Color3.fromRGB(176, 62, 92)
local gold = Color3.fromRGB(230, 180, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "PanelDoa"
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
	button.TextSize = 14
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = accent
	button.BorderSizePixel = 0
	round(button, 8)
	button.Parent = parent
	return button
end

local function makeLabel(parent: Instance, y: number, height: number, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(10, y)
	label.Size = UDim2.new(1, -20, 0, height)
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.TextWrapped = true
	label.TextColor3 = ink
	label.Text = ""
	label.Parent = parent
	return label
end

-- Tombol pembuka di atas tombol emote
local open = makeButton(gui, "👘")
open.Name = "Doa"
open.TextSize = 24
open.AnchorPoint = Vector2.new(1, 0.5)
open.Position = UDim2.new(1, -12, 0.5, -56)
open.Size = UDim2.fromOffset(46, 46)

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0, 300, 0.8, 0)
panel.BackgroundColor3 = frameColor
panel.BorderSizePixel = 0
panel.Visible = false
round(panel, 12)
panel.Parent = gui

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(300, 380)
limit.Parent = panel

local inner = Instance.new("Frame")
inner.Name = "Isi"
inner.Position = UDim2.fromOffset(8, 8)
inner.Size = UDim2.new(1, -16, 1, -16)
inner.BackgroundColor3 = cream
inner.BorderSizePixel = 0
round(inner, 8)
inner.Parent = panel

local title = makeLabel(inner, 6, 24, 18)
title.Text = "Doa Kuil Sakura"

local close = makeButton(inner, "X")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -6, 0, 6)
close.Size = UDim2.fromOffset(26, 26)

local progress = makeLabel(inner, 34, 36, 13)

local track = Instance.new("Frame")
track.Name = "Jalur"
track.Position = UDim2.fromOffset(12, 74)
track.Size = UDim2.new(1, -24, 0, 10)
track.BackgroundColor3 = Color3.fromRGB(200, 184, 160)
track.BorderSizePixel = 0
round(track, 5)
track.Parent = inner

local fill = Instance.new("Frame")
fill.Name = "Isi"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = gold
fill.BorderSizePixel = 0
round(fill, 5)
fill.Parent = track

local saveWarning = makeLabel(inner, 88, 16, 11)

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 108)
list.Size = UDim2.new(1, -16, 1, -116)
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inner

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local toast = Instance.new("TextLabel")
toast.Name = "Pesan"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 120)
toast.Size = UDim2.new(0.8, 0, 0, 44)
toast.BackgroundColor3 = frameColor
toast.BorderSizePixel = 0
toast.Font = Enum.Font.GothamBold
toast.TextSize = 15
toast.TextWrapped = true
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Visible = false
round(toast, 10)
toast.Parent = gui

local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(420, 44)
toastLimit.Parent = toast

local toastId = 0
local function showToast(text: string)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.Visible = true
	task.delay(4, function()
		if toastId == id then
			toast.Visible = false
		end
	end)
end

local function render(data: any, canSave: boolean)
	local owned = #data.owned
	local total = #Logika.YUKATA
	local fraction: number
	if owned >= total then
		progress.Text = `Total doa: {data.prayers}. Koleksi yukata lengkap!`
		fraction = 1
	elseif data.prayers < Logika.MIN_PRAYERS then
		progress.Text = `Doa {data.prayers}/{Logika.MIN_PRAYERS} untuk membuka kesempatan dapat yukata`
		fraction = data.prayers / Logika.MIN_PRAYERS
	else
		local left = math.max(1, Logika.PITY - data.sinceDrop)
		progress.Text = `Total doa: {data.prayers}. Yukata berikutnya paling lambat {left} doa lagi`
		fraction = data.sinceDrop / Logika.PITY
	end
	fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	saveWarning.Text = if canSave then `Koleksi {owned}/{total}` else "Progres sesi ini tidak disimpan"

	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	for index, yukata in Logika.YUKATA do
		local has = table.find(data.owned, yukata.id) ~= nil
		local worn = data.worn == yukata.id

		local row = makeButton(list, "")
		row.Name = yukata.id
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -6, 0, 40)
		row.AutoButtonColor = has
		row.BackgroundColor3 = if not has then Color3.fromRGB(150, 138, 125) elseif worn then frameColor else accent
		row.Text = if not has then "??? Belum didapat" elseif worn then `{yukata.name} (lepas)` else yukata.name

		if has then
			local swatch = Instance.new("Frame")
			swatch.Position = UDim2.fromOffset(8, 8)
			swatch.Size = UDim2.fromOffset(24, 24)
			swatch.BackgroundColor3 = Color3.fromRGB(yukata.main[1], yukata.main[2], yukata.main[3])
			swatch.BorderColor3 = Color3.new(1, 1, 1)
			swatch.Parent = row

			row.Activated:Connect(function()
				remote:FireServer("Wear", if worn then false else yukata.id)
			end)
		end
	end
end

remote.OnClientEvent:Connect(function(action: string, value: any, canSave: boolean?)
	if action == "State" then
		render(value, canSave == true)
	elseif action == "Notice" then
		showToast(value)
	end
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		remote:FireServer("Sync")
	end
end)
close.Activated:Connect(function()
	panel.Visible = false
end)

gui.Parent = playerGui
remote:FireServer("Sync")
