#!/bin/zsh
# Hard mathematical deconstruction & reconstruction test bench
# Operates on the executable's actual output (sin(1)) using identities
set -e

EXE="/Users/jjmarte/Documents/wicked/result"
NODE_WRAPPER="/Users/jjmarte/Documents/wicked/result_node.js"
run_exe() { node "$NODE_WRAPPER" --result 2>/dev/null; }
REPORT="/tmp/wicked_hard_math_report.txt"
PASS=0
FAIL=0
TOTAL=0

log() { echo "$1" | tee -a "$REPORT"; }

: > "$REPORT"

log "=== Hard Mathematical Deconstruction & Reconstruction Test Bench ==="
log "Date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
log "Target: executable output (deterministic sin(1))"
log ""

extract_sine() {
  python3 -c "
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
" 2>/dev/null
}

# Run executable once, capture sine value
EXE_OUT=$(run_exe)
SINE_VAL=$(echo "$EXE_OUT" | extract_sine | python3 -c "import sys,json; print(json.load(sys.stdin)['sine'])")
log "Executable sine value: $SINE_VAL"
log ""

PY="
import math
s = float('$SINE_VAL')
print(s)
"

# ---------- Test 1: Pythagorean identity ----------
log "--- Test 1: Pythagorean Identity (sin^2 + cos^2 = 1) ---"
R1=$(python3 -c "
import math
s = $SINE_VAL
s2 = s * s
c2 = 1.0 - s2
c_rec = math.sqrt(max(0.0, c2))
c_dir = math.cos(1.0)
print(f'{c_rec:.17g} {c_dir:.17g} {abs(c_rec - abs(c_dir)):.2e}')
")
COS_REC=$(echo "$R1" | awk '{print $1}')
COS_DIR=$(echo "$R1" | awk '{print $2}')
DIFF1=$(echo "$R1" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF1 < 1e-12 else 1)"; then
  log "  PASS: reconstructed cos(1)=$COS_REC matches direct cos(1)=$COS_DIR (diff=$DIFF1)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF1"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 2: Double-angle reconstruction ----------
log "--- Test 2: Double-Angle Reconstruction (sin(2) = 2*sin(1)*cos(1)) ---"
R2=$(python3 -c "
import math
s = $SINE_VAL
c = $COS_REC
s2_rec = 2 * s * c
s2_dir = math.sin(2.0)
print(f'{s2_rec:.17g} {s2_dir:.17g} {abs(s2_rec - s2_dir):.2e}')
")
SIN2_REC=$(echo "$R2" | awk '{print $1}')
SIN2_DIR=$(echo "$R2" | awk '{print $2}')
DIFF2=$(echo "$R2" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF2 < 1e-12 else 1)"; then
  log "  PASS: reconstructed sin(2)=$SIN2_REC matches direct sin(2)=$SIN2_DIR (diff=$DIFF2)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF2"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 3: Half-angle reconstruction ----------
log "--- Test 3: Half-Angle Reconstruction (sin(1) = sqrt((1-cos(2))/2)) ---"
R3=$(python3 -c "
import math
s = $SINE_VAL
c2_dir = math.cos(2.0)
s1_half = math.sqrt((1.0 - c2_dir) / 2.0)
print(f'{s1_half:.17g} {s:.17g} {abs(s1_half - s):.2e}')
")
SIN1_HALF=$(echo "$R3" | awk '{print $1}')
SINE_VAL2=$(echo "$R3" | awk '{print $2}')
DIFF3=$(echo "$R3" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF3 < 1e-12 else 1)"; then
  log "  PASS: half-angle reconstructed sin(1)=$SIN1_HALF matches executable=$SINE_VAL2 (diff=$DIFF3)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF3"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 4: Euler's formula reconstruction ----------
log "--- Test 4: Euler Formula Reconstruction (|e^i| = 1, arg = 1 rad) ---"
R4=$(python3 -c "
import math
s = $SINE_VAL
c = $COS_REC
mag = math.sqrt(c*c + s*s)
arg = math.atan2(s, c)
print(f'{mag:.17g} {arg:.17g} {abs(mag-1.0):.2e} {abs(arg-1.0):.2e}')
")
EULER_MAG=$(echo "$R4" | awk '{print $1}')
EULER_ARG=$(echo "$R4" | awk '{print $2}')
DIFF4A=$(echo "$R4" | awk '{print $3}')
DIFF4B=$(echo "$R4" | awk '{print $4}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF4A < 1e-12 and $DIFF4B < 1e-12 else 1)"; then
  log "  PASS: |e^i|=$EULER_MAG (diff=$DIFF4A), arg(e^i)=$EULER_ARG rad (diff=$DIFF4B)"
  PASS=$((PASS+1))
else
  log "  FAIL: mag diff=$DIFF4A, arg diff=$DIFF4B"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 5: Determinism ----------
log "--- Test 5: Determinism (10 consecutive runs) ---"
DET_PASS=0
for run in $(seq 1 10); do
  V=$(run_exe | extract_sine | python3 -c "import sys,json; print(json.load(sys.stdin)['sine'])")
  if python3 -c "exit(0 if abs(float('$V') - float('$SINE_VAL')) < 1e-15 else 1)"; then
    DET_PASS=$((DET_PASS+1))
  fi
done
TOTAL=$((TOTAL+1))
if [ "$DET_PASS" -eq 10 ]; then
  log "  PASS: all 10 runs identical ($SINE_VAL)"
  PASS=$((PASS+1))
else
  log "  FAIL: $DET_PASS/10 runs matched"
  FAIL=$((FAIL+1))
fi
log ""

log "=== Hard Mathematical Test Bench Complete ==="
log "Total tests: $TOTAL, Passed: $PASS, Failed: $FAIL"
log "Sine value under test: $SINE_VAL"
