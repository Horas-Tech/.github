# Panduan Kontribusi Horas-Tech

Standar bawaan untuk seluruh repositori di organisasi **Horas-Tech**. Jika suatu repositori memiliki berkas `CONTRIBUTING.md` sendiri (misalnya aturan migrasi DB atau perintah uji khusus), ikuti aturan spesifik di repositori tersebut bersama standar umum di bawah ini.

**Memakai AI agent** (Claude Code, Codex, Gemini CLI, Cursor, dll.)? Pasang [`AGENTS.md`](AGENTS.md) sekali di aturan global agent-mu, supaya agent mengikuti aturan ini di semua repo Horas-Tech:
1. Clone repo ini, mis. `git clone https://github.com/Horas-Tech/.github.git ~/horas-tech-panduan`, lalu `git pull` sesekali agar ikut versi terbaru.
2. Tambahkan satu baris ke file aturan global agent: `~/.claude/CLAUDE.md` (Claude Code), `~/.codex/AGENTS.md` (Codex), `~/.gemini/GEMINI.md` (Gemini CLI), atau *Settings → Rules → User Rules* (Cursor):
   > Saat bekerja di repo github.com/Horas-Tech/*, baca dan ikuti ~/horas-tech-panduan/AGENTS.md beserta CONTRIBUTING.md di folder yang sama.

   Claude Code bisa langsung mengimpor isinya dengan baris `@~/horas-tech-panduan/AGENTS.md`.
3. Agent tetap alat bantu: kamu yang bertanggung jawab atas isi commit dan PR, dan merge tetap dikerjakan manusia.

---

## 1. Alur Branch

Pilih salah satu model sesuai jenis repositori (cantumkan di `README.md` masing-masing repo):

### A. Two-Branch Flow — Aplikasi Tim / Klien (butuh QA & UAT)
```text
feat/* atau fix/*  ──(PR + CI + Review)──►  staging  ──(QA / UAT + PR)──►  main  ──►  produksi (tag vX.Y.Z)
```
- **`main`**: kode produksi yang stabil. Tidak boleh *direct push* maupun *force push*; dijaga oleh `branch-guard` (lihat [bagian 8](#8-penegakan-aturan-di-github-free)).
- **`staging`**: tempat integrasi, QA, dan UAT sebelum naik ke `main`. Dijaga dengan aturan yang sama seperti `main`.
- Buat branch kerja pendek dari `staging` untuk setiap tiket/perubahan, lalu ajukan Pull Request ke `staging`.

### B. GitHub Flow — Utilitas, Dokumentasi, Landing Page, Tool Kecil
```text
feat/* atau fix/*  ──(PR + CI + Review)──►  main  ──►  deploy / rilis
```
- Dipakai bila tidak ada server staging terpisah dan `main` selalu siap deploy.

### C. Hotfix Darurat Produksi
```text
main ──► hotfix/<singkat> ──(PR + CI + review)──► main ──(PR merge balik)──► staging
```
- Cabangkan dari `main` agar fitur belum matang di `staging` tidak ikut naik: `git switch main && git pull && git switch -c hotfix/<singkat>`, lalu buka PR dengan base `main` (`gh pr create --base main`).
- PR hotfix di-merge dengan **Squash and Merge**, lalu diberi tag *patch* ([bagian 6](#6-rilis--versioning-semver)).
- Setelah masuk `main`, **wajib merge balik** agar perbaikan tidak hilang pada rilis berikutnya: buka PR dari `main` ke `staging` (halaman *Compare*, base `staging` ← compare `main`) dan merge dengan **Create a Merge Commit**.
- Tulis `Closes #n` di PR hotfix **dan** di PR merge balik. Branch default repo Two-Branch Flow adalah `staging`, jadi issue baru tertutup otomatis saat PR merge balik masuk.
- Repo GitHub Flow tidak punya `staging`: hotfix cukup PR `fix/*` biasa ke `main`.

### D. Pindah Alur di Repo yang Sudah Berjalan
Dikerjakan tech lead (perlu akses Settings repo). Kabari tim lebih dulu, karena branch asal untuk branch kerja ikut berubah.

**GitHub Flow → Two-Branch Flow** (repo mulai punya server uji atau tahap QA/UAT):
1. Buat branch `staging` dari `main` (menu branch → *View all branches* → *New branch*).
2. Settings → General → *Default branch* → ganti ke `staging`.
3. Hapus topic `github-flow` di bagian **About** bila ada, lalu perbarui alur di `README.md`.
4. PR yang masih terbuka ke `main` diganti tujuannya ke `staging` (tombol *Edit* di samping judul PR → pilih base).

**Two-Branch Flow → GitHub Flow** (repo tidak lagi butuh tahap uji):
1. Rilis isi `staging` dulu: PR `staging` → `main` dengan **Create a Merge Commit**.
2. PR yang masih terbuka ke `staging` diganti tujuannya ke `main`.
3. Settings → General → *Default branch* → ganti ke `main`.
4. Hapus branch `staging`, beri topic `github-flow`, lalu perbarui alur di `README.md`.

Jangan hapus `staging` sebelum langkah 1 dan 2: commit yang belum dirilis tidak ikut naik, dan PR yang masih mengarah ke `staging` ditutup GitHub.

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
  - `hotfix/*` → `main`: **Squash and Merge**; merge balik `main` → `staging`: **Create a Merge Commit**.
- Tombol merge GitHub mengingat cara yang terakhir kamu pakai. Baca tulisannya sebelum klik, dan ganti lewat panah di samping tombol bila tidak sesuai.

---

## 3. Pesan Commit & Kebersihan Repo

- Tulis pesan commit yang singkat dan manusiawi (Conventional Commits seperti `feat(auth): ...`, `fix(api): ...`, `docs: ...` atau bahasa Indonesia ringkas): jelaskan apa yang berubah, alasannya, dan hasil verifikasi nyata.
- **Rahasia:** jangan pernah commit `.env`, kata sandi, token, atau kunci API. Dokumentasikan variabel di `.env.example`.
- **Migrasi Basis Data:** jangan mengubah file migrasi yang sudah berjalan di server bersama (staging/produksi); selalu tambahkan migrasi baru lewat skrip resmi repo.

---

## 4. Alur Tugas: Issue → Draft PR → Review → Merge

Setiap pekerjaan berawal dari **GitHub issue**, supaya kebutuhan, diskusi, dan keputusannya tercatat di satu tempat (bukan tercecer di chat).

1. **Issue dibuat** (pakai template *Fitur* atau *Bug*): kebutuhan dari sisi pemakai, acuan, dan **kriteria selesai**. Diberi label dan di-*assign* ke pemegangnya.
2. **Pemegang mengonfirmasi** dengan komentar singkat di issue: "saya kerjakan", plus rencana bila akan dipecah ke beberapa PR.
3. **Branch dan draft PR sejak commit pertama**: `feat/<slug>` atau `fix/<slug>` dari `staging` (atau `main` di repo GitHub Flow), lalu buka **draft PR** walau baru sedikit, dengan `Closes #<nomor issue>` di deskripsinya.
4. **Push setiap hari** ke draft PR, supaya progres terlihat dan bisa dikomentari lebih awal. Draft tidak bisa di-merge dan belum memanggil reviewer.
5. **Ready for review** setelah CI hijau dan sudah dites sendiri. Workflow `request-review` memanggil tech lead.
6. **Tech lead me-review**: *Request changes* bila ada yang wajib diubah, *Approve* bila layak. Pakai tombol *Review changes* → *Request changes*, bukan komentar biasa: hanya itu yang mengembalikan kartu ke *In Progress*. Setelah diperbaiki, pembuat PR menekan *Re-request review* agar kartu kembali ke *In Review*.
7. **Merge ke `staging`** (squash) setelah approve dan CI hijau, oleh **pembuat PR atau reviewer**. Pembuat PR yang belum mau PR-nya di-merge (menunggu PR lain, perlu dikabarkan ke frontend, dsb.) memberi label **`terhambat`** dan menulis alasannya di deskripsi; selama label itu ada, reviewer tidak me-merge.
8. **Rilis `staging` → `main`** dilakukan tech lead/owner (merge commit, lalu tag versi).

```bash
git switch staging && git pull
git switch -c feat/nama-fitur
# ... commit pertama ...
git push -u origin feat/nama-fitur
gh pr create --draft --base staging --title "feat: ..." --body "Closes #34"
gh pr ready   # saat sudah siap direview
```

### Contoh komentar issue dan deskripsi PR

"saya kerjakan" dan `Closes #n` hanya **syarat minimum**: yang pertama menandai siapa pemegangnya, yang kedua dibaca cek `pr-issue`. Selebihnya tetap ditulis, karena tech lead dan anggota lain tidak bisa melihat isi kepalamu.

**Komentar saat mengambil issue.** Tulis apa yang dipahami dan rencananya, plus pertanyaan bila ada yang belum jelas:

```text
Saya kerjakan.
Rencana: jumlah latihan dihitung dari baris "- " lalu ditampilkan di judul, mis. "Daftar latihan (12)".
Tanya: angkanya diperbarui manual saja, atau perlu dihitung otomatis?
```

Setelah itu silakan berkomentar lagi kapan pun: pertanyaan, kabar progres, kendala, atau perubahan rencana. Semuanya ditulis di issue supaya tercatat. Kalau tidak sanggup melanjutkan, tulis "saya lepas" beserta alasannya, lalu hapus dirimu dari *Assignees*.

**Deskripsi PR.** Draft boleh dibuka hanya dengan `Closes #n`. Sebelum *Ready for review*, lengkapi template PR: apa yang berubah dan alasannya, cara mengecek, bukti (screenshot/output tes), dan pertanyaan untuk reviewer:

```text
## Ringkasan Perubahan
Menampilkan jumlah latihan di judul daftar, mis. "Daftar latihan (12)".
Angka diisi manual; kalau nanti perlu otomatis, dibuat issue terpisah.

Closes #65

## Bukti Verifikasi
- Cara cek: buka daftar-latihan.md, angka di judul sama dengan jumlah baris "- ".
- Tanya reviewer: format "(12)" atau "— 12 latihan" yang lebih jelas?
```

Aturan kecil `Closes #n`: tulis di **deskripsi**, bukan judul PR; kata yang dikenali GitHub `Closes`, `Fixes`, atau `Resolves` diikuti nomor issue; satu PR yang menutup beberapa issue menulis satu baris per issue.

> **Catatan `Closes #n`:** GitHub hanya menutup issue otomatis saat PR di-merge ke **branch default** repo. Repo Two-Branch Flow sebaiknya menjadikan `staging` branch default (Settings → General → Default branch), supaya PR otomatis mengarah ke `staging` dan issue tertutup begitu PR-nya masuk. Selama branch default masih `main`, tutup issue secara manual setelah PR masuk `staging`.

Pertanyaan dan perubahan rencana ditulis di issue atau PR, bukan hanya di chat.

**Berlaku untuk semua akun.** Akun owner, tech lead, atau role `admin`/`maintain` di repo tidak ditahan `branch-guard` (lihat bagian 8), tetapi tetap mengikuti alur di atas: tidak push langsung ke `staging`/`main`. Push langsung melewatkan CI dan review, dan issue-nya tidak tertutup otomatis. Pengecualiannya hanya hotfix darurat, dan itu pun dikabarkan di issue.

**Satu PR, satu topik.** Usahakan diff di bawah ±400 baris. Pekerjaan besar (mis. puluhan temuan audit) dipecah per tema menjadi beberapa PR atau sub-issue, supaya review-nya teliti dan PR yang bermasalah tidak menahan yang lain.

### Cara membuat issue

1. Buka repo → tab **Issues** → **New issue** → pilih template **Permintaan Fitur** (fitur baru, peningkatan, perbaikan hasil audit) atau **Laporan Bug** (ada yang error atau tidak sesuai).
2. **Judul** singkat dari sisi pemakai, mis. "Report bisa diedit setelah dikirim" atau "Logout gagal setelah login ulang di tab lain".
3. Isi form: masalah/kebutuhan dan siapa yang terdampak, garis besar solusi, dan **kriteria selesai** berupa daftar centang yang bisa dicek. Untuk bug: langkah mengulang, hasil yang diharapkan vs yang terjadi, dan screenshot/log (tanpa token atau sandi).
4. Panel kanan: **Assignees** (pemegang), **Labels** (`backend`/`frontend`, `bug`, dsb.), **Projects** → **Horas-Tech** bila belum otomatis masuk board.
5. Pekerjaan BE + FE: buat issue induk, lalu sub-issue **[BE]** dan **[FE]** lewat **Create sub-issue** di issue induk.
6. Kalau PR terlanjur dibuat tanpa issue: buat issue-nya sekarang, lalu tambahkan `Closes #<nomor>` di deskripsi PR.

### Board

Semua pekerjaan dipantau di board organisasi: **https://github.com/orgs/Horas-Tech/projects/1**. Kartunya **issue saja**: PR tampil sebagai tautan di kartu issue yang ditutupnya, jadi tidak ada kartu ganda. PR tanpa issue (Dependabot, rilis `staging` → `main`) dipantau tech lead dari tab *Pull requests* repo. Workflow *Auto-add to project* di board memakai filter `is:issue`.

| Kolom | Artinya | Pindahnya |
| :--- | :--- | :--- |
| **Backlog** | Ide atau tugas yang belum jelas, belum boleh diambil | Tech lead / PM |
| **Ready** | Kriteria selesai jelas, siap diambil | Otomatis saat issue masuk board |
| **In Progress** | Sudah ada pemegang dan draft PR | Otomatis saat PR menautkan issue, saat reviewer memilih *Request changes*, atau PR kembali ke draft (`board-status`) |
| **In Review** | PR sudah *Ready for review* | Otomatis saat *Ready for review* atau minta review ulang (`board-status`) |
| **Done** | PR sudah masuk `staging` | Otomatis saat PR di-merge |

Kartu fase dengan bar progres (label `fase`) adalah **issue induk**: yang diambil sub-issue **[BE]** / **[FE]**-nya. Ikon merah di kartu artinya *blocked by* issue lain.

Issue dari repo yang belum otomatis masuk board: buka issue → panel kanan **Projects** → pilih **Horas-Tech**. Filter berguna: `assignee:@me`, `repo:Horas-Tech/<nama-repo>`.

### Fitur backend + frontend

Satu fitur = issue induk dengan sub-issue **[BE]** dan **[FE]**; sub-issue FE ditandai *blocked by* sub-issue BE.

1. BE menulis **kontrak API** dulu (endpoint + contoh request/response JSON) di komentar issue atau draft PR dokumen API (contoh: `backend/docs/handover-api-for-frontend.md` di CTD).
2. FE ikut mengecek kontraknya; setelah sepakat, FE boleh menyiapkan tampilan.
3. PR BE masuk `staging` lebih dulu.
4. FE membuat branch dari `staging` setelah PR BE masuk (bukan dari branch BE), lalu PR FE menyusul. Bila terpaksa mulai dari branch BE, rebase ke `staging` setelah PR BE di-merge supaya commit BE tidak terbawa dua kali.
5. Fitur dicoba di server uji dengan beberapa role setelah keduanya masuk.

Isi issue yang tidak jelas atau tidak cocok dibahas di komentar issue, lalu isi issue diperbarui sesuai kesepakatan.

### Komunikasi

- Tidak perlu mengabari di grup setiap PR siap direview: *Ready for review* sudah memanggil tech lead lewat notifikasi GitHub.
- Pakai chat hanya bila mendesak (hotfix, memblokir orang lain) atau PR belum direview lebih dari 1 hari kerja: kirim tautan PR dan satu kalimat.
- Tech lead menyalakan notifikasi GitHub (mis. aplikasi GitHub Mobile) atau mengecek kolom **In Review** setiap pagi.

### Cara me-review (tech lead)

1. Tab **Files changed**: centang **Viewed** per file; saat ada commit baru hanya yang berubah yang ditampilkan.
2. Komentar per baris lewat tombol **+**; perbaikan kecil pakai **Insert a suggestion** supaya penulis tinggal *Commit suggestion*.
3. **Review changes** → *Request changes* (wajib diubah), *Approve* (layak merge), atau *Comment* (hanya bertanya).
4. Sebelum approve, cek: CI hijau; PR menautkan issue dan memenuhi kriteria selesai; screenshot untuk perubahan tampilan; migrasi baru + ERD/DBML diperbarui bila skema berubah; tidak ada secret atau `.env`.
5. Jangan approve PR yang ikut kamu tambahi kodenya; minta tech lead lain.

---

## 5. Pull Request & Verifikasi

Sebelum membuka PR, pastikan di lokal sudah lolos:
1. Typecheck & lint (`tsc`, `eslint`, dsb. sesuai stack repo).
2. Unit / API test yang relevan (sertakan tes baru untuk fitur/bug yang diubah).
3. Cek tampilan UI di browser jika mengubah antarmuka (sertakan screenshot before/after di PR).

PR boleh di-merge (ke `staging` maupun `main`) setelah CI hijau dan minimal **1 approval** dari reviewer selain penulis PR. Untuk anggota `developers`, aturan approval ini ditegakkan `branch-guard`: merge tanpa approval dibatalkan otomatis. Tech lead secara teknis bisa merge tanpa approval, tetapi tetap minta review kecuali hotfix darurat.

### PR dari bot (Dependabot)

PR berjudul `chore(deps): bump ...` dari `dependabot[bot]` dibuat otomatis oleh GitHub saat ada versi baru library yang menambal celah keamanan. Isinya hanya perubahan versi di `package.json` dan lockfile.

- Tech lead yang menanganinya, tidak perlu issue.
- Dengan `.github/dependabot.yml` dari [contoh organisasi](dependabot.example.yml), PR bot digabung per folder: `keamanan` dan `minor-patch` (bulanan). Versi major tidak dibuatkan PR rutin; workflow [`cek-versi-major`](workflow-templates/cek-versi-major.yml) membuka issue pengingat tiap 3 bulan berisi daftarnya; tech lead memilih yang dikerjakan sebagai issue yang dikerjakan bertahap, satu library satu PR. Peringatan dan tambalan keamanan tetap muncul walau tambalannya ada di versi major.
- Versi *patch*/*minor* dengan CI hijau: cek sekilas changelog di deskripsi PR, approve, lalu merge (squash).
- Versi *major* atau CI merah: jangan langsung merge. Buat issue, tes di lokal, perbaiki kode yang terdampak.
- Biarkan saja PR yang tidak relevan: Dependabot menutupnya sendiri bila sudah tidak diperlukan, atau komentari `@dependabot ignore this major version` untuk menolaknya. Bila banyak PR menumpuk, lebih baik satu issue "perbarui dependensi" daripada merge satu per satu tanpa tes.

