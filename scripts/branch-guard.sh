#!/usr/bin/env bash
# Penjaga branch main/staging untuk GitHub Free.
#
# Di paket Free, branch protection dan ruleset tidak tersedia untuk repo privat, jadi siapa pun yang punya
# akses push bisa push langsung ke main. Skrip ini dijalankan workflow branch-guard setiap ada push ke branch
# yang dijaga, lalu memeriksa apakah push itu sah:
#   - pelaku berperan admin/maintain (owner org, tech-leads)            -> diizinkan; bila tidak lewat PR
#     (push langsung, force push) tidak dibatalkan tetapi dilaporkan lewat issue
#   - pelaku bot (nama diakhiri [bot])                                  -> diizinkan
#   - push yang memasang branch-guard pertama kali                     -> tidak diperiksa
#   - merge dari pull request ke branch ini yang punya >= 1 approval     -> diizinkan
#   - selain itu (push langsung, force push, merge tanpa approval)       -> dibatalkan + issue peringatan
#
# Membatalkan = membuat commit baru yang isinya kembali ke keadaan sebelum push (riwayat tidak ditulis ulang),
# atau untuk force push, mengembalikan branch ke commit sebelumnya. Commit yang dibatalkan tetap bisa diambil
# dari SHA yang dicatat di issue.
#
# Variabel: GH_TOKEN REPO BRANCH ACTOR BEFORE AFTER FORCED
#           BYPASS_ROLES (bawaan "admin maintain"), DRY_RUN=1 untuk hanya menampilkan keputusan.
set -euo pipefail

ZERO=0000000000000000000000000000000000000000
BYPASS_ROLES="${BYPASS_ROLES:-admin maintain}"
DRY_RUN="${DRY_RUN:-0}"
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"

note() { echo "$*"; echo "$*" >> "$SUMMARY"; }

if [ "$BEFORE" = "$ZERO" ] || [ "$AFTER" = "$ZERO" ]; then
  note "Branch \`$BRANCH\` baru dibuat atau dihapus: tidak diperiksa."
  exit 0
fi

case "$ACTOR" in
  *"[bot]") note "Push oleh bot \`$ACTOR\`: diizinkan."; exit 0 ;;
esac

# Push yang memasang branch-guard pertama kali (sync-team-access): sebelum push ini repo belum dijaga.
if ! gh api "repos/$REPO/contents/.github/workflows/branch-guard.yml?ref=$BEFORE" --silent 2>/dev/null; then
  note "Branch-guard baru dipasang di \`$BRANCH\`: push ini tidak diperiksa."
  exit 0
fi

# Gagal membaca peran = jangan membatalkan apa pun (lebih aman salah membiarkan daripada salah menghapus kerja orang).
if ! role="$(gh api "repos/$REPO/collaborators/$ACTOR/permission" --jq '.role_name' 2>/dev/null)"; then
  echo "::warning::Tidak bisa membaca peran $ACTOR di $REPO; push tidak diperiksa."
  exit 0
fi
# Nomor PR yang di-merge ke branch ini dengan commit merge = AFTER; kosong bila push langsung.
merged_pr() {
  gh api "repos/$REPO/commits/$AFTER/pulls" \
    --jq "[.[] | select(.merged_at != null and .base.ref == \"$BRANCH\" and .merge_commit_sha == \"$AFTER\")][0].number // empty"
}

for r in $BYPASS_ROLES; do
  [ "$role" = "$r" ] || continue
  if [ "${FORCED:-false}" != "true" ] && [ -n "$(merged_pr)" ]; then
    note "Merge PR oleh \`$ACTOR\` (peran \`$role\`): diizinkan."
    exit 0
  fi
  # Bypass tetap diizinkan (hotfix darurat, perbaikan branch), tetapi tidak boleh lolos tanpa jejak.
  how="push langsung tanpa pull request"
  if [ "${FORCED:-false}" = "true" ]; then how="force push"; fi
  note "Push oleh \`$ACTOR\` (peran \`$role\`): $how, diizinkan sebagai bypass dan dilaporkan lewat issue."
  if [ "$DRY_RUN" = "1" ]; then exit 0; fi
  body="@$ACTOR melakukan **$how** ke \`$BRANCH\` (\`$BEFORE..$AFTER\`). Perannya \`$role\`, jadi perubahan ini **tidak dibatalkan**, tetapi CI pull request dan review tidak berjalan untuknya.

