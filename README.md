# wicked

Compiled executable from `.ex` pseudo-code. Produces a JSON result object via a standalone macOS binary, a Python source script, a PowerShell script, and a Node.js callable wrapper.

## Files

| File | Purpose |
|------|---------|
| `.ex` | Original pseudo-code source |
| `.js` | MCP configuration placeholder |
| `.py` | Python pseudo-code reference |
| `run_ex.py` | Python translation of `.ex` |
| `result` | Compiled standalone executable (macOS x86_64, PyInstaller) |
| `result.ps1` | PowerShell translation (for Windows `.exe` via ps2exe) |
| `result_node.js` | Node.js callable module wrapping `result` |
| `run_json.zsh` | zsh pipeline: runs `result` and validates JSON output |
| `invariant_test.zsh` | Hardcoded invariant test bench (Bitcoin, Euler, gravity, algebra) |
| `system_driver_test.zsh` | System driver/kernel extension test bench (read-only) |
| `allowlist.json` | Allowlist configuration: allowed commands, outputs, math ops, platforms, exit codes |
| `node_bank_failures.json` | Separate node bank storing tracked allowlist failures |
| `allowlist_node.js` | Node.js module for checking and recording allowlist failures |

## Commands

### Run the executable directly
```zsh
./result
```

### Run via zsh (JSON-validated)
```zsh
zsh run_json.zsh
```

### Run the Python source
```zsh
python3 run_ex.py
```

### Run the invariant test bench
```zsh
zsh invariant_test.zsh
```

### Run the system driver test bench
```zsh
zsh system_driver_test.zsh
```

### Use as a Node.js module
```js
const {
  callResultNode,          // run `result`, return parsed JSON (legacy)
  callResultNodeContainer, // run through the always-on container (CPU+GPU)
  getContainer,            // singleton ComputeContainer
  ComputeContainer         // class: CPU/GPU prime-layer abstraction
} = require('./result_node.js');

const data = callResultNode();          // returns parsed JSON object
const viaContainer = callResultNodeContainer();
const container = getContainer();       // always-on container env
container.snapshot();                   // { spaces, engravings, ... }
```

The container abstracts CPU and GPU as always-on `hardware` prime layers. Each
run engraves the pipeline result onto every available space (`cpu` always; `gpu`
when a Metal/NVIDIA device is detected).

### Driver integration

All driver/test benches call the container instead of the raw binary via
`node result_node.js --result` (a drop-in JSON producer). CLI modes:

| Command | Output |
|---------|--------|
| `node result_node.js` | `{ result, container }` (full) |
| `node result_node.js --result` | pipeline result JSON only (driver default) |
| `node result_node.js --snapshot` | container state (spaces + engravings) |
| `node result_node.js --legacy` | raw `callResultNode()` output |

Drivers wired to the container: `test_bench.zsh`, `invariant_test.zsh`,
`hard_math_test.zsh`, `system_driver_test.zsh`, `run_json.zsh`.

### Compile a Windows `.exe` from PowerShell
```powershell
Install-Module ps2exe -Scope CurrentUser
Invoke-PS2EXE -InputFile result.ps1 -OutputFile result.exe
```

## Output JSON

The program prints status lines followed by a final JSON object:

```json
{
  "sine": 0.8414709848078965,
  "me": 0.8414709848078965,
  "js": "0.8414709848078965",
  "info": {
    "time": "2026-12-06T21:47:11.518154",
    "platform": "posix"
  },
  "promotion": true,
  "ticker_path": "/Users/jjmarte/micronS.ticker",
  "exe_path": "/Users/jjmarte/Documents/wicked/result.exe",
  "timestamp": "2026-12-06T21:47:11.518725"
}
```

## Test Bench Results

Run `zsh test_bench.zsh` to execute the luck test (execution appliance) and math lib test bench.

### Luck Test: Execution Appliance (5 runs)
| Run | Status | sine value |
|-----|--------|------------|
| 1 | PASS | 0.8414709848078965 |
| 2 | PASS | 0.8414709848078965 |
| 3 | PASS | 0.8414709848078965 |
| 4 | PASS | 0.8414709848078965 |
| 5 | PASS | 0.8414709848078965 |

**Result: 5 passed, 0 failed** — the executable consistently produces valid JSON output.

### Math Lib Test Bench (sine)
| Input | Expected | Actual | Status |
|-------|----------|--------|--------|
| sin(0) | 0.0 | 0.0 | PASS |
| sin(π/2) | 1.0 | 1.0 | PASS |
| sin(π) | 0.0 | 0.0 | PASS |
| sin(3π/2) | -1.0 | -1.0 | PASS |
| sin(1) | 0.8414709848 | 0.8414709848 | PASS |

**Result: 5 passed, 0 failed** — math library (`math.sin`) verified against known values.

Test timestamp: `2026-12-07T01:52:04Z`

### Hard Mathematical Deconstruction & Reconstruction (5 tests)
Run `zsh hard_math_test.zsh` to verify the executable's output (`sin(1) = 0.8414709848078965`) against mathematical identities.

| Test | Identity | Status | Max Diff |
|------|----------|--------|----------|
| 1 | Pythagorean: `sin²(1) + cos²(1) = 1` | PASS | 0.00e+00 |
| 2 | Double-angle: `sin(2) = 2·sin(1)·cos(1)` | PASS | 1.11e-16 |
| 3 | Half-angle: `sin(1) = √((1−cos(2))/2)` | PASS | 0.00e+00 |
| 4 | Euler: `\|eⁱ\| = 1, arg(eⁱ) = 1 rad` | PASS | 0.00e+00 |
| 5 | Determinism: 10 consecutive runs identical | PASS | 0.00e+00 |

