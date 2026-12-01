#!/usr/bin/env bash
# Upstream sync check for the z3r0fidev/rea_ghidra fork of morluto/rea.
#
# Compares our fork (origin/main) against upstream/main and reports whether
# the fork is behind, ahead, or diverged, plus the incoming commits and diff.
#
# Usage:
#   .fork/upstream-check.sh            human-readable report (default)
#   .fork/upstream-check.sh --hook     JSON for a Claude Code SessionStart hook
#   .fork/upstream-check.sh --no-fetch use cached refs (offline / fast)
#
# Read-only with respect to the working tree and branches: it only runs
# `git fetch` and writes .fork/state/last-check.json.

set -uo pipefail

MODE=report
FETCH=1
for arg in "$@"; do
  case "$arg" in
    --hook) MODE=hook ;;
    --no-fetch) FETCH=0 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
  esac
done

ROOT="${CLAUDE_PROJECT_DIR:-$(git -C "$(dirname "$0")" rev-parse --show-toplevel 2>/dev/null)}"
cd "$ROOT" || exit 0
LOG=".fork/UPSTREAM_SYNC_LOG.md"
STATE_DIR=".fork/state"
mkdir -p "$STATE_DIR"

OURS="${FORK_REF:-origin/main}"        # overridable for testing
THEIRS="${UPSTREAM_REF:-upstream/main}"
MAX_COMMITS=40

fetch_note=""
if [[ $FETCH == 1 ]]; then
  if ! timeout 60 git fetch --quiet --tags upstream main 2>/dev/null; then
    fetch_note="upstream fetch failed (offline?); using cached refs"
  fi
  timeout 60 git fetch --quiet origin main 2>/dev/null \
    || fetch_note="${fetch_note:+$fetch_note; }origin fetch failed; using cached refs"
fi

if ! git rev-parse -q --verify "$THEIRS" >/dev/null || ! git rev-parse -q --verify "$OURS" >/dev/null; then
  msg="Upstream check: missing $OURS or $THEIRS ref. Run: git fetch origin && git fetch upstream"
  if [[ $MODE == hook ]]; then jq -n --arg m "$msg" '{systemMessage:$m}'; else echo "$msg"; fi
  exit 0
fi

