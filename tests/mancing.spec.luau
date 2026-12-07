--!strict
-- Lune unit test untuk LogikaMancing (logika murni)
local L = require("../src/shared/LogikaMancing")

local data = L.newData()
assert(data.rupiah == 0 and data.umpan == 0, "mulai tanpa uang dan umpan")
assert(L.rodOf(data) == "bambu", "joran awal bambu")

assert(L.rupiah(0) == "Rp0", "nol")
assert(L.rupiah(2000) == "Rp2.000", "ribuan")
assert(L.rupiah(1234567) == "Rp1.234.567", "jutaan")

-- Undian dasar mengikuti tabel 40/30/18/9/3
assert(L.roll("bambu", false, 0) == "wakasagi", "awal rentang")
assert(L.roll("bambu", false, 0.39) == "wakasagi", "ujung wakasagi")
assert(L.roll("bambu", false, 0.41) == "ayu", "ayu")
assert(L.roll("bambu", false, 0.71) == "yamame", "yamame")
assert(L.roll("bambu", false, 0.89) == "iwana", "iwana")
assert(L.roll("bambu", false, 0.98) == "koi", "koi")
assert(L.roll("bambu", false, 1) == "koi", "batas atas aman")
-- Karbon/umpan menggeser peluang ke ikan langka
assert(L.roll("bambu", false, 0.965) == "iwana", "tanpa bonus masih iwana")
assert(L.roll("karbon", false, 0.965) == "koi", "karbon menaikkan koi")
assert(L.roll("bambu", true, 0.965) == "koi", "umpan menaikkan koi")

assert(L.isOnTime(0.5, "bambu"), "tepat waktu")
assert(not L.isOnTime(L.RODS.bambu.window + L.GRACE + 0.1, "bambu"), "terlambat")
assert(not L.isOnTime(-0.1, "bambu"), "sebelum gigitan")
assert(L.isOnTime(2, "karbon") and not L.isOnTime(2, "bambu"), "karbon lebih longgar")

-- Keranjang maksimal 20, ikan tak dikenal ditolak
assert(not L.addFish(data, "paus"), "ikan tak dikenal")
for _ = 1, L.BASKET_MAX do
	assert(L.addFish(data, "ayu"), "muat")
end
assert(not L.addFish(data, "ayu"), "keranjang penuh")
assert(L.basketCount(data) == 20, "isi 20")

local count, total = L.sell(data)
assert(count == 20 and total == 70000 and data.rupiah == 70000, "jual 20 ayu")
count, total = L.sell(data)
assert(count == 0 and total == 0 and data.rupiah == 70000, "jual dua kali tidak menggandakan")

-- Toko
local ok = L.buy(data, "umpan")
assert(ok and data.umpan == 10 and data.rupiah == 65000, "beli umpan")
assert(L.useBait(data) and data.umpan == 9, "umpan terpakai")
ok = L.buy(data, "beli_serat")
assert(not ok and data.rupiah == 65000, "uang kurang tidak memotong")
ok = L.buy(data, "sewa_serat")
assert(ok and data.rupiah == 50000 and L.rodOf(data) == "serat", "sewa serat")
ok = L.buy(data, "sewa_serat")
assert(not ok and data.rupiah == 50000, "sewa ganda ditolak")
assert(not L.tick(data, L.RENT_SECONDS - 1) and L.rodOf(data) == "serat", "belum habis")
assert(L.tick(data, 5) and L.rodOf(data) == "bambu", "sewa habis")
assert(not L.tick(data, 5), "tidak habis dua kali")

data.rupiah = 800000
assert(L.buy(data, "sewa_karbon"), "sewa karbon")
assert(L.buy(data, "beli_karbon"), "beli saat menyewa")
assert(data.sewa.karbon == nil and data.milik.karbon == true, "sewa diganti milik")
assert(data.rupiah == 800000 - 40000 - 600000, "harga karbon")
ok = L.buy(data, "beli_karbon")
assert(not ok, "sudah punya")
assert(not L.buy(data, "sewa_karbon"), "tidak perlu sewa milik sendiri")

local before = data.rupiah
for _, bad in { "robux", 5, true, {} } :: { any } do
	assert(not L.buy(data, bad), "barang aneh ditolak")
end
assert(not L.buy(data, nil) and data.rupiah == before, "nil ditolak")

-- Data simpanan rusak dibersihkan
local nan = 0 / 0
local clean = L.sanitize({
	rupiah = -50,
	umpan = nan,
	ikan = { ayu = 500, koi = "banyak", paus = 3 },
	milik = { serat = "ya", karbon = true, emas = true },
	sewa = { serat = math.huge, karbon = -1 },
})
assert(clean.rupiah == 0 and clean.umpan == 0, "angka rusak jadi nol")
assert(L.basketCount(clean) == L.BASKET_MAX and clean.ikan.paus == nil, "keranjang dibatasi")
assert(clean.milik.karbon == true and clean.milik.serat == nil and clean.milik.emas == nil, "milik valid")
assert(clean.sewa.serat == nil and clean.sewa.karbon == nil, "sewa rusak dibuang")
assert(L.sanitize({ sewa = { serat = 99999 } }).sewa.serat == L.RENT_SECONDS, "sewa dibatasi")
assert(L.sanitize("rusak").rupiah == 0 and L.sanitize(nil).umpan == 0, "bukan tabel")
assert(L.sanitize({ rupiah = 1234 }).rupiah == 1234, "data baik dipertahankan")

print("mancing ok")