---

## 6. Rilis & Versioning (SemVer)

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

## 7. Checklist Inisialisasi Repo Baru

Yang **otomatis** dikerjakan [`sync-team-access`](.github/workflows/sync-team-access.yml) (dipicu [webhook organisasi](webhook/README.md) saat repo dibuat: akses team dalam 1 menit, sisanya sekitar 16 menit kemudian; jadwal tiap 5 menit hanya cadangan karena bisa tertunda berjam-jam):
- akses team `@Horas-Tech/tech-leads` (`maintain`), `@Horas-Tech/developers` (`push`), dan `@Horas-Tech/pm` (`triage`: kelola issue, label, assignee, dan board tanpa bisa push kode; developer yang merangkap PM tidak perlu masuk team ini);
- `.github/workflows/branch-guard.yml` di `main` dan `staging` (repo kosong menyusul setelah commit pertama).

Untuk repo yang dibuat **mulai 08/12/2026**, setelah repo berumur 15 menit dan punya commit pertama, [`siapkan-repo`](scripts/siapkan-repo.sh) (bagian dari `sync-team-access`) juga mengerjakan, sekali per repo:
- workflow `pr-issue`, `board-status`, `request-review`, dan `delete-merged-branch` dipasang di branch default;
- **Two-Branch Flow sebagai bawaan:** branch `staging` dibuat dari `main` lalu dijadikan branch default. Repo tool kecil atau dokumentasi tanpa server uji diberi topic **`github-flow`** dalam 15 menit pertama (ikon gerigi di bagian **About** halaman repo → Topics; repo kosong belum menampilkan About, jadi buat repo dengan README), supaya tetap memakai `main` saja. Kalau topic terlambat dipasang, kembalikan branch default ke `main` dan hapus `staging`;
- variabel `REVIEWERS` diisi anggota team tech-leads, dan secret `PROJECT_TOKEN` disalin dari repo `.github`;
- satu **issue "Persiapan repo: lengkapi standar Horas-Tech"** untuk tech lead, berisi daftar centang langkah manual di bawah. Langkah itu tergantung stack, jadi tidak diotomatiskan.

