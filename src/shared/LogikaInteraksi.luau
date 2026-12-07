--!strict
-- Logika murni interaksi antar pemain (gandengan, gendong). Tanpa engine call, bisa dites di Lune.

local kinds: { [string]: boolean } = table.freeze({
	Gandeng = true, -- ajak bergandengan tangan
	Gendong = true, -- pengaju menggendong target
	Digendong = true, -- pengaju minta digendong target
})

local Module = {
	kinds = kinds,
	REQUEST_DISTANCE = 14, -- jarak maksimum saat mengajukan
	ACCEPT_DISTANCE = 18, -- jarak maksimum saat disetujui
	HOLD_DISTANCE = 22, -- gandengan putus jika lebih jauh dari ini
	REQUEST_TTL = 15, -- detik sampai permintaan kedaluwarsa
	COOLDOWN = 1.5, -- jeda antar permintaan satu pemain
}

function Module.checkRequest(
	kind: unknown,
	distance: number,
	initiatorBusy: boolean,
	targetBusy: boolean,
	targetPending: boolean,
	sinceLast: number
): (boolean, string?)
	if typeof(kind) ~= "string" or not kinds[kind] then
		return false, "Interaksi tidak dikenal."
	end
	if sinceLast < Module.COOLDOWN then
		return false, "Terlalu cepat, coba sebentar lagi."
	end
	if initiatorBusy then
		return false, "Kamu sedang berinteraksi. Lepas dulu."
	end
	if targetBusy then
		return false, "Pemain itu sedang berinteraksi dengan orang lain."
	end
	if targetPending then
		return false, "Pemain itu masih punya permintaan lain."
	end
	if distance > Module.REQUEST_DISTANCE then
		return false, "Terlalu jauh, dekati dulu."
	end
	return true, nil
end

-- Mengembalikan (penggendong/pemimpin, digendong/pengikut)
function Module.roles<T>(kind: string, initiator: T, target: T): (T, T)
	if kind == "Digendong" then
		return target, initiator
	end
	return initiator, target
end

function Module.describe(kind: string, name: string): string
	if kind == "Gendong" then
		return `{name} ingin menggendongmu`
	elseif kind == "Digendong" then
		return `{name} minta digendong olehmu`
	end
	return `{name} mengajakmu bergandengan`
end

return Module
