import {readFile, writeFile, mkdir, readdir, stat, unlink} from "node:fs/promises";
import {existsSync} from "node:fs";
import path from "node:path";
import {fileURLToPath} from "node:url";
import type {TemplateEntry} from "./matrix.js";

function libraryRoot(): string {
    // cli/dist/ → cli → library root
    const here = fileURLToPath(new URL(".", import.meta.url));
    return path.resolve(here, "..", "..");
}

const MARKER_HEADER =
    "// =============================================================================\n" +
    "// smc-templates: {id} @ {version}\n" +
    "// source: {source}\n" +
    "// DO NOT EDIT in place — run `ts-templates update` to refresh.\n" +
    "// =============================================================================\n";

function markerFor(id: string, source: string, version: string): string {
    return MARKER_HEADER.replace("{id}", id).replace("{source}", source).replace("{version}", version);
}

export async function addTemplate(entry: TemplateEntry, destRoot: string): Promise<string[]> {
    const srcAbs = path.resolve(libraryRoot(), entry.path);
    const body = await readFile(srcAbs, "utf8");
    const outPath = path.resolve(destRoot, path.basename(entry.path));
    await mkdir(destRoot, {recursive: true});
    const header = markerFor(entry.id, entry.path, "0.1.0");
    const banner = header + "\n";
    // Preserve SPDX + pragma lines at the top; inject banner after them.
    const lines = body.split("\n");
    let insertAt = 0;
    for (let i = 0; i < Math.min(lines.length, 5); i++) {
        const l = lines[i].trim();
        if (l.startsWith("//") || l.startsWith("pragma") || l === "") insertAt = i + 1;
        else break;
    }
    const out = [...lines.slice(0, insertAt), "", banner.trimEnd(), "", ...lines.slice(insertAt)].join("\n");
    await writeFile(outPath, out);
    return [outPath];
}

export async function updateTemplate(entry: TemplateEntry, destRoot: string): Promise<void> {
    await addTemplate(entry, destRoot); // overwrite in place
}

export async function removeTemplate(id: string, destRoot: string): Promise<string[]> {
    if (!existsSync(destRoot)) return [];
    const files = await readdir(destRoot);
    const removed: string[] = [];
    for (const f of files) {
        const p = path.resolve(destRoot, f);
        const st = await stat(p).catch(() => null);
        if (!st || !st.isFile()) continue;
        const body = await readFile(p, "utf8");
        if (body.includes(`smc-templates: ${id} @`)) {
            await unlink(p);
            removed.push(p);
        }
    }
    return removed;
}

export interface InstalledFile {
    id: string;
    path: string;
}

export async function listInstalled(destRoot: string): Promise<InstalledFile[]> {
    if (!existsSync(destRoot)) return [];
    const files = await readdir(destRoot);
    const out: InstalledFile[] = [];
    for (const f of files) {
        const p = path.resolve(destRoot, f);
        const st = await stat(p).catch(() => null);
        if (!st || !st.isFile()) continue;
        const body = await readFile(p, "utf8");
        const m = body.match(/smc-templates:\s+([a-z0-9-]+)\s+@/);
        if (m) out.push({id: m[1], path: p});
    }
    return out;
}
