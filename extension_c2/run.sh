#!/usr/bin/env bash
# Extension experiment for C2 (Kubernetes Mux deadlock).
# Runs the two source files (identical except the 50ms sleep line) for
# 30 independent processes each, with -version=buggy, and writes real logs.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
LOGDIR="$ROOT/exention_logs"
N="${N:-30}"
mkdir -p "$LOGDIR"

go build -o "$ROOT/with_sleep.bin" "$ROOT/with_sleep.go"
go build -o "$ROOT/without_sleep.bin" "$ROOT/without_sleep.go"

echo "round,group,exit_code,deadlock" > "$LOGDIR/summary.csv"

for round in $(seq 1 "$N"); do
  for group in with_sleep without_sleep; do
    label="${group}_round$(printf '%02d' "$round")"
    log="$LOGDIR/${label}.txt"
    {
      echo "=== $label ==="
      echo "=== go version: $(go version) ==="
      echo "=== start: $(date '+%Y-%m-%d %H:%M:%S') ==="
    } > "$log"
    set +e
    "$ROOT/${group}.bin" -version=buggy >> "$log" 2>&1
    code=$?
    set -e
    deadlock=0
    if grep -q 'all goroutines are asleep - deadlock' "$log"; then deadlock=1; fi
    echo "exit_code=$code deadlock=$deadlock" >> "$log"
    echo "$round,$group,$code,$deadlock" >> "$LOGDIR/summary.csv"
    printf '[%02d/%02d] %-14s deadlock=%d\n' "$round" "$N" "$group" "$deadlock"
  done
done

echo
echo "===== Extension result ====="
awk -F, 'NR>1{c[$2]+=$4;n[$2]++}END{for(k in c) printf "%-14s %d/%d\n",k,c[k],n[k]}' "$LOGDIR/summary.csv"
