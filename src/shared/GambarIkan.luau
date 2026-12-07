--!strict
-- Gambar vektor ikan (kepala menghadap kiri) pada kanvas 96x48, dan pengubahnya menjadi garis mendatar.
-- Digambar sendiri dari acuan foto; sumbernya dicatat di docs/kredit-gambar.md. Tanpa API engine.

export type Color = { number }
export type Span = { x: number, y: number, w: number, color: Color }
-- poly: x1, y1, x2, y2, ...   oval: cx, cy, rx, ry
type Shape = { color: Color, poly: { number }?, oval: { number }? }

local G = {}

G.WIDTH = 96
G.HEIGHT = 48

local function poly(color: Color, points: { number }): Shape
	return { color = color, poly = points }
end

local function oval(color: Color, cx: number, cy: number, rx: number, ry: number?): Shape
	return { color = color, oval = { cx, cy, rx, ry or rx } }
end

local function eye(shapes: { Shape }, x: number, y: number)
	table.insert(shapes, oval({ 236, 220, 160 }, x, y, 3))
	table.insert(shapes, oval({ 22, 22, 24 }, x, y, 1.7))
end

local function add(shapes: { Shape }, more: { Shape })
	for _, shape in more do
		table.insert(shapes, shape)
	end
end

local function wakasagi(): { Shape }
	local fin = { 196, 178, 128 }
	local shapes = {
		poly(fin, { 42, 19, 55, 8, 54, 19 }), -- sirip punggung
		poly(fin, { 71, 19, 76, 17, 75, 21 }), -- sirip lemak
		poly(fin, { 78, 24, 94, 13, 88, 24, 95, 35, 78, 28 }), -- ekor bercabang
		poly(fin, { 42, 29, 51, 30, 49, 38 }),
		poly(fin, { 59, 28, 70, 27, 65, 36 }),
		poly(
			{ 238, 234, 214 },
			{ 4, 25, 10, 20, 22, 17, 45, 17, 65, 20, 80, 23, 80, 28, 65, 30, 45, 33, 22, 33, 10, 30 }
		),
		poly({ 154, 112, 40 }, { 5, 24, 10, 20, 22, 17, 45, 17, 65, 20, 80, 23, 80, 25, 45, 22, 22, 22 }),
		poly({ 214, 204, 170 }, { 19, 21, 22, 25, 20, 31, 19, 31, 21, 25, 18, 21 }), -- tutup insang
		poly(fin, { 22, 29, 31, 36, 27, 37 }),
		poly({ 120, 84, 52 }, { 4, 25, 11, 27, 11, 28, 4, 26 }),
	}
	eye(shapes, 12, 23)
	return shapes
end

local function ayu(): { Shape }
	local fin = { 174, 160, 82 }
	local shapes = {
		poly(fin, { 44, 15, 52, 6, 62, 8, 68, 16 }),
		poly(fin, { 71, 18, 77, 15, 79, 20 }),
		poly(fin, { 80, 21, 95, 11, 90, 24, 95, 38, 80, 29 }),
		poly(fin, { 45, 33, 57, 33, 55, 41 }),
		poly(fin, { 62, 31, 74, 28, 70, 38 }),
		poly(
			{ 200, 198, 172 },
			{ 4, 26, 10, 19, 22, 15, 42, 13, 62, 16, 82, 21, 82, 29, 62, 33, 42, 36, 22, 35, 10, 31 }
		),
		poly({ 112, 118, 78 }, { 5, 24, 10, 19, 22, 15, 42, 13, 62, 16, 82, 21, 82, 24, 55, 22, 22, 22 }),
		oval({ 238, 196, 52 }, 27, 26, 3.5, 2.5), -- noda kuning khas ayu
		poly({ 158, 150, 108 }, { 20, 20, 24, 26, 21, 33, 20, 33, 23, 26, 19, 20 }),
		poly(fin, { 24, 31, 36, 36, 28, 37 }),
		poly({ 176, 128, 108 }, { 4, 26, 15, 29, 15, 30, 5, 28 }),
	}
	eye(shapes, 12, 23)
	return shapes
end

local function yamame(): { Shape }
	local fin = { 142, 106, 66 }
	local mark = { 92, 108, 112 }
	local shapes = {
		poly(fin, { 42, 14, 50, 7, 60, 9, 65, 16 }),
		poly(fin, { 71, 18, 78, 16, 78, 21 }),
		poly(fin, { 80, 20, 94, 14, 92, 25, 94, 37, 80, 30 }), -- ekor hampir rata
		poly({ 188, 96, 54 }, { 44, 34, 55, 33, 52, 40 }),
		poly({ 188, 96, 54 }, { 66, 30, 76, 29, 70, 38 }),
		poly(
			{ 214, 190, 144 },
			{ 4, 25, 9, 18, 22, 13, 42, 12, 62, 15, 82, 20, 82, 30, 62, 34, 42, 37, 22, 36, 9, 31 }
		),
		poly({ 106, 94, 58 }, { 5, 23, 9, 18, 22, 13, 42, 12, 62, 15, 82, 20, 82, 22, 55, 19, 22, 20 }),
		poly({ 204, 132, 118 }, { 24, 24, 80, 24, 80, 26, 24, 27 }), -- garis merah muda
	}
	-- Corak parr: deretan oval gelap
	for index, x in { 29, 38, 47, 56, 65, 73 } do
		local height = if index >= 5 then 3.5 else 5.5
		table.insert(shapes, oval(mark, x, 25, 2.4, height))
	end
	add(shapes, {
		oval(mark, 34, 17, 1.2),
		oval(mark, 52, 16, 1.2),
		oval(mark, 68, 19, 1.1),
		poly({ 150, 128, 98 }, { 20, 18, 25, 26, 21, 34, 20, 34, 23, 26, 19, 18 }),
		poly({ 196, 118, 48 }, { 23, 32, 36, 38, 27, 39 }),
		poly({ 88, 66, 48 }, { 4, 25, 16, 29, 16, 30, 5, 27 }),
	})
	eye(shapes, 12, 22)
	return shapes