Repo yang dibuat sebelum tanggal itu tidak disentuh; lengkapi manual dengan daftar di bawah.

Yang otomatis dikerjakan [`sync-labels`](.github/workflows/sync-labels.yml) (harian): label standar dari [`labels.json`](labels.json) serta Dependabot alerts dan security updates.

Yang **disiapkan manual** (repo baru: ikuti issue checklist; langkah bertanda *otomatis* cukup dicek):

1. **Alur Branch:** tulis di `README.md` apakah repo memakai *Two-Branch Flow* (`staging` → `main`) atau *GitHub Flow* (`feat/*` → `main`). Untuk Two-Branch Flow, `staging` dibuat dari `main` dan dijadikan branch default (*otomatis* untuk repo baru).
2. **Git Hooks Lokal:**
   - **Proyek JS/TS:** pasang `husky` + `@commitlint/cli` + `@commitlint/config-conventional`, tambah `"prepare": "husky"` di `package.json`, serta hook `.husky/commit-msg` dan `.husky/pre-commit` (blokir commit langsung ke `main` dan `staging`).
   - **Proyek non-JS/TS (Go, Python, Rust, dokumentasi, dll.):** salin folder [`.githooks/`](.githooks/) (`commit-msg` + `pre-commit`, *zero dependency*) ke root repo lalu aktifkan dengan `git config core.hooksPath .githooks` (atau gunakan `lefthook`).
