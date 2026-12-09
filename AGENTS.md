# Aturan untuk AI agent di repo Horas-Tech

Berlaku saat agent (Claude Code, Codex, Gemini CLI, Cursor, Copilot, dll.) bekerja di repo `github.com/Horas-Tech/*`. Cek dengan `git remote get-url origin`; repo lain tidak terikat aturan ini.

Sumber lengkapnya [CONTRIBUTING.md](CONTRIBUTING.md). Kalau repo punya `CONTRIBUTING.md` atau `AGENTS.md` sendiri, baca juga; aturan khusus repo itu yang menang untuk hal teknis repo (perintah dev, port, migrasi).

## Wajib

1. **Jangan pernah commit atau push langsung ke `main` atau `staging`.** Buat branch `feat/<slug>`, `fix/<slug>`, `docs/<slug>`, `chore/<slug>`, atau `refactor/<slug>` dari branch default repo (`gh repo view --json defaultBranchRef`): `staging` di repo Two-Branch Flow, `main` di repo GitHub Flow.
2. **Setiap pekerjaan berawal dari issue.** Cari sendiri dulu, jangan menebak nomor:
   - issue yang sudah ditugaskan ke manusianya: `gh issue list --assignee @me`;
   - issue yang cocok dengan pekerjaannya: `gh issue list --search "<kata kunci>"`, atau kolom **Ready** di board yang belum punya pemegang.

   Tunjukkan yang cocok, lalu **biarkan manusia memilih** issue yang diambil. Setelah dipilih, assign ke manusianya dan tulis komentar "saya kerjakan" di issue. Jangan mengambil issue yang sudah dipegang orang lain. Kalau tidak ada yang cocok, usulkan judul dan isi issue baru, lalu buat setelah disetujui.
3. **Draft PR sejak commit pertama**, base branch default, dengan `Closes #<nomor>` di deskripsi (bukan di judul). Sebelum *Ready for review*, lengkapi template PR: apa yang berubah dan alasannya, cara mengecek, bukti (output tes atau screenshot).
4. **Jalankan pengecekan repo sebelum push**: typecheck, lint, dan tes yang relevan. Tambahkan tes untuk fitur atau bug yang diubah. Laporkan hasil sebenarnya, termasuk yang gagal.
5. **Pesan commit singkat** gaya Conventional Commits (`feat(auth): ...`, `fix(api): ...`, `docs: ...`) atau bahasa Indonesia ringkas: apa yang berubah dan alasannya.
6. **Satu PR, satu topik**, usahakan diff di bawah ±400 baris. Pekerjaan besar dipecah jadi beberapa PR atau sub-issue.

7. **Bahasa:** issue, deskripsi PR, dan komentar ditulis dalam bahasa Indonesia mengikuti template repo; istilah teknis boleh tetap bahasa Inggris.

## Urutan kerja dan perintahnya

| Tahap | Perintah | Catatan |
| :--- | :--- | :--- |
| Mulai | `git switch <default> && git pull && git switch -c feat/<slug>` | Selalu dari branch default terbaru. |
| Draft PR | `gh pr create --draft --base <default> --title "feat: ..." --body "Closes #<n>"` | Setelah commit pertama di-push. |
| Siap review | `gh pr ready <pr>` | Setelah pengecekan lokal lulus, template PR lengkap, dan manusia setuju. Board pindah sendiri. |
| CI merah | `gh pr checks <pr>`, lalu `gh run view <run-id> --log-failed` | Perbaiki penyebabnya dan push lagi. Jangan mematikan tes atau lint supaya hijau. |
| Diminta perubahan | `gh pr view <pr> --comments` dan komentar per baris di `gh api repos/<owner>/<repo>/pulls/<pr>/comments` | Kerjakan tiap poin, balas komentarnya, push, lalu minta review ulang ke reviewer yang sama. |
| Tertinggal dari branch default | `git fetch && git rebase origin/<default>` | Force push hanya ke branch kerja sendiri, dengan `--force-with-lease`. |

Kartu board berpindah otomatis lewat workflow `board-status`; agent tidak memindahkan kartu dengan tangan.

## Dilarang

- Merge atau approve PR, termasuk PR sendiri, dan memakai `gh pr merge --admin`. Merge dikerjakan manusia setelah CI hijau dan ada 1 approval.
- `--no-verify`, `--force` / `--force-with-lease` ke `main`/`staging`, atau menghapus `main`/`staging`.
- Meng-commit `.env`, kata sandi, token, atau kunci API. Variabel baru didokumentasikan di `.env.example`.
- Mengubah file migrasi database yang sudah ada. Perubahan skema selalu lewat migrasi baru dengan skrip resmi repo.
- Mengubah `.github/workflows/`, CODEOWNERS, atau setelan repo kecuali issue-nya memang meminta itu.
- Menempelkan token, kata sandi, isi `.env`, atau data pribadi pemakai ke issue, PR, komentar, atau log yang dibagikan.
- Merge PR Dependabot atau PR rilis `staging` → `main`; itu tugas tech lead.
- Mencari jalan memutar saat ditahan aturan (`branch-guard` membatalkan push, `pr-issue` merah, hook menolak commit). Berhenti, jelaskan ke manusia apa yang terjadi, dan tunggu keputusannya.

## Kasus khusus

- **Fitur backend + frontend:** tulis kontrak API (endpoint, contoh request/response) dulu. Branch FE dibuat dari `staging` setelah PR BE masuk, bukan dari branch BE.
- **Hotfix produksi** (hanya bila manusia memintanya): branch `hotfix/<slug>` dari `main`, PR ke `main` dengan `Closes #n`. Setelah di-merge, buka PR merge balik `main` → `staging`, juga dengan `Closes #n`. Merge PR hotfix memakai Squash, merge balik memakai merge commit, dan keduanya dikerjakan manusia.
- **Repo baru atau pindah alur branch:** pekerjaan tech lead, ikuti CONTRIBUTING bagian 1D dan 7. Agent tidak mengubah branch default atau topic repo.
