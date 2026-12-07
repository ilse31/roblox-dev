--!strict
-- Panel mancing: saldo, keranjang, toko, dan tombol TARIK. Semua keputusan ada di server.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local Logika = require(ReplicatedStorage:WaitForChild("LogikaMancing") :: ModuleScript) :: any
local Pelukis = require(ReplicatedStorage:WaitForChild("PelukisIkan") :: ModuleScript) :: any
local remote = ReplicatedStorage:WaitForChild("Mancing") :: RemoteEvent

local REEL_ACTION = "TarikKail"

local frameColor = Color3.fromRGB(28, 64, 86)
local cream = Color3.fromRGB(238, 226, 205)
local ink = Color3.fromRGB(30, 50, 66)
local accent = Color3.fromRGB(44, 116, 150)
local gold = Color3.fromRGB(214, 150, 32)

local gui = Instance.new("ScreenGui")
gui.Name = "PanelMancing"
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
	button.TextWrapped = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = accent
	button.BorderSizePixel = 0
	round(button, 8)
	button.Parent = parent
	return button
end

local function makeLabel(parent: Instance, text: string, height: number, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -6, 0, height)
	label.LayoutOrder = order
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextWrapped = true
	label.TextColor3 = ink
	label.Text = text
	label.Parent = parent
	return label
end

-- Tombol pembuka di sisi kiri, di bawah tombol duduk. Sisi kanan sudah penuh di layar HP.
local open = makeButton(gui, "🎣")
open.Name = "Mancing"
open.TextSize = 24
-- Tombol duduk mulai 77 di atas tengah; tiap tombol berikutnya turun 54 (tinggi 46 + jarak 8)
open.Position = UDim2.new(0, 12, 0.5, -23)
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

local title = makeLabel(inner, "Mancing Sakura", 24, 0)
title.Position = UDim2.fromOffset(3, 6)
title.TextSize = 18

local close = makeButton(inner, "X")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -6, 0, 6)
close.Size = UDim2.fromOffset(26, 26)

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 40)
list.Size = UDim2.new(1, -16, 1, -48)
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
toast.Position = UDim2.new(0.5, 0, 0, 70)
toast.Size = UDim2.new(0.8, 0, 0, 44)
toast.BackgroundColor3 = frameColor
toast.BorderSizePixel = 0
toast.Font = Enum.Font.GothamBold
toast.TextSize = 15
toast.TextWrapped = true
toast.TextColor3 = Color3.new(1, 1, 1)
toast.Visible = false
toast.ZIndex = 5
round(toast, 10)
toast.Parent = gui

local toastLimit = Instance.new("UISizeConstraint")
toastLimit.MaxSize = Vector2.new(420, 44)
toastLimit.Parent = toast

local reelButton = makeButton(gui, "")
reelButton.Name = "Tarik"
reelButton.AnchorPoint = Vector2.new(0.5, 1)
reelButton.Position = UDim2.new(0.5, 0, 1, -120)
reelButton.Size = UDim2.fromOffset(200, 64)
reelButton.TextSize = 22
reelButton.Visible = false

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
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local order = 0
	local function line(text: string, height: number): TextLabel
		order += 1
		return makeLabel(list, text, height, order)
	end
	local function action(text: string, enabled: boolean, onClick: () -> ())
		order += 1
		local button = makeButton(list, text)
		button.LayoutOrder = order
		button.Size = UDim2.new(1, -6, 0, 38)
		if not enabled then
			button.BackgroundColor3 = Color3.fromRGB(140, 138, 130)
		end
		button.Activated:Connect(onClick)
	end

	line(`Saldo {Logika.rupiah(data.rupiah)}`, 24).TextSize = 18
	if not canSave then
		line("Progres sesi ini tidak disimpan", 16).TextSize = 11
	end

	local rod = Logika.rodOf(data)
	local left = data.sewa[rod]
	local suffix = if left then ` (sewa, sisa {math.ceil(left / 60)} menit)` else ""
	line(`Dipakai: {Logika.RODS[rod].name}{suffix}`, 32)
	line(`Umpan: {data.umpan} (dipakai otomatis)`, 18)

	line(`Keranjang {Logika.basketCount(data)}/{Logika.BASKET_MAX}`, 22)
	for _, fish in Logika.FISH do
		local count = data.ikan[fish.id]
		if count then
			local row = line(`{fish.name} x{count} @ {Logika.rupiah(fish.price)}`, 36)
			row.TextXAlignment = Enum.TextXAlignment.Left
			local padding = Instance.new("UIPadding")
			padding.PaddingLeft = UDim.new(0, 80)
			padding.Parent = row
			local picture = Pelukis.paint(row, fish.id)
			picture.Position = UDim2.fromOffset(-76, 0)
			picture.Size = UDim2.fromOffset(72, 36)
		end
	end
	local value = Logika.basketValue(data)
	action(`Jual semua (+{Logika.rupiah(value)})`, value > 0, function()
		remote:FireServer("Sell")
	end)

	line("Toko (belanja di kios dermaga)", 22)
	local function shop(item: string, text: string, price: number)
		action(`{text} - {Logika.rupiah(price)}`, data.rupiah >= price, function()
			remote:FireServer("Buy", item)
		end)
	end
	shop("umpan", `{Logika.BAIT_PACK} umpan`, Logika.BAIT_PRICE)
	for _, id in { "serat", "karbon" } do
		local info = Logika.RODS[id]
		if data.milik[id] then
			line(`{info.name}: sudah dimiliki`, 18)
		else
			if not data.sewa[id] then
				shop("sewa_" .. id, `Sewa {info.name} 15 mnt`, info.rent)
			end
			shop("beli_" .. id, `Beli {info.name}`, info.price)
		end
	end
end

local card: Frame? = nil
local function showCatch(id: string)
	if card then
		card:Destroy()
	end
	local picture = Pelukis.paint(gui, id)
	picture.AnchorPoint = Vector2.new(0.5, 0)
	picture.Position = UDim2.new(0.5, 0, 0, 122)
	picture.Size = UDim2.fromOffset(192, 96)
	round(picture, 10)
	card = picture
	task.delay(4, function()
		picture:Destroy()
	end)
end

local function stopReeling()
	reelButton.Visible = false
	ContextActionService:UnbindAction(REEL_ACTION)
end

local biting = false

local function press()
	if biting then
		remote:FireServer("Reel")
	else
		remote:FireServer("Cancel")
	end
	stopReeling()
end

reelButton.Activated:Connect(press)

remote.OnClientEvent:Connect(function(action: string, value: any, canSave: boolean?)
	if action == "State" then
		render(value, canSave == true)
	elseif action == "Catch" then
		showCatch(value)
	elseif action == "Notice" then
		showToast(value)
	elseif action == "Open" then
		panel.Visible = true
	elseif action == "Wait" then
		biting = false
		panel.Visible = false
		reelButton.Text = "Menunggu... (batal)"
		reelButton.TextSize = 16
		reelButton.BackgroundColor3 = frameColor
		reelButton.Visible = true
	elseif action == "Bite" then
		biting = true
		reelButton.Text = "TARIK! (F)"
		reelButton.TextSize = 26
		reelButton.BackgroundColor3 = gold
		reelButton.Visible = true
		ContextActionService:BindAction(REEL_ACTION, function(_, inputState: Enum.UserInputState)
			if inputState == Enum.UserInputState.Begin then
				press()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
	elseif action == "Done" then
		stopReeling()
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
