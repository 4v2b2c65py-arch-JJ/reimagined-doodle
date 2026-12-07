const fs = require("fs");
const path = require("path");

const BASE = "/Users/jjmarte/Documents/wicked";
const ALLOWLIST_PATH = path.join(BASE, "allowlist.json");
const NODE_BANK_PATH = path.join(BASE, "node_bank_failures.json");

function loadJson(p) {
  try {
    return JSON.parse(fs.readFileSync(p, "utf8"));
  } catch (e) {
    return null;
  }
}

function saveJson(p, obj) {
  fs.writeFileSync(p, JSON.stringify(obj, null, 2) + "\n", "utf8");
}

const allowlist = loadJson(ALLOWLIST_PATH) || { allowlist: {}, version: 1 };
let nodeBank = loadJson(NODE_BANK_PATH) || {
  bank: "allowlist_failure_node_bank",
  version: 1,
  failures: [],
  stats: { total_failures: 0, failures_by_type: {}, failures_by_command: {}, last_failure: null }
};

function recordFailure(type, command, detail, expected, actual) {
  const entry = {
    id: `fail_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
    timestamp: new Date().toISOString(),
    type,
    command,
    detail,
    expected,
    actual
  };
  nodeBank.failures.push(entry);
  nodeBank.stats.total_failures = nodeBank.failures.length;
  nodeBank.stats.last_failure = entry.timestamp;
  nodeBank.stats.failures_by_type[type] = (nodeBank.stats.failures_by_type[type] || 0) + 1;
  nodeBank.stats.failures_by_command[command] = (nodeBank.stats.failures_by_command[command] || 0) + 1;
  saveJson(NODE_BANK_PATH, nodeBank);
  return entry;
}

function checkCommand(cmd) {
  const allowed = allowlist.allowlist.commands || [];
  if (!allowed.includes(cmd)) {
    return recordFailure("command_not_allowed", cmd, "Command not in allowlist", allowed.join(", "), cmd);
  }
  return null;
}

function checkOutputKey(key) {
  const allowed = allowlist.allowlist.outputs || [];
  if (!allowed.includes(key)) {
    return recordFailure("output_key_not_allowed", "result", `Output key not in allowlist: ${key}`, allowed.join(", "), key);
  }
  return null;
}

function checkMathOp(op) {
  const allowed = allowlist.allowlist.math_ops || [];
  if (!allowed.includes(op)) {
    return recordFailure("math_op_not_allowed", "math", `Math operation not in allowlist: ${op}`, allowed.join(", "), op);
  }
  return null;
}

function checkPlatform(platform) {
  const allowed = allowlist.allowlist.platforms || [];
  if (!allowed.includes(platform)) {
    return recordFailure("platform_not_allowed", "result", `Platform not in allowlist: ${platform}`, allowed.join(", "), platform);
  }
  return null;
}

function checkExitCode(code) {
  const allowed = allowlist.allowlist.exit_codes || [];
  if (!allowed.includes(code)) {
    return recordFailure("exit_code_not_allowed", "result", `Exit code not in allowlist: ${code}`, allowed.join(", "), code);
  }
  return null;
}

function getFailures() {
  return nodeBank.failures;
}

function getStats() {
  return nodeBank.stats;
}

function clearFailures() {
  nodeBank.failures = [];
  nodeBank.stats = {
    total_failures: 0,
    failures_by_type: {},
    failures_by_command: {},
    last_failure: null
  };
  saveJson(NODE_BANK_PATH, nodeBank);
}

module.exports = {
  recordFailure,
  checkCommand,
  checkOutputKey,
  checkMathOp,
  checkPlatform,
  checkExitCode,
  getFailures,
  getStats,
  clearFailures,
  allowlist,
  nodeBank
};

if (require.main === module) {
  console.log(JSON.stringify({ stats: getStats(), failures: getFailures() }, null, 2));
}
