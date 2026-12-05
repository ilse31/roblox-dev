# TerasSore (roblox-dev)

Project Roblox Studio + [RGblox](https://github.com/RidTheWann/RGblox) yang siap untuk kontribusi.

## Isi

| Path | Keterangan |
|------|------------|
| `Place1.rbxl` | Place file utama (binary Roblox place) |
| `src/server/` | Script server untuk model di `Workspace.Teras Sore` |
| `src/client/` | LocalScript (client) — `*.client.luau` |
| `src/shared/` | ModuleScript di ReplicatedStorage dan model di Workspace |
| `src/character/` | StarterCharacterScripts |
| `src/gui/` | StarterGui (opsional, untuk `gui_build`) |
| `src/workspace/` | Workspace.Map (opsional, untuk `model_build`/`world_build`) |
| `rgblox.json` | Config RGblox (mode: native) |
| `default.project.json` | Mapping folder → Studio (Rojo-compatible) |
| `src/manifest.json` | Daftar script hasil ekstrak dari place |

### Daftar script

**Server (`src/server/`)**
- `BasketServer.server.luau`
- `PengendaliBiliar.server.luau`
- `PengendaliLift.server.luau`
- `PengendaliPanggung.server.luau`
- `PengendaliPerahuBebek.server.luau`

**Client (`src/client/`)**
- `BasketTerasSore.client.luau`
- `TerasSoreBiliar.client.luau`
- `TerasSoreKaraoke.client.luau`
- `KontrolPerahuBebek.client.luau`
- `TerasSoreMusik.client.luau`

**Shared (`src/shared/`)**
- `EfekVokal.luau`
- `FisikaBiliar.luau`
- `TerasSoreLagu.luau`

## Workflow (RGblox)

1. Edit kode di `src/`
2. `/rgblox:verify` — cek statis
3. `/rgblox:push` — dry-run dulu, approve `plan_hash`, lalu sync ke Studio
4. `/rgblox:pull` — tarik perubahan yang diedit di Studio

Prasyarat: Node.js 22+, Roblox Studio dengan **Enable Studio as MCP server**, plugin `rgblox` terpasang.

## Cara pakai manual

1. Buka `Place1.rbxl` di [Roblox Studio](https://create.roblox.com/).
2. Edit kode Luau di `src/` (atau lewat `/rgblox:push`).
3. Simpan place, lalu commit perubahan.

## Cara berkontribusi

Lihat [CONTRIBUTING.md](CONTRIBUTING.md).

## Catatan

- `Place1.rbxl` bersifat **binary** — diff Git tidak mudah dibaca per baris.
- Buka `Place1.rbxl` untuk menjalankan peta lengkap. Pemetaan Rojo menempatkan skrip di jalur aslinya dan mengandalkan model serta objek yang ada di place ini.
- Skrip di `src/` adalah source of truth untuk review kontribusi.
- Jangan commit file `*.rbxl.lock` (lock sementara Roblox Studio).
