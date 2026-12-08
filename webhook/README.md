# Webhook repo baru

Saat repo dibuat (atau dipindahkan) ke organisasi Horas-Tech, webhook organisasi mengirim event ke Cloudflare Worker [`repo-baru.js`](repo-baru.js). Worker memicu workflow [`sync-team-access`](../.github/workflows/sync-team-access.yml) dengan input `repo`. Hasilnya:

- akses team (tech-leads, developers, pm) diberikan dalam sekitar 1 menit;
- sekitar 16 menit kemudian repo disiapkan (`staging`, workflow standar, issue checklist). Jeda ini memberi waktu untuk memasang topic `github-flow`.

Jadwal tiap 5 menit di workflow tetap ada sebagai cadangan, tapi GitHub bisa menundanya berjam-jam.

```
Create repository ──► webhook organisasi ──► Cloudflare Worker ──► workflow_dispatch sync-team-access (repo=<nama>)
```

## Yang dibutuhkan

| Bagian | Di mana | Isi |
|---|---|---|
| Secret webhook | Worker (`WEBHOOK_SECRET`) dan webhook organisasi | string acak 64 karakter, sama di keduanya |
| Token dispatch | Worker (`GH_TOKEN`) | fine-grained PAT owner organisasi: hanya repo `Horas-Tech/.github`, izin **Actions: Read and write** |
| Worker | akun Cloudflare | kode `repo-baru.js` |

Token ini hanya bisa menjalankan workflow di repo `.github`. Request ke Worker tanpa tanda tangan secret yang benar ditolak (401).

## Pemasangan (owner organisasi)

Urutannya penting: perubahan workflow (input `repo`) harus sudah ada di `main` sebelum Worker dipasang.

### 1. Buat secret webhook

Di Git Bash:

```bash
openssl rand -hex 32
```

Salin hasilnya ke catatan sementara. Dipakai di langkah 3 dan 4, lalu hapus catatannya.

### 2. Buat fine-grained PAT

1. Buka https://github.com/settings/personal-access-tokens/new
2. **Token name:** `horas-tech-repo-baru`. **Resource owner:** `Horas-Tech`. **Expiration:** 1 tahun (catat tanggalnya di kalender).
3. **Repository access:** *Only select repositories* → pilih `Horas-Tech/.github`.
4. **Permissions → Repository permissions → Actions:** *Read and write*. Metadata otomatis *Read-only*. Izin lain biarkan *No access*.
5. **Generate token**, salin (diawali `github_pat_`).
6. Kalau organisasi mewajibkan persetujuan token: buka https://github.com/organizations/Horas-Tech/settings/personal-access-token-requests lalu setujui.

### 3. Pasang Cloudflare Worker

1. Masuk https://dash.cloudflare.com → **Workers & Pages** → **Create** → **Start with Hello World!**
2. Nama: `horas-tech-repo-baru` → **Deploy**.
3. **Edit code**: hapus isi `worker.js`, tempel seluruh isi [`repo-baru.js`](repo-baru.js) → **Deploy**.
4. Kembali ke halaman Worker → **Settings → Variables and Secrets → Add**:
   - Type **Secret**, name `WEBHOOK_SECRET`, value dari langkah 1;
   - Type **Secret**, name `GH_TOKEN`, value dari langkah 2.
   Lalu **Deploy**.
5. Salin alamat Worker di bagian **Domains & Routes**, bentuknya `https://horas-tech-repo-baru.<akun>.workers.dev`.
6. Cek cepat: buka alamat itu di browser. Jawaban `hanya POST` berarti Worker hidup.

### 4. Pasang webhook organisasi

1. Buka https://github.com/organizations/Horas-Tech/settings/hooks/new
2. **Payload URL:** alamat Worker. **Content type:** `application/json`. **Secret:** dari langkah 1. **SSL verification:** Enable.
3. **Which events:** *Let me select individual events* → centang **Repositories** saja (hapus centang *Pushes*).
4. **Active** tercentang → **Add webhook**.
5. Buka webhook itu → tab **Recent Deliveries**: event `ping` harus berstatus 200 dengan isi `pong`. Status 401 berarti secret di Worker dan webhook tidak sama.

### 5. Uji

1. Buat repo uji Private dengan README, misalnya `uji-webhook`.
2. **Recent Deliveries:** event `repository` berstatus 200, isi `sync-team-access dipicu untuk uji-webhook`.
3. **Actions** repo `.github`: ada run *Sync Team Repo Access* dengan job *Akses team untuk repo baru*. Dalam 1 menit, repo uji sudah punya akses team (Settings → Collaborators and teams).
4. Sekitar 16 menit kemudian: branch default repo uji menjadi `staging` dan ada issue "Persiapan repo".
5. Hapus repo uji, lalu hapus kartu issue-nya dari board.

## Kalau bermasalah

| Gejala | Penyebab | Perbaikan |
|---|---|---|
| Delivery 401 | secret beda | samakan `WEBHOOK_SECRET` di Worker dan webhook |
| Delivery 502 `dispatch gagal 401/403` | `GH_TOKEN` salah, kedaluwarsa, atau belum disetujui | buat PAT baru (langkah 2), ganti secret Worker, lalu **Redeliver** |
| Delivery 502 `dispatch gagal 422` | workflow di `main` belum punya input `repo` | merge perubahan workflow dulu |
| Delivery 202 `diabaikan` | event lain, atau repo `.github` | normal |

Selama Worker bermasalah, repo baru tetap disiapkan oleh jadwal cadangan, hanya lebih lambat. Tech lead juga bisa menjalankan *Sync Team Repo Access* manual dari tab Actions.
