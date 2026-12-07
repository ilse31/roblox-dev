--!strict
-- Logika murni lapak takoyaki dan oleh-oleh. Saldo yang dipakai sama dengan hasil jual ikan.

export type Item = { id: string, shop: string, name: string, price: number, permanent: boolean, hint: string }
export type Wallet = { rupiah: number, barang: { [string]: number } }

local L = {}

L.STACK_MAX = 10

L.SHOPS = {
	takoyaki = { title = "Takoyaki Bu Hana", keeper = "Bu Hana" },
	oleholeh = { title = "Oleh-oleh Aneh", keeper = "Kakek Sora" },
}

local function item(id: string, shop: string, name: string, price: number, permanent: boolean, hint: string): Item
	return { id = id, shop = shop, name = name, price = price, permanent = permanent, hint = hint }
end

L.ITEMS = {
	item("takoyaki", "takoyaki", "Takoyaki 6 butir", 8000, false, "klik untuk makan"),
	item("hanabi", "oleholeh", "Kembang api tangan", 3000, false, "menyala 15 detik"),
	item("roket", "oleholeh", "Kembang api roket", 10000, false, "meledak di langit"),
	item("lampion", "oleholeh", "Lampion lilin bergagang", 25000, true, "menerangi jalan"),
	item("topeng", "oleholeh", "Topeng kitsune", 35000, true, "klik untuk pakai/lepas"),
	item("maneki", "oleholeh", "Kucing keberuntungan", 50000, true, "pajangan"),
}

function L.item(id: unknown): Item?
	for _, entry in L.ITEMS do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function L.stock(shop: string): { Item }
	local result = {}
	for _, entry in L.ITEMS do
		if entry.shop == shop then
			table.insert(result, entry)
		end
	end
	return result
end

local function limit(entry: Item): number
	return if entry.permanent then 1 else L.STACK_MAX
end

function L.sanitize(raw: unknown): { [string]: number }
	local clean: { [string]: number } = {}
	if type(raw) ~= "table" then
		return clean
	end
	local source = raw :: { [any]: any }
	for _, entry in L.ITEMS do
		local count = source[entry.id]
		-- count == count menolak NaN
		if type(count) == "number" and count == count and count >= 1 then
			clean[entry.id] = math.floor(math.min(count, limit(entry)))
		end
	end
	return clean
end

function L.buy(wallet: Wallet, id: unknown): (boolean, string)
	local entry = L.item(id)
	if not entry then
		return false, "Barang tidak dikenal."
	end
	local owned = wallet.barang[entry.id] or 0
	if owned >= limit(entry) then
		return false, if entry.permanent then `{entry.name} sudah kamu miliki.` else `{entry.name} sudah penuh.`
	end
	if wallet.rupiah < entry.price then
		return false, "Rupiahmu belum cukup. Jual ikan dulu di dermaga."
	end
	wallet.rupiah -= entry.price
	wallet.barang[entry.id] = owned + 1
	return true, `Membeli {entry.name}.`
end

-- Pakai satu barang sekali pakai
function L.use(wallet: Wallet, id: string): boolean
	local entry = L.item(id)
	local owned = wallet.barang[id] or 0
	if not entry or entry.permanent or owned <= 0 then
		return false
	end
	if owned > 1 then
		wallet.barang[id] = owned - 1
	else
		wallet.barang[id] = nil
	end
	return true
end

return L
