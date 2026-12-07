--!strict
-- Lune unit test untuk LogikaLapak (barang takoyaki dan oleh-oleh)
local L = require("../src/shared/LogikaLapak")

local PRICES: { [string]: number } = {
	takoyaki = 8000,
	hanabi = 3000,
	roket = 10000,
	lampion = 25000,
	topeng = 35000,
	maneki = 50000,
}
for id, price in PRICES do
	local item = L.item(id)
	assert(item and item.price == price, "harga " .. id)
end
assert(#L.stock("takoyaki") == 1 and #L.stock("oleholeh") == 5, "isi lapak")

local data = { rupiah = 100000, barang = {} :: { [string]: number } }
assert(L.buy(data, "takoyaki") and data.rupiah == 92000 and data.barang.takoyaki == 1, "beli takoyaki")
assert(L.buy(data, "lampion") and data.rupiah == 67000, "beli lampion")
assert(not L.buy(data, "lampion") and data.rupiah == 67000, "barang permanen tidak dibeli dua kali")
assert(not L.buy(data, "maneki") or data.rupiah == 17000, "maneki")
assert(not L.buy(data, "topeng") and data.rupiah == 17000, "uang kurang tidak memotong")
for _, bad in { "robux", 7, true, {} } :: { any } do
	assert(not L.buy(data, bad), "barang aneh ditolak")
end
assert(not L.buy(data, nil) and data.rupiah == 17000, "nil ditolak")

data.rupiah = 1000000
for _ = 1, 10 do
	assert(L.buy(data, "hanabi"), "sampai 10")
end
local before = data.rupiah
assert(not L.buy(data, "hanabi") and data.rupiah == before, "maksimal 10 per jenis")

assert(L.use(data, "hanabi") and data.barang.hanabi == 9, "sekali pakai berkurang")
assert(not L.use(data, "lampion") and data.barang.lampion == 1, "permanen tidak habis")
assert(not L.use(data, "roket"), "tidak punya, tidak bisa dipakai")
assert(L.use(data, "takoyaki") and data.barang.takoyaki == nil, "habis dihapus")

local clean = L.sanitize({ hanabi = 99, lampion = 5, roket = -1, takoyaki = "banyak", emas = 3, topeng = 0 / 0 })
assert(clean.hanabi == 10 and clean.lampion == 1, "dibatasi")
assert(clean.roket == nil and clean.takoyaki == nil and clean.emas == nil and clean.topeng == nil, "rusak dibuang")
assert(next(L.sanitize("rusak")) == nil and next(L.sanitize(nil)) == nil, "bukan tabel")

print("lapak ok")
