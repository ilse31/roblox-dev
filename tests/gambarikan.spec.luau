--!strict
-- Lune unit test untuk GambarIkan (bentuk vektor ikan, logika murni)
local G = require("../src/shared/GambarIkan")
local L = require("../src/shared/LogikaMancing")

for _, fish in L.FISH do
	local spans = G.spans(fish.id)
	assert(#spans > 40, "punya gambar: " .. fish.id)
	assert(#spans < 450, `hemat Frame: {fish.id} = {#spans}`)

	local used: { [string]: boolean } = {}
	local covered: { [number]: boolean } = {}
	for _, span in spans do
		assert(span.x >= 0 and span.w >= 1 and span.x + span.w <= G.WIDTH, "dalam lebar kanvas")
		assert(span.y >= 0 and span.y < G.HEIGHT, "dalam tinggi kanvas")
		assert(#span.color == 3, "warna RGB")
		used[table.concat(span.color, ",")] = true
		for x = span.x, span.x + span.w - 1 do
			local cell = span.y * G.WIDTH + x
			assert(not covered[cell], "span tidak menimpa span lain")
			covered[cell] = true
		end
	end
	local colors = 0
	for _ in used do
		colors += 1
	end
	assert(colors >= 4, "badan, perut, sirip, mata terbedakan: " .. fish.id)
end

assert(#G.spans("paus") == 0, "ikan tak dikenal kosong")
print("gambarikan ok")
