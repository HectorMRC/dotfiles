import { createHash } from "node:crypto";
import { chmod, mkdir } from "node:fs/promises";
import { homedir, tmpdir } from "node:os";
import { basename, dirname, join } from "node:path";

// Linux `sun_path` holds 108 bytes including the terminating NUL.
const MAX_SOCKET_PATH = 107;

export function runtimeDir(): string {
	const base = process.env.XDG_RUNTIME_DIR || join(tmpdir(), `pi-${process.getuid?.() ?? "user"}`);
	return join(base, "pi", "crew");
}

export function stateDir(): string {
	return join(process.env.XDG_STATE_HOME || join(homedir(), ".local", "state"), "pi", "crew");
}

export function notesDir(main: string): string {
	return join(dirname(main), `${basename(main)}.workspaces`, ".crew", "notes");
}

export async function ensureDir(path: string): Promise<string> {
	await mkdir(path, { recursive: true, mode: 0o700 });
	await chmod(path, 0o700);
	return path;
}

export function checkSocketPath(id: string): void {
	const path = join(runtimeDir(), `${id}.sock`);
	if (Buffer.byteLength(path) > MAX_SOCKET_PATH) throw new Error(`Socket path too long for "${id}": ${path}`);
}

export function socketPath(id: string): string {
	checkSocketPath(id);
	return join(runtimeDir(), `${id}.sock`);
}

export function liveFile(id: string): string {
	return join(runtimeDir(), `${id}.json`);
}

export function memberFile(id: string): string {
	return join(stateDir(), `${id}.json`);
}

// One crew per repository: the captain is `<repo>-<hash>`, subagents are `<repo>-<hash>.<name>`.
// The hash of the full path keeps same-named repositories apart.
export function agentId(main: string, name?: string): string {
	const crew = `${basename(main)}-${createHash("sha256").update(main).digest("hex").slice(0, 8)}`;
	return name ? `${crew}.${name}` : crew;
}
