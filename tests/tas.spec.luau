--!strict
-- Lune unit test untuk LogikaTas (susunan isi tas)
local T = require("../src/shared/LogikaTas")
local M = require("../src/shared/LogikaMancing")

assert(T.clock(750) == "12:30" and T.clock(5.9) == "0:05" and T.clock(-1) == "0:00", "format waktu")

local fish = T.fishRows(M, { ayu = 3, koi = 0 })
assert(#fish == 1 and fish[1].name == "Ayu" and fish[1].count == 3 and fish[1].value == 10500, "baris ikan")

local data: any = M.newData()
local rods = T.rodRows(M, data)
assert(#rods == 1 and rods[1].id == "bambu" and rods[1].status == "dipakai", "awal hanya bambu")
data.sewa.serat = 750
data.milik.karbon = true
rods = T.rodRows(M, data)
assert(#rods == 3 and rods[2].status == "sewa 12:30" and rods[3].status == "dipakai", "joran terbaik dipakai")
data.milik.karbon = nil
data.milik.serat = true
data.sewa.serat = nil
data.sewa.karbon = 60
rods = T.rodRows(M, data)
assert(rods[2].status == "milik" and rods[3].status == "dipakai, sewa 1:00", "sisa sewa joran yang dipakai terlihat")

print("tas.spec: lulus")