end

local function iwana(): { Shape }
	local fin = { 126, 134, 116 }
	local spot = { 232, 236, 220 }
	local shapes = {
		poly(fin, { 44, 16, 52, 8, 61, 17 }),
		poly(fin, { 71, 19, 77, 16, 78, 21 }),
		poly(fin, { 80, 21, 94, 15, 93, 25, 94, 35, 80, 30 }),
		poly({ 188, 168, 130 }, { 46, 33, 56, 33, 52, 40 }),
		poly({ 188, 168, 130 }, { 65, 31, 75, 29, 70, 38 }),
		poly(
			{ 190, 204, 192 },
			{ 4, 26, 10, 20, 22, 16, 42, 15, 62, 17, 82, 21, 82, 30, 62, 33, 42, 35, 22, 35, 9, 31 }
		),
		poly({ 84, 100, 84 }, { 5, 24, 10, 20, 22, 16, 42, 15, 62, 17, 82, 21, 82, 26, 55, 26, 22, 24 }),
	}
	for index, x in { 28, 34, 40, 46, 52, 58, 64, 70, 76 } do
		table.insert(shapes, oval(spot, x, 19 + (index % 2) * 2, 1.2))
		table.insert(shapes, oval(spot, x + 3, 24 + (index % 3), 1.1))
	end
	add(shapes, {
		poly({ 118, 126, 106 }, { 20, 20, 25, 27, 21, 34, 20, 34, 23, 27, 19, 20 }),
		poly({ 204, 188, 150 }, { 23, 32, 36, 37, 27, 39 }),
		poly({ 86, 80, 62 }, { 4, 26, 17, 29, 17, 30, 5, 28 }),
	})
	eye(shapes, 12, 23)
	return shapes
end

local function koi(): { Shape }
	local fin = { 244, 226, 214 }
	local orange = { 236, 102, 38 }
	local shapes = {
		poly(fin, { 34, 13, 46, 5, 64, 10, 68, 15 }),
		poly(fin, { 76, 20, 95, 8, 90, 23, 95, 41, 76, 30 }),
		poly(fin, { 48, 36, 58, 36, 58, 45 }),
		poly(fin, { 66, 33, 74, 30, 74, 40 }),
		poly(
			{ 248, 244, 236 },
			{ 4, 27, 9, 19, 20, 13, 38, 11, 58, 14, 78, 20, 78, 30, 60, 36, 40, 39, 20, 38, 8, 33 }
		),
		poly(orange, { 9, 19, 20, 13, 26, 13, 22, 22, 12, 22 }),
		poly(orange, { 32, 12, 46, 12, 50, 22, 42, 29, 33, 22 }),
		poly(orange, { 58, 14, 72, 18, 70, 26, 60, 24 }),
		oval(orange, 58, 32, 5, 3),
		poly({ 214, 196, 180 }, { 22, 19, 27, 28, 22, 36, 21, 36, 25, 28, 21, 19 }),
		poly(fin, { 24, 34, 39, 43, 27, 43 }),
		poly({ 190, 120, 90 }, { 4, 27, 10, 29, 10, 30, 4, 29 }),
		poly({ 220, 150, 100 }, { 6, 29, 5, 36, 6, 36, 8, 30 }), -- kumis
	}
	eye(shapes, 12, 24)
	return shapes
end

local SHAPES: { [string]: () -> { Shape } } = {
	wakasagi = wakasagi,
	ayu = ayu,
	yamame = yamame,
	iwana = iwana,
	koi = koi,
}

local function inside(shape: Shape, x: number, y: number): boolean
	local o = shape.oval
	if o then
		local dx, dy = (x - o[1]) / o[3], (y - o[2]) / o[4]
		return dx * dx + dy * dy <= 1
	end
	local p = shape.poly :: { number }
	local result = false
	local count = #p // 2
	local j = count
	for i = 1, count do
		local xi, yi = p[i * 2 - 1], p[i * 2]
		local xj, yj = p[j * 2 - 1], p[j * 2]
		if (yi > y) ~= (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi then
			result = not result
		end
		j = i
	end
	return result
end

local cache: { [string]: { Span } } = {}

-- Garis mendatar sewarna; bentuk yang lebih akhir menimpa yang lebih awal
function G.spans(id: string): { Span }
	local known = cache[id]
	if known then
		return known
	end
	local build = SHAPES[id]
	if not build then
		return {}
	end
	local shapes = build()
	local result: { Span } = {}
	for y = 0, G.HEIGHT - 1 do
		local open: Span? = nil
		for x = 0, G.WIDTH - 1 do
			local color: Color? = nil
			for index = #shapes, 1, -1 do
				if inside(shapes[index], x + 0.5, y + 0.5) then
					color = shapes[index].color
					break
				end
			end
			local current = open
			if current and color and table.concat(current.color, ",") == table.concat(color, ",") then
				current.w += 1
			else
				open = nil
				if color then
					local span: Span = { x = x, y = y, w = 1, color = color }
					table.insert(result, span)
					open = span
				end
			end
		end
	end
	cache[id] = result
	return result
end

return G