3. **Workflow dari template organisasi:** buka tab **Actions → New workflow**, bagian *By Horas-Tech*. Untuk repo baru, yang tersisa hanya CI dan `cek-versi-major`; sisanya *otomatis*:
   - **CI** (`ci-pnpm` atau `ci-bun`): minimal `typecheck`, `lint`, dan `test` pada setiap Pull Request;
   - **request-review** (*otomatis*): lalu isi variabel repo `REVIEWERS` (Settings → Secrets and variables → Actions → Variables) dengan akun tech lead;
   - **cek-versi-major**: pengingat tiga bulanan versi major baru (repo pnpm);
   - **pr-issue** (*otomatis*): tanda merah pada PR yang belum menautkan issue (`Closes #n`); PR bot dan PR rilis dikecualikan;
   - **board-status** (*otomatis*): issue baru masuk board, lalu kartunya pindah ke *In Review* saat PR siap direview dan kembali ke *In Progress* saat diminta perubahan. Butuh secret **repo** `PROJECT_TOKEN` (di GitHub Free, repo privat tidak bisa membaca secret organisasi): satu *fine-grained token* milik owner, *Resource owner* Horas-Tech, *Repository access* semua repo dengan izin **Issues** dan **Pull requests** *Read*, serta izin organisasi **Projects** *Read and write*; nilai yang sama diisi di tiap repo (Settings → Secrets and variables → Actions), dan juga di repo `.github` supaya disalin otomatis ke repo baru;
   - **delete-merged-branch** (*otomatis*): dan biarkan setelan *Automatically delete head branches* **mati** (setelan itu ikut menghapus `staging`). Workflow ini dibaca dari branch tujuan PR, jadi harus ada di `staging` **dan** `main`. Di repo lama, pasang lewat PR ke `staging`; workflow itu ikut naik ke `main` pada rilis berikutnya, dan sampai saat itu branch hotfix dihapus manual.
