--!strict
-- Lune unit test untuk FisikaBiliar (logika murni, tanpa engine calls)
-- Setup Roblox globals untuk Lune
local roblox = require("@lune/roblox")
local env = getfenv(0)
env.Vector2 = roblox.Vector2
env.Vector3 = roblox.Vector3
env.Color3 = roblox.Color3
env.CFrame = roblox.CFrame

local Pool = require("../src/shared/FisikaBiliar")

-- ============================================================
-- Test: warna bola
-- ============================================================
assert(Pool.colors[0] ~= nil, "cue ball harus punya warna")
assert(Pool.colors[1] ~= nil, "bola 1 harus punya warna")
assert(Pool.colors[8] ~= nil, "bola 8 harus punya warna")
assert(Pool.colors[15] ~= nil, "bola 15 harus punya warna")
assert(#Pool.colors >= 15, "minimal 15 warna bola")
print("✓ warna bola lengkap")

-- ============================================================
-- Test: grup bola
-- ============================================================
assert(Pool.group(0) == "cue", "bola 0 = cue")
assert(Pool.group(1) == "solid", "bola 1 = solid")
assert(Pool.group(7) == "solid", "bola 7 = solid")
assert(Pool.group(8) == "eight", "bola 8 = eight")
assert(Pool.group(9) == "stripe", "bola 9 = stripe")
assert(Pool.group(15) == "stripe", "bola 15 = stripe")
print("✓ grup bola benar")

-- ============================================================
-- Test: isInGroup
-- ============================================================
assert(Pool.isInGroup(3, "solid"), "bola 3 termasuk solid")
assert(not Pool.isInGroup(3, "stripe"), "bola 3 bukan stripe")
assert(Pool.isInGroup(10, "stripe"), "bola 10 termasuk stripe")
assert(not Pool.isInGroup(8, "solid"), "bola 8 bukan solid")
print("✓ isInGroup bekerja")

-- ============================================================
-- Test: groupLabel
-- ============================================================
assert(Pool.groupLabel("solid") ~= "", "label solid ada")
assert(Pool.groupLabel("stripe") ~= "", "label stripe ada")
print("✓ groupLabel bekerja")

-- ============================================================
-- Test: rack
-- ============================================================
local balls = Pool.rack()
assert(#balls == 16, "rack harus 16 bola (cue + 15)")
assert(balls[1].number == 0, "bola pertama = cue (nomor 0)")

-- cek semua nomor 1-15 ada
local found = {}
for i = 2, 16 do
	local num = balls[i].number
	assert(num >= 1 and num <= 15, "nomor bola harus 1-15")
	assert(not found[num], "nomor bola tidak boleh duplikat: " .. num)
	found[num] = true
end
for i = 1, 15 do
	assert(found[i], "bola " .. i .. " harus ada di rack")
end
print("✓ rack berisi semua bola 1-15 tanpa duplikat")

-- cek 8-ball di tengah (baris ke-3, kolom tengah)
local eightBall = nil
for i = 2, 16 do
	if balls[i].number == 8 then
		eightBall = balls[i]
		break
	end
end
assert(eightBall ~= nil, "bola 8 harus ada")
assert(math.abs(eightBall.p.Y - (-2.85 - 2 * 0.507)) < 0.01, "bola 8 harus di tengah rack (baris 3)")
print("✓ bola 8 di posisi tengah rack")

-- cek sudut belakang: satu solid, satu stripe
local cornerA = balls[12]
local cornerB = balls[16]
local groupA = Pool.group(cornerA.number)
local groupB = Pool.group(cornerB.number)
assert(groupA ~= groupB, "sudut belakang harus berbeda grup")
assert(
	(groupA == "solid" and groupB == "stripe") or (groupA == "stripe" and groupB == "solid"),
	"sudut belakang harus satu solid dan satu stripe"
)
print("✓ sudut belakang rack: satu solid, satu stripe")

-- ============================================================
-- Test: spot (ball-in-hand)
-- ============================================================
local spotPos = Pool.spot({ Pool.cueStart })
assert(spotPos ~= nil, "spot harus mengembalikan posisi")
assert(math.abs(spotPos.X) <= Pool.halfX, "spot harus di dalam meja (X)")
assert(math.abs(spotPos.Y) <= Pool.halfZ, "spot harus di dalam meja (Z)")
print("✓ spot ball-in-hand valid")

-- ============================================================
-- Test: physics step
-- ============================================================
local testBalls = {
	{ p = Vector2.new(0, 0), v = Vector2.new(1, 0), inPlay = true, number = 0 },
	{ p = Vector2.new(1, 0), v = Vector2.zero, inPlay = true, number = 1 },
}
local shotInfo = { firstContact = nil, railAfterContact = false, pocketed = {} }
Pool.step(testBalls, 1 / 60, shotInfo)
assert(testBalls[1].p.X > 0, "bola harus bergerak")
assert(testBalls[1].roll ~= nil, "gerakan bola harus menghasilkan rotasi")
print("✓ physics step bergerak dan memutar bola")

-- test tabrakan & first contact
local testBalls2 = {
	{ p = Vector2.new(0, 0), v = Vector2.new(5, 0), inPlay = true, number = 0 },
	{ p = Vector2.new(0.4, 0), v = Vector2.zero, inPlay = true, number = 3 },
}
local shotInfo2 = { firstContact = nil, railAfterContact = false, pocketed = {} }
for _ = 1, 10 do
	Pool.step(testBalls2, 1 / 60, shotInfo2)
end
assert(shotInfo2.firstContact == 3, "firstContact harus bola 3")
print("✓ deteksi first contact")

-- ============================================================
-- Test: ball masuk lubang
-- ============================================================
local testBalls3 = {
	{ p = Vector2.new(-4.65, -8.30), v = Vector2.new(-0.5, -0.5), inPlay = true, number = 0 },
}
local shotInfo3 = { firstContact = nil, railAfterContact = false, pocketed = {} }
for _ = 1, 30 do
	Pool.step(testBalls3, 1 / 60, shotInfo3)
end
assert(#shotInfo3.pocketed > 0, "bola harus masuk lubang")
assert(shotInfo3.pocketed[1] == 0, "bola yang masuk = cue (nomor 0)")
print("✓ deteksi bola masuk lubang")

-- ============================================================
-- Test: canPlaceCue
-- ============================================================
assert(Pool.canPlaceCue(Vector2.new(0, 4), { Vector2.new(0, 0) }), "posisi kosong valid untuk ball-in-hand")
assert(not Pool.canPlaceCue(Vector2.new(0, 0), { Vector2.new(0, 0) }), "posisi di atas bola lain tidak valid")
assert(not Pool.canPlaceCue(Vector2.new(Pool.halfX + 0.5, 0), {}), "posisi di luar meja tidak valid")
print("✓ validasi ball-in-hand bekerja")

local cuePath, contact, objectPath = Pool.predict(
	Vector2.new(0, 2), Vector2.new(0, -1), 1, { Vector2.new(0, -1) }
)
assert(cuePath[1].kind == "ball", "harus mendeteksi tumbukan bola sasaran")
assert(contact ~= nil and math.abs(contact.Y - (-1 + Pool.radius * 2)) < 0.01, "titik kontak tepat di depan bola")
assert(objectPath ~= nil and objectPath[1].to.Y < -1, "bola sasaran mengarah ke -Z")
print("✓ prediksi tembakan lurus")

local railPath = Pool.predict(Vector2.zero, Vector2.new(1, 0.5).Unit, 1, {})
assert(#railPath >= 2 and railPath[1].kind == "rail", "tembakan ke bantalan harus memantul")
assert(math.abs(railPath[1].to.X - Pool.halfX) < 0.01, "pantulan pertama di dinding kanan")
assert(railPath[2].to.X < railPath[1].to.X, "setelah pantul arah X berbalik")
print("✓ prediksi pantulan bantalan")

-- ============================================================
-- Test: efek (follow, draw, english)
-- ============================================================
local function headOn(spinY: number): Vector2
	local cue = { p = Vector2.new(0, 0), v = Vector2.new(0, -6), inPlay = true, number = 0, spinY = spinY }
	local object = { p = Vector2.new(0, -Pool.radius * 2 + 0.01), v = Vector2.zero, inPlay = true, number = 1 }
	Pool.step({ cue, object }, 1 / 60, { pocketed = {} })
	return cue.v
end
assert(headOn(1).Y < -1, "follow: bola putih tetap maju setelah tabrakan")
assert(headOn(-1).Y > 1, "draw: bola putih mundur setelah tabrakan")
assert(math.abs(headOn(0).Y) < 0.5, "tanpa efek: bola putih hampir berhenti")

local function railKick(spinX: number): number
	local cue = { p = Vector2.new(Pool.halfX - 0.04, 3), v = Vector2.new(6, 0), inPlay = true, number = 0, spinX = spinX }
	Pool.step({ cue }, 1 / 60, { pocketed = {} })
	return cue.v.Y
end
assert(railKick(1) < -0.5, "english kanan membelokkan bola ke satu arah")
assert(railKick(-1) > 0.5, "english kiri membelokkan ke arah sebaliknya")
assert(math.abs(railKick(0)) < 0.01, "tanpa english: pantulan lurus")
print("✓ efek follow, draw, english")
