import { readdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { READ_ONLY, text } from "../lib/tool-result.ts";
import { ensureDir, notesDir } from "./paths.ts";
import { type Crew, joined } from "./state.ts";

function fileName(title: string): string {
	const slug = title
		.toLowerCase()
		.replace(/[^a-z0-9]+/g, "-")
		.replace(/^-|-$/g, "");
	if (!slug) throw new Error(`Invalid note title "${title}".`);
	return `${slug}.md`;
}

async function notes(repo: string): Promise<{ file: string; title: string; summary: string }[]> {
	const dir = notesDir(repo);
	let files: string[];
	try {
		files = (await readdir(dir)).filter((f) => f.endsWith(".md")).sort();
	} catch {
		return [];
	}
	return Promise.all(
		files.map(async (file) => {
			const lines = (await readFile(join(dir, file), "utf8")).split("\n");
			const title = lines[0]?.replace(/^#\s*/, "") || file;
			const summary = lines.slice(1).find((l) => l.trim() && !l.startsWith("#")) ?? "";
			return { file, title, summary: summary.trim().slice(0, 120) };
		}),
	);
}

export async function noteIndex(repo: string): Promise<string> {
	return (await notes(repo)).map((n) => `- ${n.title}${n.summary ? `: ${n.summary}` : ""}`).join("\n");
}

export function registerNoteTools(pi: ExtensionAPI, crew: Crew, promptGuidelines: string[]) {
	const guidelines = [
		...promptGuidelines,
		"Use `crew_note_write` to share findings, decisions or conventions the rest of the crew needs; keep each note short, with a one-line summary first.",
	];

	pi.registerTool({
		name: "crew_note_write",
		label: "Crew note write",
		description: "Create or replace a note shared with the whole crew of this repository.",
		promptGuidelines: guidelines,
		parameters: Type.Object({
			title: Type.String(),
			content: Type.String({ description: "Markdown; start with a one-line summary" }),
		}),
		async execute(_id, p) {
			const dir = await ensureDir(notesDir(joined(crew).repo));
			const path = join(dir, fileName(p.title));
			await writeFile(path, `# ${p.title}\n\n${p.content.trim()}\n`);
			return text(`Saved note "${p.title}".`);
		},
	});

	pi.registerTool({
		name: "crew_note_read",
		label: "Crew note read",
		description: "Read a crew note by title, or list all notes without `title`.",
		promptGuidelines: guidelines,
		annotations: READ_ONLY,
		parameters: Type.Object({ title: Type.Optional(Type.String()) }),
		async execute(_id, p) {
			const { repo } = joined(crew);
			if (!p.title) return text((await noteIndex(repo)) || "No notes yet.");
			const path = join(notesDir(repo), fileName(p.title));
			const content = await readFile(path, "utf8").catch(() => {
				throw new Error(`No note "${p.title}".`);
			});
			return text(content);
		},
	});
}
