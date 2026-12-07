--!strict
-- Aturan achievement doa di Kuil Sakura (logika murni, tanpa API engine).

export type Rgb = { number }
export type Yukata = {
	id: string,
	name: string,
	pattern: string, -- "bunga" atau "geometri"
	main: Rgb,
	motif: Rgb,
	center: Rgb,
	obi: Rgb,
	cord: Rgb,
}
export type Data = { prayers: number, sinceDrop: number, owned: { string }, worn: string? }

local L = {}

L.COOLDOWN = 30 -- detik antar doa yang dihitung
L.MIN_PRAYERS = 5 -- jumlah doa sebelum hadiah bisa keluar
L.CHANCE = 0.25 -- peluang per doa setelah minimum tercapai
L.PITY = 8 -- paling lambat dapat pada doa ke sekian sejak hadiah terakhir

L.FULL_ACCESS_TITLE = "Raja" -- gelar yang langsung punya semua yukata

L.YUKATA = {
	{
		id = "sakura",
		name = "Yukata Sakura",
		pattern = "bunga",
		main = { 240, 170, 192 },
		motif = { 255, 244, 246 },
		center = { 196, 70, 110 },
		obi = { 150, 40, 80 },
		cord = { 245, 225, 180 },
	},
	{
		id = "nila",
		name = "Yukata Nila",
		pattern = "geometri",
		main = { 38, 52, 92 },
		motif = { 170, 188, 220 },
		center = { 238, 238, 245 },
		obi = { 30, 30, 40 },
		cord = { 200, 170, 100 },
	},
	{
		id = "matcha",
		name = "Yukata Matcha",
		pattern = "bunga",
		main = { 238, 232, 214 },
		motif = { 46, 140, 140 },
		center = { 232, 190, 60 },
		obi = { 150, 205, 195 },
		cord = { 200, 90, 80 },
	},
	{
		id = "senja",
		name = "Yukata Senja",
		pattern = "bunga",
		main = { 196, 42, 36 },
		motif = { 250, 232, 214 },
		center = { 226, 150, 60 },
		obi = { 205, 190, 150 },
		cord = { 40, 40, 50 },
	},
	{
		id = "malam",
		name = "Yukata Malam",
		pattern = "bunga",
		main = { 28, 26, 32 },
		motif = { 236, 232, 228 },
		center = { 190, 40, 50 },
		obi = { 222, 208, 170 },
		cord = { 160, 30, 40 },
	},
} :: { Yukata }

function L.find(id: unknown): Yukata?
	for _, yukata in L.YUKATA do
		if yukata.id == id then
			return yukata
		end
	end
	return nil
end

function L.newData(): Data
	return { prayers = 0, sinceDrop = 0, owned = {}, worn = nil }
end

local function count(value: unknown): number
	if type(value) == "number" and value >= 0 and value < math.huge then
		return math.floor(value)
	end
	return 0
end

function L.sanitize(raw: unknown): Data
	local data = L.newData()
	if type(raw) ~= "table" then
		return data
	end
	local source = raw :: { [string]: unknown }
	data.prayers = count(source.prayers)
	data.sinceDrop = count(source.sinceDrop)
	if type(source.owned) == "table" then
		for _, id in source.owned :: { unknown } do
			local yukata = L.find(id)
			if yukata and not table.find(data.owned, yukata.id) then
				table.insert(data.owned, yukata.id)
			end
		end
	end
	local worn = source.worn
	if type(worn) == "string" and table.find(data.owned, worn) then
		data.worn = worn
	end
	return data
end

function L.cooldownLeft(now: number, last: number?): number
	if not last then
		return 0
	end
	return math.max(0, L.COOLDOWN - (now - last))
end

function L.grantTitle(data: Data, title: unknown)
	if title ~= L.FULL_ACCESS_TITLE then
		return
	end
	for _, yukata in L.YUKATA do
		if not table.find(data.owned, yukata.id) then
			table.insert(data.owned, yukata.id)
		end
	end
end

-- Mencatat satu doa. Mengembalikan id yukata baru jika dapat.
-- `chance` dan `pick` menghasilkan angka acak dalam [0, 1).
function L.pray(data: Data, chance: () -> number, pick: () -> number): string?
	data.prayers += 1
	if data.prayers < L.MIN_PRAYERS then
		return nil
	end

	local missing: { string } = {}
	for _, yukata in L.YUKATA do
		if not table.find(data.owned, yukata.id) then
			table.insert(missing, yukata.id)
		end
	end
	if #missing == 0 then
		return nil
	end

	data.sinceDrop += 1
	if data.sinceDrop < L.PITY and chance() >= L.CHANCE then
		return nil
	end

	local id = missing[math.min(#missing, math.floor(pick() * #missing) + 1)]
	table.insert(data.owned, id)
	data.sinceDrop = 0
	return id
end

-- `id` datang dari client: string yang dimiliki untuk memakai, false untuk melepas.
function L.wear(data: Data, id: unknown): boolean
	if id == false then
		data.worn = nil
		return true
	end
	if type(id) == "string" and table.find(data.owned, id) then
		data.worn = id
		return true
	end
	return false
end

return L
