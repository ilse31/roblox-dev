-- Bentuk ulang daratan perluasan: tengah paling landai, makin ke pinggir makin naik, gunung di tepi luar.
-- Dipakai setelah perluas-map.studio.luau. Jalankan di Command Bar Studio dalam mode EDIT.
--
-- MODE = "preview": hanya mencetak tinggi terendah/tertinggi dan kemiringan (tidak mengubah apa pun).
-- MODE = "write":   menulis terrain per potongan (CHUNK_FROM..CHUNK_TO), lalu jalankan lagi untuk potongan berikutnya.
-- MODE = "plots":   pindahkan semua Petak ke tinggi terasnya.
-- Tiap pemanggilan "write" satu langkah Ctrl+Z.

local MODE = "preview"
local CHUNK_FROM, CHUNK_TO = 1, 9999

-- Batas terrain lama (hasil pemindaian perluas-map) dan tinggi tanah dataran
local R = { minX = -320, maxX = 320, minZ = -260, maxZ = 220 }
local BAND = 400 -- lebar pita baru
local G = 2
local YMIN, YMAX = -32, 288 -- kelipatan 4
local RISE = 130 -- tambahan tinggi dari tepi lama sampai tepi luar
local PLOT = 120
local PLOT_OFFSET = 150 -- jarak tengah petak dari garis tengah jalan
local ROAD_W = 16
local PASSES = {
	{ side = "Utara", axis = "z", dir = 1, c = 0 },
	{ side = "Selatan", axis = "z", dir = -1, c = 100 },
	{ side = "Barat", axis = "x", dir = -1, c = 100 },
	{ side = "Timur", axis = "x", dir = 1, c = 30 },
}

local terrain = workspace.Terrain
local root = workspace["Teras Sore"]
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local function smoothstep(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function lerp(a, b, t)
	return a + (b - a) * t
end

-- 1. Tinggi tepi terrain lama sepanjang keempat sisi (tiap 4 stud)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { terrain }
params.IgnoreWater = true
local function rayH(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -1000, 0), params)
	return hit and hit.Position.Y or nil
end
local function edgeArrays(fixed, lo, hi, alongX)
	local raw, smooth = {}, {}
	local last = G
	for t = lo, hi, 4 do
		local y = if alongX then rayH(t, fixed) else rayH(fixed, t)
		if y then
			last = y
		end
		table.insert(raw, last)
	end
	local n = #raw
	for i = 1, n do
		local sum, cnt = 0, 0
		for j = math.max(1, i - 12), math.min(n, i + 12) do
			sum += raw[j]
			cnt += 1
		end
		smooth[i] = sum / cnt
	end
	return { raw = raw, smooth = smooth, lo = lo }
