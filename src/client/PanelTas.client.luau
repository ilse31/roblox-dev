--!strict
-- Panel tas: uang, ikan, barang, pancing, dan yukata. Semua keputusan ada di server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function shared(name: string): any
	return require(ReplicatedStorage:WaitForChild(name) :: ModuleScript) :: any
end

local Tas = shared("LogikaTas")
local Mancing = shared("LogikaMancing")
local Lapak = shared("LogikaLapak")
local Doa = shared("LogikaDoa")
local Pelukis = shared("PelukisIkan")
local remote = ReplicatedStorage:WaitForChild("Tas") :: RemoteEvent
local shrine = ReplicatedStorage:WaitForChild("DoaKuil") :: RemoteEvent

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local frameColor = Color3.fromRGB(94, 62, 44)
local cream = Color3.fromRGB(238, 226, 205)
local ink = Color3.fromRGB(56, 40, 30)
local accent = Color3.fromRGB(150, 96, 56)

local data: any = nil
local canSave = true
local receivedAt = 0
local rentals: { [string]: TextLabel } = {} -- baris joran sewaan, untuk hitung mundur

local gui = Instance.new("ScreenGui")
gui.Name = "PanelTas"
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

local function makeLabel(parent: Instance, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = ink
	label.Text = text
	label.Parent = parent
	return label
end

-- Tombol pembuka, di kiri di bawah tombol mancing
local open = makeButton(gui, "🎒")
open.Name = "Tas"
open.TextSize = 24
open.Position = UDim2.new(0, 12, 0.5, 31)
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
limit.MaxSize = Vector2.new(300, 420)
limit.Parent = panel

local inner = Instance.new("Frame")
inner.Name = "Isi"
inner.Position = UDim2.fromOffset(8, 8)
inner.Size = UDim2.new(1, -16, 1, -16)
inner.BackgroundColor3 = cream
inner.BorderSizePixel = 0
round(inner, 8)
inner.Parent = panel

local title = makeLabel(inner, "🎒 Tas")
title.Position = UDim2.fromOffset(10, 6)
title.Size = UDim2.new(1, -50, 0, 26)
title.TextSize = 18

local close = makeButton(inner, "X")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -6, 0, 6)
close.Size = UDim2.fromOffset(26, 26)

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.Position = UDim2.fromOffset(8, 40)
list.Size = UDim2.new(1, -16, 1, -48)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inner

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local order = 0

local function addRow(height: number): Frame
	order += 1
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -8, 0, height)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.Parent = list
	return row
end

-- left: ruang untuk gambar di kiri; right: ruang untuk tombol di kanan
local function addText(row: Frame, text: string, left: number, right: number): TextLabel
	local label = makeLabel(row, text)
	label.Position = UDim2.fromOffset(left + 4, 0)
	label.Size = UDim2.new(1, -(left + right + 8), 1, 0)
	return label
end

local function line(text: string): TextLabel
	return addText(addRow(24), text, 0, 0)
end

local function heading(text: string)
	local row = addRow(24)
	row.BackgroundTransparency = 0
	row.BackgroundColor3 = frameColor
	round(row, 6)
	addText(row, text, 4, 0).TextColor3 = Color3.new(1, 1, 1)
end

local function action(row: Frame, text: string, run: () -> ())
	local button = makeButton(row, text)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.fromScale(1, 0.5)
	button.Size = UDim2.fromOffset(72, 28)
	button.Activated:Connect(run)
end

local function findTool(id: string): (Tool?, boolean)
	local character = localPlayer.Character
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	for _, holder in { character :: Instance?, backpack :: Instance? } do
		if holder then
			for _, child in holder:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("BarangLapak") == id then
					return child, holder == character
				end
			end
		end
	end
	return nil, false
end

local function toggleHold(id: string)
	local tool, held = findTool(id)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not tool or not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid:UnequipTools()
	if not held then
		humanoid:EquipTool(tool)
	end
end

local function renderFish()
	heading(`Ikan ({Mancing.basketCount(data)}/{Mancing.BASKET_MAX})`)
	local rows = Tas.fishRows(Mancing, data.ikan)
	if #rows == 0 then
		line("Belum ada ikan. Mancing di dermaga.")
	end
	for _, fish in rows do
		local row = addRow(34)
		local picture = Pelukis.paint(row, fish.id)
		picture.Position = UDim2.fromOffset(0, 2)
		picture.Size = UDim2.fromOffset(66, 30)
		addText(row, `{fish.name} ×{fish.count}  {Mancing.rupiah(fish.value)}`, 70, 0)
	end
