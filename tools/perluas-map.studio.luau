-- Perluas map TerasSore: gali 4 celah di pegunungan tepi, tambah daratan, jalan, dan petak kosong.
-- Jalankan di Command Bar Studio (View > Command Bar) dalam mode EDIT, bukan Play.
--
-- 1) Jalankan dengan APPLY = false: skrip hanya membaca terrain dan mencetak rencana.
-- 2) Kalau angkanya masuk akal, ubah APPLY = true lalu jalankan lagi.
-- Satu langkah Ctrl+Z membatalkan semuanya. Skrip menolak jalan dua kali (folder "Perluasan").

local APPLY = false
-- FIXED: pakai batas tetap alih-alih memindai ulang (perlu saat REPAIR, karena terrain sudah berubah).
-- Contoh: { minX = -320, maxX = 320, minZ = -260, maxZ = 220, G = 2, pass = { Utara = 168, Selatan = -168, Barat = -204, Timur = 204 } }
local FIXED = nil
local REPAIR = false -- true: hanya ulangi pengisian permukaan (tanpa hapus pohon, tanpa petak)
local EXPAND = 400 -- tambahan daratan di tiap sisi (stud)
local LIMIT = 1000 -- batas map, Baseplate lebarnya 2048 (±1024)
local STEP = 20 -- jarak sampel saat memindai terrain
local THICK = 16 -- tebal tanah baru
local ROAD_W = 16
local PASS_W = 40 -- lebar celah
local PASS_H = 150 -- tinggi galian di atas tanah dataran
local PLOT = 120

-- Celah: sisi, sumbu jalan celah, arah keluar (+1/-1), posisi pada sumbu lain.
-- Posisi dipilih agar tidak memotong bangunan: Utara dari Plaza (x=0), Selatan di timur dek pandang.
local PASSES = {
	{ side = "Utara", axis = "z", dir = 1, c = 0 },
	{ side = "Selatan", axis = "z", dir = -1, c = 100 },
	{ side = "Barat", axis = "x", dir = -1, c = 100 },
	{ side = "Timur", axis = "x", dir = 1, c = 30 },
}

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local terrain = workspace.Terrain
local root = workspace:FindFirstChild("Teras Sore")
assert(root, "Model Workspace['Teras Sore'] tidak ditemukan")
if root:FindFirstChild("Perluasan") and not REPAIR then
	warn("Folder 'Perluasan' sudah ada, skrip dihentikan agar tidak dobel.")
	return
end
local lanskap = root:FindFirstChild("Lanskap Jepang")

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { terrain }
params.IgnoreWater = true
local function heightAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -800, 0), params)
	return hit and hit.Position.Y or nil
end

-- 1. Pindai terrain yang ada
local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
local groundY, hits, total = {}, 0, 0
for x = -LIMIT, LIMIT, STEP do
	for z = -LIMIT, LIMIT, STEP do
		total += 1
		local y = heightAt(x, z)
		if y and y > -0.5 then
			hits += 1
			minX, maxX = math.min(minX, x), math.max(maxX, x)
			minZ, maxZ = math.min(minZ, z), math.max(maxZ, z)
			if y <= 6 then
				table.insert(groundY, y)
			end
		end
	end
