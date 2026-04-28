#!/usr/bin/env node
// validate-headers.mjs — fail if any template under src/ is missing one of the
// 10 mandatory NatSpec fields described in Section 3.3 / Table 3.4 of the thesis.
//
// Usage:  node scripts/validate-headers.mjs

import {readFileSync, readdirSync} from "node:fs";
import {fileURLToPath} from "node:url";
import path from "node:path";

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

const REQUIRED = [
  "@title",
  "@author",
  "@notice",
  "@custom:class",
  "@custom:swc",
  "@custom:stride",
  "@custom:invariant",
  "@custom:limitation",
  "@custom:gas",
  "@custom:license",
];

function listTemplates() {
  const out = [];
  const stack = [path.join(REPO_ROOT, "src")];
  while (stack.length) {
    const dir = stack.pop();
    for (const ent of readdirSync(dir, {withFileTypes: true})) {
      const full = path.join(dir, ent.name);
      if (ent.isDirectory()) stack.push(full);
      else if (ent.isFile() && full.endsWith(".sol") && !full.endsWith(".example.sol")) {
        out.push(full);
      }
    }
  }
  return out;
}

const files = listTemplates();
let failed = 0;
for (const f of files) {
  const src = readFileSync(f, "utf8");
  // Inspect the comment block immediately preceding the *template* declaration
  // (abstract contract / contract / library — never `interface`, which may
  // be declared earlier as a local subset of an external ABI).
  const decl = /^(abstract\s+contract|contract|library)\s+\w+/m.exec(src);
  let header = src;
  if (decl) {
    const start = decl.index;
    // Walk back from `start` over consecutive /// comment lines to isolate the
    // header block belonging to this declaration.
    const before = src.slice(0, start);
    const lines = before.split(/\n/);
    let i = lines.length - 1;
    // Strip trailing blank lines.
    while (i >= 0 && lines[i].trim() === "") i--;
    const headerLines = [];
    while (i >= 0 && /^\s*\/\/\//.test(lines[i])) {
      headerLines.unshift(lines[i]);
      i--;
    }
    header = headerLines.join("\n");
  }

  const missing = REQUIRED.filter((tag) => !header.includes(tag));
  if (missing.length) {
    console.error(`✗ ${path.relative(REPO_ROOT, f)}`);
    for (const m of missing) console.error(`    missing: ${m}`);
    failed++;
  } else {
    console.log(`✓ ${path.relative(REPO_ROOT, f)}`);
  }
}

if (failed > 0) {
  console.error(`\n${failed} file(s) failed NatSpec header validation.`);
  process.exit(1);
}
console.log(`\nAll ${files.length} templates pass NatSpec header validation.`);
