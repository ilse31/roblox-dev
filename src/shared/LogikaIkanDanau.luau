--!strict
-- Logika murni koi di danau: jalur renang menurut waktu. Tanpa API engine agar bisa dites di Lune.
-- Tiap kawanan memutari jalur lonjong yang jauh dari tepian, dasar, dan tiang pancang dermaga.

export type School = { x: number, z: number, rx: number, rz: number, speed: number, count: number }
export type Mark = { pos: { number }, size: { number }, color: { number } }
export type Look = { pattern: string, body: { number }, marks: { Mark }, scale: number }

local L = {}

-- x, z, rx, rz dalam stud; speed dalam stud per detik (negatif = berputar berlawanan)
L.SCHOOLS = {
	{ x = 24, z = -24, rx = 16, rz = 8, speed = 2.2, count = 6 }, -- depan dermaga
	{ x = -22, z = 10, rx = 9, rz = 15, speed = -1.8, count = 5 }, -- sisi barat dermaga
	{ x = 63, z = -6, rx = 5, rz = 11, speed = 1.5, count = 5 }, -- sisi timur dermaga
	{ x = -30, z = -45, rx = 24, rz = 16, speed = -2.4, count = 4 }, -- tengah danau
	{ x = 30, z = -62, rx = 22, rz = 12, speed = 2, count = 4 }, -- seberang
} :: { School }

-- Ukuran dalam stud untuk skala 1; kepala menghadap -Z
L.BODY = { 1.1, 0.9, 3.4 }
L.EYE = { 0.34, 0.08, -1.25 } -- mata kanan; mata kiri dicerminkan pada sumbu X
L.EYE_SIZE = 0.2

local WHITE = { 250, 247, 240 }
local RED = { 222, 46, 30 }
local BLACK = { 30, 28, 32 }
local GOLD = { 255, 182, 28 }

local function mark(color: { number }, x: number, y: number, z: number, sx: number, sy: number, sz: number): Mark
	return { pos = { x, y, z }, size = { sx, sy, sz }, color = color }
end

local frontRed = mark(RED, 0, 0.27, -0.7, 0.8, 0.45, 0.9)
local backRed = mark(RED, 0.08, 0.25, 0.6, 0.7, 0.45, 1)

local PATTERNS: { [string]: { body: { number }, marks: { Mark } } } = {
	-- putih dengan bercak merah besar di punggung
	kohaku = { body = WHITE, marks = { frontRed, backRed } },
	-- putih dengan satu bulatan merah di kepala
	tancho = { body = WHITE, marks = { mark(RED, 0, 0.25, -0.95, 0.6, 0.35, 0.6) } },
	-- putih, bercak merah, dan titik hitam
	sanke = {
		body = WHITE,
		marks = {
			frontRed,
			backRed,
			mark(BLACK, -0.25, 0.3, 0.05, 0.35, 0.3, 0.4),
			mark(BLACK, 0.18, 0.2, 1.15, 0.3, 0.3, 0.3),
		},
	},
	-- kuning emas polos
	ogon = { body = GOLD, marks = {} },
}

-- diulang tiap 12 ekor supaya tiap kawanan campur
local ORDER = {
	"kohaku",
	"sanke",
	"tancho",
	"kohaku",
	"ogon",
	"sanke",
	"kohaku",
	"tancho",
	"kohaku",
	"sanke",
	"tancho",
	"ogon",
}

local DEPTH = -3.4
local LANE = 1.5
local STEP = 0.01 -- detik, untuk menghitung arah renang

local fish: { { school: School, order: number } } = {}
for _, school in L.SCHOOLS do
	for order = 1, school.count do
		table.insert(fish, { school = school, order = order })
	end
end

function L.count(): number
	return #fish
end

local function place(index: number, t: number): (number, number)
	local entry = fish[index]
	local school = entry.school
	local lane = ((entry.order % 3) - 1) * LANE
	local rx, rz = school.rx + lane, school.rz + lane
	local phase = entry.order / school.count * math.pi * 2
	-- sedikit maju-mundur supaya jarak antar ikan tidak kaku
	local drift = 0.12 * math.sin(t * 0.37 + index * 1.7)
	local angle = phase + t * school.speed / ((school.rx + school.rz) / 2) + drift
	return school.x + rx * math.cos(angle), school.z + rz * math.sin(angle)
end

-- Posisi ikan pada detik t, beserta arah hadapnya di bidang datar (vektor satuan)
function L.pose(index: number, t: number): (number, number, number, number, number)
	local x, z = place(index, t)
	local aheadX, aheadZ = place(index, t + STEP)
	local dirX, dirZ = aheadX - x, aheadZ - z
	local length = math.sqrt(dirX * dirX + dirZ * dirZ)
	local y = DEPTH + 0.3 * math.sin(t * 0.6 + index * 2.3)
	return x, y, z, dirX / length, dirZ / length
end

function L.look(index: number): Look
	local name = ORDER[(index - 1) % #ORDER + 1]
	local pattern = PATTERNS[name]
	return { pattern = name, body = pattern.body, marks = pattern.marks, scale = 0.8 + ((index * 7) % 5) * 0.1 }
end

return L