Alur untuk semua akun ada di [CONTRIBUTING bagian 4](https://github.com/Horas-Tech/.github/blob/main/CONTRIBUTING.md): perubahan masuk lewat pull request, kecuali hotfix darurat.

Untuk tech lead: periksa perubahannya di https://github.com/$REPO/compare/$BEFORE...$AFTER. Bila memang hotfix darurat, rilis, atau back-merge yang disengaja, tulis alasannya di sini lalu tutup issue ini. Bila bukan, minta review susulan atau pengajuan ulang lewat PR.

cc @Horas-Tech/tech-leads"
  gh issue create -R "$REPO" --title "branch-guard: $how ke $BRANCH oleh $ACTOR (tidak dibatalkan)" --body "$body" >/dev/null \
    || echo "::warning::Issue tidak bisa dibuat (fitur Issues mati?)."
  echo "::warning::$how ke $BRANCH oleh $ACTOR: diizinkan sebagai bypass, dilaporkan lewat issue."
  exit 0
done

reason=""
pr=""
if [ "${FORCED:-false}" = "true" ]; then
  reason="force push"
else
  pr="$(merged_pr)"
  if [ -z "$pr" ]; then
    reason="push langsung tanpa pull request"
  else
    author="$(gh api "repos/$REPO/pulls/$pr" --jq '.user.login')"
    # Status terakhir tiap reviewer (COMMENTED tidak menghapus approval); approval dari penulis PR tidak dihitung.
    approvals="$(gh api --paginate "repos/$REPO/pulls/$pr/reviews?per_page=100" --jq '.[] | "\(.user.login) \(.state)"' \
      | awk -v a="$author" '$1 != a && $2 != "COMMENTED" && $2 != "PENDING" { s[$1] = $2 }
                            END { n = 0; for (u in s) if (s[u] == "APPROVED") n++; print n }')"
    if [ "${approvals:-0}" -ge 1 ]; then
      note "Merge PR #$pr oleh \`$ACTOR\` dengan $approvals approval: diizinkan."
      exit 0
    fi
    reason="merge PR #$pr tanpa approval"
  fi
fi

note "DITOLAK: $reason ke \`$BRANCH\` oleh \`$ACTOR\` (peran \`$role\`), $BEFORE..$AFTER."
if [ "$DRY_RUN" = "1" ]; then
  echo "DRY_RUN=1: tidak ada yang diubah."
  exit 0
fi

# Ambil hanya dua commit yang dibutuhkan.
work="$(mktemp -d)"
git -C "$work" init -q
git -C "$work" remote add origin "https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git"
git -C "$work" fetch -q --depth=1 origin "$BEFORE" "$AFTER"
git -C "$work" config user.name "github-actions[bot]"
git -C "$work" config user.email "41898282+github-actions[bot]@users.noreply.github.com"

undone=0
if [ "${FORCED:-false}" = "true" ]; then
  how="Branch dikembalikan ke \`$BEFORE\`."
  git -C "$work" push -q --force origin "$BEFORE:refs/heads/$BRANCH" && undone=1
else
  how="Commit pembatalan dibuat di atas \`$AFTER\` dengan isi sama persis seperti \`$BEFORE\`."
  msg="revert: batalkan $reason ke $BRANCH (branch-guard)

Push oleh @$ACTOR ($BEFORE..$AFTER) tidak lewat alur yang disepakati.
Ajukan ulang lewat pull request; commit aslinya masih bisa diambil dari $AFTER."
  undo="$(git -C "$work" commit-tree "$BEFORE^{tree}" -p "$AFTER" -m "$msg")"
  git -C "$work" push -q origin "$undo:refs/heads/$BRANCH" && undone=1
fi
rm -rf "$work"

if [ "$undone" = 1 ]; then
  title="branch-guard: $reason ke $BRANCH dibatalkan"
  status="$how"
else
  title="branch-guard: $reason ke $BRANCH GAGAL dibatalkan otomatis"
  status="Pembatalan gagal (branch sudah bergerak lagi?). Tech lead perlu memeriksa dan membatalkan manual."
fi

body="@$ACTOR melakukan **$reason** ke \`$BRANCH\` (\`$BEFORE..$AFTER\`).

$status

Alur yang berlaku ada di [CONTRIBUTING](https://github.com/Horas-Tech/.github/blob/main/CONTRIBUTING.md): buat branch \`feat/*\` atau \`fix/*\`, buka pull request, tunggu CI hijau dan minimal 1 approval, baru merge.

Untuk mengajukan ulang perubahan tadi:
\`\`\`bash
git fetch origin $AFTER
git switch -c fix/ajukan-ulang $AFTER
git push -u origin fix/ajukan-ulang   # lalu buka pull request ke $BRANCH
\`\`\`

cc @Horas-Tech/tech-leads"

gh issue create -R "$REPO" --title "$title" --body "$body" >/dev/null \
  || echo "::warning::Issue tidak bisa dibuat (fitur Issues mati?)."
if [ -n "$pr" ]; then
  gh pr comment "$pr" -R "$REPO" --body "branch-guard: merge PR ini ke \`$BRANCH\` dibatalkan karena belum ada approval dari reviewer selain penulis. $status" >/dev/null || true
fi

echo "::error::$title"
exit 1