end

local function renderItems()
	heading("Barang")
	local any = false
	for _, item in Lapak.ITEMS do
		local count: number = data.barang[item.id] or 0
		if count > 0 then
			any = true
			local row = addRow(34)
			addText(row, if item.permanent then item.name else `{item.name} ×{count}`, 0, 76)
			local tool, held = findTool(item.id)
			if tool then
				action(row, if held then "Simpan" else "Pegang", function()
					toggleHold(item.id)
				end)
			end
		end
	end
	if not any then
		line("Belum ada barang. Belanja di lapak Plaza.")
	end
end

local function renderRods()
	heading("Pancing")
	for _, rod in Tas.rodRows(Mancing, data) do
		local label = line(`{rod.name} ({rod.status})`)
		if data.sewa[rod.id] then
			rentals[rod.id] = label
		end
	end
	line(`Umpan ×{data.umpan}`)
end

local function renderYukata()
	local owned: { string } = data.doa.owned
	heading(`Yukata ({#owned}/{#Doa.YUKATA})`)
	for _, yukata in Doa.YUKATA do
		local row = addRow(34)
		if not table.find(owned, yukata.id) then
			addText(row, "??? Belum didapat", 0, 0)
			continue
		end
		local swatch = Instance.new("Frame")
		swatch.Position = UDim2.fromOffset(2, 6)
		swatch.Size = UDim2.fromOffset(22, 22)
		swatch.BackgroundColor3 = Color3.fromRGB(yukata.main[1], yukata.main[2], yukata.main[3])
		swatch.BorderColor3 = Color3.new(1, 1, 1)
		swatch.Parent = row
		addText(row, yukata.name, 28, 76)
		local worn = data.doa.worn == yukata.id
		action(row, if worn then "Lepas" else "Pakai", function()
			shrine:FireServer("Wear", if worn then false else yukata.id)
		end)
	end
end

local function render()
	if not data or not panel.Visible then
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	order = 0
	table.clear(rentals)

	if not canSave then
		line("Progres sesi ini tidak bisa disimpan.").TextColor3 = Color3.fromRGB(170, 40, 40)
	end
	line(`Uang  {Mancing.rupiah(data.rupiah)}`).TextSize = 18
	renderFish()
	renderItems()
	renderRods()
	renderYukata()
end

-- Tombol Pegang/Simpan ikut berubah saat Tool berpindah tempat
local queued = false
local function queueRender()
	if queued then
		return
	end
	queued = true
	task.defer(function()
		queued = false
		render()
	end)
end

local function watch(holder: Instance)
	local function onChild(child: Instance)
		if child:IsA("Tool") then
			queueRender()
		end
	end
	holder.ChildAdded:Connect(onChild)
	holder.ChildRemoved:Connect(onChild)
end

localPlayer.ChildAdded:Connect(function(child: Instance)
	if child:IsA("Backpack") then
		watch(child)
		queueRender()
	end
end)
localPlayer.CharacterAdded:Connect(watch)
local backpack = localPlayer:FindFirstChildOfClass("Backpack")
if backpack then
	watch(backpack)
end
if localPlayer.Character then
	watch(localPlayer.Character)
end

remote.OnClientEvent:Connect(function(name: string, value: any, saved: boolean)
	if name == "State" then
		data = value
		canSave = saved
		receivedAt = os.clock()
		render()
	end
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		render()
		remote:FireServer("Sync")
	end
end)
close.Activated:Connect(function()
	panel.Visible = false
end)

gui.Parent = playerGui

-- Hitung mundur sisa sewa tanpa menyusun ulang daftar (posisi gulir tetap)
while true do
	task.wait(1)
	if data and panel.Visible then
		local passed = os.clock() - receivedAt
		local now = table.clone(data)
		now.sewa = {}
		for id, left in data.sewa do
			now.sewa[id] = math.max(left - passed, 0)
		end
		for _, rod in Tas.rodRows(Mancing, now) do
			local label = rentals[rod.id]
			if label then
				label.Text = `{rod.name} ({rod.status})`
			end
		end
	end
end
