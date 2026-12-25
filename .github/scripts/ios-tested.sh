#!/usr/bin/env bash
# Prints skip=true when exactly these files passed the iOS tests before, or are being tested by the push that a pull request is made of.
# Any doubt or error means testing.
set -uo pipefail
runs="repos/$GITHUB_REPOSITORY/actions/workflows/ios-native.yml/runs"
tree=$(git rev-parse 'HEAD^{tree}')
skip=false

if [ "$GITHUB_EVENT_NAME" != workflow_dispatch ]; then
  if passed=$(gh api "$runs?status=success&event=push&per_page=100" --jq '.workflow_runs[].head_commit.tree_id') && grep -qx "$tree" <<< "$passed"; then
    echo "These files passed before." >&2
    skip=true
  elif [ "$GITHUB_EVENT_NAME" = pull_request ] && [ -n "${HEAD_SHA:-}" ]; then
    # A pull request is tested as merged. When main adds nothing, the push of the branch tests the same files and reports on the same commit.
    if head=$(gh api "repos/$GITHUB_REPOSITORY/git/commits/$HEAD_SHA" --jq .tree.sha) && [ "$head" = "$tree" ] &&
       count=$(gh api "$runs?head_sha=$HEAD_SHA&event=push" --jq .total_count) && [ "$count" -gt 0 ] 2> /dev/null; then
      echo "The push of this branch tests the same files." >&2
      skip=true
    fi
  fi
fi
echo "skip=$skip"
