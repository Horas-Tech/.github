#!/usr/bin/env bash
# Menyiapkan repo Horas-Tech yang baru dibuat supaya langsung mengikuti CONTRIBUTING, siapa pun pembuatnya.
# Dipanggil sync-team-access setiap 5 menit. Hanya repo yang dibuat mulai SEJAK, berumur minimal 15 menit (waktu
# untuk memasang topic `github-flow` dari About), belum diarsipkan,
# dan sudah punya commit; repo lama tidak disentuh. Sekali per repo: penandanya issue checklist yang dibuat di akhir.
#
#   1. workflow standar (pr-issue, board-status, request-review, delete-merged-branch) dipasang di branch default
#      dalam satu commit, hanya yang belum ada;
#   2. Two-Branch Flow (bawaan): branch staging dibuat dari branch default lalu dijadikan default.
#      Repo bertopic `github-flow` (tool kecil, dokumentasi) dilewati dan tetap memakai main;
#   3. variabel REVIEWERS diisi anggota team tech-leads bila belum ada;
#   4. secret PROJECT_TOKEN disalin bila tersedia di repo .github;
#   5. issue checklist untuk yang harus disiapkan manual sesuai stack (CI, hooks, CODEOWNERS, Dependabot).
#
# Variabel: GH_TOKEN (PAT owner: admin:org, repo, workflow), ORG, SEJAK (YYYY-MM-DD), BATAS (repo yang dibuat
#           sesudah waktu ISO ini ditunda; bawaan 15 menit lalu), TEMPLATES (folder
#           workflow-templates), PROJECT_TOKEN (opsional), DRY_RUN=1 untuk hanya menampilkan rencana.
set -uo pipefail

JUDUL="Persiapan repo: lengkapi standar Horas-Tech"
WORKFLOWS="pr-issue board-status request-review delete-merged-branch"
DRY_RUN="${DRY_RUN:-0}"

command -v jq >/dev/null || { echo "::error::jq tidak ditemukan."; exit 1; }

# DRY_RUN: tampilkan perintah (ke stderr, karena keluaran perintah aslinya dibuang) tanpa menjalankannya.
jalankan() { if [ "$DRY_RUN" = "1" ]; then echo "  DRY_RUN: $*" >&2; else "$@"; fi; }

# Pasang file workflow yang belum ada dalam satu commit (Git Data API), supaya riwayat repo tetap rapi.
pasang_workflow() {
  local repo="$1" branch="$2" entries="[]" ada f
  for w in $WORKFLOWS; do
    f=".github/workflows/$w.yml"
    gh api "repos/$ORG/$repo/contents/$f?ref=$branch" >/dev/null 2>&1 && continue
    entries="$(jq --arg p "$f" --rawfile c "$TEMPLATES/$w.yml" '. + [{path: $p, mode: "100644", type: "blob", content: $c}]' <<<"$entries")"
  done
  ada="$(jq -r '[.[].path | sub(".github/workflows/"; "")] | join(", ")' <<<"$entries")"
  if [ "$ada" = "" ]; then echo "  workflow standar sudah lengkap"; return 0; fi
  if [ "$DRY_RUN" = "1" ]; then echo "  DRY_RUN: pasang $ada di $branch"; return 0; fi
  local head tree baru commit
  head="$(gh api "repos/$ORG/$repo/git/ref/heads/$branch" --jq .object.sha)" || return 1
  tree="$(gh api "repos/$ORG/$repo/git/commits/$head" --jq .tree.sha)" || return 1
  baru="$(jq -n --arg b "$tree" --argjson t "$entries" '{base_tree: $b, tree: $t}' | gh api "repos/$ORG/$repo/git/trees" --input - --jq .sha)" || return 1
  commit="$(jq -n --arg t "$baru" --arg p "$head" --arg m "ci: pasang workflow standar dari Horas-Tech/.github" \
    '{message: $m, tree: $t, parents: [$p]}' | gh api "repos/$ORG/$repo/git/commits" --input - --jq .sha)" || return 1
  gh api -X PATCH "repos/$ORG/$repo/git/refs/heads/$branch" -f sha="$commit" >/dev/null || return 1
  echo "  terpasang di $branch: $ada"
}

reviewers="$(gh api "orgs/$ORG/teams/tech-leads/members" --jq '[.[].login] | join(",")' 2>/dev/null || true)"

BATAS="${BATAS:-$(date -u -d '15 minutes ago' +%Y-%m-%dT%H:%M:%SZ)}"
export SEJAK BATAS
gh api "orgs/$ORG/repos" --paginate --jq '.[]
  | select(.archived | not) | select(.name != ".github") | select(.created_at >= env.SEJAK and .created_at <= env.BATAS)
  | "\(.name) \(.default_branch) \(.has_issues) \((.topics // []) | index("github-flow") != null)"' |