end
assert(hits > 0 and #groundY > 0, "Terrain daratan tidak ditemukan")
table.sort(groundY)
local G = math.round(groundY[math.ceil(#groundY / 2)] * 4) / 4
if FIXED then
	minX, maxX, minZ, maxZ, G = FIXED.minX, FIXED.maxX, FIXED.minZ, FIXED.maxZ, FIXED.G
end
local oMinX, oMaxX = math.max(minX - EXPAND, -LIMIT), math.min(maxX + EXPAND, LIMIT)
local oMinZ, oMaxZ = math.max(minZ - EXPAND, -LIMIT), math.min(maxZ + EXPAND, LIMIT)
print(string.format("Terrain ada: X[%d,%d] Z[%d,%d], tinggi tanah G=%.2f", minX, maxX, minZ, maxZ, G))
print(string.format("Setelah diperluas: X[%d,%d] Z[%d,%d]", oMinX, oMaxX, oMinZ, oMaxZ))

-- 2. Rencanakan celah: cari tepi dalam pegunungan di sepanjang garis tengah celah
local function pathPoint(p, t)
	if p.axis == "z" then
		return p.c, t
	end
	return t, p.c
end
for _, p in PASSES do
	local edge, outer
	if p.axis == "z" then
		edge, outer = if p.dir > 0 then maxZ else minZ, if p.dir > 0 then oMaxZ else oMinZ
	else
		edge, outer = if p.dir > 0 then maxX else minX, if p.dir > 0 then oMaxX else oMinX
	end
	local lastWall
	if FIXED then
		lastWall = FIXED.pass[p.side] + p.dir * 8
	end
	for k = 0, if FIXED then -1 else 400, 4 do
		local t = edge - p.dir * k
		local x, z = pathPoint(p, t)
		local y = heightAt(x, z)
		if y and y > G + 3 then
			lastWall = t
		elseif lastWall and y and y <= G + 3 then
			break
		end
	end
	if not lastWall then
		warn(p.side .. ": tidak ada dinding gunung di garis ini, celah dilewati")
		p.skip = true
	else
		p.inner = lastWall - p.dir * 8
		p.outer = outer
		local a, b = math.min(p.inner, p.outer), math.max(p.inner, p.outer)
		local cxp, czp, sx, sz
		if p.axis == "z" then
			cxp, czp, sx, sz = p.c, (a + b) / 2, PASS_W, b - a
		else
			cxp, czp, sx, sz = (a + b) / 2, p.c, b - a, PASS_W
		end
		p.cframe = CFrame.new(cxp, G + PASS_H / 2, czp)
		p.size = Vector3.new(sx, PASS_H, sz)
		print(
			string.format("Celah %s: dari %d sampai %d (panjang %d), lebar %d", p.side, p.inner, p.outer, b - a, PASS_W)
		)
	end
end

-- 3. Periksa isi tiap celah: pohon Lanskap Jepang dihapus, benda lain membatalkan rencana
local toRemove, conflicts = {}, {}
for _, p in PASSES do
	if not p.skip then
		local pad = Vector3.new(6, 0, 6)
		for _, part in workspace:GetPartBoundsInBox(p.cframe, p.size + pad) do
			if part ~= terrain and part.Name ~= "Baseplate" then
				if lanskap and part:IsDescendantOf(lanskap) then
					toRemove[part] = true
				else
					table.insert(conflicts, p.side .. ": " .. part:GetFullName())
				end
			end
		end
	end
end
local removeCount = 0
for _ in toRemove do
	removeCount += 1
end
print(string.format("Bagian pohon Lanskap yang akan dihapus dari celah: %d", removeCount))
if #conflicts > 0 then
	for i = 1, math.min(#conflicts, 15) do
		warn("KONFLIK " .. conflicts[i])
	end
	warn(string.format("%d benda lain ada di dalam celah. Geser posisi 'c' di PASSES lalu jalankan lagi.", #conflicts))
	return
end
if not APPLY then
	print("APPLY = false: tidak ada yang diubah. Set APPLY = true untuk menerapkan.")
	return
end

local recording = ChangeHistoryService:TryBeginRecording("Perluas map")

-- FillBlock membulatkan permukaan ke atas setengah voxel: permukaan jadi topY + 2.
-- Maka isi dengan topY - 2 supaya rata dengan tanah lama (G). clear=true mengosongkan dulu bagian atasnya.
local SURFACE_OFFSET = 2
local function fill(x0, x1, z0, z1, material, thick, topY, clear)
	topY -= SURFACE_OFFSET
	local TILE = 256
	local x = x0
	while x < x1 do
		local xe = math.min(x + TILE, x1)
		local z = z0
		while z < z1 do
			local ze = math.min(z + TILE, z1)
			if clear then
				terrain:FillBlock(
					CFrame.new((x + xe) / 2, topY + 60, (z + ze) / 2),
					Vector3.new(xe - x, 120, ze - z),
					Enum.Material.Air
				)
			end
			terrain:FillBlock(
				CFrame.new((x + xe) / 2, topY - thick / 2, (z + ze) / 2),
				Vector3.new(xe - x, thick, ze - z),
				material
			)
			z = ze
		end
		x = xe
		task.wait()
	end
end

-- 4. Gali celah menembus pegunungan, lantainya dirata dengan tinggi tanah
for part in toRemove do
	part:Destroy()
end
for _, p in PASSES do
	if not p.skip then
		local pos, size = p.cframe.Position, p.size
		terrain:FillBlock(CFrame.new(pos), size, Enum.Material.Air)
		fill(pos.X - size.X / 2, pos.X + size.X / 2, pos.Z - size.Z / 2, pos.Z + size.Z / 2, Enum.Material.Grass, 4, G, true)
	end
end

-- 5. Daratan baru: empat strip di luar kotak lama
fill(oMinX, oMaxX, oMinZ, minZ, Enum.Material.Grass, THICK, G, true) -- selatan
fill(oMinX, oMaxX, maxZ, oMaxZ, Enum.Material.Grass, THICK, G, true) -- utara
fill(oMinX, minX, minZ, maxZ, Enum.Material.Grass, THICK, G, true) -- barat
fill(maxX, oMaxX, minZ, maxZ, Enum.Material.Grass, THICK, G, true) -- timur

-- 6. Jalan tanah: sepanjang tiap celah ke luar, ditambah jalan keliling di tengah pita baru
local half = ROAD_W / 2
local function road(x0, x1, z0, z1)
	if x1 > x0 and z1 > z0 then
		fill(x0, x1, z0, z1, Enum.Material.Ground, 4, G)
	end
end
for _, p in PASSES do
	if not p.skip then
		local a, b = math.min(p.inner, p.outer), math.max(p.inner, p.outer)
		if p.axis == "z" then
			road(p.c - half, p.c + half, a, b)
		else
			road(a, b, p.c - half, p.c + half)
		end
	end
end
local ringW, ringE = (oMinX + minX) / 2, (maxX + oMaxX) / 2
local ringS, ringN = (oMinZ + minZ) / 2, (maxZ + oMaxZ) / 2
road(ringW - half, ringE + half, ringN - half, ringN + half)
road(ringW - half, ringE + half, ringS - half, ringS + half)
road(ringW - half, ringW + half, ringS - half, ringN + half)
road(ringE - half, ringE + half, ringS - half, ringN + half)

-- 7. Petak kosong bertanda, dua di tiap sisi jalan di dua jarak
local folder = root:FindFirstChild("Perluasan") or Instance.new("Folder")
folder.Name = "Perluasan"
folder.Parent = root
local index = 0
local function plot(x, z)
	if x - PLOT / 2 < oMinX or x + PLOT / 2 > oMaxX or z - PLOT / 2 < oMinZ or z + PLOT / 2 > oMaxZ then
		return
	end
	index += 1
	local part = Instance.new("Part")
	part.Name = string.format("Petak %02d", index)
	part.Size = Vector3.new(PLOT, 0.4, PLOT)
	part.Position = Vector3.new(x, G + 0.2, z)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 220, 120)
	part.Transparency = 0.75
	part:SetAttribute("Zona", "kosong")
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 40)
	gui.StudsOffset = Vector3.new(0, 8, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 242, 209)
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 16
	label.Text = part.Name .. " (kosong)"
	label.Parent = gui
	part.Parent = folder
end
local offset = half + 20 + PLOT / 2
for _, p in PASSES do
	if not p.skip and not REPAIR then
		for _, d in { 100, 300 } do
			for _, side in { -1, 1 } do
				local lateral = p.c + side * offset
				if p.axis == "z" then
					plot(lateral, if p.dir > 0 then maxZ + d else minZ - d)
				else
					plot(if p.dir > 0 then maxX + d else minX - d, lateral)
				end
			end
		end
	end
end

if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(string.format("Selesai: 4 celah, daratan baru, jalan, %d petak di Workspace['Teras Sore'].Perluasan", index))
