--!strict
-- Tombol profil di pojok kanan atas: menampilkan daftar pemain yang ada di map.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local green = Color3.fromRGB(16, 168, 46)
local darkGreen = Color3.fromRGB(10, 110, 30)
local cream = Color3.fromRGB(242, 232, 206)
local highlight = Color3.fromRGB(176, 168, 150)
local frameGreen = Color3.fromRGB(38, 92, 40)

local gui = Instance.new("ScreenGui")
gui.Name = "DaftarPemain"
gui.DisplayOrder = 3
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function round(target: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

local function label(parent: Instance, name: string, text: string, size: UDim2, position: UDim2): TextLabel
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Text = text
	item.Font = Enum.Font.GothamBold
	item.TextSize = 18
	item.TextColor3 = green
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Size = size
	item.Position = position
	item.Parent = parent
	return item
end

-- Tombol profil (di kiri tombol Musik), di topbar sejajar dengan tombol bawaan Roblox
local topbar = Instance.new("ScreenGui")
topbar.Name = "TombolProfil"
topbar.DisplayOrder = 3
topbar.ResetOnSpawn = false
topbar.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets

local open = Instance.new("TextButton")
open.Name = "Profil"
open.Text = ""
open.AutoButtonColor = true
open.BackgroundColor3 = green
open.BorderSizePixel = 0
open.AnchorPoint = Vector2.new(1, 0)
open.Position = UDim2.new(1, -128, 0, 12)
open.Size = UDim2.fromOffset(44, 44)
round(open, 8)
open.Parent = topbar

local openStroke = Instance.new("UIStroke")
openStroke.Color = darkGreen
openStroke.Thickness = 2
openStroke.Parent = open

local icon = Instance.new("TextLabel")
icon.Name = "Ikon"
icon.BackgroundTransparency = 1
icon.Size = UDim2.fromScale(1, 1)
icon.Text = "👤"
icon.TextSize = 24
icon.Font = Enum.Font.GothamBold
icon.TextColor3 = Color3.new(1, 1, 1)
icon.Parent = open

-- Panel
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0, 64)
panel.Size = UDim2.new(0.9, 0, 0, 380)
panel.BackgroundColor3 = frameGreen
panel.BorderSizePixel = 0
panel.Visible = false
round(panel, 12)
panel.Parent = gui

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(520, 420)
sizeLimit.Parent = panel

local inner = Instance.new("Frame")
inner.Name = "Isi"
inner.Position = UDim2.fromOffset(8, 8)
inner.Size = UDim2.new(1, -16, 1, -16)
inner.BackgroundColor3 = Color3.fromRGB(226, 214, 186)
inner.BorderSizePixel = 0
round(inner, 8)
inner.Parent = panel

local search = Instance.new("TextBox")
search.Name = "Cari"
search.PlaceholderText = "Search..."
search.Text = ""
search.ClearTextOnFocus = false
search.Font = Enum.Font.BuilderSansMedium
search.TextSize = 18
search.TextColor3 = Color3.fromRGB(70, 70, 70)
search.PlaceholderColor3 = Color3.fromRGB(140, 140, 140)
search.BackgroundColor3 = Color3.new(1, 1, 1)
search.BorderSizePixel = 0
search.Position = UDim2.fromOffset(10, 10)
search.Size = UDim2.new(0.55, 0, 0, 34)
round(search, 8)
search.Parent = inner

local counter = label(inner, "Jumlah", "", UDim2.new(0.35, -14, 0, 34), UDim2.new(0.55, 20, 0, 10))
counter.TextXAlignment = Enum.TextXAlignment.Right

local list = Instance.new("ScrollingFrame")
list.Name = "Daftar"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(10, 54)
list.Size = UDim2.new(1, -20, 1, -64)
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inner

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local rows: { [Player]: Frame } = {}
local timers: { [Player]: TextLabel } = {}

local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

