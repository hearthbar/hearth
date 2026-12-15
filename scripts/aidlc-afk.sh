#!/usr/bin/env bash
# usage: scripts/aidlc-afk.sh <feature> [iterations]
set -euo pipefail
F=$1; N=${2:-1}
for i in $(seq 1 "$N"); do
  out=$(claude -p "/aidlc run 1 --feature $F --afk-only. Reply with exactly one of DONE, BLOCKED, NONE_LEFT on the last line." \
    --permission-mode auto --max-turns 80 --max-budget-usd 5 --output-format json)
  echo "$out" >> "docs/aidlc/$F/runs.jsonl"
  echo "$out" | grep -q NONE_LEFT && break
  echo "$out" | grep -q BLOCKED && break
done
