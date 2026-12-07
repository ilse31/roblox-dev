--!strict
-- Lune unit test untuk LogikaDoa (logika murni)
local L = require("../src/shared/LogikaDoa")

local function nol(): number
	return 0
end
local function hampirSatu(): number
	return 0.999
end

-- Sebelum minimum doa tidak pernah ada hadiah, walau hoki
local data = L.newData()
for _ = 1, L.MIN_PRAYERS - 1 do
	assert(L.pray(data, nol, nol) == nil, "belum boleh dapat sebelum minimum")
end
local first = L.pray(data, nol, nol)
assert(first == L.YUKATA[1].id, "doa ke-minimum dengan roll hoki dapat yukata pertama")
assert(data.owned[1] == first and data.prayers == L.MIN_PRAYERS and data.sinceDrop == 0, "hadiah tercatat")

-- Tidak hoki terus: dijamin dapat setelah PITY doa
data = L.newData()
data.prayers = L.MIN_PRAYERS
for _ = 1, L.PITY - 1 do
	assert(L.pray(data, hampirSatu, nol) == nil, "roll sial belum dapat")
end
assert(L.pray(data, hampirSatu, nol) ~= nil, "jaminan harus memberi yukata")

-- Pilihan acak tidak pernah dobel, dan berhenti setelah lengkap
data = L.newData()
data.prayers = L.MIN_PRAYERS
local seen: { [string]: boolean } = {}
for _ = 1, #L.YUKATA do
	local id = L.pray(data, nol, hampirSatu)
	assert(id and not seen[id], "yukata harus baru")
	seen[id] = true
end
assert(L.pray(data, nol, nol) == nil, "koleksi lengkap tidak memberi lagi")

-- Jeda antar doa
assert(L.cooldownLeft(100, nil) == 0, "doa pertama langsung boleh")
assert(L.cooldownLeft(100, 100) == L.COOLDOWN, "baru berdoa harus menunggu")
assert(L.cooldownLeft(100 + L.COOLDOWN, 100) == 0, "jeda sudah lewat")

-- Pakai/lepas hanya untuk yang dimiliki; input dari client tidak tepercaya
data = L.newData()
table.insert(data.owned, L.YUKATA[2].id)
assert(L.wear(data, L.YUKATA[2].id) and data.worn == L.YUKATA[2].id, "yang dimiliki bisa dipakai")
assert(not L.wear(data, L.YUKATA[1].id), "belum dimiliki")
assert(not L.wear(data, 42), "bukan string")
assert(not L.wear(data, nil), "nil ditolak")
assert(L.wear(data, false) and data.worn == nil, "false berarti lepas")

-- Data tersimpan yang rusak dibersihkan
local clean = L.sanitize({
	prayers = -3,
	sinceDrop = 0 / 0,
	owned = { L.YUKATA[1].id, L.YUKATA[1].id, "palsu", 7 :: any } :: { any },
	worn = "palsu",
})
assert(clean.prayers == 0 and clean.sinceDrop == 0, "angka rusak jadi nol")
assert(#clean.owned == 1 and clean.worn == nil, "yukata palsu dan dobel dibuang")
assert(L.sanitize("rusak").prayers == 0, "bukan tabel jadi data baru")
assert(
	L.sanitize({ prayers = 12, owned = { L.YUKATA[3].id }, worn = L.YUKATA[3].id }).worn == L.YUKATA[3].id,
	"data valid dipertahankan"
)

-- Gelar Raja membuka semua yukata tanpa dobel dan tanpa mengubah yang dipakai
data = L.newData()
table.insert(data.owned, L.YUKATA[2].id)
data.worn = L.YUKATA[2].id
L.grantTitle(data, "Perdana Menteri")
L.grantTitle(data, nil)
assert(#data.owned == 1, "gelar lain tidak membuka apa pun")
L.grantTitle(data, "Raja")
L.grantTitle(data, "Raja")
assert(#data.owned == #L.YUKATA, "Raja punya semua yukata sekali saja")
assert(data.worn == L.YUKATA[2].id and data.prayers == 0, "pakaian dan hitungan doa tetap")

-- Setiap yukata punya motif dan warna lengkap; id lama tetap agar data tersimpan masih berlaku
for index, id in { "sakura", "nila", "matcha", "senja", "malam" } do
	local yukata = L.YUKATA[index]
	assert(yukata.id == id, "id yukata tidak boleh berubah")
	assert(yukata.pattern == "bunga" or yukata.pattern == "geometri", "motif dikenal")
	for _, color in { yukata.main, yukata.motif, yukata.center, yukata.obi, yukata.cord } do
		assert(#color == 3, "warna RGB lengkap")
	end
end

print("doa.spec OK")
