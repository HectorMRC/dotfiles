import { readdir, readFile, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { READ_ONLY, text } from "../lib/tool-result.ts";
import { ensureDir, notesDir } from "./paths.ts";
import { type Crew, requireJoined } from "./state.ts";

function fileName(title: string): string {
	const slug = title
		.toLowerCase()
		.replace(/[^a-z0-9]+/g, "-")
		.replace(/^-|-$/g, "");
	if (!slug) throw new Error(`Invalid note title "${title}".`);
	return `${slug}.md`;
}

const FRONT_MATTER = /^---\nauthor: (.*)\n---\n/;

function parseNote(content: string): { author?: string; body: string } {
	const match = content.match(FRONT_MATTER);
	return match ? { author: match[1], body: content.slice(match[0].length) } : { body: content };
}

async function notes(repo: string): Promise<{ file: string; title: string; summary: string; author?: string }[]> {
	const dir = notesDir(repo);
	let files: string[];
	try {
		files = (await readdir(dir)).filter((f) => f.endsWith(".md")).sort();
	} catch {
		return [];
	}
	return Promise.all(
		files.map(async (file) => {
			const { author, body } = parseNote(await readFile(join(dir, file), "utf8"));
			const lines = body.split("\n");
			const title = lines[0]?.replace(/^#\s*/, "") || file;
			const summary = lines.slice(1).find((l) => l.trim() && !l.startsWith("#")) ?? "";
			return { file, title, summary: summary.trim().slice(0, 120), author };
		}),
	);
}

export async function noteIndex(repo: string): Promise<string> {
	return (await notes(repo)).map((n) => `- ${n.title}${n.summary ? `: ${n.summary}` : ""}`).join("\n");
}

// Notes last written by `author`.
export async function removeNotes(repo: string, author: string): Promise<number> {
	const own = (await notes(repo)).filter((n) => n.author === author);
	await Promise.all(own.map((n) => rm(join(notesDir(repo), n.file), { force: true })));
	return own.length;
}

export function registerNoteTools(pi: ExtensionAPI, crew: Crew, promptGuidelines: string[]) {
	const guidelines = crew.readOnly
		? promptGuidelines
		: [
				...promptGuidelines,
				"Use `crew_note_write` to share findings, decisions or conventions the rest of the crew needs; keep each note short, with a one-line summary first.",
			];

	pi.registerTool({
		name: "crew_note_read",
		label: "Crew note read",
		description: "Read a crew note by title, or list all notes without `title`.",
		promptGuidelines: guidelines,
		annotations: READ_ONLY,
		parameters: Type.Object({ title: Type.Optional(Type.String()) }),
		async execute(_id, p) {
			const { repo } = requireJoined(crew);
			if (!p.title) return text((await noteIndex(repo)) || "No notes yet.");
			const path = join(notesDir(repo), fileName(p.title));
			const content = await readFile(path, "utf8").catch(() => {
				throw new Error(`No note "${p.title}".`);
			});
			return text(parseNote(content).body);
		},
	});

	if (crew.readOnly) return;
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
			const dir = await ensureDir(notesDir(requireJoined(crew).repo));
			const path = join(dir, fileName(p.title));
			await writeFile(path, `---\nauthor: ${crew.name}\n---\n# ${p.title}\n\n${p.content.trim()}\n`);
			return text(`Saved note "${p.title}".`);
		},
	});
}
