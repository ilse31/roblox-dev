--!strict
-- Perkakas bersama untuk kios yang dibuat saat game berjalan: Part, papan nama, prompt, dan penjaga.
local Players = game:GetService("Players")

local K = {}

K.WOOD = Color3.fromRGB(112, 74, 48)
K.CREAM = Color3.fromRGB(255, 232, 190)

function K.part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Wood
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.Parent = parent
	return part
end

function K.ghost(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
end

-- Las part ke badan lain tanpa mengubah posisinya sekarang
function K.attach(base: BasePart, part: BasePart)
	K.ghost(part)
	part.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = part
	weld.Parent = part
end

function K.sign(adornee: BasePart, text: string, height: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = K.CREAM
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	gui.Parent = adornee
end

function K.prompt(parent: BasePart, object: string, action: string, distance: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = object
	prompt.ActionText = action
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

-- Nama di muka meja: di atas kepala akan tertutup atap kios
local function plate(counter: BasePart, text: string)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.Parent = counter
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.15, 0.3)
	label.Size = UDim2.fromScale(0.7, 0.35)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = K.CREAM
	label.Text = text
	label.Parent = surface
end

export type Look = { shirt: Color3, apron: Color3, band: Color3 }

-- Penjaga kios: karakter R15 polos tanpa aset, berdiri di belakang meja.
-- Mengembalikan fungsi untuk memunculkan balon ucapannya.
function K.keeper(parent: Instance, base: CFrame, counter: BasePart, name: string, look: Look): (text: string) -> ()
	plate(counter, name)

	local bubbleText: TextLabel? = nil
	local bubbleId = 0

	task.spawn(function()
		local skin = Color3.fromRGB(234, 192, 150)
		local pants = Color3.fromRGB(52, 48, 46)
		local description = Instance.new("HumanoidDescription")
		description.HeadColor = skin
		description.LeftArmColor = skin
		description.RightArmColor = skin
		description.TorsoColor = look.shirt
		description.LeftLegColor = pants
		description.RightLegColor = pants

		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
		end)
		if not ok then
			warn(`Kios: penjaga {name} gagal dibuat:`, result)
			return
		end

		local model = result :: Model
		model.Name = name
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		local head = model:FindFirstChild("Head") :: BasePart
		local torso = model:FindFirstChild("UpperTorso") :: BasePart
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		root.Anchored = true
		model:PivotTo(base * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 1.8))
		model.Parent = parent

		local function wear(body: BasePart, partName: string, size: Vector3, offset: CFrame, color: Color3)
			local part = K.part(model, partName, size, body.CFrame * offset, color)
			part.Material = Enum.Material.Fabric
			K.attach(body, part)
		end
		local band = Vector3.new(head.Size.X + 0.12, 0.22, head.Size.Z + 0.12)
		wear(head, "Ikat Kepala", band, CFrame.new(0, head.Size.Y * 0.22, 0), look.band)
		local knot = CFrame.new(0, head.Size.Y * 0.22, -band.Z / 2 - 0.02)
		wear(head, "Motif Ikat", Vector3.new(0.26, 0.18, 0.05), knot, look.apron)
		local apron = Vector3.new(torso.Size.X * 0.8, torso.Size.Y * 1.1, 0.08)
		wear(torso, "Celemek", apron, CFrame.new(0, -0.2, -torso.Size.Z / 2 - 0.05), look.apron)

		local bubble = Instance.new("BillboardGui")
		bubble.Name = "Ucapan"
		bubble.Size = UDim2.fromOffset(240, 48)
		bubble.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
		bubble.MaxDistance = 40
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(242, 238, 228)
		label.TextColor3 = Color3.fromRGB(40, 36, 32)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.TextWrapped = true
		label.Visible = false
		local corner = Instance.new("UICorner")
		corner.Parent = label
		label.Parent = bubble
		bubble.Parent = head
		bubbleText = label
	end)

	return function(text: string)
		local label = bubbleText
		if not label then
			return
		end
		bubbleId += 1
		local id = bubbleId
		label.Text = text
		label.Visible = true
		task.delay(5, function()
			if bubbleId == id then
				label.Visible = false
			end
		end)
	end
end

return K
