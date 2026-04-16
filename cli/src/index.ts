#!/usr/bin/env node
/**
 * ts-templates — CLI for the smart-contract-templates copy-paste library.
 *
 * Commands:
 *   list                          — enumerate available templates
 *   add <id> [--dest <path>]      — copy a template into the current project
 *   remove <id> [--dest <path>]   — remove a template previously added
 *   check [--dest <path>]         — validate the composition matrix against
 *                                   the set of templates currently installed
 *   update [--dest <path>]        — re-copy installed templates from the
 *                                   source tree (for patch updates)
 */
import {Command} from "commander";
import pc from "picocolors";
import {listTemplates, loadMatrix} from "./matrix.js";
import {addTemplate, removeTemplate, listInstalled, updateTemplate} from "./fs-ops.js";
import {checkComposition} from "./check.js";

const program = new Command();
program
    .name("ts-templates")
    .description("CLI for smart-contract-templates (copy-paste Solidity security templates).")
    .version("0.1.0");

program
    .command("list")
    .description("Print the catalogue of available templates.")
    .action(async () => {
        const matrix = await loadMatrix();
        const rows = listTemplates(matrix);
        for (const t of rows) {
            console.log(`${pc.bold(t.id.padEnd(30))} ${pc.dim(t.class.padEnd(14))} ${t.path}`);
        }
    });

program
    .command("add <id>")
    .description("Copy a template into the current project.")
    .option("--dest <path>", "destination root (defaults to ./src/security/)", "./src/security")
    .action(async (id: string, opts: {dest: string}) => {
        const matrix = await loadMatrix();
        const entry = matrix.templates.find(t => t.id === id);
        if (!entry) {
            console.error(pc.red(`Unknown template: ${id}`));
            console.error(`Run \`ts-templates list\` to see available ids.`);
            process.exit(1);
        }
        const before = await listInstalled(opts.dest);
        const installed = new Set(before.map(f => f.id));
        // Composition pre-flight.
        const prospective = new Set(installed);
        prospective.add(id);
        const issues = checkComposition(matrix, prospective);
        const conflicts = issues.filter(i => i.kind === "conflict");
        if (conflicts.length > 0) {
            for (const c of conflicts) {
                console.error(pc.red(`conflict: ${c.a} + ${c.b} — ${c.note ?? ""}`));
            }
            process.exit(2);
        }
        for (const i of issues.filter(x => x.kind !== "compatible")) {
            console.log(pc.yellow(`${i.kind}: ${i.a} + ${i.b} — ${i.note ?? ""}`));
        }
        const copied = await addTemplate(entry, opts.dest);
        console.log(pc.green(`installed ${id} → ${copied.join(", ")}`));
    });

program
    .command("remove <id>")
    .description("Remove a previously installed template.")
    .option("--dest <path>", "destination root", "./src/security")
    .action(async (id: string, opts: {dest: string}) => {
        const removed = await removeTemplate(id, opts.dest);
        if (removed.length === 0) {
            console.error(pc.yellow(`${id} was not installed under ${opts.dest}`));
            process.exit(1);
        }
        console.log(pc.green(`removed ${id} (${removed.length} files)`));
    });

program
    .command("check")
    .description("Validate the composition matrix against installed templates.")
    .option("--dest <path>", "destination root", "./src/security")
    .action(async (opts: {dest: string}) => {
        const matrix = await loadMatrix();
        const installed = await listInstalled(opts.dest);
        const ids = new Set(installed.map(f => f.id));
        if (ids.size === 0) {
            console.log(pc.dim("no templates installed"));
            return;
        }
        const issues = checkComposition(matrix, ids);
        let conflictCount = 0;
        for (const i of issues) {
            const fmt = i.kind === "conflict"
                ? pc.red
                : i.kind === "ordered"
                ? pc.yellow
                : i.kind === "recommended"
                ? pc.cyan
                : pc.dim;
            console.log(fmt(`${i.kind.padEnd(12)} ${i.a} + ${i.b} — ${i.note ?? ""}`));
            if (i.kind === "conflict") conflictCount++;
        }
        if (conflictCount > 0) {
            console.error(pc.red(`${conflictCount} conflict(s) detected`));
            process.exit(1);
        }
    });

program
    .command("update")
    .description("Re-copy installed templates from the source tree.")
    .option("--dest <path>", "destination root", "./src/security")
    .action(async (opts: {dest: string}) => {
        const matrix = await loadMatrix();
        const installed = await listInstalled(opts.dest);
        for (const f of installed) {
            const entry = matrix.templates.find(t => t.id === f.id);
            if (!entry) continue;
            await updateTemplate(entry, opts.dest);
            console.log(pc.green(`updated ${f.id}`));
        }
    });

program.parseAsync(process.argv).catch(err => {
    console.error(pc.red(String(err)));
    process.exit(1);
});
