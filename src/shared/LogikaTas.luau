--!strict
-- Susunan isi tas untuk ditampilkan. Tanpa API engine.

export type FishRow = { id: string, name: string, count: number, value: number }
export type RodRow = { id: string, name: string, status: string }

local L = {}

local RODS = { "bambu", "serat", "karbon" }

function L.clock(seconds: number): string
	local left = math.floor(math.max(seconds, 0))
	return string.format("%d:%02d", left // 60, left % 60)
end

function L.fishRows(mancing: any, ikan: { [string]: number }): { FishRow }
	local rows: { FishRow } = {}
	for _, fish in mancing.FISH do
		local count = ikan[fish.id] or 0
		if count > 0 then
			table.insert(rows, { id = fish.id, name = fish.name, count = count, value = fish.price * count })
		end
	end
	return rows
end

-- Joran bambu selalu ada; lainnya hanya bila dimiliki atau sedang disewa
function L.rodRows(mancing: any, data: any): { RodRow }
	local used = mancing.rodOf(data)
	local rows: { RodRow } = {}
	for _, id in RODS do
		local owned = id == "bambu" or data.milik[id] == true
		local rented: number = data.sewa[id] or 0
		if owned or rented > 0 then
			local lease = if owned then nil else `sewa {L.clock(rented)}`
			local status = if id ~= used then lease or "milik" elseif lease then `dipakai, {lease}` else "dipakai"
			table.insert(rows, { id = id, name = mancing.RODS[id].name, status = status })
		end
	end
	return rows
end

return L
