# Horas Tech

Tim pengembang perangkat lunak yang membangun aplikasi web, sistem informasi, automasi, dan infrastruktur operasional secara kolaboratif.

## Standar Kerja Organisasi

Semua repositori di bawah organisasi **Horas-Tech** mengikuti panduan bersama yang tersedia di repositori ini:

- **Panduan Kontribusi & Alur Branch:** [CONTRIBUTING.md](../CONTRIBUTING.md)
- **Template Pull Request:** [PULL_REQUEST_TEMPLATE.md](../PULL_REQUEST_TEMPLATE.md)
- **Template Issue:** [Bug Report](../ISSUE_TEMPLATE/bug_report.yml) · [Feature Request](../ISSUE_TEMPLATE/feature_request.yml)
- **Contoh Pemilik Kode:** [CODEOWNERS.example](../CODEOWNERS.example)

## Ringkasan Alur Branching

- **Aplikasi Tim / Klien (butuh QA & UAT):** `feat/*` atau `fix/*` → PR ke `staging` → PR ke `main` (produksi) + tag SemVer (`vX.Y.Z`).
- **Repo Utilitas / Dokumentasi / Situs Statis:** `feat/*` atau `fix/*` → PR ke `main`.
- **Perbaikan Darurat Produksi:** `hotfix/*` dari `main` → PR ke `main` → merge balik ke `staging`.
