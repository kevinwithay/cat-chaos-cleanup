#!/bin/bash
# Full smoke suite in parallel shards (about a minute instead of 7). Every check of the single pass runs.
# Usage: tools/smoke.sh [log_dir] [extra game args, e.g. --proto-cosy]
cd "$(dirname "$0")/.." || exit 2
OUT="${1:-$(mktemp -d)}"; shift; mkdir -p "$OUT"; pids=()
parts=(pre post new); for i in 0 10 20 30 40 50 60 70 80 90; do parts+=("camp:$i-$((i+10))"); done
for p in "${parts[@]}"; do
  t="shard_${p//[:-]/_}"
  godot --headless --path . -- --fresh-save --test-save --save-tag="$t" --no-update-check --autoplay=smoke --smoke-part="$p" "$@" >"$OUT/$t.log" 2>&1 &
  pids+=($!)
done
bad=0; for i in "${pids[@]}"; do wait "$i" || bad=1; done
ok=$(cat "$OUT"/shard_*.log | grep -c "SMOKE_OK"); [ "$ok" = "${#parts[@]}" ] || bad=1
grep -hE "^  FAIL|SCRIPT ERROR|Parse Error" "$OUT"/shard_*.log && bad=1
rm -f "$HOME/Library/Application Support/Godot/app_userdata/Cat Chaos Cleanup/"cat_chaos_selftest_shard_*.json* # own throwaway saves
awk -F'[= ]' '/SMOKE_RESULT/{p+=$3;f+=$5} END{printf "SMOKE_TOTAL passed=%d failed=%d\n",p,f}' "$OUT"/shard_*.log
[ $bad = 0 ] && echo "ALL SHARDS OK ($OUT)" || echo "SMOKE FAILED ($OUT)"
exit $bad
