--!strict
-- Lune unit test untuk LogikaPemain (data pemain terpadu)
local L = require("../src/shared/LogikaPemain")
local parts = {
	mancing = require("../src/shared/LogikaMancing"),
	lapak = require("../src/shared/LogikaLapak"),
	doa = require("../src/shared/LogikaDoa"),
}

local function reader(values: { [string]: unknown }, broken: string?): ((string) -> (boolean, unknown), { string })
	local seen: { string } = {}
	return function(store: string): (boolean, unknown)
		table.insert(seen, store)
		if store == broken then
			return false, "rusak"
		end
		return true, values[store]
	end,
		seen
end

local fresh = L.clean(parts, nil)
assert(fresh.versi == 1 and fresh.rupiah == 0 and next(fresh.barang) == nil and #fresh.doa.owned == 0, "data baru")

local old: { [string]: unknown } = {
	Mancing_v1 = { rupiah = 25000, umpan = 10, ikan = { ayu = 3 }, milik = { serat = true }, barang = { takoyaki = 2 } },
	DoaKuil_v1 = { prayers = 12, sinceDrop = 1, owned = { "sakura" }, worn = "sakura" },
}
local data, canSave, migrated = L.load(parts, (reader(old)))
assert(canSave and migrated, "data lama dipindahkan")
assert(data.rupiah == 25000 and data.umpan == 10 and data.ikan.ayu == 3 and data.milik.serat, "mancing ikut")
assert(data.barang.takoyaki == 2 and data.doa.prayers == 12 and data.doa.worn == "sakura", "barang dan yukata ikut")

local read, seen = reader({ Pemain_v1 = { versi = 1, rupiah = 0 }, Mancing_v1 = old.Mancing_v1 })
data, canSave, migrated = L.load(parts, read)
assert(canSave and not migrated and data.rupiah == 0 and #seen == 1, "data baru tidak ditimpa data lama")

for _, broken in { "Pemain_v1", "Mancing_v1", "DoaKuil_v1" } do
	local _, allowed = L.load(parts, (reader(old, broken)))
	assert(not allowed, "gagal baca " .. broken .. " tidak boleh menyimpan")
end

data, canSave, migrated = L.load(parts, (reader({})))
assert(canSave and not migrated and data.rupiah == 0, "pemain baru")

local dirty = L.clean(parts, { rupiah = -5, barang = "x", doa = 7 })
assert(dirty.rupiah == 0 and next(dirty.barang) == nil and #dirty.doa.owned == 0, "data rusak dibersihkan")

-- Simpan: gagal dicoba lagi, dan tidak menyalip simpanan yang masih berjalan
local function noPause(_: number) end

local queue = L.newQueue()
local entry = { canSave = true, dirty = true }
local tries = 0
L.save(queue, 1, entry, function(): boolean
	tries += 1
	return tries == 3
end, noPause)
assert(tries == 3 and not entry.dirty and not L.busy(queue, 1), "dicoba sampai berhasil")

entry.dirty, tries = true, 0
L.save(queue, 1, entry, function(): boolean
	tries += 1
	return false
end, noPause)
assert(tries == 3 and entry.dirty and not L.busy(queue, 1), "gagal terus tetap ditandai berubah")

tries = 0
local function count(): boolean
	tries += 1
	return true
end
L.save(queue, 1, { canSave = false, dirty = true }, count, noPause)
L.save(queue, 1, { canSave = true, dirty = false }, count, noPause)
assert(tries == 0, "tidak boleh simpan atau tidak berubah")

-- Simpan pertama tertahan lalu gagal; simpan saat keluar menunggu dan menulis ulang
entry.dirty = true
local order: { string } = {}
local first = coroutine.create(function()
	L.save(queue, 1, entry, function(): boolean
		coroutine.yield()
		table.insert(order, "pertama")
		return false
	end, function(_: number)
		coroutine.yield()
	end)
end)
coroutine.resume(first)
local leaving = coroutine.create(function()
	L.save(queue, 1, entry, function(): boolean
		table.insert(order, "keluar")
		return true
	end, function(_: number)
		coroutine.yield()
	end)
end)
coroutine.resume(leaving)
assert(#order == 0 and L.busy(queue, 1), "simpan kedua menunggu giliran")
while coroutine.status(first) ~= "dead" do
	coroutine.resume(first)
	assert(L.busy(queue, 1), "masih sibuk selama ada yang antre")
end
coroutine.resume(leaving)
assert(coroutine.status(leaving) == "dead" and order[#order] == "keluar", "simpan saat keluar tetap ditulis")
assert(not entry.dirty and not L.busy(queue, 1), "antrean kosong")

print("pemain.spec: lulus")
