--!strict
-- Koi hiasan di danau. Dibuat dan digerakkan di tiap perangkat: tanpa beban server dan jaringan.
-- Part tidak bertabrakan dan tidak terkena query, jadi tidak mengganggu mancing, perahu, atau kamera.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Logika = require(ReplicatedStorage:WaitForChild("LogikaIkanDanau") :: ModuleScript) :: any

local LAKE_CENTER = Vector3.new(-4, -2, -28)
local VIEW_DISTANCE = 250 -- di luar jarak ini ikan tidak perlu digerakkan

-- offset relatif terhadap badan; ekor punya engsel sendiri supaya bisa bergoyang
type Piece = { offset: CFrame, tail: boolean }
type Koi = { pieces: { Piece }, scale: number }

local folder = Instance.new("Folder")
folder.Name = "IkanDanau"

local function makePart(name: string, size: Vector3, rgb: { number }, round: boolean): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	if round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	part.Parent = folder
	return part
end

local BODY = Vector3.new(Logika.BODY[1], Logika.BODY[2], Logika.BODY[3])
local EYE = Vector3.new(Logika.EYE[1], Logika.EYE[2], Logika.EYE[3])
local EYE_COLOR = { 15, 15, 18 }
local TAIL_JOINT = 1.4 -- jarak engsel ekor dari tengah badan
local TAIL_REACH = 0.55

local school: { Koi } = {}
local parts: { BasePart } = {}
for index = 1, Logika.count() do
	local look = Logika.look(index)
	local scale: number = look.scale
	local koi: Koi = { pieces = {}, scale = scale }

	local function add(part: BasePart, offset: CFrame, tail: boolean?)
		table.insert(parts, part)
		table.insert(koi.pieces, { offset = offset, tail = tail == true })
	end

	add(makePart("Badan", BODY * scale, look.body, true), CFrame.identity)
	for _, mark in look.marks do
		local size = Vector3.new(mark.size[1], mark.size[2], mark.size[3])
		local position = Vector3.new(mark.pos[1], mark.pos[2], mark.pos[3])
		add(makePart("Corak", size * scale, mark.color, true), CFrame.new(position * scale))
	end
	for _, side in { -1, 1 } do
		local eye = makePart("Mata", Vector3.one * Logika.EYE_SIZE * scale, EYE_COLOR, true)
		add(eye, CFrame.new(Vector3.new(side * EYE.X, EYE.Y, EYE.Z) * scale))
		local fin = makePart("Sirip", Vector3.new(0.75, 0.1, 0.4) * scale, look.body, true)
		add(fin, CFrame.new(Vector3.new(side * 0.65, -0.1, -0.45) * scale) * CFrame.Angles(0, -side * 0.6, 0))
	end
	-- pelat persegi diputar 45 derajat: dari atas tampak seperti ekor kipas
	local tail = makePart("Ekor", Vector3.new(0.75, 0.08, 0.75) * scale, look.body, false)
	add(tail, CFrame.new(0, 0, TAIL_REACH * scale) * CFrame.Angles(0, math.pi / 4, 0), true)

	school[index] = koi
end

local frames: { CFrame } = table.create(#parts, CFrame.identity)

local function swim()
	local t = workspace:GetServerTimeNow()
	local slot = 0
	for index, koi in school do
		local x, y, z, dirX, dirZ = Logika.pose(index, t)
		local position = Vector3.new(x, y, z)
		local wag = math.sin(t * 7 + index)
		local body = CFrame.lookAt(position, position + Vector3.new(dirX, 0, dirZ)) * CFrame.Angles(0, wag * 0.08, 0)
		local joint = body * CFrame.new(0, 0, TAIL_JOINT * koi.scale) * CFrame.Angles(0, wag * 0.45, 0)
		for _, piece in koi.pieces do
			slot += 1
			frames[slot] = (if piece.tail then joint else body) * piece.offset
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

swim()
folder.Parent = workspace

RunService.PreRender:Connect(function()
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - LAKE_CENTER).Magnitude <= VIEW_DISTANCE then
		swim()
	end
end)
