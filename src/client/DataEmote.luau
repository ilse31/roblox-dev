--!strict
-- Daftar dance dan pose untuk PanelEmote.
--
-- Dua jenis entri:
--   { name = "Dance 1", emote = "dance" }                    emote bawaan Roblox (dance, dance2, dance3, wave, point, cheer, laugh)
--   { name = "Duduk", animationId = "rbxassetid://123456" }  animasi buatan sendiri (harus bisa dipakai di game ini)
--
-- Semua animationId di bawah milik Roblox (publik, bisa dipakai di game mana pun).
-- Tambah baris baru di tabel dances atau poses, urutan tampil mengikuti urutan di sini.

export type Emote = {
	name: string,
	emote: string?,
	animationId: string?,
}

local dances: { Emote } = {
	{ name = "Dance 1", emote = "dance" },
	{ name = "Dance 2", emote = "dance2" },
	{ name = "Dance 3", emote = "dance3" },
	{ name = "Monyet", animationId = "rbxassetid://3333499508" },
	{ name = "Tarian Sungai", animationId = "rbxassetid://3333432454" },
	{ name = "Hype Dance", animationId = "rbxassetid://3695333486" },
	{ name = "Disko", animationId = "rbxassetid://3333136415" },
	{ name = "Tarian Cutesy", animationId = "rbxassetid://4265725525" },
	{ name = "Egg Beater", animationId = "rbxassetid://4265701731" },
	{ name = "Cabbage Patch", animationId = "rbxassetid://3303391864" },
	{ name = "Tarian Ayam", animationId = "rbxassetid://4841399916" },
	{ name = "Gitar Udara", animationId = "rbxassetid://3695300085" },
}

local poses: { Emote } = {
	{ name = "Melambai", emote = "wave" },
	{ name = "Menunjuk", emote = "point" },
	{ name = "Bersorak", emote = "cheer" },
	{ name = "Tertawa", emote = "laugh" },
	{ name = "Duduk", animationId = "rbxassetid://2506281703" },
	{ name = "Gun Show", animationId = "rbxassetid://3333387824" },
}

return {
	dances = dances,
	poses = poses,
}
