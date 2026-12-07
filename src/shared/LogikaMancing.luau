--!strict
-- Logika murni mancing: ikan, joran, toko, dan data simpanan. Tanpa API engine agar bisa dites di Lune.

export type Fish = { id: string, name: string, price: number, weight: number, rare: boolean, color: { number } }
export type Rod = { name: string, window: number, rare: number, rent: number, price: number }
export type Data = {
	rupiah: number,
	umpan: number,
	ikan: { [string]: number },
	milik: { [string]: boolean },
	sewa: { [string]: number }, -- sisa detik
}

local L = {}

L.BASKET_MAX = 20
L.RENT_SECONDS = 900
L.BAIT_PACK = 10
L.BAIT_PRICE = 5000
L.BAIT_RARE = 1.5
L.BAIT_MAX = 990
L.MONEY_MAX = 1_000_000_000
L.GRACE = 0.4 -- kelonggaran untuk jeda jaringan

L.FISH = {
	{ id = "wakasagi", name = "Wakasagi", price = 2000, weight = 40, rare = false, color = { 196, 205, 214 } },
	{ id = "ayu", name = "Ayu", price = 3500, weight = 30, rare = false, color = { 170, 176, 96 } },
	{ id = "yamame", name = "Yamame", price = 7000, weight = 18, rare = true, color = { 190, 128, 112 } },
	{ id = "iwana", name = "Iwana", price = 12000, weight = 9, rare = true, color = { 92, 104, 84 } },
	{ id = "koi", name = "Koi", price = 30000, weight = 3, rare = true, color = { 238, 112, 44 } },
} :: { Fish }

L.RODS = {
	bambu = { name = "Joran bambu", window = 1.2, rare = 1, rent = 0, price = 0 },
	serat = { name = "Joran serat", window = 1.8, rare = 1, rent = 15000, price = 150000 },
	karbon = { name = "Joran karbon", window = 2.4, rare = 1.5, rent = 40000, price = 600000 },
} :: { [string]: Rod }

local PAID = { "serat", "karbon" }

function L.fish(id: string): Fish?
	for _, fish in L.FISH do
		if fish.id == id then
			return fish
		end
	end
	return nil
end

function L.rupiah(amount: number): string
	local digits = tostring(math.floor(amount))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return "Rp" .. (grouped:gsub("^%.", ""))
end

function L.newData(): Data
	return { rupiah = 0, umpan = 0, ikan = {}, milik = {}, sewa = {} }
end

local function whole(value: unknown, max: number): number
	if type(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	return math.floor(math.min(value, max))
end

local function tableOf(value: unknown): { [any]: any }
	return if type(value) == "table" then value :: { [any]: any } else {}
end

function L.sanitize(raw: unknown): Data
	local data = L.newData()
	local source = tableOf(raw)
	data.rupiah = whole(source.rupiah, L.MONEY_MAX)
	data.umpan = whole(source.umpan, L.BAIT_MAX)

	local fishes = tableOf(source.ikan)
	local room = L.BASKET_MAX
	for _, fish in L.FISH do
		local count = math.min(whole(fishes[fish.id], L.BASKET_MAX), room)
		if count > 0 then
			data.ikan[fish.id] = count
			room -= count
		end
	end

	local owned, rented = tableOf(source.milik), tableOf(source.sewa)
	for _, rod in PAID do
		if owned[rod] == true then
			data.milik[rod] = true
		else
			local seconds = rented[rod]
			-- math.huge berarti data rusak, bukan sewa panjang
			if type(seconds) == "number" and seconds > 0 and seconds < math.huge then
				data.sewa[rod] = math.min(seconds, L.RENT_SECONDS)
			end
		end
	end
	return data
end

-- Joran terbaik yang dimiliki atau sedang disewa
function L.rodOf(data: Data): string
	for index = #PAID, 1, -1 do
		local rod = PAID[index]
		if data.milik[rod] or (data.sewa[rod] or 0) > 0 then
			return rod
		end
	end
	return "bambu"
end

function L.roll(rod: string, useBait: boolean, random01: number): string
	local boost = L.RODS[rod].rare * (if useBait then L.BAIT_RARE else 1)
	local total = 0
	for _, fish in L.FISH do
		total += fish.weight * (if fish.rare then boost else 1)
	end
	local target = random01 * total
	local sum = 0
	for _, fish in L.FISH do
		sum += fish.weight * (if fish.rare then boost else 1)
		if target < sum then
			return fish.id
		end
	end
	return L.FISH[#L.FISH].id
end

function L.isOnTime(elapsed: number, rod: string): boolean
	return elapsed >= 0 and elapsed <= L.RODS[rod].window + L.GRACE
end

function L.basketCount(data: Data): number
	local count = 0
	for _, amount in data.ikan do
		count += amount
	end
	return count
end

function L.addFish(data: Data, id: string): boolean
	if not L.fish(id) or L.basketCount(data) >= L.BASKET_MAX then
		return false
	end
	data.ikan[id] = (data.ikan[id] or 0) + 1
	return true
end

function L.basketValue(data: Data): number
	local total = 0
	for _, fish in L.FISH do
		total += fish.price * (data.ikan[fish.id] or 0)
	end
	return total
end

function L.sell(data: Data): (number, number)
	local count, total = L.basketCount(data), L.basketValue(data)
	data.ikan = {}
	data.rupiah = math.min(data.rupiah + total, L.MONEY_MAX)
	return count, total
end

local function pay(data: Data, price: number): boolean
	if data.rupiah < price then
		return false
	end
	data.rupiah -= price
	return true
end

local SHORT = "Rupiahmu belum cukup."

function L.buy(data: Data, item: unknown): (boolean, string)
	if item == "umpan" then
		if data.umpan + L.BAIT_PACK > L.BAIT_MAX then
			return false, "Umpanmu sudah penuh."
		elseif not pay(data, L.BAIT_PRICE) then
			return false, SHORT
		end
		data.umpan += L.BAIT_PACK
		return true, `Membeli {L.BAIT_PACK} umpan.`
	end

	for _, id in PAID do
		local rod = L.RODS[id]
		if item == "sewa_" .. id then
			if data.milik[id] then
				return false, `{rod.name} sudah jadi milikmu.`
			elseif (data.sewa[id] or 0) > 0 then
				return false, `{rod.name} masih kamu sewa.`
			elseif not pay(data, rod.rent) then
				return false, SHORT
			end
			data.sewa[id] = L.RENT_SECONDS
			return true, `{rod.name} disewa 15 menit.`
		elseif item == "beli_" .. id then
			if data.milik[id] then
				return false, `{rod.name} sudah jadi milikmu.`
			elseif not pay(data, rod.price) then
				return false, SHORT
			end
			data.milik[id] = true
			data.sewa[id] = nil
			return true, `{rod.name} sekarang milikmu.`
		end
	end
	return false, "Barang tidak dikenal."
end

function L.useBait(data: Data): boolean
	if data.umpan <= 0 then
		return false
	end
	data.umpan -= 1
	return true
end

-- Kurangi waktu sewa; true bila ada sewa yang baru saja habis
function L.tick(data: Data, seconds: number): boolean
	local expired = false
	for _, id in PAID do
		local left = data.sewa[id]
		if left then
			if left > seconds then
				data.sewa[id] = left - seconds
			else
				data.sewa[id] = nil
				expired = true
			end
		end
	end
	return expired
end

return L