behind=$(git rev-list --count "$OURS..$THEIRS")
ahead=$(git rev-list --count "$THEIRS..$OURS")
up_sha=$(git rev-parse --short=12 "$THEIRS")
our_sha=$(git rev-parse --short=12 "$OURS")
base_sha=$(git merge-base "$OURS" "$THEIRS" | cut -c1-12)
local_vs_origin=$(git rev-list --left-right --count main...origin/main 2>/dev/null || echo "? ?")
local_ahead=${local_vs_origin%%[[:space:]]*}
local_behind=${local_vs_origin##*[[:space:]]}

if   (( behind == 0 && ahead == 0 )); then status=in-sync
elif (( behind > 0  && ahead == 0 )); then status=behind
elif (( behind == 0 && ahead > 0  )); then status=ahead
else                                       status=diverged
fi

# Pending entries in the log carry a marker: <!-- sync:pending upstream=<sha> -->
# A pending entry is "completable" once that upstream sha is contained in origin/main.
completable=()
logged_pending=()
if [[ -f $LOG ]]; then
  while read -r sha; do
    [[ -z $sha ]] && continue
    logged_pending+=("$sha")
    if git merge-base --is-ancestor "$sha" "$OURS" 2>/dev/null; then
      completable+=("$sha")
    fi
  done < <(grep -o 'sync:pending upstream=[0-9a-f]*' "$LOG" | sed 's/.*upstream=//')
fi

# Is the current upstream head already logged as pending?
already_logged=no
for s in "${logged_pending[@]:-}"; do
  [[ -n $s && $(git rev-parse -q --verify "$s^{commit}" 2>/dev/null) == $(git rev-parse "$THEIRS") ]] && already_logged=yes
done

jq -n \
  --arg checked_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg status "$status" --argjson behind "$behind" --argjson ahead "$ahead" \
  --arg upstream "$up_sha" --arg origin "$our_sha" --arg merge_base "$base_sha" \
  --arg fetch_note "$fetch_note" \
  '{checked_at:$checked_at,status:$status,behind:$behind,ahead:$ahead,upstream:$upstream,origin:$origin,merge_base:$merge_base,fetch_note:$fetch_note}' \
  > "$STATE_DIR/last-check.json"

summary="Upstream (morluto/rea main @ $up_sha) vs fork (origin/main @ $our_sha): $status — behind $behind, ahead $ahead."
[[ -n $fetch_note ]] && summary+=" [$fetch_note]"
if [[ $local_ahead != "?" ]] && (( local_ahead > 0 || local_behind > 0 )); then
  summary+=" Local main vs origin/main: $local_ahead ahead, $local_behind behind."
fi

if [[ $MODE == hook ]]; then
  ctx="[upstream-sync] $summary"
  need_agent=no
  if (( behind > 0 )) && [[ $already_logged == no ]]; then
    need_agent=yes
    ctx+=" New upstream changes are not yet logged."
  elif (( behind > 0 )); then
    ctx+=" These changes are already logged as PENDING in $LOG."
  fi
  if (( ${#completable[@]} > 0 )); then
    need_agent=yes
    ctx+=" Pending log entries now contained in origin/main (sync completed): ${completable[*]}."
  fi
  if [[ $need_agent == yes ]]; then
    ctx+=" SESSION-START TASK: before other work, launch the \`upstream-sync\` subagent (Agent tool, subagent_type \"upstream-sync\") to analyze the incoming changes and update $LOG, then relay its summary and impact assessment to the user. Do not merge or push without the user's approval."
  elif (( behind > 0 )); then
    ctx+=" Mention briefly to the user that the fork is still behind upstream and the sync is pending; offer to run the upstream-sync agent or perform the sync."
  fi
  if [[ $status == in-sync ]]; then
    msg="✓ Fork is in sync with upstream (morluto/rea @ $up_sha)"
  else
    msg="⚠ Fork is $status vs upstream: behind $behind, ahead $ahead (upstream @ $up_sha)"
  fi
  [[ -n $fetch_note ]] && msg+=" — $fetch_note"
  jq -n --arg m "$msg" --arg c "$ctx" \
    '{systemMessage:$m, hookSpecificOutput:{hookEventName:"SessionStart", additionalContext:$c}}'
  exit 0
fi

# ---- human-readable report ----
echo "# Upstream check — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo
echo "$summary"
echo "Merge base: $base_sha"
echo "Logged pending syncs: ${logged_pending[*]:-none}"
echo "Pending syncs now completed (contained in origin/main): ${completable[*]:-none}"
echo "Current upstream head already logged as pending: $already_logged"

if (( behind > 0 )); then
  echo
  echo "## Incoming upstream commits ($behind, newest first, max $MAX_COMMITS)"
  git log --no-merges --format='%h %ad %an: %s' --date=short -n "$MAX_COMMITS" "$OURS..$THEIRS"
  (( behind > MAX_COMMITS )) && echo "... and $((behind - MAX_COMMITS)) more"
  echo
  echo "## New upstream tags in range"
  git log --simplify-by-decoration --decorate-refs=refs/tags --format='%D' "$OURS..$THEIRS" | grep . | sed 's/tag: //g' || echo "none"
  echo
  echo "## Diff summary (merge-base..upstream)"
  git diff --shortstat "$OURS...$THEIRS"
  echo
  echo "## Changed areas (dirstat, >=3% of files)"
  git diff --dirstat=files,3,cumulative "$OURS...$THEIRS"
  echo
  echo "## Sensitive files touched (deps, CI, build, config)"
  git diff --name-status "$OURS...$THEIRS" -- \
    package.json package-lock.json .nvmrc .npmrc tsconfig*.json turbo.json \
    '.github/**' .gitmodules install.sh mcp.json server.json patches third_party \
    | head -50 || true
  echo
  echo "## Files changed (first 150)"
  git diff --stat=200 "$OURS...$THEIRS" | head -150
fi

if (( ahead > 0 )); then
  echo
  echo "## Fork-only commits not in upstream ($ahead)"
  git log --format='%h %ad %an: %s' --date=short -n "$MAX_COMMITS" "$THEIRS..$OURS"
fi

if (( behind > 0 )) && (( ahead > 0 )); then
  echo
  echo "## Potential conflicts (files changed on both sides since merge base)"
  comm -12 \
    <(git diff --name-only "$base_sha" "$OURS" | sort) \
    <(git diff --name-only "$base_sha" "$THEIRS" | sort) || true
fi
