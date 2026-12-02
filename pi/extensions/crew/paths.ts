import { createHash } from "node:crypto";
import { chmod, mkdir } from "node:fs/promises";
import { homedir, tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";
import { validateWorkspaceName } from "../lib/jj/paths.ts";

// Linux `sun_path` holds 108 bytes including the terminating NUL.
const MAX_SOCKET_PATH = 107;

export function runtimeDir(): string {
	const base = process.env.XDG_RUNTIME_DIR || join(tmpdir(), `pi-${process.getuid?.() ?? "user"}`);
	return join(base, "pi", "crew");
}

export function stateDir(): string {
	return join(process.env.XDG_STATE_HOME || join(homedir(), ".local", "state"), "pi", "crew");
}

export function notesDir(defaultRoot: string): string {
	return join(dirname(defaultRoot), `${basename(defaultRoot)}.workspaces`, ".crew", "notes");
}

export async function ensureDir(path: string): Promise<string> {
	await mkdir(path, { recursive: true, mode: 0o700 });
	await chmod(path, 0o700);
	return path;
}

// Ids come from names other agents choose, so they must not escape the runtime directory.
function inRuntimeDir(id: string, extension: string): string {
	const path = join(runtimeDir(), `${id}.${extension}`);
	if (dirname(path) !== runtimeDir()) throw new Error(`Invalid agent id "${id}".`);
	return path;
}

export function checkSocketPath(id: string): void {
	socketPath(id);
}

export function socketPath(id: string): string {
	const path = inRuntimeDir(id, "sock");
	if (Buffer.byteLength(path) > MAX_SOCKET_PATH) throw new Error(`Socket path too long for "${id}": ${path}`);
	return path;
}

export function statusFile(id: string): string {
	return inRuntimeDir(id, "json");
}

export function memberFile(id: string): string {
	const path = join(stateDir(), `${id}.json`);
	if (dirname(path) !== stateDir()) throw new Error(`Invalid agent id "${id}".`);
	return path;
}

// One crew per repository: the captain is `<repo>-<hash>`, subagents are `<repo>-<hash>.<name>`.
// The hash of the full path keeps same-named repositories apart.
export function agentId(defaultRoot: string, name?: string): string {
	if (name) validateWorkspaceName(name);
	const crew = `${basename(defaultRoot)}-${createHash("sha256").update(defaultRoot).digest("hex").slice(0, 8)}`;
	return name ? `${crew}.${name}` : crew;
}
