const { execFileSync } = require("child_process");
const os = require("os");

const EXE = "/Users/jjmarte/Documents/wicked/result";

function findJsonObjects(text) {
  const objs = [];
  let i = 0;
  while (true) {
    const idx = text.indexOf("{", i);
    if (idx < 0) break;
    let depth = 0;
    let inStr = false;
    let esc = false;
    let end = -1;
    for (let j = idx; j < text.length; j++) {
      const ch = text[j];
      if (esc) { esc = false; continue; }
      if (ch === "\\" && inStr) { esc = true; continue; }
      if (ch === '"') inStr = !inStr;
      if (!inStr) {
        if (ch === "{") depth++;
        if (ch === "}") { depth--; if (depth === 0) { end = j + 1; break; } }
      }
    }
    if (end < 0) { i = idx + 1; continue; }
    try {
      objs.push(JSON.parse(text.slice(idx, end)));
    } catch (e) {}
    i = end;
  }
  return objs;
}

function callResultNode() {
  const output = execFileSync(EXE, { encoding: "utf8" });
  const objs = findJsonObjects(output);
  if (!objs.length) throw new Error("No JSON output from executable");
  return objs[objs.length - 1];
}

function detectGpu() {
  const candidates = [
    () => execFileSync("system_profiler", ["SPDisplaysDataType"], { encoding: "utf8" }),
    () => execFileSync("nvidia-smi", ["-L"], { encoding: "utf8" })
  ];
  for (const probe of candidates) {
    try {
      const out = probe();
      if (/chipset model|metal|nvidia|gpu/i.test(out)) return true;
    } catch (e) {}
  }
  return false;
}

class ComputeContainer {
  constructor() {
    this.id = `container_${process.pid}_${Date.now()}`;
    this.state = "always-on";
    this.primeLayer = "hardware";
    this.spaces = {
      cpu: { type: "cpu", layer: this.primeLayer, available: true, cores: os.cpus().length },
      gpu: { type: "gpu", layer: this.primeLayer, available: detectGpu() }
    };
    this.engravings = { cpu: [], gpu: [] };
  }

  availableSpaces() {
    return Object.keys(this.spaces).filter((s) => this.spaces[s].available);
  }

  engrave(space, payload) {
    const target = this.spaces[space];
    if (!target || !target.available) return null;
    const mark = {
      space,
      layer: target.layer,
      prime: true,
      payload,
      at: new Date().toISOString()
    };
    this.engravings[space].push(mark);
    return mark;
  }

  run() {
    const result = callResultNode();
    for (const space of this.availableSpaces()) {
      this.engrave(space, result);
    }
    return result;
  }

  snapshot() {
    return {
      id: this.id,
      state: this.state,
      primeLayer: this.primeLayer,
      spaces: this.spaces,
      engravings: this.engravings
    };
  }
}

let container = null;

function getContainer() {
  if (!container) container = new ComputeContainer();
  return container;
}

function callResultNodeContainer() {
  return getContainer().run();
}

module.exports = {
  callResultNode,
  callResultNodeContainer,
  getContainer,
  ComputeContainer
};

if (require.main === module) {
  const mode = process.argv[2] || "--container";
  if (mode === "--result") {
    console.log(JSON.stringify(callResultNodeContainer()));
  } else if (mode === "--snapshot") {
    console.log(JSON.stringify(getContainer().snapshot(), null, 2));
  } else if (mode === "--legacy") {
    console.log(JSON.stringify(callResultNode(), null, 2));
  } else {
    const result = callResultNodeContainer();
    console.log(JSON.stringify({ result, container: getContainer().snapshot() }, null, 2));
  }
}