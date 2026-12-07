--!strict
-- Logika murni memanggang marshmallow di perapian. Tanpa engine call, bisa dites di Lune.

local Module = {
	HALF_AT = 4, -- detik di dekat api
	DONE_AT = 7,
	BURNT_AT = 12,
	MAX_HEAT = 20,
	HEAT_DISTANCE = 11, -- jarak mendatar maksimum dari bara
}

function Module.stage(heat: number): string
	if heat >= Module.BURNT_AT then
		return "Gosong"
	elseif heat >= Module.DONE_AT then
		return "Matang"
	elseif heat >= Module.HALF_AT then
		return "Setengah matang"
	end
	return "Mentah"
end

-- Panas hanya bertambah saat marshmallow cukup dekat dengan bara.
function Module.heat(current: number, dt: number, distance: number): number
	if distance > Module.HEAT_DISTANCE then
		return current
	end
	return math.min(current + dt, Module.MAX_HEAT)
end

local function mix(a: number, b: number, t: number): number
	return math.floor(a + (b - a) * math.clamp(t, 0, 1) + 0.5)
end

-- Warna RGB: putih -> cokelat keemasan -> cokelat tua, lalu hitam begitu gosong.
function Module.color(heat: number): (number, number, number)
	if heat >= Module.BURNT_AT then
		return 35, 27, 22
	elseif heat <= Module.DONE_AT then
		local t = heat / Module.DONE_AT
		return mix(250, 205, t), mix(244, 135, t), mix(235, 60, t)
	end
	local t = (heat - Module.DONE_AT) / (Module.BURNT_AT - Module.DONE_AT)
	return mix(205, 150, t), mix(135, 85, t), mix(60, 35, t)
end

local reactions: { [string]: string } = table.freeze({
	["Mentah"] = "Masih kenyal, belum dipanggang~",
	["Setengah matang"] = "Lumayan! Sebentar lagi pas.",
	["Matang"] = "Enak banget! Lumer di mulut 🤤",
	["Gosong"] = "Uhuk! Pahit, gosong! 🥵",
})

function Module.eatText(stage: string): string
	return reactions[stage] or "Nyam."
end

return table.freeze(Module)