local function formatTime(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local secs = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end
	return string.format("%d:%02d", minutes, secs)
end

local function playtime(player: Player): string
	local joined = player:GetAttribute("WaktuMasuk")
	if typeof(joined) ~= "number" then
		return "--:--"
	end
	return formatTime(workspace:GetServerTimeNow() - joined)
end

-- Popup detail profil
local detailPlayer: Player? = nil

local backdrop = Instance.new("TextButton")
backdrop.Name = "LatarDetail"
backdrop.Text = ""
backdrop.AutoButtonColor = false
backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
backdrop.BackgroundTransparency = 0.5
backdrop.BorderSizePixel = 0
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.Visible = false
backdrop.ZIndex = 10
backdrop.Parent = gui

local card = Instance.new("Frame")
card.Name = "KartuProfil"
card.Active = true
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(300, 340)
card.BackgroundColor3 = Color3.fromRGB(226, 214, 186)
card.BorderSizePixel = 0
round(card, 12)
card.Parent = backdrop

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = frameGreen
cardStroke.Thickness = 4
cardStroke.Parent = card

local bigAvatar = Instance.new("ImageLabel")
bigAvatar.Name = "Avatar"
bigAvatar.BackgroundColor3 = Color3.fromRGB(200, 190, 170)
bigAvatar.BorderSizePixel = 0
bigAvatar.AnchorPoint = Vector2.new(0.5, 0)
bigAvatar.Position = UDim2.new(0.5, 0, 0, 16)
bigAvatar.Size = UDim2.fromOffset(88, 88)
round(bigAvatar, 44)
bigAvatar.Parent = card

local bigName = label(card, "Nama", "", UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, 110))
bigName.TextXAlignment = Enum.TextXAlignment.Center
bigName.TextSize = 22

local bigHandle = label(card, "Username", "", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(20, 138))
bigHandle.TextXAlignment = Enum.TextXAlignment.Center
bigHandle.Font = Enum.Font.Gotham
bigHandle.TextSize = 14
bigHandle.TextColor3 = darkGreen

local function infoRow(y: number, caption: string): TextLabel
	local name = label(card, caption, caption, UDim2.new(0.4, 0, 0, 24), UDim2.fromOffset(22, y))
	name.Font = Enum.Font.Gotham
	name.TextSize = 14
	name.TextColor3 = darkGreen
	local value = label(card, caption .. "Nilai", "", UDim2.new(0.6, -44, 0, 24), UDim2.new(0.4, 22, 0, y))
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextSize = 16
	return value
end

local titleValue = infoRow(176, "Gelar")
local timeValue = infoRow(208, "Playtime")
local idValue = infoRow(240, "User ID")
local ageValue = infoRow(272, "Umur akun")

local closeButton = Instance.new("TextButton")
closeButton.Name = "Tutup"
closeButton.Text = "Tutup"
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 15
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.BackgroundColor3 = green
closeButton.BorderSizePixel = 0
closeButton.AnchorPoint = Vector2.new(0.5, 1)
closeButton.Position = UDim2.new(0.5, 0, 1, -10)
closeButton.Size = UDim2.fromOffset(110, 30)
round(closeButton, 8)
closeButton.Parent = card

local teleportButton = Instance.new("TextButton")
teleportButton.Name = "Teleport"
teleportButton.Text = "Teleport"
teleportButton.Font = Enum.Font.GothamBold
teleportButton.TextSize = 15
teleportButton.TextColor3 = Color3.new(1, 1, 1)
teleportButton.BackgroundColor3 = Color3.fromRGB(38, 120, 200)
teleportButton.BorderSizePixel = 0
teleportButton.AnchorPoint = Vector2.new(0.5, 1)
teleportButton.Position = UDim2.new(0.5, -62, 1, -10)
teleportButton.Size = UDim2.fromOffset(110, 30)
round(teleportButton, 8)
teleportButton.Parent = card

local function hideDetail()
	backdrop.Visible = false
	detailPlayer = nil
end

local function showDetail(player: Player)
	detailPlayer = player
	bigName.Text = player.DisplayName
	bigHandle.Text = `@{player.Name}`
	local title = player:GetAttribute("Gelar")
	titleValue.Text = if typeof(title) == "string" and title ~= "" then title else "-"
	titleValue.TextColor3 = if titleValue.Text == "-" then green else Color3.fromRGB(183, 121, 31)
	timeValue.Text = playtime(player)
	idValue.Text = tostring(player.UserId)
	ageValue.Text = `{player.AccountAge} hari`
	bigAvatar.Image = ""
	local isSelf = player == localPlayer
	teleportButton.Visible = not isSelf
	closeButton.Position = if isSelf then UDim2.new(0.5, 0, 1, -10) else UDim2.new(0.5, 62, 1, -10)
	backdrop.Visible = true
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok and detailPlayer == player then
			bigAvatar.Image = content
		end
	end)
