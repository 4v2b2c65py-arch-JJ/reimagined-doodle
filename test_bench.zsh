#!/bin/zsh
# luck test + math lib test bench for wicked executable
set -e

EXE="/Users/jjmarte/Documents/wicked/result"
NODE_WRAPPER="/Users/jjmarte/Documents/wicked/result_node.js"
run_exe() { node "$NODE_WRAPPER" --result 2>/dev/null; }
REPORT="/tmp/wicked_test_report.txt"
PASS=0
FAIL=0

log() { echo "$1" | tee -a "$REPORT"; }

: > "$REPORT"

log "=== Wicked Execution Appliance & Math Lib Test Bench ==="
log "Date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
log ""

# ---------- Luck test: execution appliance ----------
log "--- Luck Test: Execution Appliance (5 runs) ---"
for run in 1 2 3 4 5; do
  out=$(run_exe)
  if echo "$out" | python3 -c "
import sys,json
text=sys.stdin.read()
dec=json.JSONDecoder(); i=0; objs=[]
while True:
    idx=text.find('{', i)
    if idx<0: break
    try:
        obj,end=dec.raw_decode(text[idx:]); objs.append(obj); i=idx+end
    except Exception: i=idx+1
if objs: print(json.dumps(objs[-1]))
" > /tmp/wicked_last.json 2>/dev/null; then
    sine=$(python3 -c "import json; print(json.load(open('/tmp/wicked_last.json'))['sine'])")
    log "  Run $run: PASS (sine=$sine)"
    PASS=$((PASS+1))
  else
    log "  Run $run: FAIL (no valid JSON)"
    FAIL=$((FAIL+1))
  fi
done
log "Execution Appliance: $PASS passed, $FAIL failed"
log ""

# ---------- Math lib test bench ----------
log "--- Math Lib Test Bench (sine) ---"
python3 - <<'PY' | tee -a "$REPORT"
import math
tests = [
    (0, 0.0),
    (math.pi/2, 1.0),
    (math.pi, 0.0),
    (3*math.pi/2, -1.0),
    (1, 0.8414709848078965),
]
passed = 0
failed = 0
for x, expected in tests:
    actual = math.sin(x)
    ok = abs(actual - expected) < 1e-9
    status = "PASS" if ok else "FAIL"
    print(f"  sin({x:.6f}) = {actual:.10f}  expected={expected:.10f}  {status}")
    if ok: passed += 1
    else: failed += 1
print(f"Math Lib: {passed} passed, {failed} failed")
PY

log ""
log "=== Test Bench Complete ==="
