#!/usr/bin/env bash
# Starts an iOS run again when GitHub had no free Mac for it. A run whose tests failed is left alone.
set -euo pipefail
run="repos/$GITHUB_REPOSITORY/actions/runs/$RUN_ID"

read -r conclusion attempt sha branch < <(gh api "$run" --jq '"\(.conclusion) \(.run_attempt) \(.head_sha) \(.head_branch)"')
waited=$(gh api "$run/jobs" --jq '[.jobs[] | select((.name | startswith("ios")) and .conclusion == "cancelled" and (.runner_name // "") == "")] | length')
# A newer push cancels the whole run. Without a Mac the run counts as failed.
if [ "$conclusion" != failure ] || [ "$waited" -eq 0 ]; then echo "It had a Mac, or was cancelled."; exit 0; fi
if [ "$attempt" -ge 8 ]; then echo "Still no Mac after $attempt attempts."; exit 0; fi
# Starting an old run would cancel the one of a newer push.
if [ "$(gh api "repos/$GITHUB_REPOSITORY/git/ref/heads/$branch" --jq .object.sha 2> /dev/null)" != "$sha" ]; then echo "The branch has moved on."; exit 0; fi
if [ "${DRY_RUN:-}" ]; then echo "Would start it again."; exit 0; fi
gh api -X POST "$run/rerun-failed-jobs"
echo "Started attempt $((attempt + 1))."
