--!strict
-- Lune unit test untuk LogikaMarshmallow (logika murni)
local L = require("../src/shared/LogikaMarshmallow")

assert(L.stage(0) == "Mentah", "baru diambil masih mentah")
assert(L.stage(L.HALF_AT - 0.1) == "Mentah", "sebelum batas masih mentah")
assert(L.stage(L.HALF_AT) == "Setengah matang", "tepat di batas setengah matang")
assert(L.stage(L.DONE_AT) == "Matang", "tepat di batas matang")
assert(L.stage(L.BURNT_AT - 0.1) == "Matang", "sebelum batas gosong masih matang")
assert(L.stage(L.BURNT_AT) == "Gosong", "terlalu lama jadi gosong")
assert(L.stage(999) == "Gosong", "tetap gosong")

assert(L.heat(0, 1, 5) == 1, "dekat api bertambah panas")
assert(L.heat(2, 1, L.HEAT_DISTANCE) == 3, "tepat di batas jarak masih terpanggang")
assert(L.heat(2, 1, L.HEAT_DISTANCE + 0.1) == 2, "jauh dari api tidak bertambah")
assert(L.heat(L.MAX_HEAT, 5, 1) == L.MAX_HEAT, "panas dibatasi")

local r0, g0, b0 = L.color(0)
local r1, g1, b1 = L.color(L.DONE_AT)
local r2, g2, b2 = L.color(L.BURNT_AT)
assert(r0 > r1 and g0 > g1 and b0 > b1, "matang lebih gelap dari mentah")
assert(r1 > r2 and g1 > g2 and b1 >= b2, "gosong lebih gelap dari matang")

local rLate = L.color(L.BURNT_AT - 0.1)
assert(rLate >= 140, "ujung tahap matang masih cokelat, belum terlihat gosong")

for _, nama in { "Mentah", "Setengah matang", "Matang", "Gosong" } do
	assert(#L.eatText(nama) > 0, "setiap tahap punya reaksi makan: " .. nama)
end

print("marshmallow ok")
