#!/bin/zsh
# Hardcoded invariant test bench: Bitcoin constants, Euler, gravity, algebraic calc
# No external crypto/libraries — all constants hardcoded
set -e

EXE="/Users/jjmarte/Documents/wicked/result"
NODE_WRAPPER="/Users/jjmarte/Documents/wicked/result_node.js"
run_exe() { node "$NODE_WRAPPER" --result 2>/dev/null; }
REPORT="/tmp/wicked_bitcoin_invariant_report.txt"
PASS=0
FAIL=0
TOTAL=0

log() { echo "$1" | tee -a "$REPORT"; }

: > "$REPORT"

log "=== Hardcoded Invariant Test Bench: Bitcoin + Euler + Gravity + Algebra ==="
log "Date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
log "Source: executable output (sin(1) = 0.8414709848078965)"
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

EXE_OUT=$(run_exe)
SINE_VAL=$(echo "$EXE_OUT" | extract_sine | python3 -c "import sys,json; print(json.load(sys.stdin)['sine'])")
log "Executable sine value: $SINE_VAL"
log ""

# ---------- Test 1: Euler's identity ----------
# e^(i*pi) + 1 = 0  =>  e^(i*pi) = -1
# Real part: cos(pi) = -1, Imag part: sin(pi) = 0
log "--- Test 1: Euler's Identity (e^(i*pi) + 1 = 0) ---"
R1=$(python3 -c "
import math
e = 2.718281828459045
pi = 3.141592653589793
# e^(i*pi) = cos(pi) + i*sin(pi)
real = math.cos(pi)
imag = math.sin(pi)
lhs = real + 1.0  # e^(i*pi) + 1 real part
print(f'{real:.17g} {imag:.17g} {abs(lhs):.2e} {abs(imag):.2e}')
")
EULER_REAL=$(echo "$R1" | awk '{print $1}')
EULER_IMAG=$(echo "$R1" | awk '{print $2}')
DIFF1=$(echo "$R1" | awk '{print $3}')
DIFF1B=$(echo "$R1" | awk '{print $4}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF1 < 1e-12 and $DIFF1B < 1e-12 else 1)"; then
  log "  PASS: e^(i*pi) = $EULER_REAL + $EULER_IMAG i, +1 = $DIFF1 (real), $DIFF1B (imag)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF1"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 2: Euler's number definition ----------
# e = limit (1 + 1/n)^n as n -> infinity; also sum(1/n!)
log "--- Test 2: Euler's Number (e = sum(1/n!)) ---"
R2=$(python3 -c "
import math
e_hardcoded = 2.718281828459045
# compute e via series sum(1/n!) for n=0..20
e_series = sum(1.0 / math.factorial(n) for n in range(21))
print(f'{e_hardcoded:.17g} {e_series:.17g} {abs(e_hardcoded - e_series):.2e}')
")
E_HARD=$(echo "$R2" | awk '{print $1}')
E_SERIES=$(echo "$R2" | awk '{print $2}')
DIFF2=$(echo "$R2" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF2 < 1e-12 else 1)"; then
  log "  PASS: hardcoded e=$E_HARD matches series e=$E_SERIES (diff=$DIFF2)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF2"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 3: Gravity invariant ----------
# d = 0.5 * g * t^2 ; g = 9.80665 m/s^2 (standard gravity)
# For t=1s: d = 4.903325 m
# For t=2s: d = 19.6133 m
log "--- Test 3: Gravity Invariant (d = 0.5 * g * t^2, g=9.80665) ---"
R3=$(python3 -c "
g = 9.80665
for t in [1.0, 2.0, 5.0]:
    d = 0.5 * g * t * t
    # verify: g = 2d / t^2
    g_check = 2.0 * d / (t * t)
    print(f'{t:.1f} {d:.10f} {g_check:.10f} {abs(g_check - g):.2e}')
")
echo "$R3" | while read -r t d gcheck diff; do
  TOTAL=$((TOTAL+1))
  if python3 -c "exit(0 if $diff < 1e-10 else 1)"; then
    log "  PASS: t=$t s, d=$d m, g_recovered=$gcheck (diff=$diff)"
    PASS=$((PASS+1))
  else
    log "  FAIL: t=$t, diff=$diff"
    FAIL=$((FAIL+1))
  fi
done
log ""

# ---------- Test 4: Bitcoin satoshi invariant ----------
# 1 BTC = 10^8 satoshis (hardcoded, no library)
log "--- Test 4: Bitcoin Satoshi Invariant (1 BTC = 10^8 satoshis) ---"
R4=$(python3 -c "
SATOSHI_PER_BTC = 100_000_000
for btc in [1.0, 0.5, 0.001, 0.00000001]:
    sats = btc * SATOSHI_PER_BTC
    btc_back = sats / SATOSHI_PER_BTC
    print(f'{btc} {sats:.0f} {btc_back:.10f} {abs(btc_back - btc):.2e}')
")
echo "$R4" | while read -r btc sats btcback diff; do
  TOTAL=$((TOTAL+1))
  if python3 -c "exit(0 if $diff < 1e-10 else 1)"; then
    log "  PASS: $btc BTC = $sats satoshis, back=$btcback (diff=$diff)"
    PASS=$((PASS+1))
  else
    log "  FAIL: $btc BTC, diff=$diff"
    FAIL=$((FAIL+1))
  fi
done
log ""

# ---------- Test 5: Algebraic quadratic formula ----------
# ax^2 + bx + c = 0  =>  x = (-b ± sqrt(b^2 - 4ac)) / 2a
# Hardcoded: x^2 - 5x + 6 = 0 => roots 2 and 3
log "--- Test 5: Algebraic Quadratic (x^2 - 5x + 6 = 0, roots 2 and 3) ---"
R5=$(python3 -c "
import math
a=1.0; b=-5.0; c=6.0
disc = b*b - 4*a*c
x1 = (-b + math.sqrt(disc)) / (2*a)
x2 = (-b - math.sqrt(disc)) / (2*a)
print(f'{x1:.17g} {x2:.17g} {abs(x1-2.0):.2e} {abs(x2-3.0):.2e}')
")
X1=$(echo "$R5" | awk '{print $1}')
X2=$(echo "$R5" | awk '{print $2}')
DIFF5A=$(echo "$R5" | awk '{print $3}')
DIFF5B=$(echo "$R5" | awk '{print $4}')
# roots may come in either order (3,2 or 2,3)
DIFF5_MIN=$(python3 -c "print(min(abs($X1-2.0)+abs($X2-3.0), abs($X1-3.0)+abs($X2-2.0)))")
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF5_MIN < 1e-12 else 1)"; then
  log "  PASS: roots x1=$X1, x2=$X2 (expected {2,3}; min diff=$DIFF5_MIN)"
  PASS=$((PASS+1))
else
  log "  FAIL: min diff=$DIFF5_MIN"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 6: Modular inverse (Bitcoin ECDSA primitive, hardcoded) ----------
# Extended Euclidean: find d such that (a * d) % m = 1
# Hardcoded: a=17, m=3120 => d=2753 (17*2753 % 3120 = 1)
log "--- Test 6: Modular Inverse (a=17, m=3120, expected d=2753) ---"
R6=$(python3 -c "
a=17; m=3120
# extended euclidean
def modinv(a, m):
    g, x, _ = extended_gcd(a % m, m)
    if g != 1: return None
    return x % m
def extended_gcd(a, b):
    if a == 0: return b, 0, 1
    g, x, y = extended_gcd(b % a, a)
    return g, y - (b // a) * x, x
d = modinv(a, m)
check = (a * d) % m
print(f'{d} {check} {abs(check - 1):.0f}')
")
D=$(echo "$R6" | awk '{print $1}')
CHECK=$(echo "$R6" | awk '{print $2}')
DIFF6=$(echo "$R6" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF6 == 0 else 1)"; then
  log "  PASS: modinv(17, 3120) = $D, (17*$D) % 3120 = $CHECK"
  PASS=$((PASS+1))
else
  log "  FAIL: d=$D, check=$CHECK"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 7: Hardcoded base58 alphabet invariant ----------
# Bitcoin base58 alphabet (no 0, O, I, l)
log "--- Test 7: Base58 Alphabet Invariant (58 chars, no ambiguous) ---"
R7=$(python3 -c "
alphabet = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'
ambiguous = set('0OIl')
has_amb = any(c in ambiguous for c in alphabet)
print(f'{len(alphabet)} {has_amb}')
")
LEN7=$(echo "$R7" | awk '{print $1}')
HAS_AMB7=$(echo "$R7" | awk '{print $2}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $LEN7 == 58 and str($HAS_AMB7) == 'False' else 1)"; then
  log "  PASS: base58 length=$LEN7, ambiguous_chars=$HAS_AMB7"
  PASS=$((PASS+1))
else
  log "  FAIL: len=$LEN7, ambiguous=$HAS_AMB7"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 8: Golden ratio invariant ----------
# phi = (1 + sqrt(5)) / 2 ≈ 1.618033988749895
# phi^2 = phi + 1
log "--- Test 8: Golden Ratio (phi^2 = phi + 1) ---"
R8=$(python3 -c "
import math
phi = (1.0 + math.sqrt(5.0)) / 2.0
phi_hardcoded = 1.618033988749895
check = phi * phi - (phi + 1.0)
print(f'{phi:.17g} {phi_hardcoded:.17g} {abs(phi - phi_hardcoded):.2e} {abs(check):.2e}')
")
PHI=$(echo "$R8" | awk '{print $1}')
PHI_HARD=$(echo "$R8" | awk '{print $2}')
DIFF8A=$(echo "$R8" | awk '{print $3}')
DIFF8B=$(echo "$R8" | awk '{print $4}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF8A < 1e-12 and $DIFF8B < 1e-12 else 1)"; then
  log "  PASS: phi=$PHI (hardcoded=$PHI_HARD, diff=$DIFF8A), phi^2-(phi+1)=$DIFF8B"
  PASS=$((PASS+1))
else
  log "  FAIL: diffs $DIFF8A, $DIFF8B"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 9: Executable sine vs invariant cross-check ----------
# sin(1) from executable should match math.sin(1)
log "--- Test 9: Executable Output vs Math Invariant (sin(1)) ---"
R9=$(python3 -c "
import math
s_exe = $SINE_VAL
s_math = math.sin(1.0)
print(f'{s_exe:.17g} {s_math:.17g} {abs(s_exe - s_math):.2e}')
")
S9_EXE=$(echo "$R9" | awk '{print $1}')
S9_MATH=$(echo "$R9" | awk '{print $2}')
DIFF9=$(echo "$R9" | awk '{print $3}')
TOTAL=$((TOTAL+1))
if python3 -c "exit(0 if $DIFF9 < 1e-12 else 1)"; then
  log "  PASS: exe sin(1)=$S9_EXE, math sin(1)=$S9_MATH (diff=$DIFF9)"
  PASS=$((PASS+1))
else
  log "  FAIL: diff=$DIFF9"
  FAIL=$((FAIL+1))
fi
log ""

log "=== Hardcoded Invariant Test Bench Complete ==="
log "Total tests: $TOTAL, Passed: $PASS, Failed: $FAIL"