end

backdrop.Activated:Connect(hideDetail)
closeButton.Activated:Connect(hideDetail)
teleportButton.Activated:Connect(function()
	local target = detailPlayer
	local remote = ReplicatedStorage:FindFirstChild("TeleportKePemain")
	if target and target ~= localPlayer and remote and remote:IsA("RemoteEvent") then
		remote:FireServer(target.UserId)
		hideDetail()
		panel.Visible = false
	end
end)

local function applyFilter()
	local query = string.lower(search.Text)
	local shown = 0
	for player, row in rows do
		local match = query == ""
			or string.find(string.lower(player.DisplayName), query, 1, true) ~= nil
			or string.find(string.lower(player.Name), query, 1, true) ~= nil
		row.Visible = match
		if match then
			shown += 1
		end
	end
	counter.Text = `{shown} pemain`
end

local function addRow(player: Player)
	if rows[player] then
		return
	end
	local row = Instance.new("Frame")
	row.Name = player.Name
	row.Size = UDim2.new(1, -6, 0, 44)
	row.BackgroundColor3 = if player == localPlayer then highlight else cream
	row.BorderSizePixel = 0
	row.LayoutOrder = if player == localPlayer then 0 else 1
	round(row, 6)
	row.Parent = list

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.BackgroundColor3 = Color3.fromRGB(200, 190, 170)
	avatar.BorderSizePixel = 0
	avatar.Position = UDim2.fromOffset(8, 5)
	avatar.Size = UDim2.fromOffset(34, 34)
	avatar.Image = ""
	round(avatar, 17)
	avatar.Parent = row

	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size100x100
			)
		end)
		if ok and avatar.Parent then
			avatar.Image = content
		end
	end)

	local nameLabel = label(row, "Nama", player.DisplayName, UDim2.new(1, -140, 0, 24), UDim2.fromOffset(52, 4))
	nameLabel.TextSize = 19
	local handle = label(row, "Username", "", UDim2.new(1, -140, 0, 14), UDim2.fromOffset(52, 26))
	handle.Font = Enum.Font.Gotham
	handle.TextSize = 12
	handle.TextColor3 = darkGreen
	handle.RichText = true

	local function refreshTitle()
		local title = player:GetAttribute("Gelar")
		local tag = ""
		if typeof(title) == "string" and title ~= "" then
			tag = `<font color="#B7791F"><b>{escape(title)}</b></font>  `
		end
		handle.Text = `{tag}@{escape(player.Name)}`
	end
	refreshTitle()
	player:GetAttributeChangedSignal("Gelar"):Connect(refreshTitle)

	local timeLabel = label(row, "Waktu", playtime(player), UDim2.new(0, 76, 1, 0), UDim2.new(1, -84, 0, 0))
	timeLabel.TextXAlignment = Enum.TextXAlignment.Right
	timeLabel.TextSize = 17
	timers[player] = timeLabel

	local hit = Instance.new("TextButton")
	hit.Name = "Klik"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.Activated:Connect(function()
		showDetail(player)
	end)
	hit.Parent = row

	rows[player] = row
	applyFilter()
end

local function removeRow(player: Player)
	local row = rows[player]
	if row then
		row:Destroy()
		rows[player] = nil
	end
	timers[player] = nil
	if detailPlayer == player then
		hideDetail()
	end
	applyFilter()
end

for _, player in Players:GetPlayers() do
	addRow(player)
end
Players.PlayerAdded:Connect(addRow)
Players.PlayerRemoving:Connect(removeRow)
search:GetPropertyChangedSignal("Text"):Connect(applyFilter)

task.spawn(function()
	while true do
		if panel.Visible then
			for player, timeLabel in timers do
				timeLabel.Text = playtime(player)
			end
		end
		if detailPlayer then
			timeValue.Text = playtime(detailPlayer)
		end
		task.wait(1)
	end
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		panel.Position = UDim2.new(0.5, 0, 0, 54)
		TweenService:Create(panel, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
			Position = UDim2.new(0.5, 0, 0, 64),
		}):Play()
	end
end)

gui.Parent = playerGui
topbar.Parent = playerGui
