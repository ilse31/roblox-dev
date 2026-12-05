# Contributing

Terima kasih ingin berkontribusi!

## Siapkan alat

| Alat | Kegunaan | Instalasi |
| --- | --- | --- |
| Git | Clone, branch, commit, dan push | [Unduh Git](https://git-scm.com/downloads/) |
| Roblox Studio | Mengedit place dan menjalankan playtest di Windows atau macOS | [Pasang Roblox Studio](https://create.roblox.com/docs/studio/setup) |
| Rokit | Memasang versi StyLua, Selene, Luau LSP, dan Lune dari [`rokit.toml`](rokit.toml) | [Panduan instalasi Rokit](https://github.com/rojo-rbx/rokit#installation) |
| Node.js 22+ dan RGblox | Opsional untuk sinkronisasi file dengan Studio dan verifikasi terintegrasi | [Unduh Node.js LTS](https://nodejs.org/en/download) · [Pasang RGblox](https://github.com/RidTheWann/RGblox#get-started-in-3-steps) |

Untuk memasang Rokit lewat terminal, gunakan perintah sesuai sistem operasi.

**macOS atau Linux**

```bash
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
```

**Windows PowerShell**

```powershell
Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression
```

Buka ulang terminal setelah instalasi. Fork repository, clone fork dengan URL dari menu **Code**, lalu jalankan perintah berikut dari folder hasil clone yang berisi `rokit.toml`.

```text
git --version
rokit --version
rokit install
stylua --version
selene --version
luau-lsp --version
lune --version
```

Jika diminta konfirmasi kepercayaan saat menjalankan `rokit install`, cocokkan nama paket yang muncul dengan `rokit.toml`.

### Setup RGblox (opsional)

1. Jalankan `node --version` dan pastikan versinya 22 atau lebih baru.
2. Di Roblox Studio, login dan buka [`Place1.rbxl`](Place1.rbxl). Buka **Assistant → ⋯ → Manage MCP Servers**, lalu aktifkan **Enable Studio as MCP server**.
3. Pasang plugin RGblox sesuai panduan di atas. Untuk Claude Code, jalankan `/plugin install rgblox --marketplace RidTheWann/RGblox` di chat.
4. Mulai sesi dari folder repo, lalu minta RGblox memeriksa koneksi Studio.

Repo memakai RGblox mode `native` di [`rgblox.json`](rgblox.json). Rojo bersifat opsional.

## Alur kontribusi

1. Buat branch dengan `git switch -c fitur/nama-fitur`.
2. Untuk perubahan kode, edit skrip di [`src/`](src/). Gunakan [`src/manifest.json`](src/manifest.json) untuk melihat jalur instance skrip di Studio. Salin perubahan ke skrip terkait di salinan lokal `Place1.rbxl`, atau gunakan `/rgblox:push` dan periksa rencana perubahan sebelum menerapkannya.
3. Untuk perubahan peta, buka `Place1.rbxl` di Studio, edit, dan simpan secara lokal. Jika ada skrip yang diedit di Studio, salin juga ke `src/` atau gunakan `/rgblox:pull`. Perbarui manifest dan pemetaan di [`default.project.json`](default.project.json) jika menambah, memindahkan, atau mengganti nama skrip.
4. Jalankan pemeriksaan di bawah dan uji perubahan di Studio lewat **Play**. Untuk perubahan kontrol sentuh atau kamera, coba juga **Device Simulator** dalam mode portrait dan landscape.
5. Commit perubahan dengan pesan yang jelas, jalankan `git push -u origin fitur/nama-fitur`, lalu buka Pull Request.

## Pemeriksaan sebelum membuka Pull Request

Jalankan tes fisika biliar dari root repo.

```text
lune run tests/fisika.spec.luau
```

Jika memakai RGblox, jalankan `/rgblox:verify` untuk validasi proyek, pemeriksaan format, lint, analisis tipe, dan tes. Sertakan hasil cek yang dijalankan dan langkah playtest di deskripsi PR.

## Panduan commit

- Gunakan pesan deskriptif, contoh: `tambah sistem checkpoint di World 1`
- Satu commit = satu perubahan logis
- Jangan commit file lock (`*.rbxl.lock`) atau file sistem (`.DS_Store`)

## Review

- Gunakan diff file Luau di `src/` untuk review perubahan skrip.
- PR akan direview dari sisi gameplay, performa, dan konsistensi
- Untuk perubahan besar, jelaskan desain di deskripsi PR
