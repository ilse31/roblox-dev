--!strict
-- Ukuran UI biliar berdasarkan layar (logika murni, tanpa API engine)
export type Layout = {
	compact: boolean, -- layar pendek, misalnya HP landscape
	hudScale: number,
	duelScale: number,
	panelHeight: number,
	panelMargin: number,
	panelMaxWidth: number,
	sliderWidth: number,
}

local TataLetak = {}

function TataLetak.compute(width: number, height: number): Layout
	if height < 500 then
		return {
			compact = true,
			hudScale = math.min(0.45, width * 0.45 / 640),
			duelScale = math.min(0.45, width * 0.55 / 1100),
			panelHeight = 60,
			panelMargin = 4,
			panelMaxWidth = 340,
			sliderWidth = 64,
		}
	end
	return {
		compact = false,
		hudScale = math.clamp(width / 780, 0.5, 1),
		duelScale = math.clamp(width / 1100, 0.4, 1),
		panelHeight = 114,
		panelMargin = 12,
		panelMaxWidth = 462,
		sliderWidth = 50,
	}
end

return TataLetak
