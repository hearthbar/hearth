#!/bin/zsh
# The Stop hook /aidlc's Init writes into .claude/hooks/stop.zsh. It blocks a stop with
# {"decision":"block","reason":...} on stdout, so Claude goes back and fixes it:
# - In a worktree, when the agent says it's finished (a line starting DONE:): while scripts/check
#   fails on a branch with changes since it forked from main. Any other stop goes through, so a
#   turn that ends to wait on a background check doesn't start a second one.
#   It counts its blocks until a pass, whatever the failure. After the third, the next stop goes
#   through with a note, so a check the agent can't fix doesn't loop forever; the brief says to
#   report that in DONE. A tree that passed isn't checked again.
# - In a worktree with changes and no executable scripts/check: once, then the stop goes through.
# - In the main checkout: while a slice of an open feature, docs/aidlc/*/features.json, passes
#   with no reviews/NN.md and isn't listed in docs/aidlc/init.md as "No review: <feature>/NN".
#   Once, then the stop goes through (stop_hook_active).
# A stop whose last assistant message has a line starting QUESTION: goes through at once, and so
# does any stop on a spike-* branch.
# The repo is $CLAUDE_PROJECT_DIR, not the current directory, which follows the agent's cd.
# Main is the branch CLAUDE.md names ("Main branch: `x`"), else the main checkout's branch.
# Usage: zsh .claude/hooks/stop.zsh, from Claude Code with the hook input on stdin.
emulate -L zsh
setopt no_unset pipe_fail

block() { jq -nc --arg r "$1" '{decision: "block", reason: $r}'; exit 0 }
note() { jq -nc --arg m "$1" '{systemMessage: $m}'; exit 0 }

input=$(cat)
msg=$(jq -r '.last_assistant_message // ""' <<< $input 2>/dev/null)
again=$(jq -r '.stop_hook_active // false' <<< $input 2>/dev/null)
! grep -q '^QUESTION:' <<< $msg || exit 0

top=$(git -C "${CLAUDE_PROJECT_DIR:-$PWD}" rev-parse --show-toplevel 2>/dev/null) || exit 0
cd $top
dir=$(git rev-parse --absolute-git-dir) common=$(git rev-parse --path-format=absolute --git-common-dir)

if [[ $dir != $common ]]; then
  # A worktree. A spike is throwaway code: its check isn't enforced.
  [[ $(git branch --show-current) != spike-* ]] || exit 0
  grep -q '^DONE:' <<< $msg || exit 0
  main=$(sed -n 's/.*Main branch: `\([^`]*\)`.*/\1/p' CLAUDE.md 2>/dev/null | head -1)
  [[ -n $main ]] || main=$(git -C ${common:h} branch --show-current 2>/dev/null)
  base=$(git merge-base HEAD ${main:-main} 2>/dev/null) || exit 0
  st=$dir/aidlc
  [[ -n $(git diff $base --name-only; git ls-files --others --exclude-standard) ]] || { rm -f $st/blocks; exit 0 }
  if [[ ! -x scripts/check ]]; then
    [[ $again != true ]] || note "Stopped with no executable scripts/check."
    block "scripts/check is missing or not executable. chmod +x it and commit the mode. Slice 00 and spikes may stop without it: say so in DONE."
  fi
  # The tree as it stands, committed or not.
  key=$({ git rev-parse HEAD; git diff HEAD; git ls-files --others --exclude-standard -z | xargs -0 shasum 2>/dev/null } | shasum | cut -c1-40)
  mkdir -p $st
  [[ $(cat $st/passed 2>/dev/null) != $key ]] || { rm -f $st/blocks; exit 0 }
  n=$(cat $st/blocks 2>/dev/null || print 0)
  if (( n >= 3 )); then
    rm -f $st/blocks
    note "The Stop hook let this stop through after 3 blocks with scripts/check still red. Say so in DONE."
  fi
  # Wait while the 1-minute load is 40 or more, for 10 minutes at most.
  local i
  for i in {1..40}; do
    (( $(sysctl -n vm.loadavg 2>/dev/null | awk '{print int($2)}') < 40 )) && break
    sleep 15
  done
  out=$(scripts/check 2>&1) && { print $key > $st/passed; rm -f $st/blocks; exit 0 }
  print $(( n + 1 )) > $st/blocks
  local last=""
  (( n + 1 < 3 )) || last=" This is block 3: the next stop goes through, and you must say in DONE that the check is red."
  block "scripts/check fails (block $(( n + 1 )) of 3).$last Fix it, or reply QUESTION: on a line of its own if the spec is wrong. Its last lines:
$(print -r -- "$out" | tail -30)"
fi

# The main checkout: every passing slice has its review.
local f id
local -a missing
for f in docs/aidlc/*/features.json(N); do
  for id in $(jq -r '.[] | select(.passes) | .id' $f 2>/dev/null); do
    [[ -f ${f:h}/reviews/$id.md ]] && continue
    grep -qE "^[-* ]*No review: ${f:h:t}/$id\$" docs/aidlc/init.md 2>/dev/null && continue
    missing+=(${f:h}/reviews/$id.md)
  done
done
(( $#missing )) || exit 0
[[ $again != true ]] || note "Slices pass with no review saved: ${(j:, :)missing}. Tell the user."
block "These slices pass with no review saved: ${(j:, :)missing}. Save the reviewer's reply there and commit it with the passes flip. If no review exists, don't write one: tell the user, and with their OK add \"No review: <feature>/NN\" to docs/aidlc/init.md."
