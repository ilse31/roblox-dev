--!strict
-- Lune unit test untuk LogikaInteraksi (logika murni)
local L = require("../src/shared/LogikaInteraksi")

local ok, reason = L.checkRequest("Gandeng", 5, false, false, false, 10)
assert(ok and reason == nil, "permintaan normal harus lolos")

for _, kind in { "Gandeng", "Gendong", "Digendong" } do
	assert((L.checkRequest(kind, 3, false, false, false, 10)), kind .. " harus valid")
end

assert(not (L.checkRequest("Terbang", 3, false, false, false, 10)), "jenis tak dikenal ditolak")
assert(not (L.checkRequest(123, 3, false, false, false, 10)), "bukan string ditolak")
assert(not (L.checkRequest(nil, 3, false, false, false, 10)), "nil ditolak")
assert(not (L.checkRequest("Gandeng", L.REQUEST_DISTANCE + 1, false, false, false, 10)), "terlalu jauh ditolak")
assert((L.checkRequest("Gandeng", L.REQUEST_DISTANCE, false, false, false, 10)), "tepat di batas jarak lolos")
assert(not (L.checkRequest("Gandeng", 3, true, false, false, 10)), "pengaju sibuk ditolak")
assert(not (L.checkRequest("Gandeng", 3, false, true, false, 10)), "target sibuk ditolak")
assert(not (L.checkRequest("Gandeng", 3, false, false, true, 10)), "target punya permintaan lain ditolak")
assert(not (L.checkRequest("Gandeng", 3, false, false, false, 0.2)), "cooldown ditolak")

local nameA: string, nameB: string = "A", "B"
local carrier, carried = L.roles("Gendong", nameA, nameB)
assert(carrier == "A" and carried == "B", "Gendong: pengaju menggendong")
carrier, carried = L.roles("Digendong", nameA, nameB)
assert(carrier == "B" and carried == "A", "Digendong: target menggendong")
carrier, carried = L.roles("Gandeng", nameA, nameB)
assert(carrier == "A" and carried == "B", "Gandeng: urutan tetap")

assert(string.find(L.describe("Gendong", "Budi"), "Budi", 1, true) ~= nil, "teks memuat nama")
assert(L.describe("Gandeng", "X") ~= L.describe("Gendong", "X"), "teks beda per jenis")

print("✓ LogikaInteraksi lolos")
