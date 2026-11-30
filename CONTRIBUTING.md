# Panduan Kontribusi Horas-Tech

Standar bawaan untuk seluruh repositori di organisasi **Horas-Tech**. Jika suatu repositori memiliki berkas `CONTRIBUTING.md` sendiri (misalnya aturan migrasi DB atau perintah uji khusus), ikuti aturan spesifik di repositori tersebut bersama standar umum di bawah ini.

---

## 1. Alur Branch

Pilih salah satu model sesuai jenis repositori (cantumkan di `README.md` masing-masing repo):

### A. Two-Branch Flow — Aplikasi Tim / Klien (butuh QA & UAT)
```text
feat/* atau fix/*  ──(PR + CI + Review)──►  staging  ──(QA / UAT + PR)──►  main  ──►  produksi (tag vX.Y.Z)
```
- **`main`**: kode produksi yang stabil. Dilarang *direct push* dan *force push*.
- **`staging`**: tempat integrasi, QA, dan UAT sebelum naik ke `main`.
- Buat branch kerja pendek dari `staging` untuk setiap tiket/perubahan, lalu ajukan Pull Request ke `staging`.

### B. GitHub Flow — Utilitas, Dokumentasi, Landing Page, Tool Kecil
```text
feat/* atau fix/*  ──(PR + CI + Review)──►  main  ──►  deploy / rilis
```
- Dipakai bila tidak ada server staging terpisah dan `main` selalu siap deploy.

### C. Hotfix Darurat Produksi
```text
main ──► hotfix/<singkat> ──(PR + CI)──► main ──(merge balik)──► staging
```
- Cabangkan dari `main` agar fitur belum matang di `staging` tidak ikut naik.
- Setelah di-merge ke `main`, **wajib merge balik `main` ke `staging`** agar perbaikan tidak hilang pada rilis berikutnya.

---

## 2. Penamaan Branch & Strategi Merge

- Gunakan nama branch pendek dan deskriptif, lalu hapus branch setelah di-merge:
  - `feat/<slug>` — fitur baru
  - `fix/<slug>` — perbaikan bug
  - `hotfix/<slug>` — perbaikan darurat produksi
  - `refactor/<slug>`, `docs/<slug>`, `chore/<slug>`
- **Strategi Merge:**
  - `feat/*` → `staging` (atau `main` di GitHub Flow): gunakan **Squash and Merge** agar histori tetap rapi.
  - `staging` → `main`: gunakan **Create a Merge Commit** *(jangan di-squash)* supaya Git menjaga silsilah commit bersama dan tidak memicu konflik berulang di rilis berikutnya.

---

## 3. Pesan Commit & Kebersihan Repo

- Tulis pesan commit yang singkat dan manusiawi (Conventional Commits seperti `feat(auth): ...`, `fix(api): ...`, `docs: ...` atau bahasa Indonesia ringkas): jelaskan apa yang berubah, alasannya, dan hasil verifikasi nyata.
- **Rahasia:** jangan pernah commit `.env`, kata sandi, token, atau kunci API. Dokumentasikan variabel di `.env.example`.
- **Migrasi Basis Data:** jangan mengubah file migrasi yang sudah berjalan di produksi; selalu tambahkan migrasi baru.

---

## 4. Pull Request & Verifikasi

Sebelum membuka PR, pastikan di lokal sudah lolos:
1. Typecheck & lint (`tsc`, `eslint`, dsb. sesuai stack repo).
2. Unit / API test yang relevan (sertakan tes baru untuk fitur/bug yang diubah).
3. Cek tampilan UI di browser jika mengubah antarmuka (sertakan screenshot before/after di PR).

PR masuk ke `main` setelah CI hijau dan minimal **1 approval** dari reviewer lain.

---

## 5. Rilis & Versioning (SemVer)

Setiap merge produksi ke `main` ditandai dengan Git tag (`vMAJOR.MINOR.PATCH`):
- `v1.0.1` (*patch*): perbaikan bug / hotfix.
- `v1.1.0` (*minor*): fitur baru yang kompatibel ke belakang.
- `v2.0.0` (*major*): perubahan breaking pada API/skema.

```bash
git checkout main && git pull
git tag -a v1.1.0 -m "Release v1.1.0: ringkasan singkat"
git push origin v1.1.0
```

---

## 6. Checklist Inisialisasi Repo Baru

Saat membuat repositori proyek baru di organisasi **Horas-Tech**, siapkan sejak awal:

1. **Alur Branch:** tentukan di `README.md` apakah repo memakai *Two-Branch Flow* (`staging` → `main`) atau *GitHub Flow* (`feat/*` → `main`).
2. **Git Hooks Lokal:**
   - **Proyek JS/TS:** pasang `husky` + `@commitlint/cli` + `@commitlint/config-conventional`, tambah `"prepare": "husky"` di `package.json`, serta hook `.husky/commit-msg` dan `.husky/pre-commit` (blokir commit langsung ke `main`).
   - **Proyek non-JS/TS (Go, Python, Rust, dokumentasi, dll.):** salin folder [`.githooks/`](.githooks/) (`commit-msg` + `pre-commit`, *zero dependency*) ke root repo lalu aktifkan dengan `git config core.hooksPath .githooks` (atau gunakan `lefthook`).
3. **`.github/CODEOWNERS`:** salin dari [CODEOWNERS.example](CODEOWNERS.example), arahkan area sensitif (CI, Docker, migrasi DB, auth) ke `@Horas-Tech/tech-leads`.
4. **CI pada PR:** tambahkan `.github/workflows/ci.yml` yang menjalankan minimal `typecheck`, `lint`, dan `test` pada setiap Pull Request.
5. **Akses Team:** berikan akses `maintain` ke `@Horas-Tech/tech-leads` dan `push` (Write) ke `@Horas-Tech/developers` sesuai kebutuhan proyek.