4. **`.github/CODEOWNERS`:** salin dari [CODEOWNERS.example](CODEOWNERS.example), arahkan area sensitif (CI, Docker, migrasi DB, auth) ke `@Horas-Tech/tech-leads`.
5. **Board:** tambahkan repo ke board [Horas-Tech](https://github.com/orgs/Horas-Tech/projects/1), lalu pecah rencana jadi issue (satu issue besar per fase, tugas kecil sebagai *sub-issue*, *milestone* bila ada target tanggal). Issue fondasi (struktur repo, CI, skrip dev, akun bawaan) dikerjakan tech lead sebelum tim mulai.
6. **Dependabot:** salin [dependabot.example.yml](dependabot.example.yml) ke `.github/dependabot.yml` dan sesuaikan `directories`. Tambalan keamanan digabung satu PR per folder, pembaruan minor/patch sebulan sekali, versi major tidak dibuatkan PR rutin.
7. **`CONTRIBUTING.md` repo** (opsional): cukup berisi hal khusus repo itu (perintah dev, port, migrasi). Aturan umum mengikuti dokumen ini.

---

## 8. Penegakan Aturan di GitHub Free

Organisasi memakai paket **GitHub Free**: *branch protection* dan *ruleset* tidak tersedia untuk repo privat, dan CODEOWNERS tidak otomatis meminta review. Penggantinya berlapis:

| Lapisan | Mencegah | Bisa dilewati? |
| :--- | :--- | :--- |
| Hook lokal (`husky` / `.githooks`) | commit langsung ke `main`/`staging`, pesan commit tidak sesuai format | ya, dengan `--no-verify` |
| **`branch-guard`** (server, GitHub Actions) | push langsung, *force push*, dan merge PR tanpa approval ke `main`/`staging`; PR fitur yang masuk `staging` tanpa *Squash and merge* | oleh owner org, `tech-leads`, dan role `admin`/`maintain` di repo; mereka tetap wajib lewat PR (bagian 4) |
| `request-review` | PR terlewat tanpa reviewer | — |
| `pr-issue` | PR tanpa issue (pekerjaan tidak tercatat di board) | ya: hanya tanda merah, reviewer menahan approve sampai issue ditautkan |
| Ruleset asli (repo **publik**: `.github`, `museum-perkebunan-indonesia`) | push langsung, *force push*, dan hapus `main`/`staging` ditolak GitHub sebelum terjadi; merge wajib 1 approval | owner org kapan saja; `tech-leads` hanya lewat PR (boleh merge tanpa approval) |

Cara kerja `branch-guard`: setiap push ke `main`/`staging` diperiksa. Bila tidak berasal dari PR yang punya minimal 1 approval (dan pelakunya bukan owner, tech lead, atau `admin`/`maintain` repo), perubahan itu **dibatalkan otomatis** dengan commit `revert:` (atau branch dikembalikan ke posisi sebelumnya untuk *force push*), lalu dibuat issue yang menandai pelaku dan `@Horas-Tech/tech-leads`. Commit aslinya tidak hilang; cara mengajukannya ulang lewat PR tertulis di issue tersebut.

Khusus `staging`, PR dari branch selain `main` wajib di-merge dengan **Squash and merge** (bagian 4). Merge commit atau *rebase and merge* ke `staging` dibatalkan dengan cara yang sama untuk anggota biasa; untuk owner, tech lead, dan `admin`/`maintain` tidak dibatalkan tetapi dilaporkan lewat issue. Back-merge `main` → `staging` setelah hotfix tetap memakai merge commit dan tidak diperiksa.

Batasannya, karena pemeriksaan terjadi **sesudah** push:
- tombol *Merge* tetap bisa diklik; pembatalan baru terjadi beberapa detik kemudian;
- workflow lain yang terpicu push yang sama (mis. build image di `main`) bisa sempat berjalan. Jalankan ulang workflow tersebut setelah pembatalan bila perlu;
- penghapusan branch `staging` tidak dicegah;
- repo yang sengaja tidak dijaga diberi topic `no-branch-guard`.

Pemeliharaan: `sync-team-access` memakai secret `ORG_ADMIN_TOKEN` (PAT owner org, scope `admin:org`, `repo`, `workflow`). Workflow itu membuka issue di repo ini 14 hari sebelum token kedaluwarsa.

---

## 9. Standar Teknis Umum

- **Package manager:** proyek Node/TypeScript memakai `pnpm` (kecuali repo yang memang berbasis Bun). Jangan commit `package-lock.json` atau `yarn.lock` di repo `pnpm`.
- **Port lokal:** pakai port bawaan layanan (PostgreSQL 5432, Redis 6379, MySQL 3306, API 3000, Vite 5173, dst.). Kalau sudah terpakai, naik satu (5432 → 5433 → …), bukan angka acak. Skrip dev sebaiknya mencari port kosong sendiri dan menampilkan alamat lengkapnya di log.
- **Kredensial bersama** (DB staging, token, akun uji) dibagikan lewat jalur privat, tidak lewat repo, issue, atau grup chat terbuka.
- **Data uji dan contoh** memakai nama berbasis peran (`user-admin1`, `user-operator1`), bukan nama orang atau klien sungguhan.
- **CI merah tidak di-merge.** Jangan mematikan atau melewati pemeriksaan agar CI hijau; perbaiki penyebabnya atau diskusikan di PR.
