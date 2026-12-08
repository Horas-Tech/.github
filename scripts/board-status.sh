#!/usr/bin/env bash
# Menggeser kartu issue di board organisasi mengikuti keadaan PR yang menautkannya:
#   Ready for review / minta review ulang -> In Review
#   Request changes / kembali ke draft    -> In Progress
# Merge -> Done sudah ditangani workflow bawaan board. Kartu yang belum ada di board ditambahkan,
# dan issue yang baru dibuat langsung dimasukkan ke board.
#
# Variabel: GH_TOKEN (izin Projects read & write di organisasi), REPO, PR, EVENT (nama event GitHub),
#           ACTION (action event), ISSUE (nomor issue untuk event issues), REVIEW_STATE (untuk
#           pull_request_review), ORG, PROJECT (nomor board),
#           DRY_RUN=1 untuk hanya menampilkan keputusan.
set -euo pipefail

owner="${REPO%/*}"; name="${REPO#*/}"

# Issue baru: masukkan ke board. Kolomnya diatur workflow bawaan board (item baru -> Ready).
if [ "$EVENT" = "issues" ]; then
  project_id="$(gh api graphql -F org="$ORG" -F num="$PROJECT" -f query='
    query($org: String!, $num: Int!) { organization(login: $org) { projectV2(number: $num) { id } } }' \
    --jq '.data.organization.projectV2.id')"
  issue_id="$(gh api graphql -F owner="$owner" -F name="$name" -F n="$ISSUE" -f query='
    query($owner: String!, $name: String!, $n: Int!) { repository(owner: $owner, name: $name) { issue(number: $n) { id } } }' \
    --jq '.data.repository.issue.id')"
  if [ "${DRY_RUN:-0}" = "1" ]; then echo "DRY_RUN: issue #$ISSUE masuk board"; exit 0; fi
  gh api graphql -F p="$project_id" -F c="$issue_id" -f query='
    mutation($p: ID!, $c: ID!) { addProjectV2ItemById(input: {projectId: $p, contentId: $c}) { item { id } } }' >/dev/null
  echo "Issue #$ISSUE masuk board."
  exit 0
fi

status=""
case "$EVENT:$ACTION" in
  pull_request_target:ready_for_review | pull_request_target:review_requested) status="In Review" ;;
  pull_request_target:converted_to_draft) status="In Progress" ;;
  pull_request_review:submitted)
    [ "${REVIEW_STATE,,}" = "changes_requested" ] && status="In Progress" ;;
esac
if [ -z "$status" ]; then echo "Event $EVENT:$ACTION (${REVIEW_STATE:-}) tidak menggeser kartu."; exit 0; fi

# Satu query, hasilnya baris-baris "draft <bool>", "issue <n>", lalu isi deskripsi (untuk "Closes #n").
pr_query='query($owner: String!, $name: String!, $pr: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $pr) { isDraft body closingIssuesReferences(first: 10) { nodes { number } } }
  }
}'
pr_info="$(gh api graphql -F owner="$owner" -F name="$name" -F pr="$PR" -f query="$pr_query" --jq '
  .data.repository.pullRequest | "draft \(.isDraft)", (.closingIssuesReferences.nodes[] | "issue \(.number)"), (.body // "")')"

# Minta review ulang saat masih draft tidak memindahkan kartu.
if [ "$status" = "In Review" ] && grep -qx "draft true" <<<"$pr_info"; then
  echo "PR masih draft: kartu tidak dipindah."; exit 0
fi

# Issue tertaut: dari GitHub, ditambah "Closes #n" di deskripsi untuk PR ke branch non-default.
numbers="$( { sed -n 's/^issue //p' <<<"$pr_info"
              grep -oiE '\b(close[sd]?|fix(e[sd])?|resolve[sd]?)[: ]+#[0-9]+' <<<"$pr_info" | grep -oE '[0-9]+' || true
            } | sort -un)"
if [ -z "$numbers" ]; then echo "PR #$PR belum menautkan issue: tidak ada kartu yang dipindah."; exit 0; fi

read -r project_id field_id option_id < <(gh api graphql -F org="$ORG" -F num="$PROJECT" -f query='
  query($org: String!, $num: Int!) {
    organization(login: $org) { projectV2(number: $num) {
      id field(name: "Status") { ... on ProjectV2SingleSelectField { id options { id name } } } } }
  }' --jq ".data.organization.projectV2 | \"\(.id) \(.field.id) \([.field.options[] | select(.name == \"$status\") | .id][0] // \"\")\"")
[ -n "${option_id:-}" ] || { echo "::error::Kolom \"$status\" tidak ada di board $ORG/$PROJECT."; exit 1; }

for n in $numbers; do
  issue_id="$(gh api graphql -F owner="$owner" -F name="$name" -F n="$n" -f query='
    query($owner: String!, $name: String!, $n: Int!) { repository(owner: $owner, name: $name) { issue(number: $n) { id } } }' \
    --jq '.data.repository.issue.id' 2>/dev/null || true)"
  [ -n "$issue_id" ] || { echo "#$n bukan issue di $REPO: dilewati."; continue; }
  if [ "${DRY_RUN:-0}" = "1" ]; then echo "DRY_RUN: kartu #$n -> $status"; continue; fi
  # addProjectV2ItemById mengembalikan item yang sudah ada bila issue sudah di board.
  item_id="$(gh api graphql -F p="$project_id" -F c="$issue_id" -f query='
    mutation($p: ID!, $c: ID!) { addProjectV2ItemById(input: {projectId: $p, contentId: $c}) { item { id } } }' \
    --jq '.data.addProjectV2ItemById.item.id')"
  gh api graphql -F p="$project_id" -F i="$item_id" -F f="$field_id" -F o="$option_id" -f query='
    mutation($p: ID!, $i: ID!, $f: ID!, $o: String!) {
      updateProjectV2ItemFieldValue(input: {projectId: $p, itemId: $i, fieldId: $f, value: {singleSelectOptionId: $o}}) { projectV2Item { id } }
    }' >/dev/null
  echo "Kartu #$n -> $status"
done
