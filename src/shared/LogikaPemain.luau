--!strict
-- Data pemain terpadu: bentuk, pembersihan, dan pemindahan dari simpanan lama. Tanpa API engine.

-- Modul logika disuntikkan supaya modul ini bisa dites di Lune
export type Parts = { mancing: any, lapak: any, doa: any }
export type Data = {
	versi: number,
	rupiah: number,
	umpan: number,
	ikan: { [string]: number },
	milik: { [string]: boolean },
	sewa: { [string]: number },
	barang: { [string]: number },
	doa: any,
}

export type Entry = { canSave: boolean, dirty: boolean }
-- waiting: berapa simpanan yang belum selesai per pemain; locked: ada yang sedang menulis
export type Queue = { waiting: { [number]: number }, locked: { [number]: boolean } }

local L = {}

L.SAVE_ATTEMPTS = 3

L.VERSION = 1
L.STORE = "Pemain_v1"
L.OLD_FISHING = "Mancing_v1"
L.OLD_SHRINE = "DoaKuil_v1"

local function tableOf(value: unknown): { [any]: any }
	return if type(value) == "table" then value :: { [any]: any } else {}
end

function L.clean(parts: Parts, raw: unknown): Data
	local source = tableOf(raw)
	local data = parts.mancing.sanitize(source)
	data.versi = L.VERSION
	data.barang = parts.lapak.sanitize(source.barang)
	data.doa = parts.doa.sanitize(source.doa)
	return data
end

-- read: (nama store) -> (berhasil, isi). Hasil: data, boleh disimpan, hasil pindahan.
function L.load(parts: Parts, read: (store: string) -> (boolean, unknown)): (Data, boolean, boolean)
	local ok, current = read(L.STORE)
	if ok and current ~= nil then
		return L.clean(parts, current), true, false
	end
	if ok then
		local fishingOk, fishing = read(L.OLD_FISHING)
		if fishingOk then
			local shrineOk, shrine = read(L.OLD_SHRINE)
			if shrineOk then
				local merged = table.clone(tableOf(fishing))
				merged.doa = shrine
				return L.clean(parts, merged), true, fishing ~= nil or shrine ~= nil
			end
		end
	end
	-- Ada bacaan yang gagal: jangan menimpa progres lama dengan data kosong
	return L.clean(parts, nil), false, false
end

function L.newQueue(): Queue
	return { waiting = {}, locked = {} }
end

function L.busy(queue: Queue, key: number): boolean
	return queue.waiting[key] ~= nil
end

-- Simpan bergiliran per pemain. write: true bila berhasil. pause boleh menahan (task.wait).
function L.save(queue: Queue, key: number, entry: Entry, write: () -> boolean, pause: (number) -> ())
	if not entry.canSave then
		return
	end
	queue.waiting[key] = (queue.waiting[key] or 0) + 1
	while queue.locked[key] do
		pause(0.1)
	end
	-- Diperiksa setelah giliran tiba: simpanan sebelumnya bisa saja gagal
	if entry.dirty then
		queue.locked[key] = true
		for attempt = 1, L.SAVE_ATTEMPTS do
			entry.dirty = false
			if write() then
				break
			end
			entry.dirty = true
			if attempt < L.SAVE_ATTEMPTS then
				pause(attempt)
			end
		end
		queue.locked[key] = nil
	end
	local left = (queue.waiting[key] or 1) - 1
	if left > 0 then
		queue.waiting[key] = left
	else
		queue.waiting[key] = nil
	end
end

return L
