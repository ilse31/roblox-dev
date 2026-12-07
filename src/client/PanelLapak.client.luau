--!strict
-- Panel belanja lapak takoyaki dan oleh-oleh. Server yang memutuskan pembelian.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local Logika = require(ReplicatedStorage:WaitForChild("LogikaLapak") :: ModuleScript) :: any
local Mancing = require(ReplicatedStorage:WaitForChild("LogikaMancing") :: ModuleScript) :: any
local remote = ReplicatedStorage:WaitForChild("Lapak") :: RemoteEvent

local frameColor = Color3.fromRGB(104, 52, 34)
local cream = Color3.fromRGB(238, 226, 205)
local ink = Color3.fromRGB(70, 40, 28)
local accent = Color3.fromRGB(176, 92, 40)

local gui = Instance.new("ScreenGui")
gui.Name = "PanelLapak"
gui.DisplayOrder = 3
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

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

local function makeLabel(y: number, height: number, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(8, y)
	label.Size = UDim2.new(1, -48, 0, height)
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.TextColor3 = ink
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = inner
	return label
end

local title = makeLabel(8, 24, 17)
local balance = makeLabel(34, 20, 14)

local close = Instance.new("TextButton")
close.Name = "Tutup"
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.TextColor3 = Color3.new(1, 1, 1)
close.BackgroundColor3 = accent
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -6, 0, 6)
close.Size = UDim2.fromOffset(26, 26)
round(close, 8)
close.Parent = inner

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(8, 60)
list.Size = UDim2.new(1, -16, 1, -68)
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inner

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local openShop: string? = nil

local function render(rupiah: number, owned: { [string]: number })
	local shop = openShop
	if not shop then
		return
	end
	title.Text = Logika.SHOPS[shop].title
	balance.Text = `Saldo {Mancing.rupiah(rupiah)}`
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for index, item in Logika.stock(shop) do
		local count = owned[item.id] or 0
		local have = item.permanent and count > 0
		local status = if have
			then "sudah dimiliki"
			else `{Mancing.rupiah(item.price)}{if count > 0 then `  (punya {count})` else ""}`

		local row = Instance.new("TextButton")
		row.Name = item.id
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -6, 0, 52)
		row.Font = Enum.Font.GothamBold
		row.TextSize = 13
		row.TextWrapped = true
		row.TextColor3 = Color3.new(1, 1, 1)
		row.Text = `{item.name} - {item.hint}\n{status}`
		row.BorderSizePixel = 0
		row.BackgroundColor3 = if have or rupiah < item.price then Color3.fromRGB(140, 134, 126) else accent
		round(row, 8)
		row.Parent = list
		row.Activated:Connect(function()
			if not have then
				remote:FireServer("Buy", item.id)
			end
		end)
	end
end

remote.OnClientEvent:Connect(function(action: string, rupiah: number, owned: { [string]: number }, shop: string?)
	if action ~= "State" then
		return
	end
	if shop then
		openShop = shop
		panel.Visible = true
	end
	render(rupiah, owned)
end)

close.Activated:Connect(function()
	panel.Visible = false
end)

gui.Parent = playerGui
