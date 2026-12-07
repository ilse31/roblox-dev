--!strict
-- Lune unit test untuk TataLetakBiliar (logika murni)
local T = require("../src/client/TataLetakBiliar")

-- HP landscape: lebar tapi pendek
local phone = T.compute(844, 390)
assert(phone.compact, "HP landscape harus mode ringkas")
assert(110 * phone.hudScale <= 58, "HUD latihan harus muat di baris topbar")
assert(110 * phone.duelScale <= 58, "HUD duel harus muat di baris topbar")
assert(phone.panelHeight + phone.panelMargin <= 390 * 0.2, "panel kontrol maksimal 20% tinggi")

-- HP kecil: HUD tidak boleh menabrak tombol topbar di kiri dan kanan
local small = T.compute(568, 320)
assert(640 * small.hudScale <= 568 * 0.5, "HUD latihan maksimal setengah lebar")
assert(1100 * small.duelScale <= 568 * 0.6, "HUD duel maksimal 60% lebar")

-- Desktop dan HP portrait tetap seperti semula
local desktop = T.compute(1920, 1080)
assert(not desktop.compact, "desktop tidak ringkas")
assert(desktop.hudScale == 1 and desktop.duelScale == 1, "skala desktop penuh")
assert(desktop.panelHeight == 114 and desktop.panelMargin == 12 and desktop.panelMaxWidth == 462, "panel desktop tetap")

local portrait = T.compute(390, 844)
assert(not portrait.compact, "portrait tidak ringkas")
assert(portrait.hudScale == 0.5 and portrait.duelScale == 0.4, "skala portrait tetap")

assert(phone.sliderWidth >= 64, "slider HP harus cukup lebar untuk jempol")
assert(desktop.sliderWidth == 50, "slider desktop tetap")

print("tataletak: OK")
