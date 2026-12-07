--!strict

local Players = game:GetService("Players")

local titles: { [number]: string } = table.freeze({
	[11969024786] = "Raja", -- Haams54
	[7908485527] = "Perdana Menteri", -- DrTowor
	[10124467660] = "Perdana Menteri", -- MVerstappen3369
})

local function setUpPlayer(player: Player)
	player:SetAttribute("WaktuMasuk", workspace:GetServerTimeNow())
	local title = titles[player.UserId]
	if not title then
		return
	end
	player:SetAttribute("Gelar", title)

	local function applyTitle(character: Model)
		local head = character:WaitForChild("Head", 10)
		if not head or not head:IsA("BasePart") or head:FindFirstChild("TerasSoreTitle") then
			return
		end

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "TerasSoreTitle"
		billboard.Size = UDim2.fromOffset(300, 28)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.15, 0)
		billboard.MaxDistance = 45
		billboard.LightInfluence = 0

		local label = Instance.new("TextLabel")
		label.Name = "Title"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = `[{title}] {player.DisplayName}`
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Font = Enum.Font.GothamBold
		label.TextSize = 17
		label.TextColor3 = Color3.fromRGB(255, 222, 151)
		label.TextStrokeTransparency = 0.2
		label.Parent = billboard
		billboard.Parent = head

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
			humanoid.NameDisplayDistance = 0
		end
	end

	player.CharacterAdded:Connect(applyTitle)
	if player.Character then
		applyTitle(player.Character)
	end
end

Players.PlayerAdded:Connect(setUpPlayer)
for _, player in Players:GetPlayers() do
	task.defer(setUpPlayer, player)
end
