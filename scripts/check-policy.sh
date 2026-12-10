#!/usr/bin/env bash
# The rules of the stack standard this repository must hold itself (STD-CI-2, STD-CI-6): the checks actionlint does not do.
# Needs yq (mikefarah, v4) and grep; both are on GitHub-hosted Ubuntu runners.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
bad() { echo "::error file=$1::$2" >&2; fail=1; }

workflows=(.github/workflows/*.yml)
actions=(actions/*/action.yml)

# Every external action is pinned to a full commit SHA with a `# vX.Y.Z` comment. Calls into this repository need the SHA only:
# an action cannot name a tag of the commit it lives in.
for f in "${workflows[@]}" "${actions[@]}"; do
  while IFS= read -r line; do
    ref=${line#*uses:}
    ref=${ref# }
    case "$ref" in
      ./*) continue ;;
    esac
    if ! [[ "$ref" =~ @[0-9a-f]{40}([[:space:]]|$) ]]; then
      bad "$f" "action not pinned to a full commit SHA: $line"
    elif [[ "$ref" != monotide-haus/ci/* ]] && ! [[ "$ref" =~ \#[[:space:]]v[0-9]+\.[0-9]+\.[0-9]+ ]]; then
      bad "$f" "pinned action has no '# vX.Y.Z' comment: $line"
    fi
  done < <(grep -E '^[[:space:]-]*uses:' "$f" || true)
done

for f in "${workflows[@]}"; do
  # The reusable workflows (STD-CI-2): runs-on is an input without a default; no `secrets: inherit`.
  if [ "$(yq '.on | has("workflow_call")' "$f")" = true ]; then
    if [ "$(yq '.on.workflow_call.inputs["runs-on"].required' "$f")" != true ]; then
      bad "$f" "input runs-on must be required"
    fi
    if [ "$(yq '.on.workflow_call.inputs["runs-on"] | has("default")' "$f")" != false ]; then
      bad "$f" "input runs-on must have no default"
    fi
    if [ "$(yq '.on.workflow_call.inputs.cache.required' "$f")" != true ]; then
      bad "$f" "input cache must be required"
    fi
    if [ "$(yq '.jobs[]["runs-on"]' "$f")" != '${{ fromJSON(inputs.runs-on) }}' ]; then
      bad "$f" "jobs must run on \${{ fromJSON(inputs.runs-on) }}"
    fi
  fi
  # STD-CI-6: minimal permissions per workflow, a timeout per job that runs steps.
  if [ "$(yq 'has("permissions")' "$f")" != true ]; then
    bad "$f" "no top-level permissions"
  fi
  if [ -n "$(yq '.jobs[] | select(has("steps") and (has("timeout-minutes") | not)) | key' "$f")" ]; then
    bad "$f" "a job has no timeout-minutes"
  fi
  if [ "$(yq '[.jobs[].secrets] | any_c(. == "inherit")' "$f")" = true ]; then
    bad "$f" "secrets: inherit is not allowed, pass secrets by name"
  fi
done

exit "$fail"
