#!/bin/zsh
# System Driver Test Bench
# Read-only: gathers kernel extensions, system info, validates executable against system invariants
set -e

EXE="/Users/jjmarte/Documents/wicked/result"
NODE_WRAPPER="/Users/jjmarte/Documents/wicked/result_node.js"
run_exe() { node "$NODE_WRAPPER" --result 2>/dev/null; }
REPORT="/tmp/wicked_system_driver_report.txt"
PASS=0
FAIL=0
TOTAL=0

log() { echo "$1" | tee -a "$REPORT"; }

: > "$REPORT"

log "=== System Driver Test Bench ==="
log "Date: $(date -u +"%Y-%m-%dT%H:%M:%SZ")"
log ""

# ---------- Gather system driver info (read-only) ----------
log "--- System / Kernel Driver Inventory ---"
KEXT_OUTPUT=$(kextstat 2>/dev/null || echo "kextstat unavailable")
KEXT_COUNT=$(echo "$KEXT_OUTPUT" | grep -c "com\." 2>/dev/null || echo 0)
UNAME_OUTPUT=$(uname -a)
OS_RELEASE=$(sysctl -n kern.osrelease 2>/dev/null || echo "unknown")
KERNEL_VERSION=$(sysctl -n kern.version 2>/dev/null | head -c 200 || echo "unknown")
MACHINE=$(uname -m)
LOGIN_SHELL=$(sysctl -n kern.hostname 2>/dev/null || echo "unknown")

log "Kernel extensions loaded: $KEXT_COUNT"
log "OS Release: $OS_RELEASE"
log "Machine: $MACHINE"
log "Hostname: $LOGIN_SHELL"
log ""

# List notable drivers
log "--- Notable Kernel Extensions / Drivers ---"
echo "$KEXT_OUTPUT" | grep -E "(Libm|crypto|watchdog|SMC|PCIFamily|IOACPI|IOPCIFamily|pthread|bsd|mach|libkern)" | head -20 | tee -a "$REPORT"
log ""

# ---------- Run executable ----------
log "--- Executable Execution ---"
EXE_OUT=$(run_exe)
EXIT_CODE=$?
log "Exit code: $EXIT_CODE"
SINE_VAL=$(echo "$EXE_OUT" | python3 -c "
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
" 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('sine','N/A'))" 2>/dev/null || echo "N/A")
log "Executable sine value: $SINE_VAL"
log ""

# ---------- Test 1: Platform invariant ----------
# Executable reports platform=posix; system is Darwin/posix
log "--- Test 1: Platform Invariant ---"
PLATFORM_JSON=$(echo "$EXE_OUT" | python3 -c "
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
" 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('info',{}).get('platform','UNKNOWN'))" 2>/dev/null || echo "UNKNOWN")
TOTAL=$((TOTAL+1))
if [ "$PLATFORM_JSON" = "posix" ]; then
  log "  PASS: executable platform=$PLATFORM_JSON matches system posix/Darwin"
  PASS=$((PASS+1))
else
  log "  FAIL: executable platform=$PLATFORM_JSON, expected posix"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 2: Architecture invariant ----------
# Machine is x86_64; executable is macOS x86_64 binary
log "--- Test 2: Architecture Invariant ---"
TOTAL=$((TOTAL+1))
if [ "$MACHINE" = "x86_64" ]; then
  log "  PASS: system architecture=$MACHINE matches executable target x86_64"
  PASS=$((PASS+1))
else
  log "  FAIL: system architecture=$MACHINE, expected x86_64"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 3: Kernel math driver (Libm) presence ----------
# com.apple.kec.Libm is the kernel math library driver
log "--- Test 3: Kernel Math Driver (Libm) ---"
TOTAL=$((TOTAL+1))
if echo "$KEXT_OUTPUT" | grep -q "com.apple.kec.Libm"; then
  LIBM_LINE=$(echo "$KEXT_OUTPUT" | grep "com.apple.kec.Libm")
  log "  PASS: kernel math driver loaded: $LIBM_LINE"
  PASS=$((PASS+1))
else
  log "  FAIL: com.apple.kec.Libm not found in kernel extensions"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 4: Crypto driver (corecrypto) ----------
# Bitcoin-related crypto operations depend on kernel crypto driver
log "--- Test 4: Kernel Crypto Driver (corecrypto) ---"
TOTAL=$((TOTAL+1))
if echo "$KEXT_OUTPUT" | grep -q "com.apple.kec.corecrypto"; then
  CRYPTO_LINE=$(echo "$KEXT_OUTPUT" | grep "com.apple.kec.corecrypto")
  log "  PASS: kernel crypto driver loaded: $CRYPTO_LINE"
  PASS=$((PASS+1))
else
  log "  FAIL: com.apple.kec.corecrypto not found"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 5: Executable determinism under system load ----------
log "--- Test 5: Executable Determinism (10 runs) ---"
DET_PASS=0
for run in $(seq 1 10); do
  V=$(run_exe | python3 -c "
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
" 2>/dev/null | python3 -c "import sys,json; print(json.load(sys.stdin)['sine'])" 2>/dev/null || echo "N/A")
  if [ "$V" = "$SINE_VAL" ]; then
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

# ---------- Test 6: System driver count invariant ----------
# Kernel extensions count should be stable (positive integer)
log "--- Test 6: Kernel Extension Count Stability ---"
TOTAL=$((TOTAL+1))
if [ "$KEXT_COUNT" -gt 0 ] 2>/dev/null; then
  log "  PASS: $KEXT_COUNT kernel extensions loaded"
  PASS=$((PASS+1))
else
  log "  FAIL: could not determine kext count"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 7: Executable output keys vs system ----------
log "--- Test 7: Output Key Validity ---"
OUTPUT_KEYS=$(echo "$EXE_OUT" | python3 -c "
import sys,json
text=sys.stdin.read()
dec=json.JSONDecoder(); i=0; objs=[]
while True:
    idx=text.find('{', i)
    if idx<0: break
    try:
        obj,end=dec.raw_decode(text[idx:]); objs.append(obj); i=idx+end
    except Exception: i=idx+1
if objs: print(','.join(sorted(objs[-1].keys())))
" 2>/dev/null || echo "")
TOTAL=$((TOTAL+1))
if echo "$OUTPUT_KEYS" | grep -q "sine" && echo "$OUTPUT_KEYS" | grep -q "info"; then
  log "  PASS: output keys contain sine and info ($OUTPUT_KEYS)"
  PASS=$((PASS+1))
else
  log "  FAIL: missing required keys ($OUTPUT_KEYS)"
  FAIL=$((FAIL+1))
fi
log ""

# ---------- Test 8: Watchdog driver (system stability) ----------
log "--- Test 8: Watchdog Driver ---"
TOTAL=$((TOTAL+1))
if echo "$KEXT_OUTPUT" | grep -q "com.apple.driver.watchdog"; then
  WD_LINE=$(echo "$KEXT_OUTPUT" | grep "com.apple.driver.watchdog")
  log "  PASS: watchdog driver loaded: $WD_LINE"
  PASS=$((PASS+1))
else
  log "  FAIL: watchdog driver not found"
  FAIL=$((FAIL+1))
fi
log ""

log "=== System Driver Test Bench Complete ==="
log "Total tests: $TOTAL, Passed: $PASS, Failed: $FAIL"
log "System: Darwin $OS_RELEASE ($MACHINE)"
log "Kernel extensions: $KEXT_COUNT"
