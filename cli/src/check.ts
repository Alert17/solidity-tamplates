import type {Matrix, Relation} from "./matrix.js";

export function checkComposition(m: Matrix, installed: Set<string>): Relation[] {
    const issues: Relation[] = [];
    for (const rel of m.relations) {
        // "*" wildcard: skip during pairwise check (compatible with everything).
        if (rel.a === "*" || rel.b === "*") continue;
        const aIn = installed.has(rel.a);
        const bIn = installed.has(rel.b);
        if (!(aIn && bIn)) continue;
        issues.push(rel);
    }
    return issues;
}
