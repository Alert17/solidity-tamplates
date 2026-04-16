import {readFile} from "node:fs/promises";
import {fileURLToPath} from "node:url";
import path from "node:path";
import YAML from "yaml";

export interface TemplateEntry {
    id: string;
    class: string;
    path: string;
    evm: string;
}

export interface Relation {
    a: string;
    b: string;
    kind: "compatible" | "recommended" | "redundant" | "conflict" | "ordered";
    note?: string;
}

export interface Matrix {
    version: number;
    templates: TemplateEntry[];
    relations: Relation[];
}

const MATRIX_CANDIDATES = [
    "compatibility.yaml",
    path.join("..", "compatibility.yaml"),
    path.join("..", "..", "compatibility.yaml"),
];

export async function loadMatrix(startDir: string = process.cwd()): Promise<Matrix> {
    // Search upward for compatibility.yaml so the CLI works both when run
    // from the library root and when installed as a dep in a consumer repo.
    let dir = startDir;
    for (let i = 0; i < 6; i++) {
        for (const rel of MATRIX_CANDIDATES) {
            const p = path.resolve(dir, rel);
            try {
                const raw = await readFile(p, "utf8");
                const parsed = YAML.parse(raw) as Matrix;
                if (parsed && Array.isArray(parsed.templates)) return parsed;
            } catch {
                /* try next */
            }
        }
        const parent = path.dirname(dir);
        if (parent === dir) break;
        dir = parent;
    }
    // Fall back to the one bundled with this package.
    const bundled = fileURLToPath(new URL("../../../compatibility.yaml", import.meta.url));
    const raw = await readFile(bundled, "utf8");
    return YAML.parse(raw) as Matrix;
}

export function listTemplates(m: Matrix): TemplateEntry[] {
    return [...m.templates].sort((x, y) => {
        if (x.class === y.class) return x.id.localeCompare(y.id);
        return x.class.localeCompare(y.class);
    });
}
