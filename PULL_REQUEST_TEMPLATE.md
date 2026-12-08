## Ringkasan Perubahan
<!-- Jelaskan singkat apa yang berubah dan alasannya. -->

Closes #<!-- nomor issue -->


## Jenis Perubahan
- [ ] `feat`: Fitur baru
- [ ] `fix`: Perbaikan bug
- [ ] `hotfix`: Perbaikan darurat produksi
- [ ] `refactor`: Perbaikan struktur kode tanpa mengubah perilaku
- [ ] `docs` / `chore`: Dokumentasi, konfigurasi, atau CI/CD

## Bukti Verifikasi
<!-- Tempel screenshot before/after untuk perubahan UI, atau ringkasan output test/typecheck untuk backend -->
- **Before:**
- **After:**
- **Perintah uji yang dijalankan:**

## Migrasi Database / Perubahan Env (jika ada)
- [ ] Tidak ada perubahan skema DB atau `.env`
- [ ] Ada migrasi baru / variabel `.env.example` baru (jelaskan nomor migrasi dan sifatnya di bawah):

## Risiko Merge & Rollback
- **Door:** `two-way` (mudah di-rollback) / `one-way` (migrasi destruktif / hapus data)
- **Dampak / Blast radius:**

## Checklist
- [ ] PR menautkan issue (`Closes #n`); draft PR dibuka sejak commit pertama
- [ ] Deskripsi menjelaskan apa yang berubah, alasannya, dan cara mengeceknya (bukan hanya `Closes #n`)
- [ ] Branch dibuat dari target yang benar: `staging` untuk fitur/fix di repo Two-Branch Flow, `main` untuk repo GitHub Flow dan untuk hotfix
- [ ] Typecheck, lint, dan test lolos di lokal
- [ ] Tidak ada kredensial, token, atau file `.env` yang ikut ter-commit
- [ ] Jika ini `hotfix` ke `main`, sudah/akan di-merge balik ke `staging`
- [ ] Ada minimal 1 approval dari reviewer lain sebelum merge (merge tanpa approval oleh `developers` dibatalkan otomatis oleh `branch-guard`)
