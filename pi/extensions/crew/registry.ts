import { chmod, readdir, readFile, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { ensureDir, liveFile, memberFile, runtimeDir, stateDir } from "./paths.ts";

// Survives restarts, so a stopped subagent can be reopened.
export interface Member {
	id: string;
	name: string;
	repo: string;
	workspace: string;
	sessionId: string;
	captain: string;
	created: string;
	sessionFile?: string;
	readOnly?: boolean;
}

export type Activity = "idle" | "working" | "waiting";

// Only valid while the agent runs.
export interface Live {
	id: string;
	pid: number;
	activity: Activity;
	tool?: string;
	prompt?: string;
	waitingFor?: string;
	updated: string;
}

export interface Agent extends Member {
	live?: Live;
}

// Sticky files are exempt from the 6-hour cleanup the XDG spec allows in the runtime directory.
export async function markSticky(path: string): Promise<void> {
	await chmod(path, 0o1600).catch(() => undefined);
}

async function readJson<T>(path: string): Promise<T | undefined> {
	try {
		return JSON.parse(await readFile(path, "utf8")) as T;
	} catch {
		return undefined;
	}
}

export async function writeMember(member: Member): Promise<void> {
	await ensureDir(stateDir());
	await writeFile(memberFile(member.id), `${JSON.stringify(member, null, "\t")}\n`, { mode: 0o600 });
}

export const readMember = (id: string) => readJson<Member>(memberFile(id));

export async function removeMember(id: string): Promise<void> {
	await rm(memberFile(id), { force: true });
}

export async function writeLive(live: Live): Promise<void> {
	await ensureDir(runtimeDir());
	const path = liveFile(live.id);
	await writeFile(path, `${JSON.stringify(live)}\n`);
	await markSticky(path);
}

export async function removeLive(id: string): Promise<void> {
	await rm(liveFile(id), { force: true });
}

function alive(pid: number): boolean {
	try {
		process.kill(pid, 0);
		return true;
	} catch (error) {
		return (error as NodeJS.ErrnoException).code === "EPERM";
	}
}

export async function readLive(id: string): Promise<Live | undefined> {
	const live = await readJson<Live>(liveFile(id));
	if (live && alive(live.pid)) return live;
	if (live) await removeLive(id);
	return undefined;
}

// Subagents of the repository whose main workspace is `repo`.
export async function list(repo: string): Promise<Agent[]> {
	let files: string[];
	try {
		files = await readdir(stateDir());
	} catch {
		return [];
	}
	const members = await Promise.all(
		files.filter((f) => f.endsWith(".json")).map((f) => readJson<Member>(join(stateDir(), f))),
	);
	const ours = members.filter((m): m is Member => m?.repo === repo);
	const agents = await Promise.all(ours.map(async (m) => ({ ...m, live: await readLive(m.id) })));
	return agents.sort((a, b) => a.created.localeCompare(b.created));
}

export async function find(repo: string, name: string): Promise<Agent> {
	const agent = (await list(repo)).find((a) => a.name === name);
	if (!agent) throw new Error(`No subagent "${name}" in this repository.`);
	return agent;
}

export function describeActivity(agent: Agent): string {
	const live = agent.live;
	if (!live) return "stopped";
	if (live.activity === "waiting") return `waiting for you${live.waitingFor ? `: ${live.waitingFor}` : ""}`;
	if (live.activity === "working") return `working${live.tool ? ` (${live.tool})` : ""}`;
	return "idle";
}
