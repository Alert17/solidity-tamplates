#!/usr/bin/env node
/**
 * Structural validator for compatibility.yaml.
 * Checks:
 *   - every relation references templates that exist in the catalogue
 *     (or uses the "*" wildcard);
 *   - every template's declared `path` exists on disk;
 *   - no duplicate template ids.
 */
import {readFile, stat} from "node:fs/promises";
import path from "node:path";
import {fileURLToPath, pathToFileURL} from "node:url";

// Resolve YAML via the CLI's installed deps so the script has no root package.json.
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const yamlUrl = pathToFileURL(path.join(root, "cli", "node_modules", "yaml", "dist", "index.js")).href;
const YAML = (await import(yamlUrl)).default;

const raw = await readFile(path.join(root, "compatibility.yaml"), "utf8");
const m = YAML.parse(raw);

const errors = [];

const seen = new Set();
for (const t of m.templates) {
    if (seen.has(t.id)) errors.push(`duplicate id: ${t.id}`);
    seen.add(t.id);
    try {
        await stat(path.join(root, t.path));
    } catch {
        errors.push(`missing file for ${t.id}: ${t.path}`);
    }
}

for (const rel of m.relations ?? []) {
    if (rel.a !== "*" && !seen.has(rel.a)) errors.push(`relation.a unknown: ${rel.a}`);
    if (rel.b !== "*" && !seen.has(rel.b)) errors.push(`relation.b unknown: ${rel.b}`);
    if (!["compatible", "recommended", "redundant", "conflict", "ordered"].includes(rel.kind)) {
        errors.push(`unknown relation.kind: ${rel.kind}`);
    }
}

if (errors.length) {
    for (const e of errors) console.error("  - " + e);
    console.error(`\n${errors.length} error(s) in compatibility.yaml`);
    process.exit(1);
}
console.log(`compatibility.yaml OK — ${m.templates.length} templates, ${(m.relations ?? []).length} relations`);