end
local EDGE = {
	west = edgeArrays(R.minX + 1, R.minZ, R.maxZ, false),
	east = edgeArrays(R.maxX - 1, R.minZ, R.maxZ, false),
	south = edgeArrays(R.minZ + 1, R.minX, R.maxX, true),
	north = edgeArrays(R.maxZ - 1, R.minX, R.maxX, true),
}
local function sampleEdge(e, param)
	local i = math.clamp(math.round((param - e.lo) / 4) + 1, 1, #e.raw)
	return e.raw[i], e.smooth[i]
end

-- 2. Fungsi tinggi permukaan di luar kotak lama
local function baseHeight(x, z)
	local dx = math.max(R.minX - x, x - R.maxX, 0)
	local dz = math.max(R.minZ - z, z - R.maxZ, 0)
	local d = math.max(dx, dz)
	-- tinggi tepi dari sisi X (barat/timur) dan sisi Z (selatan/utara), dicampur halus di sudut
	local ex = if x < R.minX then EDGE.west else EDGE.east
	local ez = if z < R.minZ then EDGE.south else EDGE.north
	local rawX, smoothX = sampleEdge(ex, math.clamp(z, R.minZ, R.maxZ))
	local rawZ, smoothZ = sampleEdge(ez, math.clamp(x, R.minX, R.maxX))
	local t = if dx + dz > 0 then dx / (dx + dz) else 0.5
	local raw, smooth = lerp(rawZ, rawX, t), lerp(smoothZ, smoothX, t)
	local r = math.clamp(d / BAND, 0, 1)
	local bh = lerp(raw, smooth, smoothstep(0, 80, d))
	local hills = (math.noise(x * 0.011 + 7.3, z * 0.011 + 3.1) * 28 + math.noise(x * 0.03, z * 0.03) * 8)
		* math.min(r * 3, 1)
	return bh + RISE * r ^ 1.5 + hills, d
end

-- jalan lembah di sepanjang tiap celah; lantainya naik pelan ke luar
local function corridor(x, z, h)
	local best, road = 0, false
	for _, p in PASSES do
		local d, u
		if p.axis == "z" then
			d = if p.dir > 0 then z - R.maxZ else R.minZ - z
			u = math.abs(x - p.c)
		else
			d = if p.dir > 0 then x - R.maxX else R.minX - x
			u = math.abs(z - p.c)
		end
		if d > 0 and d <= BAND + 4 then
			-- lantai jalan menyatu dengan lereng makin ke luar; dinding lembah melebar mengikuti kedalamannya
			local floor = G + (h - G) * smoothstep(0, BAND, d)
			local depth = math.max(h - floor, 0)
			local width = 14 + math.max(math.min(3 * depth, 16 + d * 0.5), 6)
			local w = 1 - smoothstep(14, width, u)
			if w > best then
				best = w
				h = lerp(h, floor, w)
				road = u < ROAD_W / 2 and w > 0.99
			end
		end
	end
	return h, road
end

-- petak: dua di tiap sisi jalan pada dua jarak, di atas teras rata
local plotList = {}
do
	local offset = PLOT_OFFSET
	for _, p in PASSES do
		for _, d in { 100, 300 } do
			for _, side in { -1, 1 } do
				local lat = p.c + side * offset
				local px, pz
				if p.axis == "z" then
					px, pz = lat, if p.dir > 0 then R.maxZ + d else R.minZ - d
				else
					px, pz = if p.dir > 0 then R.maxX + d else R.minX - d, lat
				end
				local h0 = corridor(px, pz, (baseHeight(px, pz)))
				table.insert(plotList, { x = px, z = pz, t = h0 })
			end
		end
	end
end

local TERRACE_FLAT, TERRACE_BLEND = PLOT / 2 + 4, PLOT / 2 + 40
local function surface(x, z)
	local h = baseHeight(x, z)
	local road
	h, road = corridor(x, z, h)
	local terrace = false
	for _, pl in plotList do
		local cheb = math.max(math.abs(x - pl.x), math.abs(z - pl.z))
		if cheb < TERRACE_BLEND then
			local w = 1 - smoothstep(TERRACE_FLAT, TERRACE_BLEND, cheb)
			h = lerp(h, pl.t, w)
			if w > 0.5 then
				terrace = true
			end
		end
	end
	local material = Enum.Material.Grass
	if road and not terrace then
		material = Enum.Material.Ground
	elseif h >= 130 then
		material = Enum.Material.Rock
	end
	return h, material
end

-- 3. Daftar potongan 128x128 untuk empat strip pita baru
local oMinX, oMaxX, oMinZ, oMaxZ = R.minX - BAND, R.maxX + BAND, R.minZ - BAND, R.maxZ + BAND
local strips = {
	{ oMinX, oMaxX, oMinZ, R.minZ },
	{ oMinX, oMaxX, R.maxZ, oMaxZ },
	{ oMinX, R.minX, R.minZ, R.maxZ },
	{ R.maxX, oMaxX, R.minZ, R.maxZ },
}
local chunks = {}
for _, s in strips do
	local x = s[1]
	while x < s[2] do
		local xe = math.min(x + 128, s[2])
		local z = s[3]
		while z < s[4] do
			local ze = math.min(z + 128, s[4])
			table.insert(chunks, { x, xe, z, ze })
			z = ze
		end
		x = xe
	end
end

if MODE == "preview" then
	local lo, hi, steepest = math.huge, -math.huge, 0
	local worst, steep = "", 0
	local bins, samples = {}, {}
	local prev = {}
	for x = oMinX, oMaxX, 8 do
		for z = oMinZ, oMaxZ, 8 do
			if x < R.minX or x > R.maxX or z < R.minZ or z > R.maxZ then
				local h = surface(x, z)
				lo, hi = math.min(lo, h), math.max(hi, h)
				local px = prev[z]
				if px then
					local slope = math.abs(h - px) / 8
					if slope > steepest then
						steepest = slope
						worst = string.format("(%d,%d) %.1f -> %.1f", x, z, px, h)
					end
					if slope > 1.2 then
						steep += 1
						local dd = math.max(R.minX - x, x - R.maxX, R.minZ - z, z - R.maxZ, 0)
						local bin = math.min(math.floor(dd / 50), 8)
						bins[bin] = (bins[bin] or 0) + 1
						if dd >= 50 and #samples < 6 then
							table.insert(samples, string.format("(%d,%d)%.0f>%.0f", x, z, px, h))
						end
					end
				end
				prev[z] = h
			else
				prev[z] = nil
			end
		end
	end
	print(
		string.format(
			"Tinggi pita baru: %.1f sampai %.1f; kemiringan terbesar %.0f%% (~%.0f derajat)",
			lo,
			hi,
			steepest * 100,
			math.deg(math.atan(steepest))
		)
	)
	local bl = {}
	for i = 0, 8 do
		table.insert(bl, string.format("d%d+:%d", i * 50, bins[i] or 0))
	end
	print("curam per jarak dari tepi lama: " .. table.concat(bl, " ") .. " | contoh jauh: " .. table.concat(samples, " "))
	print("paling curam di " .. worst .. "; sel dengan kemiringan >120%: " .. steep)
	print(string.format("Potongan: %d (jalankan MODE write per sekitar 30 potongan)", #chunks))
	for _, pl in plotList do
		print(string.format("Petak di (%d,%d): teras setinggi %.1f", pl.x, pl.z, pl.t))
		break
	end
	for _, pt in { { 0, 400 }, { 0, 600 }, { 500, 100 }, { 700, 0 }, { -700, 500 }, { 0, -650 } } do
		print(string.format("  (%d,%d) = %.1f", pt[1], pt[2], (surface(pt[1], pt[2]))))
	end
	return
end

if MODE == "plots" then
	local folder = root:FindFirstChild("Perluasan")
	assert(folder, "folder Perluasan tidak ada")
	local moved = 0
	for _, part in folder:GetChildren() do
		local index = tonumber(part.Name:match("%d+"))
		local pl = index and plotList[index]
		if pl then
			part.Position = Vector3.new(pl.x, pl.t + 0.4, pl.z)
			moved += 1
		end
	end
	print("Petak dipindah ke teras:", moved)
	return
end

-- 4. Tulis voxel: tiap kolom diisi sampai tinggi permukaannya (hunian parsial = permukaan mulus)
assert(MODE == "write", "MODE harus preview, write, atau plots")
local recording = ChangeHistoryService:TryBeginRecording("Bentuk ulang pita bukit")
local cells = (YMAX - YMIN) / 4
local written = 0
for index = CHUNK_FROM, math.min(CHUNK_TO, #chunks) do
	local c = chunks[index]
	local nx, nz = (c[2] - c[1]) / 4, (c[4] - c[3]) / 4
	local heights, mats = {}, {}
	for xi = 1, nx do
		heights[xi], mats[xi] = {}, {}
		for zi = 1, nz do
			local h, m = surface(c[1] + (xi - 0.5) * 4, c[3] + (zi - 0.5) * 4)
			heights[xi][zi], mats[xi][zi] = h, m
		end
	end
	local materials, occupancy = {}, {}
	for xi = 1, nx do
		materials[xi], occupancy[xi] = {}, {}
		for yi = 1, cells do
			local mrow, orow = {}, {}
			local y0 = YMIN + (yi - 1) * 4
			for zi = 1, nz do
				local occ = math.clamp((heights[xi][zi] - y0) / 4, 0, 1)
				orow[zi] = occ
				mrow[zi] = if occ > 0 then mats[xi][zi] else Enum.Material.Air
			end
			materials[xi][yi], occupancy[xi][yi] = mrow, orow
		end
	end
	terrain:WriteVoxels(
		Region3.new(Vector3.new(c[1], YMIN, c[3]), Vector3.new(c[2], YMAX, c[4])),
		4,
		materials,
		occupancy
	)
	written += 1
	task.wait()
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(string.format("Potongan ditulis: %d (dari %d, total %d)", written, CHUNK_FROM, #chunks))