while read -r repo default issues githubflow; do
  # Repo kosong: tunggu commit pertama.
  gh api "repos/$ORG/$repo/branches/$default" >/dev/null 2>&1 || { echo "$repo: belum ada commit, dilewati."; continue; }
  if [ "$issues" != "true" ]; then
    echo "::warning::$repo: fitur Issues mati, repo tidak disiapkan otomatis. Nyalakan Issues di Settings."
    continue
  fi
  # REST, bukan search: indeks pencarian bisa tertinggal dan membuat issue ganda di putaran berikutnya.
  sudah="$(gh api "repos/$ORG/$repo/issues?state=all&per_page=100" --paginate --jq ".[] | select(.title == \"$JUDUL\") | .number" 2>/dev/null | head -1)"
  [ -z "$sudah" ] || continue
  echo "$repo: menyiapkan (branch default $default, github-flow=$githubflow)"

  pasang_workflow "$repo" "$default" || echo "::warning::$repo: gagal memasang workflow standar."

  alur="Two-Branch Flow (\`feat/*\` → \`staging\` → \`main\`)"
  if [ "$githubflow" = "true" ]; then
    alur="GitHub Flow (\`feat/*\` → \`main\`), karena repo ini bertopic \`github-flow\`"
  elif [ "$default" != "staging" ]; then
    if ! gh api "repos/$ORG/$repo/branches/staging" >/dev/null 2>&1; then
      head="$(gh api "repos/$ORG/$repo/git/ref/heads/$default" --jq .object.sha)"
      jalankan gh api -X POST "repos/$ORG/$repo/git/refs" -f ref=refs/heads/staging -f sha="$head" >/dev/null \
        && echo "  branch staging dibuat dari $default"
    fi
    jalankan gh api -X PATCH "repos/$ORG/$repo" -f default_branch=staging >/dev/null && echo "  branch default: staging"
  fi

  if [ -n "$reviewers" ] && ! gh variable list -R "$ORG/$repo" --json name --jq '.[].name' 2>/dev/null | grep -qx REVIEWERS; then
    jalankan gh variable set REVIEWERS -R "$ORG/$repo" --body "$reviewers" && echo "  REVIEWERS: $reviewers"
  fi

  token_ada=false
  if gh secret list -R "$ORG/$repo" --json name --jq '.[].name' 2>/dev/null | grep -qx PROJECT_TOKEN; then
    token_ada=true
  elif [ -n "${PROJECT_TOKEN:-}" ]; then
    jalankan gh secret set PROJECT_TOKEN -R "$ORG/$repo" --body "$PROJECT_TOKEN" && token_ada=true && echo "  PROJECT_TOKEN disalin"
  fi
  token_baris="- [x] Secret \`PROJECT_TOKEN\` untuk board"
  [ "$token_ada" = "true" ] || token_baris="- [ ] Secret \`PROJECT_TOKEN\` untuk board: isi di Settings → Secrets and variables → Actions (CONTRIBUTING bagian 7). Tanpa itu kartu board tidak bergerak."

  body="Repo ini baru dibuat, jadi sebagian standar organisasi sudah dipasang otomatis oleh [\`sync-team-access\`](https://github.com/$ORG/.github/blob/main/.github/workflows/sync-team-access.yml). Sisanya tergantung stack, jadi disiapkan manual oleh tech lead sebelum tim mulai.

**Alur branch:** $alur. Salah jenis? Tool kecil atau dokumentasi tanpa server uji diberi topic \`github-flow\`, lalu branch default dikembalikan ke \`main\` di Settings.

### Sudah otomatis
- [x] Akses team tech-leads (maintain), developers (push), pm (triage)
- [x] \`branch-guard\` di \`main\` dan \`staging\`
- [x] Workflow \`pr-issue\`, \`board-status\` (termasuk issue baru masuk board), \`request-review\`, \`delete-merged-branch\`
- [x] Variabel \`REVIEWERS\` (anggota team tech-leads; ubah bila perlu)
- [x] Label standar (\`sync-labels\`, harian)
$token_baris

### Disiapkan manual (sesuai stack)
- [ ] Tulis jenis alur branch dan perintah dev di \`README.md\`
- [ ] CI: Actions → New workflow → *By Horas-Tech* → \`ci-pnpm\` atau \`ci-bun\` (atau CI sendiri untuk stack lain): minimal typecheck, lint, test
- [ ] Git hooks lokal: \`husky\` + \`commitlint\` (JS/TS) atau folder \`.githooks/\` (stack lain)
- [ ] \`.github/CODEOWNERS\` dari [contoh](https://github.com/$ORG/.github/blob/main/CODEOWNERS.example)
- [ ] \`.github/dependabot.yml\` dari [contoh](https://github.com/$ORG/.github/blob/main/dependabot.example.yml), sesuaikan \`directories\`; repo pnpm juga pasang \`cek-versi-major\`
- [ ] \`CONTRIBUTING.md\` repo (opsional): hanya hal khusus repo ini (port, migrasi, perintah uji)
- [ ] Pecah rencana jadi issue di board

Detail tiap langkah: [CONTRIBUTING bagian 7](https://github.com/$ORG/.github/blob/main/CONTRIBUTING.md#7-checklist-inisialisasi-repo-baru). Tutup issue ini setelah semua tercentang.

cc @$ORG/tech-leads"
  if [ "$DRY_RUN" = "1" ]; then echo "  DRY_RUN: buat issue \"$JUDUL\""; continue; fi
  gh issue create -R "$ORG/$repo" --title "$JUDUL" --body "$body" >/dev/null \
    && echo "  issue checklist dibuat" || echo "::warning::$repo: issue checklist gagal dibuat."
done