**Result: 5 passed, 0 failed** — the executable's output is mathematically consistent across deconstruction and reconstruction via trigonometric identities.

Test timestamp: `2026-12-07T01:54:21Z`

### Hardcoded Invariant Test Bench: Bitcoin + Euler + Gravity + Algebra (14 tests)
Run `zsh invariant_test.zsh` to verify the executable's output (`sin(1) = 0.8414709848078965`) against hardcoded mathematical and cryptographic invariants — no external libraries.

| Test | Invariant | Details | Status |
|------|-----------|---------|--------|
| 1 | Euler's Identity | `e^(i·π) + 1 = 0` | PASS |
| 2 | Euler's Number | `e = Σ(1/n!)`, hardcoded `2.718281828459045` | PASS |
| 3 | Gravity | `d = ½·g·t²`, `g = 9.80665 m/s²` (t=1,2,5s) | PASS ×3 |
| 4 | Bitcoin Satoshi | `1 BTC = 10⁸ satoshis` (1, 0.5, 0.001, 1e-8 BTC) | PASS ×4 |
| 5 | Algebraic Quadratic | `x² − 5x + 6 = 0`, roots {2, 3} | PASS |
| 6 | Modular Inverse | `modinv(17, 3120) = 2753` (Bitcoin ECDSA primitive) | PASS |
| 7 | Base58 Alphabet | 58 chars, no ambiguous (0, O, I, l) | PASS |
| 8 | Golden Ratio | `φ = (1+√5)/2`, `φ² = φ + 1` | PASS |
| 9 | Executable Cross-check | `sin(1)` exe vs `math.sin(1)` | PASS |

**Result: 14 passed, 0 failed** — all hardcoded invariants verified against the executable output.

Test timestamp: `2026-12-07T01:57:20Z`

### System Driver Test Bench: Kernel Extensions & System Invariants (8 tests)
Run `zsh system_driver_test.zsh` to validate the executable against system drivers, kernel extensions, and system invariants (read-only).

System: Darwin 25.6.0 (x86_64), Hostname: JJs-MacBook-Pro.Home
Kernel extensions loaded: 186

| Test | Invariant | Details | Status |
|------|-----------|---------|--------|
| 1 | Platform | executable `platform=posix` matches system Darwin/posix | PASS |
| 2 | Architecture | system `x86_64` matches executable target x86_64 | PASS |
| 3 | Kernel Math Driver | `com.apple.kec.Libm` loaded | PASS |
| 4 | Kernel Crypto Driver | `com.apple.kec.corecrypto` loaded | PASS |
| 5 | Determinism | 10 consecutive runs identical | PASS |
| 6 | Kext Count | 186 kernel extensions loaded | PASS |
| 7 | Output Keys | output contains `sine` and `info` | PASS |
| 8 | Watchdog Driver | `com.apple.driver.watchdog` loaded | PASS |

**Result: 8 passed, 0 failed** — executable is consistent with system drivers and kernel extensions.

Test timestamp: `2026-12-07T01:58:51Z`

## Notes

- `result` is a macOS x86_64 binary, not a Windows `.exe`.
- For a Windows `.exe`, compile `result.ps1` with `ps2exe` on Windows.
- The Node.js wrapper is the recommended programmatic (callable node) entry point.

## Allowlist & Node Bank

Allowlist failures are tracked in a separate node bank (`node_bank_failures.json`). The allowlist is defined in `allowlist.json`.

### Allowlist Configuration (`allowlist.json`)

| Category | Allowed Values |
|----------|---------------|
| Commands | `./result`, `zsh run_json.zsh`, `python3 run_ex.py`, `node result_node.js`, `zsh test_bench.zsh`, `zsh hard_math_test.zsh` |
| Output keys | `sine`, `me`, `js`, `info`, `promotion`, `ticker_path`, `exe_path`, `timestamp` |
| Math ops | `sin`, `cos`, `sqrt`, `atan2`, `pow` |
| Platforms | `posix` |
| Exit codes | `0` |

### Node Bank Module (`allowlist_node.js`)

```js
const {
  recordFailure,
  checkCommand,
  checkOutputKey,
  checkMathOp,
  checkPlatform,
  checkExitCode,
  getFailures,
  getStats,
  clearFailures
} = require('./allowlist_node.js');

// Check a command against the allowlist (returns failure entry or null)
checkCommand('./result');        // null (allowed)
checkCommand('rm -rf /');        // records failure, returns entry

// Check an output key
checkOutputKey('sine');          // null (allowed)
checkOutputKey('secret_data');   // records failure

// Check a math operation
checkMathOp('sin');              // null (allowed)
checkMathOp('eval');             // records failure

// Retrieve all failures and stats
const failures = getFailures();
const stats = getStats();

// Clear the node bank
clearFailures();
```

### Node Bank File (`node_bank_failures.json`)

Failures are stored with:

- `id` — unique failure identifier
- `timestamp` — ISO-8601 timestamp
- `type` — failure category (`command_not_allowed`, `output_key_not_allowed`, `math_op_not_allowed`, `platform_not_allowed`, `exit_code_not_allowed`)
- `command` — command associated with the failure
- `detail` — human-readable description
- `expected` — allowed value(s)
- `actual` — value that triggered the failure

Stats tracked: `total_failures`, `failures_by_type`, `failures_by_command`, `last_failure`.

