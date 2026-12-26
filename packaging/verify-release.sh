#!/usr/bin/env bash
set -euo pipefail

# Publication is only possible for a tag already pointing at a reviewed main revision.
test "$GITHUB_EVENT_NAME" = push
test "$GITHUB_REF" = "refs/tags/$SEVEN_TAG"
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
test "$(git rev-parse "refs/tags/${SEVEN_TAG}^{commit}")" = "$GITHUB_SHA"
git merge-base --is-ancestor "$GITHUB_SHA" origin/main

# Only workflows with an unconditional push trigger or this explicit tag qualify.
# Match the latest run per file so an older green result cannot hide a failed retry.
required='["bootstrap-stage0", "foundation", "native-aot", "native-bytes", "native-console",
           "native-fs", "native-network", "native-objects", "one-zero-readiness", "readiness",
           "self-hosted-cli", "self-hosted-packages", "stage0-fixed-point", "stage1-compiler-probe", "web"]'
api="repos/$GITHUB_REPOSITORY"
# Compare the API's own representation of the tag, including a null head_branch.
ref=$(gh api "$api/actions/runs/$GITHUB_RUN_ID" |
  jq -ce --arg sha "$GITHUB_SHA" 'select(.head_sha == $sha and .event == "push") | {head_branch}')
# The source gate has a 90-minute budget of its own.
deadline=$((SECONDS + 5400))
while :; do
  checks=$(
    gh api --paginate "$api/actions/runs?event=push&head_sha=$GITHUB_SHA&per_page=100" |
      jq -rs --argjson required "$required" --argjson ref "$ref" --arg sha "$GITHUB_SHA" '
        [.[] | .workflow_runs[] | select(.head_sha == $sha and .event == "push" and .head_branch == $ref.head_branch)] as $runs
        | $required[] as $id
        | ([$runs[] | select(.path == (".github/workflows/" + $id + ".yml"))] | max_by(.id)) as $last
        | [$id, (if $last == null then "missing"
                 elif $last.status != "completed" then "pending"
                 else ($last.conclusion // "unknown") end)] | @tsv'
  )
  if grep -Ev $'\t(success|pending|missing)$' <<< "$checks"; then
    echo 'At least one release gate did not pass.' >&2
    exit 1
  fi
  if ! grep -E $'\t(pending|missing)$' <<< "$checks"; then break; fi
  if (( SECONDS >= deadline )); then
    echo 'Release gates did not finish in time. Re-run the job after reviewing the tag checks.' >&2
    exit 1
  fi
  sleep 30
done
printf '%s\n' "$checks"

blockers=$(
  gh api --paginate "$api/issues?state=open&per_page=100" |
    jq -r '.[] | select(.pull_request == null)
      | select(.number == 36 or .number == 38 or .number == 50
        or any(.labels[]; .name | test("^(p[01]|(release[ :_-]*)?blocker)$"; "i")))
      | .html_url'
)
if [[ -n "$blockers" ]]; then
  printf 'Release blocked by open issues:\n%s\n' "$blockers" >&2
  exit 1
fi
