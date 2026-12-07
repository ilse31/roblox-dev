--!strict
-- Lune unit test untuk LogikaIkanDanau (logika murni)
local L = require("../src/shared/LogikaIkanDanau")

local SURFACE_Y = -2.1
-- Tiang pancang dermaga dan jembatan (x, z), diukur di Studio
local PYLONS = { { -4, -3.5 }, { -4, 27.5 }, { 52, -3.5 }, { 52, 27.5 } }
for _, z in { 39, 51, 63, 75 } do
	table.insert(PYLONS, { 14.8, z })
	table.insert(PYLONS, { 33.2, z })
end

assert(L.count() == 24, "jumlah ikan 24")

local nearDock = 0
for i = 1, L.count() do
	local look = L.look(i)
	assert(look.scale > 0.5 and look.scale < 1.5, "ukuran wajar")

	local startX, _, startZ = L.pose(i, 0)
	-- dermaga: x -8..56, z -9..33
	local dx = math.max(-8 - startX, startX - 56, 0)
	local dz = math.max(-9 - startZ, startZ - 33, 0)
	if math.sqrt(dx * dx + dz * dz) <= 30 then
		nearDock += 1
	end

	for step = 0, 6000 do
		local t = step * 0.1
		local x, y, z, dirX, dirZ = L.pose(i, t)
		assert(y >= -4.8 and y + 0.7 * look.scale < SURFACE_Y, `ikan {i} keluar rentang kedalaman: {y}`)
		assert(((x + 4) / 84) ^ 2 + ((z + 28) / 66) ^ 2 <= 1, `ikan {i} keluar danau di {x}, {z}`)
		for _, pylon in PYLONS do
			local gap = math.sqrt((x - pylon[1]) ^ 2 + (z - pylon[2]) ^ 2)
			assert(gap >= 3, `ikan {i} menembus tiang di {x}, {z}`)
		end
		assert(math.abs(dirX * dirX + dirZ * dirZ - 1) < 1e-6, "arah harus vektor satuan")

		local nextX, _, nextZ = L.pose(i, t + 0.05)
		local moveX, moveZ = nextX - x, nextZ - z
		local moved = math.sqrt(moveX * moveX + moveZ * moveZ)
		assert(moved > 0 and moved < 0.5, `ikan {i} diam atau melompat: {moved}`)
		assert((moveX * dirX + moveZ * dirZ) / moved > 0.98, `ikan {i} berenang menyamping atau mundur`)
	end
end
assert(nearDock >= 14, `ikan di sekitar dermaga terlalu sedikit: {nearDock}`)

-- Corak dan mata harus menyembul dari badan, bukan tertelan di dalamnya
local half = { L.BODY[1] / 2, L.BODY[2] / 2, L.BODY[3] / 2 }
local patterns: { [string]: number } = {}
for i = 1, L.count() do
	local look = L.look(i)
	patterns[look.pattern] = (patterns[look.pattern] or 0) + 1
	assert((#look.marks == 0) == (look.pattern == "ogon"), "hanya ogon yang polos")
	for _, mark in look.marks do
		local x, y, z = mark.pos[1], mark.pos[2], mark.pos[3]
		local inside = 1 - (x / half[1]) ^ 2 - (z / half[3]) ^ 2
		assert(inside > 0, "corak harus berada di atas badan")
		local surface = half[2] * math.sqrt(inside)
		assert(y + mark.size[2] / 2 >= surface + 0.03, `corak {look.pattern} tertelan badan di {x}, {z}`)
		assert(y < surface, "corak tidak boleh melayang")
	end
	for _, side in { -1, 1 } do
		local x, y, z = side * L.EYE[1], L.EYE[2], L.EYE[3]
		local width = half[1] * math.sqrt(1 - (y / half[2]) ^ 2 - (z / half[3]) ^ 2)
		assert(math.abs(x) + L.EYE_SIZE / 2 >= width + 0.04, "mata tertelan badan")
	end
end
for _, name in { "kohaku", "tancho", "sanke", "ogon" } do
	assert((patterns[name] or 0) >= 4, "pola kurang: " .. name)
end

print("ikan danau ok")
